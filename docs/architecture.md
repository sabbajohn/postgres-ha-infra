# PostgreSQL HA architecture for the current environment

## Nodes and roles

| Node | VPN IP | Role |
|---|---:|---|
| Vora VPS | 172.0.0.9 | PostgreSQL + Patroni + etcd + HAProxy + PgBouncer |
| Lenovo | 172.0.0.4 | PostgreSQL + Patroni + etcd + HAProxy + PgBouncer |
| Raspberry Pi | 172.0.0.5 | etcd witness + pgBackRest repository |
| Hostinger VPS | public / WG | edge ingress, VPN hub, optional public TCP access |

The former `sfree1` and `sfree2` machines are retired from this design.

## Main decisions

### Why direct host installation for the HA core
The cluster control plane is `PostgreSQL + Patroni + etcd`. That stack is latency-sensitive and responsible for elections, leader locking, replication and failover. Running it directly on the host keeps storage, networking and `systemd` behavior predictable.

### Why Vora is now a database member
The Vora VPS replaces one unavailable `sfree` node as an always-on PostgreSQL data member. It must use `172.0.0.9` as a private WireGuard/VPN address, not as an unrestricted public database interface.

### Why the Raspberry Pi is a witness instead of a database node
The Raspberry Pi is useful for quorum and backups, but it should not be in the PostgreSQL write path unless it has reliable SSD storage, power, cooling, and predictable latency. In this design it runs etcd as the third voting member and stores pgBackRest backups.

### Why 2 PostgreSQL data nodes and 3 etcd members
Three etcd members keep safe leader election quorum. PostgreSQL has two data members because only Vora and Lenovo are suitable database hosts in the current environment.

This is still a compromise: if the site containing Lenovo and Raspberry Pi fails completely, Vora alone cannot maintain etcd quorum.

### Why asynchronous replication
With only two PostgreSQL data nodes, mandatory synchronous replication can block writes whenever the standby is slow or unavailable. Asynchronous replication keeps the service writable, while `maximum_lag_on_failover` limits how stale a promoted standby may be.

## Access model

- Primary app endpoint: `172.0.0.9:6432` -> PgBouncer -> HAProxy RW -> current Patroni primary
- Fallback app endpoint: `172.0.0.4:6432`
- Read endpoint: `172.0.0.9:5001` or `172.0.0.4:5001` -> HAProxy RO -> replicas
- Direct PostgreSQL access should remain limited to explicit VPN host CIDRs in `postgres_allowed_cidrs`

## Backup model

- Continuous WAL archive via pgBackRest
- Full backup retention on Raspberry Pi repository host
- Database nodes generate SSH keys for the `postgres` user and authorize them on the Raspberry Pi repository host
- A second S3-compatible repository should be added before production
- Restore drills must be tested before production cutover

## What is intentionally not included yet

- Keepalived / VIP
- TLS for etcd and Patroni REST API
- S3 backup repository
- node_exporter on every host
- automatic restore validation

Those should come after the base cluster is stable.
