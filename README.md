# VM images

## Troubleshooting

### `kiwi-ng`-built VM won't start (`virt-manager` or `virsh`): `qemu-system-x86_64: -accel kvm: Could not access KVM kernel module: No such file or directory`

**Cause:** Incorrect host `/dev/kvm` permissions. Because `kiwi-ng` runs inside a Docker container to ensure bootstrap consistency, the container's `kvm` group may have a different GID than the host's.

**Solution:** Adjust the following command to match your host setup, run it, and restart the VM:

```sh
sudo chown root:kvm /dev/kvm
```
