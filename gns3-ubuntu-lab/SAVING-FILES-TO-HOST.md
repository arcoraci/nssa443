# Saving files from a GNS3 Ubuntu node to the host

The Ubuntu lab template provides a persistent directory named
`/student-files`. Files placed there are stored by GNS3 in the project folder
on the physical host. They survive stopping the node, closing GNS3, and
reopening the saved project.

## Recommended method: `/student-files`

### 1. Save or copy the file inside Ubuntu

At the Ubuntu node's console, create a file directly in the persistent folder:

```bash
nano /student-files/assignment.txt
```

To copy an existing file there:

```bash
cp ~/assignment.txt /student-files/
```

To copy a directory and everything under it:

```bash
cp -r ~/my-project /student-files/
```

Confirm that the file exists:

```bash
ls -la /student-files
```

### 2. Locate the file on the physical host

With the default GNS3 configuration, projects are stored under
`~/GNS3/projects`. Run this command in a terminal on the physical host:

```bash
find ~/GNS3/projects -type f \
  -path '*/project-files/docker/*/student-files/*'
```

The result resembles:

```text
/home/student/GNS3/projects/Lab1/project-files/docker/NODE-UUID/student-files/assignment.txt
```

`NODE-UUID` is GNS3's internal identifier for the Ubuntu node. If a project has
multiple Ubuntu nodes, each node has its own `student-files` directory.

Copy a discovered file to the host user's Documents directory with:

```bash
cp '/full/path/reported/by/find/assignment.txt' ~/Documents/
```

It is safest to copy files out after saving them in the node. Avoid renaming or
deleting GNS3's `project-files`, Docker, or UUID directories manually.

## The Ubuntu home directory is persistent too

The template also persists `/home/student`. Files saved there can be found on
the host with:

```bash
find ~/GNS3/projects -type f \
  -path '*/project-files/docker/*/home/student/*'
```

Using `/student-files` is recommended for assignments because it is easier to
identify and separates submitted work from shell configuration files.

## Optional method: SCP over the network

SCP can transfer a file to a host that runs an SSH server and is reachable from
the GNS3 topology. From the Ubuntu node:

```bash
scp /student-files/assignment.txt HOST_USER@HOST_IP:~/Documents/
```

Replace `HOST_USER` with the account name on the physical host and `HOST_IP`
with a host address reachable from the node. Enter the host account's password
when prompted. The first connection also asks whether to trust the host key;
verify the fingerprint before answering `yes`.

SCP requires all of the following:

- An SSH server running on the physical host.
- A GNS3 Cloud, bridge, NAT, or other valid path from the node to the host.
- Firewall rules permitting TCP port 22.
- A valid host account or configured SSH key.

The `/student-files` method does not require network connectivity, an SSH server,
or opening port 22, so it should be the default classroom workflow.

## Important persistence notes

- Save the GNS3 project normally; do not create it as a temporary project.
- Store durable work in `/student-files` or `/home/student`.
- Files elsewhere in the container may be lost if the node is deleted or rebuilt.
- Deleting the Ubuntu node also deletes that node's project-managed persistent
  directories. Copy submissions out before deleting a node or project.
