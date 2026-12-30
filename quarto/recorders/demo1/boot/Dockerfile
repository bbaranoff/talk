# Reproducible asciinema recording of virt_calypso/boot.sh
FROM ubuntu:24.04

ARG VIRT_CALYPSO_REPO=https://github.com/bbaranoff/virt_calypso
ARG VIRT_CALYPSO_SHA=b2bace056f1a2b03c1befc378ba934f0278d18af
ARG QEMU_REPO=https://github.com/qemu/qemu
ARG QEMU_SHA=f71afb409a87c4ecd0f9d63a5963eb645dfab780

ENV DEBIAN_FRONTEND=noninteractive HOME=/root LANG=C.UTF-8 LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates git \
        build-essential pkg-config \
        python3 python3-venv \
        ninja-build flex bison \
        libglib2.0-dev libpixman-1-dev zlib1g-dev libfdt-dev \
        asciinema \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /root

# Repos pinned to an exact hash (fetch by SHA, no floating branch)
RUN git init -q virt_calypso \
    && git -C virt_calypso remote add origin "$VIRT_CALYPSO_REPO" \
    && git -C virt_calypso fetch -q --depth 1 origin "$VIRT_CALYPSO_SHA" \
    && git -C virt_calypso checkout -q FETCH_HEAD \
    && test "$(git -C virt_calypso rev-parse HEAD)" = "$VIRT_CALYPSO_SHA"

RUN git init -q qemu \
    && git -C qemu remote add origin "$QEMU_REPO" \
    && git -C qemu fetch -q --depth 1 origin "$QEMU_SHA" \
    && git -C qemu checkout -q FETCH_HEAD \
    && test "$(git -C qemu rev-parse HEAD)" = "$QEMU_SHA"

# calypso-high machine into the QEMU tree, then build (virt_calypso README)
RUN cd /root/virt_calypso && ./install.sh /root/qemu
RUN mkdir /root/qemu/build && cd /root/qemu/build \
    && ../configure --target-list=arm-softmmu \
    && ninja \
    && ./qemu-system-arm -M help | grep -q calypso-high

COPY record.sh boot-steps.sh /root/
RUN chmod +x /root/record.sh /root/boot-steps.sh

CMD ["/root/record.sh"]
