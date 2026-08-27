# Ubuntu GNS3 lab image

Image name: `ndp/ubuntu-network-tools:24.04`

Installed tools include nano, vim, OpenSSH client/server, SCP, ifupdown,
iperf3, mtr, traceroute, ping, iproute2, tcpdump, jq, and net-tools.

## Persistence

GNS3 persists these paths separately for every node in its project directory:

- `/etc/network` for interface configuration
- `/home/student` for the student's home directory
- `/student-files` for submissions or other durable files

Edit `/etc/network/interfaces` and then restart the node, or use
`ifdown <interface>; ifup <interface>` after saving a change. Runtime-only
commands such as `ip addr add` are intentionally not persistent.

The initial lab login is `student` with password `gns3`. Change it with
`passwd student`. SSH host keys are generated automatically when needed.

## Student file-transfer guide

See [SAVING-FILES-TO-HOST.md](SAVING-FILES-TO-HOST.md).
