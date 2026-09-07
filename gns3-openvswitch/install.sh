#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_TAG=ndp-openvswitch:1.2
TMP=""
cleanup() { if [ -n "$TMP" ]; then rm -rf "$TMP"; fi; }
trap cleanup EXIT
command -v docker >/dev/null || { echo "Docker must be installed first." >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Your account must have access to Docker. Contact your instructor." >&2; exit 1; }
if [ ! -f "$ROOT/docker/Dockerfile" ]; then
    command -v curl >/dev/null || { echo "Install curl first." >&2; exit 1; }
    TMP="$(mktemp -d)"
    echo "Downloading appliance source..."
    curl --fail --location --silent --show-error \
        https://github.com/arcoraci/nssa443/archive/refs/heads/main.tar.gz \
        -o "$TMP/source.tar.gz"
    tar -xzf "$TMP/source.tar.gz" -C "$TMP"
    ROOT="$TMP/nssa443-main/gns3-openvswitch"
fi
echo "Building $IMAGE_TAG (Internet access required on first install)..."
docker build -t "$IMAGE_TAG" "$ROOT/docker"
echo "Verifying OVS startup and bridge creation..."
docker run --rm --privileged "$IMAGE_TAG" bash -lc 'ndp-ovs-health --smoke'
cat <<'EOF'

Installation complete. In GNS3: Edit > Preferences > Docker Containers > New
  Image:         ndp-openvswitch:1.2
  Template name: NDP Open vSwitch v1.2
  Adapters:      4
  Console type:  telnet
  Start command: /bin/bash -i

Create new switch nodes from this template and save the GNS3 project.
Bridge, port, VLAN and controller configuration persists automatically.
EOF
