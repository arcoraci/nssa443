# Open vSwitch for GNS3

Persistent Open vSwitch appliance for NSSA 443 Lab 2. Requires a Linux GNS3
Docker host with Docker installed, access to Docker for your user, and Internet
access during installation. Run this on the host where GNS3 runs its Docker nodes.

## Student installation

Download and run the installer in a terminal:

```bash
curl -fL https://raw.githubusercontent.com/arcoraci/nssa443/main/gns3-openvswitch/install.sh -o install-openvswitch.sh
bash install-openvswitch.sh
```

The standalone installer downloads the source, builds `ndp-openvswitch:1.2`,
and checks OVS startup and bridge creation. It also works from a downloaded
repository ZIP with `bash gns3-openvswitch/install.sh`.

In GNS3, select **Edit → Preferences → Docker Containers → New**:

| Setting | Value |
| --- | --- |
| Existing Docker image | `ndp-openvswitch:1.2` |
| Template name | `NDP Open vSwitch v1.2` |
| Adapters | `4` |
| Console type | `telnet` |
| Start command | `/bin/bash -i` |

Create new nodes from this template and save your project.

## Configure a switch

In the switch console:

```bash
sudo ovs-vsctl --may-exist add-br br0 -- set bridge br0 datapath_type=netdev
sudo ovs-vsctl --may-exist add-port br0 eth0
sudo ovs-vsctl --may-exist add-port br0 eth1
sudo ovs-vsctl --may-exist add-port br0 eth2
sudo ovs-vsctl set port eth0 tag=10
sudo ovs-vsctl set port eth1 tag=20
sudo ovs-vsctl set port eth2 vlan_mode=trunk trunks=10,20
sudo ovs-vsctl show
```

The actual OVS database is stored in `/etc/openvswitch/conf.db` inside
GNS3's per-node persistent project directory. The Ubuntu symlink that formerly
pointed outside that directory is removed. `ovs-vsctl` changes are saved
automatically; no separate save command is needed. Stop/start the node or reboot
the host, reopen the saved project, start the node, and check `sudo ovs-vsctl show`.
Deleting a node or its project deletes its configuration. OpenFlow rules set
with `ovs-ofctl` and Linux interface IP addresses are separate runtime state.

## Instructor validation

```bash
bash gns3-openvswitch/test-persistence.sh
```

This uses disposable containers to verify bridge and VLAN settings after a
forced shutdown and container recreation. It does not reboot the host.
Existing older nodes are not upgraded by this installer; use new deployments.
