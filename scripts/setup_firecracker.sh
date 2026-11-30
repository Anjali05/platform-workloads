#!/bin/bash
# One-time host provisioning for Firecracker microVMs.
#
# Installs the Firecracker binary, a guest kernel, and a base Ubuntu rootfs
# (with an injected SSH key) into $FC_DIR. This is the Firecracker analogue of
# what setup.sh does for gVisor: it provisions the host once. Per-VM launch and
# networking live in fc_vm.sh.
#
# Usage:
#   ./scripts/setup_firecracker.sh
#   FC_VERSION=v1.15.1 FC_DIR=/srv/firecracker ./scripts/setup_firecracker.sh
#
# Env overrides:
#   FC_VERSION   Firecracker release tag           (default: v1.15.1)
#   FC_DIR       where artifacts are installed      (default: /root/fc)
#   ROOTFS_SIZE  base rootfs size                    (default: 2G)

set -euo pipefail

FC_VERSION="${FC_VERSION:-v1.15.1}"
FC_DIR="${FC_DIR:-/root/fc}"
ROOTFS_SIZE="${ROOTFS_SIZE:-2G}"
ARCH="$(uname -m)"
CI_VERSION="${FC_VERSION%.*}"   # e.g. v1.15.1 -> v1.15

echo "=== Firecracker host provisioning ==="
echo "  version : $FC_VERSION"
echo "  arch    : $ARCH"
echo "  dir     : $FC_DIR"
echo "  rootfs  : $ROOTFS_SIZE"
echo ""

mkdir -p "$FC_DIR"

echo "=== Installing host dependencies ==="
sudo apt-get update -qq
sudo apt-get install -y -qq squashfs-tools jq iproute2 iptables curl wget openssh-client e2fsprogs

echo "=== Granting /dev/kvm access ==="
if [ -e /dev/kvm ]; then
  sudo setfacl -m "u:${USER}:rw" /dev/kvm 2>/dev/null || \
    { [ "$(stat -c '%G' /dev/kvm)" = kvm ] && sudo usermod -aG kvm "${USER}"; }
  [ -r /dev/kvm ] && [ -w /dev/kvm ] && echo "  /dev/kvm: rw OK" || echo "  WARNING: no /dev/kvm access (re-login may be needed)"
else
  echo "  ERROR: /dev/kvm not present — KVM not available on this host" >&2
  exit 1
fi

# ----------------------------------------------------------------------------
# Firecracker binary
# ----------------------------------------------------------------------------
if [ -x "$FC_DIR/firecracker" ]; then
  echo "=== Firecracker binary present: $("$FC_DIR/firecracker" --version | head -1) ==="
else
  echo "=== Downloading Firecracker $FC_VERSION ==="
  release_url="https://github.com/firecracker-microvm/firecracker/releases"
  latest=$(basename "$(curl -fsSLI -o /dev/null -w %{url_effective} "${release_url}/${FC_VERSION}")")
  if [ "$latest" != "$FC_VERSION" ]; then
    echo "  ERROR: release '$FC_VERSION' not found (redirect resolved to '$latest')." >&2
    echo "  Pick a published tag — see ${release_url}" >&2
    exit 1
  fi
  curl -sL "${release_url}/download/${latest}/firecracker-${latest}-${ARCH}.tgz" | tar -xz -C "$FC_DIR"
  mv "$FC_DIR/release-${latest}-${ARCH}/firecracker-${latest}-${ARCH}" "$FC_DIR/firecracker"
  rm -rf "$FC_DIR/release-${latest}-${ARCH}"
  chmod +x "$FC_DIR/firecracker"
  echo "  installed: $("$FC_DIR/firecracker" --version | head -1)"
fi

# ----------------------------------------------------------------------------
# Guest kernel
# ----------------------------------------------------------------------------
if ls "$FC_DIR"/vmlinux-* >/dev/null 2>&1; then
  echo "=== Kernel present: $(ls "$FC_DIR"/vmlinux-* | tail -1) ==="
else
  echo "=== Downloading guest kernel ($CI_VERSION/$ARCH) ==="
  kkey=$(curl -s "http://spec.ccfc.min.s3.amazonaws.com/?prefix=firecracker-ci/$CI_VERSION/$ARCH/vmlinux-&list-type=2" \
    | grep -oP "(?<=<Key>)(firecracker-ci/$CI_VERSION/$ARCH/vmlinux-[0-9]+\.[0-9]+\.[0-9]{1,3})(?=</Key>)" | sort -V | tail -1)
  echo "  $kkey"
  wget -q -O "$FC_DIR/$(basename "$kkey")" "https://s3.amazonaws.com/spec.ccfc.min/${kkey}"
  ln -sf "$(basename "$kkey")" "$FC_DIR/vmlinux"
fi

# ----------------------------------------------------------------------------
# Base rootfs (Ubuntu) + SSH key
# ----------------------------------------------------------------------------
if [ -f "$FC_DIR/rootfs-base.ext4" ] && [ -f "$FC_DIR/id_rsa" ]; then
  echo "=== Base rootfs present: $FC_DIR/rootfs-base.ext4 ==="
else
  echo "=== Building base rootfs ($CI_VERSION/$ARCH) ==="
  ukey=$(curl -s "http://spec.ccfc.min.s3.amazonaws.com/?prefix=firecracker-ci/$CI_VERSION/$ARCH/ubuntu-&list-type=2" \
    | grep -oP "(?<=<Key>)(firecracker-ci/$CI_VERSION/$ARCH/ubuntu-[0-9]+\.[0-9]+\.squashfs)(?=</Key>)" | sort -V | tail -1)
  echo "  $ukey"
  tmp="$FC_DIR/.rootfs-build"
  rm -rf "$tmp"; mkdir -p "$tmp"
  wget -q -O "$tmp/ubuntu.squashfs" "https://s3.amazonaws.com/spec.ccfc.min/$ukey"
  ( cd "$tmp" && unsquashfs -q ubuntu.squashfs )
  ssh-keygen -q -f "$FC_DIR/id_rsa" -N ""
  cp "$FC_DIR/id_rsa.pub" "$tmp/squashfs-root/root/.ssh/authorized_keys"
  sudo chown -R root:root "$tmp/squashfs-root"
  truncate -s "$ROOTFS_SIZE" "$FC_DIR/rootfs-base.ext4"
  sudo mkfs.ext4 -q -d "$tmp/squashfs-root" -F "$FC_DIR/rootfs-base.ext4"
  rm -rf "$tmp"
  echo "  base rootfs: $FC_DIR/rootfs-base.ext4 ($ROOTFS_SIZE)"
fi

echo ""
echo "=== Firecracker provisioning complete ==="
echo "Artifacts in $FC_DIR:"
ls -lh "$FC_DIR"/firecracker "$FC_DIR"/vmlinux* "$FC_DIR"/rootfs-base.ext4 "$FC_DIR"/id_rsa 2>/dev/null | awk '{print "  "$0}'
echo ""
echo "Launch a microVM with:"
echo "  ./scripts/fc_vm.sh start 0        # boots VM #0, prints its guest IP"
echo "  ./scripts/fc_vm.sh ssh   0        # ssh into VM #0"
echo "  ./scripts/fc_vm.sh stop  0        # shut down VM #0"
