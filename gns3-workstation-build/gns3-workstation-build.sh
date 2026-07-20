#!/usr/bin/env bash
set -Eeuo pipefail

# Rebuild and verify a local GNS3 workstation on Ubuntu 24.04 (Noble).
# The official GNS3 PPA is intentionally used so upgrades track its latest
# stable Noble packages instead of older Ubuntu archive packages.

readonly GNS3_PPA="ppa:gns3/ppa"
readonly REQUIRED_CODENAME="noble"
readonly DEFAULT_GNS3_PORT="3080"

MODE="install"
TARGET_USER="${SUDO_USER:-${USER:-}}"
VERIFY_DIR=""
SERVER_PID=""

usage() {
  echo "Usage: sudo $0 [install|verify] [--user USER]"
}

while (($#)); do
  case "$1" in
    install|verify) MODE="$1" ;;
    --user)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      TARGET_USER="$2"
      shift
      ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

[[ $EUID -eq 0 ]] || { echo "Run this script with sudo." >&2; exit 1; }
id "$TARGET_USER" >/dev/null 2>&1 || {
  echo "Target user '$TARGET_USER' does not exist; use --user USER." >&2
  exit 1
}

# shellcheck disable=SC1091
source /etc/os-release
[[ ${ID:-} == "ubuntu" && ${VERSION_CODENAME:-} == "$REQUIRED_CODENAME" ]] || {
  echo "This build targets Ubuntu 24.04 Noble; found ${PRETTY_NAME:-unknown}." >&2
  exit 1
}

target_home="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

run_as_target() {
  runuser -u "$TARGET_USER" -- env \
    HOME="$target_home" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
}

install_workstation() {
  export DEBIAN_FRONTEND=noninteractive

  apt-get update
  apt-get install -y \
    software-properties-common ca-certificates curl gnupg debconf-utils

  printf '%s\n' \
    'wireshark-common wireshark-common/install-setuid boolean true' \
    'ubridge ubridge/install-setuid boolean true' | debconf-set-selections

  add-apt-repository -y "$GNS3_PPA"
  apt-get update
  apt-get install -y \
    gns3-gui gns3-server \
    qemu-kvm qemu-utils qemu-system-x86 \
    libvirt-clients libvirt-daemon-system virtinst virt-manager \
    bridge-utils ovmf cpu-checker \
    dynamips ubridge vpcs wireshark

  usermod -aG kvm,libvirt,ubridge,wireshark "$TARGET_USER"
  systemctl enable --now libvirtd
}

verify_workstation() {
  local response qemu_rc dynamips_rc
  VERIFY_DIR="$(mktemp -d /tmp/gns3-workstation-verify.XXXXXX)"
  chown "$TARGET_USER:$TARGET_USER" "$VERIFY_DIR"

  cleanup() {
    [[ -z $SERVER_PID ]] || kill "$SERVER_PID" 2>/dev/null || true
    rm -rf -- "$VERIFY_DIR"
  }
  trap cleanup EXIT

  echo "== Installed versions =="
  gns3server --version
  qemu-system-x86_64 --version | head -n 1 || true
  dynamips --help 2>&1 | head -n 2 || true
  run_as_target ubridge -h 2>&1 | head -n 2 || true
  run_as_target vpcs -v 2>&1 | head -n 4 || true

  echo "== KVM =="
  kvm-ok
  virt-host-validate qemu || true

  set +e
  run_as_target timeout 3 qemu-system-x86_64 \
    -machine accel=kvm -cpu host -m 64 -nodefaults -display none -S
  qemu_rc=$?
  set -e
  [[ $qemu_rc -eq 124 ]] || {
    echo "QEMU/KVM smoke test failed with exit code $qemu_rc." >&2
    return 1
  }
  echo "PASS: QEMU initialized with KVM acceleration"

  echo "== Dynamips =="
  set +e
  (cd "$VERIFY_DIR" && run_as_target timeout 3 dynamips -H 127.0.0.1:37200)
  dynamips_rc=$?
  set -e
  [[ $dynamips_rc -eq 124 || $dynamips_rc -eq 0 ]] || {
    echo "Dynamips smoke test failed with exit code $dynamips_rc." >&2
    return 1
  }
  echo "PASS: Dynamips initialized"

  echo "== Local GNS3 server =="
  if response="$(curl -fsS "http://127.0.0.1:${DEFAULT_GNS3_PORT}/v2/version" 2>/dev/null)"; then
    echo "$response"
    echo "PASS: existing local GNS3 server responded"
  else
    run_as_target gns3server --host 127.0.0.1 \
      --port "$DEFAULT_GNS3_PORT" --local \
      --log "$VERIFY_DIR/server.log" &
    SERVER_PID=$!

    for _ in {1..15}; do
      if response="$(curl -fsS "http://127.0.0.1:${DEFAULT_GNS3_PORT}/v2/version" 2>/dev/null)"; then
        echo "$response"
        echo "PASS: local GNS3 server API responded"
        break
      fi
      sleep 1
    done
    [[ -n ${response:-} ]] || {
      tail -n 40 "$VERIFY_DIR/server.log" >&2 || true
      echo "Local GNS3 server API did not respond." >&2
      return 1
    }
  fi

  systemctl start libvirtd
  systemctl is-active --quiet libvirtd
  virsh -c qemu:///system list --all >/dev/null
  dpkg --audit | grep -q . && {
    echo "dpkg reports incompletely configured packages." >&2
    dpkg --audit >&2
    return 1
  }

  echo "PASS: libvirt and package configuration"
  echo "All requested GNS3 workstation checks passed."
}

if [[ $MODE == "install" ]]; then
  install_workstation
fi
verify_workstation

if [[ $MODE == "install" ]]; then
  echo "Log out and back in before launching GNS3 so group changes take effect."
fi
