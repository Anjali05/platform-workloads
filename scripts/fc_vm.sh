#!/bin/bash
# Manage Firecracker microVMs (start / stop / ssh / list).
#
# Supports many concurrent VMs: each VM id N gets its own tap device, /24
# subnet, MAC, API socket, and writable rootfs copy, so VMs are fully isolated
# from one another. Run setup_firecracker.sh once first to provision artifacts.
#
# Usage:
#   ./scripts/fc_vm.sh start <id>      # boot VM, configure net, print guest IP
#   ./scripts/fc_vm.sh stop  <id>      # shut down VM and tear down its tap
#   ./scripts/fc_vm.sh ssh   <id> [cmd]
#   ./scripts/fc_vm.sh list            # show running VMs
#   ./scripts/fc_vm.sh stop-all
#
# Env overrides:
#   FC_DIR       artifact dir from setup_firecracker.sh   (default: /root/fc)
#   HOST_IFACE   host NIC for NAT egress                  (default: auto-detect)
#   VCPUS        vCPUs per VM                              (default: 2)
#   MEM_MIB      memory per VM in MiB                      (default: 1024)
#
# Per-VM addressing (id N, 0-255):
#   tap device : fctap<N>
#   host IP    : 172.16.<N>.1/24
#   guest IP   : 172.16.<N>.2/24
#   guest MAC  : 06:00:AC:10:<hex N>:02

set -euo pipefail

FC_DIR="${FC_DIR:-/root/fc}"
VCPUS="${VCPUS:-2}"
MEM_MIB="${MEM_MIB:-1024}"

# Auto-detect the host's default-route interface unless overridden. This is the
# bit that varies machine to machine (enp1s0f0, eth0, ens3, …).
detect_host_iface() {
  ip -j route list default 2>/dev/null | jq -r '.[0].dev // empty'
}
HOST_IFACE="${HOST_IFACE:-$(detect_host_iface)}"

KERNEL="$FC_DIR/vmlinux"
BASE_ROOTFS="$FC_DIR/rootfs-base.ext4"
SSH_KEY="$FC_DIR/id_rsa"
SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o LogLevel=ERROR"

# Per-VM derived values --------------------------------------------------------
vm_tap()    { echo "fctap$1"; }
vm_host_ip(){ echo "172.16.$1.1"; }
vm_guest_ip(){ echo "172.16.$1.2"; }
vm_mac()    { printf '06:00:AC:10:%02x:02' "$1"; }
vm_socket() { echo "/tmp/firecracker-$1.socket"; }
vm_dir()    { echo "$FC_DIR/vm-$1"; }

require_artifacts() {
  for f in "$FC_DIR/firecracker" "$KERNEL" "$BASE_ROOTFS" "$SSH_KEY"; do
    [ -e "$f" ] || { echo "ERROR: missing $f — run setup_firecracker.sh first" >&2; exit 1; }
  done
}

api() {  # api <socket> <method> <path> <json>
  curl -s -X "$2" --unix-socket "$1" --data "$4" "http://localhost$3"
}

setup_host_nat() {
  [ -n "$HOST_IFACE" ] || { echo "ERROR: could not detect HOST_IFACE; set it explicitly" >&2; exit 1; }
  sudo sh -c "echo 1 > /proc/sys/net/ipv4/ip_forward"
  sudo iptables -P FORWARD ACCEPT
  # idempotent MASQUERADE for the egress iface
  sudo iptables -t nat -C POSTROUTING -o "$HOST_IFACE" -j MASQUERADE 2>/dev/null \
    || sudo iptables -t nat -A POSTROUTING -o "$HOST_IFACE" -j MASQUERADE
}

cmd_start() {
  local id="$1"
  require_artifacts
  [ "$id" -ge 0 ] && [ "$id" -le 255 ] || { echo "ERROR: id must be 0-255" >&2; exit 1; }

  local tap host_ip guest_ip mac sock dir
  tap=$(vm_tap "$id"); host_ip=$(vm_host_ip "$id"); guest_ip=$(vm_guest_ip "$id")
  mac=$(vm_mac "$id"); sock=$(vm_socket "$id"); dir=$(vm_dir "$id")

  echo "[vm$id] host_iface=$HOST_IFACE tap=$tap guest=$guest_ip vcpus=$VCPUS mem=${MEM_MIB}MiB"
  mkdir -p "$dir"

  # --- per-VM tap device ---
  sudo ip link del "$tap" 2>/dev/null || true
  sudo ip tuntap add dev "$tap" mode tap
  sudo ip addr add "${host_ip}/24" dev "$tap"
  sudo ip link set dev "$tap" up
  setup_host_nat

  # --- per-VM writable rootfs copy ---
  cp --reflink=auto "$BASE_ROOTFS" "$dir/rootfs.ext4"

  # --- launch firecracker ---
  rm -f "$sock"
  nohup "$FC_DIR/firecracker" --api-sock "$sock" > "$dir/console.log" 2>&1 &
  echo $! > "$dir/firecracker.pid"
  disown || true

  # wait for API socket
  for _ in $(seq 1 50); do [ -S "$sock" ] && break; sleep 0.1; done
  [ -S "$sock" ] || { echo "[vm$id] ERROR: API socket never appeared" >&2; cat "$dir/console.log"; exit 1; }

  # --- configure & boot ---
  api "$sock" PUT /machine-config "{\"vcpu_count\": $VCPUS, \"mem_size_mib\": $MEM_MIB}" >/dev/null
  api "$sock" PUT /boot-source "{\"kernel_image_path\": \"$KERNEL\", \"boot_args\": \"console=ttyS0 reboot=k panic=1\"}" >/dev/null
  api "$sock" PUT /drives/rootfs "{\"drive_id\": \"rootfs\", \"path_on_host\": \"$dir/rootfs.ext4\", \"is_root_device\": true, \"is_read_only\": false}" >/dev/null
  api "$sock" PUT /network-interfaces/net1 "{\"iface_id\": \"net1\", \"guest_mac\": \"$mac\", \"host_dev_name\": \"$tap\"}" >/dev/null
  api "$sock" PUT /actions "{\"action_type\": \"InstanceStart\"}" >/dev/null

  # --- wait for SSH, configure guest networking ---
  local up=0
  for _ in $(seq 1 60); do
    if ssh $SSH_OPTS "root@$guest_ip" true 2>/dev/null; then up=1; break; fi
    sleep 0.5
  done
  if [ "$up" != 1 ]; then echo "[vm$id] ERROR: guest never came up on SSH" >&2; tail -20 "$dir/console.log"; exit 1; fi

  ssh $SSH_OPTS "root@$guest_ip" \
    "ip route replace default via ${host_ip} dev eth0; echo 'nameserver 8.8.8.8' > /etc/resolv.conf" 2>/dev/null

  echo "[vm$id] ready: ssh -i $SSH_KEY root@$guest_ip"
  echo "$guest_ip"
}

cmd_stop() {
  local id="$1"
  local tap sock dir
  tap=$(vm_tap "$id"); sock=$(vm_socket "$id"); dir=$(vm_dir "$id")
  if [ -f "$dir/firecracker.pid" ]; then
    kill "$(cat "$dir/firecracker.pid")" 2>/dev/null || true
    rm -f "$dir/firecracker.pid"
  fi
  sudo ip link del "$tap" 2>/dev/null || true
  rm -f "$sock"
  rm -f "$dir/rootfs.ext4"
  echo "[vm$id] stopped"
}

cmd_ssh() {
  local id="$1"; shift
  exec ssh $SSH_OPTS "root@$(vm_guest_ip "$id")" "$@"
}

cmd_list() {
  echo "Running Firecracker VMs:"
  shopt -s nullglob
  for pidf in "$FC_DIR"/vm-*/firecracker.pid; do
    local id pid
    id=$(basename "$(dirname "$pidf")" | sed 's/vm-//')
    pid=$(cat "$pidf")
    if kill -0 "$pid" 2>/dev/null; then
      echo "  vm$id  pid=$pid  guest=$(vm_guest_ip "$id")  tap=$(vm_tap "$id")"
    fi
  done
}

cmd_stop_all() {
  shopt -s nullglob
  for pidf in "$FC_DIR"/vm-*/firecracker.pid; do
    cmd_stop "$(basename "$(dirname "$pidf")" | sed 's/vm-//')"
  done
}

case "${1:-}" in
  start)    cmd_start "$2" ;;
  stop)     cmd_stop  "$2" ;;
  ssh)      shift; cmd_ssh "$@" ;;
  list)     cmd_list ;;
  stop-all) cmd_stop_all ;;
  *) echo "usage: $0 {start <id>|stop <id>|ssh <id> [cmd]|list|stop-all}" >&2; exit 1 ;;
esac
