# VM disk images

While the **Infrastructure as Code** doctrine is gaining popularity, few pre-fabricated **Golden Images** are flexible enough to serve multiple roles out of the box.

- **Filesystem:** Red Hat recommends [XFS-backed storage](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/managing_file_systems/overview-of-available-file-systems) for performance (it can only grow, unlike `ext4` which also supports shrinking).

- **Kernel:** Standard `cloud` kernels often impose major limitations (such as missing kernel modules required for L2TP VPNs)

This project is a reproducible, declarative, multi-distro **Golden Image** factory supporting:

- Standard `cloud-init` deployments
- An opinionated **Fat Image** ("Kitchen Sink" build combining a desktop environment, VM host, buildbed, and more)
- Debian Flavors: Provide separate image builds for both the generic and cloud kernels

## Requirements

Linux host: `docker` with `buildx` and `compose`, `qemu-desktop`, `virt-manager` (or per-distro VMs)

Windows/Mac: rather per-distro VMs than `Windows Subsystem for Linux` or `Colima`

## debos

[debos](https://github.com/go-debos/debos) appears less convoluted than [Debian Cloud images](https://salsa.debian.org/cloud-team/debian-cloud-images)

Limitations: debian and descendants only, no package cache (online repos or a local HTTP mirror, e.g. from DVD ISO)

### Builder: docker images with bake

```sh
# bake all images
docker buildx bake -f build-env-debos-bake-compose.yml
```

```sh
# clean up
docker builder prune -fa
```

### Environment

```sh
mkdir -p apt-cacher-ng
sudo chown -R 101:101 apt-cacher-ng
```

Adjust `.env` to your liking

### cloud-init images

```sh
cd debos/debian12/xfs/cloud-init/
cp .env.template .env
rm *.qcow2 *.raw
docker compose up --abort-on-container-exit
```

```sh
cd debos/debian13/xfs/cloud-init/
cp .env.template .env
rm *.qcow2 *.raw
docker compose up --abort-on-container-exit
```

## kiwi-ng

### Builder: docker images with bake

```sh
# bake all images
docker buildx bake -f build-env-kiwi-ng-bake-compose.yml
# or a selected one
docker buildx bake -f build-env-kiwi-ng-bake-compose.yml arch
```

```sh
# clean up
docker builder prune -fa
```

### cloud-init images

#### Arch

```sh
cd kiwi-ng/arch/xfs/cloud-init
docker compose up --remove-orphans
```

#### Debian 12 (Bookworm)

```sh
cd kiwi-ng/debian12/xfs/cloud-init
docker compose up --remove-orphans
PROFILE=12-cloud docker compose up --remove-orphans
```

#### Debian 13 (Trixie)

```sh
cd kiwi-ng/debian13/xfs/cloud-init
docker compose up --remove-orphans
PROFILE=13-cloud docker compose up --remove-orphans
```

#### Alma 9

```sh
cd kiwi-ng/alma9/xfs/cloud-init
docker compose up --remove-orphans
```

#### Artix

```sh
cd kiwi-ng/artixrolling/xfs/base
docker compose up --remove-orphans
```

### Pritunl server

```sh
cd kiwi-ng/debian12/xfs/pritunl
docker compose up --remove-orphans
```

### Desktop / VM host

Download keyboard layout indicator

```sh
curl -LO https://github.com/aashipov/getxkblayout-c/releases/latest/download/getxkblayout.tar.gz
mkdir -p ./kiwi-ng/debian{12,13}/xfs/desktop/src/root/usr/local/bin/ ./kiwi-ng/archrolling/xfs/desktop/src/root/usr/local/bin/ ./kiwi-ng/alma9/xfs/desktop/src/root/usr/local/bin/ ./kiwi-ng/alma8/xfs/desktop/src/root/usr/local/bin/ ./kiwi-ng/artixrolling/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/debian12/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/debian13/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/archrolling/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/alma9/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/alma8/xfs/desktop/src/root/usr/local/bin/
tar -xzvf getxkblayout.tar.gz -C ./kiwi-ng/artixrolling/xfs/desktop/src/root/usr/local/bin/
```

#### Debian 12

```sh
cd kiwi-ng/debian12/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

Deploy a raw to a block device `/dev/sdXYZ` (USB memory stick/SSD/HDD)

```sh
sudo dd if=out/debian.x86_64-12-xfs-desktop.raw of=/dev/sdXYZ bs=4M conv=fsync oflag=direct status=progress
```

#### Debian 13

```sh
cd kiwi-ng/debian13/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

#### Arch Rolling

Download xrdp and xorgxrdp

```sh
mkdir -p kiwi-ng/archrolling/xfs/desktop/src/root/tmp/
cd kiwi-ng/archrolling/xfs/desktop/src/root/tmp/
curl -LO https://github.com/aashipov/packages/releases/download/archrolling-xrdpxorgxrdp-2026-12-28T04-25/xrdp-0.10.7-1-x86_64.pkg.tar.zst
curl -LO https://github.com/aashipov/packages/releases/download/archrolling-xrdpxorgxrdp-2026-12-28T04-25/xorgxrdp-0.10.5-1-x86_64.pkg.tar.zst
```

```sh
cd kiwi-ng/archrolling/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

#### Artix Rolling

Download xrdp and xorgxrdp

```sh
mkdir -p kiwi-ng/artixrolling/xfs/desktop/src/root/tmp/
cd kiwi-ng/artixrolling/xfs/desktop/src/root/tmp/
curl -LO https://github.com/aashipov/packages/releases/download/artixrolling-xrdpxorgxrdp-2026-12-28T15-10/xrdp-0.10.7-1-x86_64.pkg.tar.zst
curl -LO https://github.com/aashipov/packages/releases/download/artixrolling-xrdpxorgxrdp-2026-12-28T15-10/xorgxrdp-0.10.5-1-x86_64.pkg.tar.zst
```

```sh
cd kiwi-ng/artixrolling/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

#### Alma8

```sh
mkdir -p kiwi-ng/alma8/xfs/desktop/src/root/tmp/
cd kiwi-ng/alma8/xfs/desktop/src/root/tmp/
curl -LO https://github.com/aashipov/packages/releases/download/alma8-tint2-2026-12-28T02-08/tint2-17.0.2-4.el8.x86_64.rpm
```

```sh
cd kiwi-ng/alma8/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

#### Alma9

```sh
cd kiwi-ng/alma9/xfs/desktop
sudo rm -rf ./out/
docker compose up --remove-orphans
```

Deploy a raw to a block device `/dev/sdXYZ` (USB memory stick/SSD/HDD)

```sh
sudo dd if=out/debian.x86_64-13-xfs-desktop.raw of=/dev/sdXYZ bs=4M conv=fsync oflag=direct status=progress
```

Connect as `admin/admin` via RDP/SSH or launch `startx` from hypervisor TTY, fits baremetal as well

## Troubleshooting

### `kiwi-ng`-built VM won't start (`virt-manager` or `virsh`): `qemu-system-x86_64: -accel kvm: Could not access KVM kernel module: No such file or directory`

**Cause:** Incorrect host `/dev/kvm` permissions. Because `kiwi-ng` runs inside a Docker container to ensure bootstrap consistency, the container's `kvm` group may have a different GID than the host's.

**Solution:** Adjust the following command to match your host setup, run it, and restart the VM:

```sh
sudo chown root:kvm /dev/kvm
```

### `docker system df -v` reports many GiB worth of `Build cache...`

```sh
docker builder prune -fa
```
