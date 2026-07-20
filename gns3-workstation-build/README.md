# GNS3 workstation build

This script reproducibly configures an Ubuntu 24.04 (Noble) workstation for
local GNS3 use. It installs the latest stable Noble packages published by the
official `ppa:gns3/ppa`, rather than relying on older Ubuntu archive versions.

It installs and verifies GNS3 GUI/server, QEMU with KVM acceleration, libvirt,
Dynamips, uBridge, VPCS, Wireshark, OVMF, and supporting bridge tools. It does
not create or import the NDP Router Appliance.

## Install and verify

```bash
cd /path/to/gns3-workstation-build
sudo ./gns3-workstation-build.sh install --user "$USER"
```

Log out and back in after the first installation so membership in the `kvm`,
`libvirt`, `ubridge`, and `wireshark` groups reaches the desktop session.

The installer is idempotent and can be rerun to update the workstation to the
current stable packages in the official PPA.

## Verify only

```bash
sudo ./gns3-workstation-build.sh verify --user "$USER"
```

Verification starts temporary QEMU/KVM, Dynamips, and GNS3 server smoke tests.
It removes its temporary files and stops only the GNS3 server process it starts.
If a local server is already listening on port 3080, the script verifies that
server without stopping it.

No passwords, images, appliance files, or other credentials are stored in this
directory.
