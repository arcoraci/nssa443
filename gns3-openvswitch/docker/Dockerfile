FROM ubuntu:24.04

LABEL org.opencontainers.image.title="NDP Open vSwitch"
LABEL org.opencontainers.image.version="1.2"
LABEL org.opencontainers.image.description="Persistent Open vSwitch GNS3 Docker appliance for Network Design and Performance Lab 2"

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        openvswitch-switch \
        openvswitch-common \
        sudo \
        iproute2 \
        iputils-ping \
        tcpdump \
        nano \
        procps \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash student \
    && echo 'student:gns3' | chpasswd \
    && usermod -aG sudo student \
    && printf 'student ALL=(ALL) NOPASSWD:ALL\n' > /etc/sudoers.d/student \
    && chmod 0440 /etc/sudoers.d/student

COPY scripts/ndp-start-ovs /usr/local/sbin/ndp-start-ovs
COPY scripts/ndp-ovs-entrypoint /usr/local/bin/ndp-ovs-entrypoint
COPY scripts/ndp-ovs-health /usr/local/bin/ndp-ovs-health

RUN chmod 0755 \
      /usr/local/sbin/ndp-start-ovs \
      /usr/local/bin/ndp-ovs-entrypoint \
      /usr/local/bin/ndp-ovs-health \
    && mkdir -p /var/log/openvswitch /etc/openvswitch \
    && chown -R student:student /home/student /etc/openvswitch

# Keep the actual database inside the GNS3 project volume, not a symlink
# pointing at the disposable container filesystem.
RUN if [ -L /etc/openvswitch/conf.db ]; then rm /etc/openvswitch/conf.db; fi

# GNS3 will persist this path separately for each switch node.
# This preserves the OVS database, including br0, access VLANs, and trunks.
VOLUME ["/etc/openvswitch"]

USER student
WORKDIR /home/student

ENTRYPOINT ["/usr/local/bin/ndp-ovs-entrypoint"]

# Interactive shell by default. In the GNS3 template, also set:
# Start command: /bin/bash -i
CMD ["/bin/bash", "-i"]
