#!/usr/bin/env bash
# One Sysbench CPU worker in Firecracker: 1 vCPU, 512 MiB RAM, host CPU 0.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
FC_DIR="$HOME/.cache/platform-workloads/firecracker"
VERSION=v1.18.0
KERNEL_URL=https://s3.amazonaws.com/spec.ccfc.min/firecracker-ci/20261125-454a9e84e707-0/x86_64/vmlinux-6.1.188

usage() {
  echo 'On Linux: bash scripts/firecracker_cpu.sh setup'
  echo 'On Linux: bash scripts/firecracker_cpu.sh run [seconds=60]'
  echo 'On Mac:   bash scripts/firecracker_cpu.sh collect user@host'
}

setup() {
  sudo apt-get update
  sudo apt-get install -y docker.io curl python3 ca-certificates busybox-static e2fsprogs util-linux
  sudo systemctl start docker
  mkdir -p "$FC_DIR"
  curl -fL "https://github.com/firecracker-microvm/firecracker/releases/download/$VERSION/firecracker-$VERSION-x86_64.tgz" -o "$FC_DIR/firecracker.tgz"
  tar -xzf "$FC_DIR/firecracker.tgz" -C "$FC_DIR" --strip-components=1 \
    "release-$VERSION-x86_64/firecracker-$VERSION-x86_64"
  mv "$FC_DIR/firecracker-$VERSION-x86_64" "$FC_DIR/firecracker"
  curl -fL "$KERNEL_URL" -o "$FC_DIR/vmlinux"
  sudo docker build -t sysbench_micro "$REPO_DIR/microbenchmarks/cpu"
}

run() (
  seconds="${1:-60}"
  [[ "$seconds" =~ ^[1-9][0-9]*$ ]] || { echo 'Seconds must be a positive integer.' >&2; exit 1; }
  [[ -x "$FC_DIR/firecracker" && -s "$FC_DIR/vmlinux" ]] || { echo 'Run setup first.' >&2; exit 1; }
  sudo -v
  mkdir -p "$REPO_DIR/results/fc/cpu"
  out="$(mktemp -d "$REPO_DIR/results/fc/cpu/run-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXX")"
  work="$(mktemp -d "$FC_DIR/run-XXXXXX")"
  cid=''
  cleanup() {
    if [[ -n "$cid" ]]; then sudo docker rm "$cid" >/dev/null 2>&1 || true; fi
    sudo rm -rf -- "$work"
  }
  trap cleanup EXIT
  echo "Results: $out"

  # Export the same Sysbench executable and libraries used by the containers.
  mkdir "$work/root"
  cid="$(sudo docker create sysbench_micro)"
  sudo docker export "$cid" -o "$work/rootfs.tar"
  sudo docker rm "$cid" >/dev/null
  cid=''
  sudo tar -xf "$work/rootfs.tar" -C "$work/root"
  sudo mkdir -p "$work/root/"{proc,sys,dev,results}
  sudo cp /bin/busybox "$work/root/bin/busybox"
  printf '%s\n' "$seconds" | sudo tee "$work/root/duration" >/dev/null
  sudo tee "$work/root/init" >/dev/null <<'INIT'
#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mountpoint -q /dev || mount -t devtmpfs devtmpfs /dev
cd /app || exit 1
rm -f cpu.log
/app/run_sysbench.sh 1 20000 1 "$(cat /duration)"
status=$?
cp cpu.log /results/cpu.log || status=1
printf '%s\n' "$status" > /results/status
sync
/bin/busybox reboot -f
while true; do sleep 10; done
INIT
  sudo chmod +x "$work/root/init"
  truncate -s 1G "$work/rootfs.ext4"
  sudo mkfs.ext4 -q -F -d "$work/root" "$work/rootfs.ext4"
  python3 - "$FC_DIR" "$work" "$out" <<'PY'
import json, pathlib, sys
fc, work, out = [pathlib.Path(p).resolve() for p in sys.argv[1:]]
config = {
    'boot-source': {'kernel_image_path': str(fc/'vmlinux'),
                    'boot_args': 'console=ttyS0 reboot=k panic=1 pci=off root=/dev/vda rw init=/init'},
    'drives': [{'drive_id': 'rootfs', 'path_on_host': str(work/'rootfs.ext4'),
                'is_root_device': True, 'is_read_only': False}],
    'machine-config': {'vcpu_count': 1, 'mem_size_mib': 512, 'smt': False},
}
(out/'config.json').write_text(json.dumps(config, indent=2)+'\n')
PY
  printf '%s\n' "$seconds" > "$out/duration.txt"
  status=0
  sudo timeout --kill-after=10 "$((seconds + 120))" taskset -c 0 \
    "$FC_DIR/firecracker" --no-api --config-file "$out/config.json" > "$out/console.log" 2>&1 || status=$?
  for file in cpu.log status; do
    sudo debugfs -R "dump /results/$file $out/$file" "$work/rootfs.ext4" 2>> "$out/extraction.log"
  done
  sudo chown -R "$(id -u):$(id -g)" "$out"
  if [[ "$status" != 0 || ! -f "$out/status" ]] ||
     [[ "$(cat "$out/status")" != 0 ]] || ! grep -q 'events per second:' "$out/cpu.log"; then
    echo "Benchmark failed; inspect $out/console.log and extraction.log" >&2
    exit 1
  fi
  grep -E 'events per second:|95th percentile:' "$out/cpu.log"
  echo "Saved: $out/cpu.log"
)

case "${1:-help}" in
  setup|run)
    [[ "$(uname -s)/$(uname -m)" == Linux/x86_64 && -c /dev/kvm ]] || {
      echo 'Run on a Linux x86-64 host with /dev/kvm.' >&2; exit 1;
    }
    if [[ "$1" == setup ]]; then setup; else run "${2:-60}"; fi ;;
  collect)
    [[ $# == 2 && -n "$2" ]] || { usage; exit 1; }
    mkdir -p "$REPO_DIR/results/cloudlab"
    rsync -av -- "$2:~/platform-workloads/results/" "$REPO_DIR/results/cloudlab/" ;;
  help|-h|--help) usage ;;
  *) usage; exit 1 ;;
esac
