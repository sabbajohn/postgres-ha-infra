# Deployment guide

## 1. Preconditions

Before running the playbook, validate:

1. Ubuntu/Debian on `vora`, `lenovo`, and `rpi`
2. WireGuard or equivalent private routing working between `172.0.0.9`, `172.0.0.4`, and `172.0.0.5`
3. DNS or `/etc/hosts` available for internal resolution if hostnames are used outside Ansible
4. Adequate disk for PostgreSQL, WAL retention, and pgBackRest backups
5. SSH root access from the Ansible control machine
6. `172.0.0.9` is a VPN/private address for Vora, not an open public database interface

## 2. Review inventory and variables

Files to review first:

- `ansible/inventory.ini`
- `ansible/group_vars/all.yml`

Mandatory edits:

- PostgreSQL passwords
- application user password
- pgAdmin / DBGate / Grafana passwords
- `pgbackrest_repo_host`
- `postgres_allowed_cidrs`, including any extra Coolify or app host VPN IPs
- domains used on Coolify

If this is replacing a previously initialized etcd cluster, rebuild the retired cluster state intentionally. Do not reuse old `sfree*` etcd data with the new `vora/lenovo/rpi` member list.

## 3. Bootstrap from the control node

```bash
apt-get update && apt-get install -y ansible
cd ansible
ansible postgres_nodes:etcd_nodes:backup_repo -i inventory.ini -m ping
ansible-playbook -i inventory.ini site.yml
```

The playbook installs PostgreSQL/Patroni only on `vora` and `lenovo`, installs etcd on all three quorum members, and configures the Raspberry Pi as the pgBackRest repository host.

## 4. Validate the cluster

Run on `vora` or `lenovo`:

```bash
patronictl -c /etc/patroni/patroni.yml list
curl http://127.0.0.1:8008/primary
curl http://127.0.0.1:8008/replica
```

Expected behavior:

- one PostgreSQL node answers `200` on `/primary`
- the other PostgreSQL node answers `200` on `/replica`

Validate etcd quorum from any etcd member:

```bash
etcdctl --endpoints=172.0.0.9:2379,172.0.0.4:2379,172.0.0.5:2379 endpoint health
```

## 5. Validate PostgreSQL routing

### Primary write path

```bash
psql "host=172.0.0.9 port=6432 dbname=appdb user=appuser password=CHANGE_ME_APP"
```

### Manual fallback write path

```bash
psql "host=172.0.0.4 port=6432 dbname=appdb user=appuser password=CHANGE_ME_APP"
```

### Read path

```bash
psql "host=172.0.0.9 port=5001 dbname=appdb user=appuser password=CHANGE_ME_APP"
```

## 6. Prepare Coolify services

Deploy `coolify/docker-compose.yml` as a compose stack.

Expose at least:

- pgAdmin
- DBGate
- Grafana
- Prometheus
- Alertmanager

Mount the `coolify/prometheus` folder as part of the repository checkout used by Coolify. The compose stack expects both `prometheus.yml` and `rules.yml`.

## 7. Required post-deploy checks

- backup stanza exists
- first full backup runs successfully
- WAL archive is working
- Grafana can see Prometheus
- Prometheus can scrape Patroni, HAProxy, and postgres-exporters
- DBGate can connect through Vora and through the Lenovo fallback connection

## 8. Failure tests before production

1. stop PostgreSQL on the leader
2. stop Patroni on the leader
3. power off the leader host
4. stop one etcd member
5. restore from backup to a scratch host
6. run a manual switchover
7. simulate Vora outage
8. simulate Lenovo outage

Do not call the cluster production-ready before these tests succeed.
