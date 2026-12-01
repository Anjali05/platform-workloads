#!/usr/bin/env python3
"""Compare Sysbench CPU performance alone and with CPU-intensive neighbors."""

import argparse
import csv
from contextlib import ExitStack
import json
import os
from pathlib import Path
import re
import pwd
import signal
import subprocess
import sys
import tempfile
import time
import uuid

REPO = Path(__file__).resolve().parents[1]
USER_HOME = Path(pwd.getpwnam(os.environ["SUDO_USER"]).pw_dir) if os.environ.get("SUDO_USER") else Path.home()
# Edit these constants to change host placement or installed artifact paths.
ENVIRONMENTS = ("runc", "runsc-kvm", "fc")
VICTIM_CPU = 0
# Neighbor 1 uses CPU 1, neighbor 2 uses CPU 2, etc. Edit this list to
# choose particular SMT siblings, physical cores, or NUMA nodes instead.
NEIGHBOR_CPUS = list(range(1, os.cpu_count() or 1))
WARMUP = 3
STARTUP_TIMEOUT = 120
IMAGE = "sysbench_micro"
FC_DIR = USER_HOME/".cache/platform-workloads/firecracker"
READY = "ISOLATION_BENCHMARK_READY"
LOG_BEGIN = "ISOLATION_CPU_LOG_BEGIN"
LOG_END = "ISOLATION_CPU_LOG_END"

# All environments execute the same image's binary and wrapper. Each wrapper
# iteration is Sysbench's default ten-second test, as in firecracker_cpu.sh.
INIT = r'''#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mountpoint -q /dev || mount -t devtmpfs devtmpfs /dev
seconds=60
for arg in $(cat /proc/cmdline); do
  case "$arg" in bench_seconds=*) seconds=${arg#*=} ;; esac
done
mkdir -p /results
cd /app || exit 1
rm -f cpu.log
echo ISOLATION_BENCHMARK_READY
bash /app/run_sysbench.sh 1 20000 1 "$seconds"
status=$?
cp /app/cpu.log /results/cpu.log || status=1
echo "$status" > /results/status
sync
/bin/busybox reboot -f
while true; do sleep 10; done
'''


def run(*args, **kwargs):
    return subprocess.run([str(a) for a in args], check=True, **kwargs)


def metrics(log):
    def numbers(pattern):
        return [float(v) for v in re.findall(pattern, log)]
    events = numbers(r"total number of events:\s+([\d.]+)")
    seconds = numbers(r"total time:\s+([\d.]+)s")
    averages = numbers(r"\n\s+avg:\s+([\d.]+)")
    p95 = numbers(r"95th percentile:\s+([\d.]+)")
    maxima = numbers(r"\n\s+max:\s+([\d.]+)")
    if not events or not (len(events) == len(seconds) == len(averages) == len(p95) == len(maxima)):
        raise ValueError("Missing or incomplete Sysbench summary")
    return {
        "intervals": len(events), "events": int(sum(events)),
        "measured_seconds": sum(seconds),
        "events_per_second": sum(events) / sum(seconds),
        "avg_latency_ms": sum(a * n for a, n in zip(averages, events)) / sum(events),
        # Averaging interval quantiles does not produce a pooled quantile.
        "mean_interval_p95_ms": sum(p95) / len(p95),
        "max_latency_ms": max(maxima),
    }


def container_log(console):
    """Read logs printed by the guest before its private overlay disappears."""
    begin, end = LOG_BEGIN + "\n", LOG_END + "\n"
    if console.count(begin) != 1 or console.count(end) != 1:
        raise RuntimeError("Container did not export its CPU log; inspect console.log")
    log, marker, _ = console.split(begin, 1)[1].partition(end)
    if not marker:
        raise RuntimeError("Incomplete container CPU log; inspect console.log")
    return log


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.ArgumentDefaultsHelpFormatter)
    parser.add_argument("--neighbors", default="1", help="Comma-separated counts; baseline 0 is always included")
    parser.add_argument("--duration", type=int, default=60, help="Seconds per victim trial, in ten-second iterations")
    parser.add_argument("--repeats", type=int, default=3)
    args = parser.parse_args(argv)
    try:
        args.neighbors = sorted({0, *(int(n) for n in args.neighbors.split(","))})
    except ValueError:
        parser.error("Neighbor counts must be comma-separated integers")
    if min(args.neighbors) < 0 or args.duration < 10 or args.repeats < 1:
        parser.error("Neighbor counts must be >=0, duration >=10, and repeats >=1")
    return args


class Worker:
    def __init__(self, base, env, cpu, seconds, output):
        self.env, self.cpu = env, cpu
        self.base = base
        self.seconds, self.output = seconds, output
        self.name = "cpu-isolation-" + uuid.uuid4().hex[:16]
        self.process = None
        self.console = None
        output.mkdir(parents=True)
        self.disk = base.parent / (self.name + ".ext4")
        self.container = False
        (output/"worker.json").write_text(json.dumps({"environment": env, "host_cpu": cpu,
            "duration": seconds, "vcpus_or_threads": 1, "memory_mib": 512}, indent=2)+"\n")

    def prepare(self):
        if self.env == "fc":
            run("cp", "--reflink=auto", self.base, self.disk)
            config = {
                "boot-source": {"kernel_image_path": str(FC_DIR/"vmlinux"),
                    "boot_args": "console=ttyS0 reboot=k panic=1 pci=off root=/dev/vda rw init=/init "
                                 f"bench_seconds={self.seconds}"},
                "drives": [{"drive_id": "rootfs", "path_on_host": str(self.disk),
                            "is_root_device": True, "is_read_only": False}],
                "machine-config": {"vcpu_count": 1, "mem_size_mib": 512, "smt": False},
            }
            (self.output/"config.json").write_text(json.dumps(config, indent=2)+"\n")
        else:
            # Print the completed log after measurement. gVisor's private
            # rootfs overlay is not visible to Docker's host-side `docker cp`.
            shell = (f"rm -f /app/cpu.log; echo {READY}; "
                     f"bash /app/run_sysbench.sh 1 20000 1 {self.seconds}; status=$?; "
                     f"echo {LOG_BEGIN}; cat /app/cpu.log || exit 1; "
                     f"echo {LOG_END}; exit \"$status\"")
            self.container = True
            run("docker", "create", "--name", self.name, "--runtime", self.env,
                       "--cpuset-cpus", str(self.cpu), "--memory", "512m",
                       "--entrypoint", "/bin/bash", IMAGE, "-c", shell,
                       stdout=subprocess.DEVNULL)

    def start(self):
        self.console = (self.output/"console.log").open("w")
        if self.env == "fc":
            args = ["taskset", "-c", str(self.cpu),
                    str(FC_DIR/"firecracker"), "--no-api",
                    "--config-file", str(self.output/"config.json")]
        else:
            args = ["docker", "start", "-a", self.name]
        self.process = subprocess.Popen(args, stdout=self.console, stderr=subprocess.STDOUT,
                                        start_new_session=True)

    def alive(self):
        return self.process is not None and self.process.poll() is None

    def ready(self):
        return self.alive() and READY in (self.output/"console.log").read_text(errors="replace")

    def collect(self):
        """Read a completed victim's result; neighbors only retain console logs."""
        if self.env == "fc":
            with (self.output/"extraction.log").open("w") as log:
                for source, target in [("/app/cpu.log", "cpu.log"), ("/results/status", "status")]:
                    run("debugfs", "-R", f"dump {source} {target}", self.disk,
                               cwd=self.output, stdout=log, stderr=log)
            status = int((self.output/"status").read_text())
        else:
            status = int(run("docker", "inspect", "--format", "{{.State.ExitCode}}",
                                    self.name, capture_output=True, text=True).stdout)
            (self.output/"status").write_text(f"{status}\n")
        if status != 0:
            raise RuntimeError(f"Victim benchmark failed: {self.output}")
        if self.env != "fc":
            console = (self.output/"console.log").read_text()
            (self.output/"cpu.log").write_text(container_log(console))
        return metrics((self.output/"cpu.log").read_text())

    def close(self):
        """Remove only this worker's resources, including after a failed trial."""
        try:
            if self.container:
                run("docker", "rm", "-f", self.name, stdout=subprocess.DEVNULL)
            if self.alive():
                try:
                    os.killpg(self.process.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass  # The worker finished between poll() and killpg().
            if self.process:
                self.process.wait(timeout=15)
        finally:
            if self.console:
                self.console.close()
            self.disk.unlink(missing_ok=True)


def prepare_fc(base):
    """Export the shared Docker image once, before any measured workloads."""
    work = base.parent
    root = work/"root"
    root.mkdir()
    cid = run("docker", "create", IMAGE, capture_output=True, text=True).stdout.strip()
    try:
        run("docker", "export", cid, "-o", work/"rootfs.tar")
    finally:
        run("docker", "rm", cid, stdout=subprocess.DEVNULL)
    run("tar", "-xf", work/"rootfs.tar", "-C", root)
    run("mkdir", "-p", *(root/n for n in ("proc", "sys", "dev", "results")))
    run("cp", "/bin/busybox", root/"bin/busybox")
    (work/"init").write_text(INIT)
    run("cp", work/"init", root/"init")
    run("chmod", "+x", root/"init")
    run("truncate", "-s", "1G", base)
    run("mkfs.ext4", "-q", "-F", "-d", root, base)


def trial(args, base, folder, count):
    victim = Worker(base, args.environment, VICTIM_CPU, args.duration, folder/"victim")
    neighbor_duration = args.duration + 2*STARTUP_TIMEOUT + int(WARMUP) + 300
    neighbors = [Worker(base, args.environment, cpu, neighbor_duration,
                        folder/f"neighbor-{i+1}") for i, cpu in enumerate(NEIGHBOR_CPUS[:count])]
    with ExitStack() as cleanup:
        # Register every cleanup first; ExitStack runs them all even if one fails.
        for worker in [victim, *neighbors]:
            cleanup.callback(worker.close)
        for worker in [victim, *neighbors]:
            worker.prepare()
        for worker in neighbors:
            worker.start()
        deadline = time.monotonic() + STARTUP_TIMEOUT
        while neighbors and not all(w.ready() for w in neighbors):
            if any(not w.alive() for w in neighbors) or time.monotonic() > deadline:
                raise RuntimeError(f"Neighbor failed to become ready: {folder}")
            time.sleep(0.2)
        if neighbors:
            time.sleep(WARMUP)
        victim.start()
        deadline = time.monotonic() + args.duration + STARTUP_TIMEOUT + 30
        while True:
            if any(not w.alive() for w in neighbors):
                raise RuntimeError(f"Neighbor exited during victim measurement: {folder}")
            if not victim.alive():
                break
            if time.monotonic() > deadline:
                raise RuntimeError(f"Victim timed out: {folder}")
            time.sleep(0.2)
        if victim.process.returncode != 0:
            raise RuntimeError(f"Victim exited with {victim.process.returncode}: {folder}")
        return victim.collect()


def preflight(args):
    if sys.platform != "linux" or os.uname().machine != "x86_64":
        raise RuntimeError("Run on Linux x86-64 (the bundled Sysbench binary is x86-64)")
    available = os.sched_getaffinity(0)
    count = max(args.neighbors)
    if count > len(NEIGHBOR_CPUS):
        raise RuntimeError(f"Requested {count} neighbors but only {len(NEIGHBOR_CPUS)} neighbor CPUs configured")
    requested = {VICTIM_CPU, *NEIGHBOR_CPUS[:count]}
    if not requested <= available:
        raise RuntimeError(f"Requested CPUs unavailable; allowed logical CPUs: {sorted(available)}")
    if os.geteuid() != 0:
        raise RuntimeError("Run with sudo: sudo python3 scripts/cpu_isolation.py ...")
    envs = set(ENVIRONMENTS)
    runtimes = json.loads(run("docker", "info", "--format", "{{json .Runtimes}}",
                              capture_output=True, text=True).stdout)
    missing = (envs - {"fc"}) - runtimes.keys()
    if missing:
        raise RuntimeError(f"Docker runtime(s) not registered: {', '.join(sorted(missing))}. "
                           "Install/register them before running the experiment.")
    if "fc" in envs and not all(path.exists() for path in (
            Path("/dev/kvm"), Path("/bin/busybox"), FC_DIR/"firecracker", FC_DIR/"vmlinux")):
        raise RuntimeError("Missing Firecracker prerequisites; run firecracker_cpu.sh setup or edit FC_DIR")
    return envs


def experiments(args, base, output):
    """Complete every trial in one environment before starting the next."""
    for environment in ENVIRONMENTS:
        settings = argparse.Namespace(**vars(args))
        settings.environment = environment
        print(f"Environment: {environment}", flush=True)
        for repeat in range(1, args.repeats+1):
            baseline = None
            for count in args.neighbors:
                print(f"  Repeat {repeat}/{args.repeats}: {count} neighbor(s)", flush=True)
                folder = output/environment/f"repeat-{repeat:02d}"/f"neighbors-{count}"
                row = trial(settings, base, folder, count)
                if count == 0:
                    baseline = row["events_per_second"]
                row.update(repeat=repeat, neighbors=count, environment=environment,
                           neighbor_environment=environment,
                           throughput_loss_pct=100 * (1-row["events_per_second"]/baseline))
                yield row


def main(argv=None):
    args = parse_args(argv)
    envs = preflight(args)
    output = (REPO/"results/isolation"/
              (time.strftime("run-%Y%m%dT%H%M%SZ", time.gmtime())+"-"+uuid.uuid4().hex[:6])).resolve()
    output.mkdir(parents=True, exist_ok=False)
    configuration = dict(vars(args), environments=ENVIRONMENTS, victim_cpu=VICTIM_CPU,
                         neighbor_cpus=NEIGHBOR_CPUS[:max(args.neighbors)], warmup=WARMUP, startup_timeout=STARTUP_TIMEOUT,
                         image=IMAGE, fc_dir=str(FC_DIR))
    (output/"experiment.json").write_text(json.dumps(configuration, indent=2)+"\n")
    (output/"cpu-topology.txt").write_text(run("lscpu", "-e=CPU,CORE,SOCKET,NODE",
                                                  capture_output=True, text=True).stdout)
    (output/"image.json").write_text(run("docker", "image", "inspect", IMAGE,
                                                capture_output=True, text=True).stdout)
    print(f"Results: {output}", flush=True)
    work = Path(tempfile.mkdtemp(prefix="cpu-isolation-"))
    rows = []
    try:
        base = work/"base.ext4"
        if "fc" in envs:
            prepare_fc(base)
        for row in experiments(args, base, output):
            rows.append(row)
            with (output/"summary.csv").open("w", newline="") as stream:
                writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
                writer.writeheader()
                writer.writerows(rows)
            print(f"  {row['events_per_second']:.2f} events/sec; "
                  f"loss {row['throughput_loss_pct']:.2f}%", flush=True)
        (output/"status").write_text("complete\n")
    except BaseException:
        (output/"status").write_text("failed or interrupted; completed trials remain in summary.csv\n")
        raise
    finally:
        run("rm", "-rf", "--", work)
        if "SUDO_UID" in os.environ:
            run("chown", "-R", f"{os.environ['SUDO_UID']}:{os.environ['SUDO_GID']}", output)
    print(f"Saved comparison: {output/'summary.csv'}")


if __name__ == "__main__":
    def interrupted(signum, frame):
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, interrupted)
    try:
        main()
    except (RuntimeError, ValueError, OSError, subprocess.SubprocessError) as exc:
        sys.exit(f"Error: {exc}")
    except KeyboardInterrupt:
        sys.exit("Interrupted; experiment workloads cleaned up.")
