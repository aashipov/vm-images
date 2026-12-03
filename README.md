# VM disk images

## Requirements

Linux host: `docker` with `buildx` and `compose` (or per-distro VMs)

Windows/Mac: rather per-distro VMs than `Windows Subsystem for Linux` or `Colima`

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
docker compose up
```

#### Debian 12 (Bookworm)

```sh
cd kiwi-ng/debian12/xfs/cloud-init
docker compose up
PROFILE=bookworm-cloud docker compose up
```

#### Debian 13 (Trixie)

```sh
cd kiwi-ng/debian13/xfs/cloud-init
docker compose up
PROFILE=trixie-cloud docker compose up
```

#### Alma 9

```sh
cd kiwi-ng/alma9/xfs/cloud-init
docker compose up
```

#### RedOS 8

```sh
cd kiwi-ng/redos8/xfs/cloud-init
docker compose up
```

### Pritunl server

```sh
cd kiwi-ng/debian12/xfs/pritunl
docker compose up
```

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
