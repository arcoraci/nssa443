# Portable installation

Copy the entire `ubuntu-lab` directory to the target Ubuntu system. The target
must have GNS3, Docker, `curl`, and `jq` installed. Start GNS3 and leave it
running, then run:

```bash
cd ubuntu-lab
./install.sh
```

The installer builds the Docker image and creates or updates the matching GNS3
Docker template. It reads the target user's local GNS3 API settings; no API
credentials are embedded in the installer.

The installer is safe to rerun. Optional names can be supplied like this:

```bash
GNS3_LAB_IMAGE=school/ubuntu-lab:24.04 \
GNS3_LAB_TEMPLATE='School Ubuntu Lab' \
./install.sh
```

The resulting node login is `student` with initial password `gns3`. Change the
password for any topology connected to an untrusted network.
