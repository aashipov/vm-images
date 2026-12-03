# Pritunl server VM generator

## Requirements

With `gnupg`, fabricate binaries signing keys

```sh
curl -fsSL https://pgp.mongodb.com/server-4.4.asc | gpg --dearmor -o src/root/usr/share/keyrings/mongodb-server-4.4.gpg
curl -fsSL https://www.mongodb.org/static/pgp/server-8.0.asc | gpg -o src/root/usr/share/keyrings/mongodb-server-8.0.gpg --dearmor --yes
curl -fsSL https://swupdate.openvpn.net/repos/repo-public.gpg | gpg -o src/root/usr/share/keyrings/openvpn-repo.gpg --dearmor --yes
curl -fsSL https://raw.githubusercontent.com/pritunl/pgp/master/pritunl_repo_pub.asc | gpg -o src/root/usr/share/keyrings/pritunl.gpg --dearmor --yes
```

## Operations

Build

```sh
docker compose up
```

Copy output, resize

```sh
qemu-img resize bookworm.x86_64-pritunl-zstd.qcow2 32G
```

[Server setup](https://docs.pritunl.com/kb/vpn/getting-started/configuration#initial-setup)

[Client](https://docs.pritunl.com/kb/vpn/client/installation)

## Legal

A commercial organization [can](https://forum.pritunl.com/t/is-there-a-problem-with-using-a-free-plan-in-company/2378) use [pritunl](https://github.com/pritunl/pritunl/blob/master/LICENSE) for its internal operations
