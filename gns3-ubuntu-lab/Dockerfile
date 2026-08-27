FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        ifupdown \
        iperf3 \
        iproute2 \
        iputils-ping \
        jq \
        mtr-tiny \
        nano \
        net-tools \
        openssh-client \
        openssh-server \
        sudo \
        tcpdump \
        traceroute \
        vim \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd /student-files \
    && useradd --create-home --shell /bin/bash student \
    && echo 'student:gns3' | chpasswd \
    && usermod -aG sudo student \
    && printf 'student ALL=(ALL) NOPASSWD:ALL\n' > /etc/sudoers.d/gns3-student \
    && chmod 0440 /etc/sudoers.d/gns3-student \
    && rm -f /etc/ssh/ssh_host_*

COPY gns3-lab-shell /usr/local/sbin/gns3-lab-shell

RUN chmod 0755 /usr/local/sbin/gns3-lab-shell

WORKDIR /home/student

CMD ["/usr/local/sbin/gns3-lab-shell"]
