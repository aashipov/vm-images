FROM artixlinux/artixlinux:base

RUN --mount=type=bind,from=mirrors,source=mirrorlist,target=/etc/pacman.d/mirrorlist \
    pacman -Syu --noconfirm --needed \
    python \
    python-pip \
    artools-base \
    artix-keyring \
    gnupg \
    rsync \
    cpio \
    tar \
    qemu-img \
    parted \
    gptfdisk \
    dosfstools \
    xfsprogs \
    e2fsprogs \
    multipath-tools \
    squashfs-tools \
    grub \
    efibootmgr \
    elogind \
    ca-certificates \
    curl \
    xz \
    zstd \
    libseccomp \
    && python -m venv /opt/kiwi \
    && /opt/kiwi/bin/pip install --no-cache-dir 'kiwi==11.1.31' \
    && ln -s /opt/kiwi/bin/kiwi-ng /usr/local/bin/kiwi-ng \
    && pacman -Scc --noconfirm
