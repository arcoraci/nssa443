#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="${1:-ndp-openvswitch:1.2}"
NAME="ndp-persistence-test-$$"
VOL="$NAME-db"
cleanup() {
    docker rm -fv "$NAME" >/dev/null 2>&1 || true
    docker volume rm "$VOL" >/dev/null 2>&1 || true
}
trap cleanup EXIT
docker volume create "$VOL" >/dev/null
start() {
    docker run -d --privileged --name "$NAME" \
        -v "$VOL:/etc/openvswitch" \
        -v "$ROOT/docker/scripts/ndp-start-ovs:/usr/local/sbin/ndp-start-ovs:ro" \
        "$IMAGE" sleep infinity >/dev/null
    for _ in {1..30}; do
        if docker exec "$NAME" sudo ovs-vsctl --timeout=1 show >/dev/null 2>&1; then return; fi
        sleep 1
    done
    docker logs "$NAME"
    return 1
}
start
docker exec "$NAME" sudo ovs-vsctl add-br persist-br -- set bridge persist-br datapath_type=netdev -- add-port persist-br access0 -- set interface access0 type=internal -- set port access0 tag=10 -- add-port persist-br trunk0 -- set interface trunk0 type=internal -- set port trunk0 vlan_mode=trunk trunks=10,20
before="$(docker exec "$NAME" sudo ovs-vsctl show)"
docker exec "$NAME" test ! -L /etc/openvswitch/conf.db
# Force an unclean shutdown, then discard the entire container filesystem.
docker kill "$NAME" >/dev/null
docker rm -v "$NAME" >/dev/null
start
after="$(docker exec "$NAME" sudo ovs-vsctl show)"
[ "$before" = "$after" ]
docker exec "$NAME" sudo ovs-vsctl get port access0 tag
docker exec "$NAME" sudo ovs-vsctl get port trunk0 trunks
echo 'PASS: bridge and VLAN configuration survived forced shutdown and container recreation.'
