# Operations notes

## Patroni commands

List cluster on `vora` or `lenovo`:

```bash
patronictl -c /etc/patroni/patroni.yml list
```

Manual switchover:

```bash
patronictl -c /etc/patroni/patroni.yml switchover
```

Failover:

```bash
patronictl -c /etc/patroni/patroni.yml failover
```

Reinitialize a replica:

```bash
patronictl -c /etc/patroni/patroni.yml reinit pg-ha-01 <member-name>
```

## etcd commands

Check quorum from any etcd member:

```bash
etcdctl --endpoints=172.0.0.9:2379,172.0.0.4:2379,172.0.0.5:2379 endpoint health
```

List members:

```bash
etcdctl --endpoints=172.0.0.9:2379,172.0.0.4:2379,172.0.0.5:2379 member list
```

## Backup commands

Create stanza on the Patroni primary:

```bash
sudo -u postgres pgbackrest --stanza=pg-ha-01 stanza-create
```

Run full backup:

```bash
sudo -u postgres pgbackrest --stanza=pg-ha-01 --type=full backup
```

Check info:

```bash
sudo -u postgres pgbackrest --stanza=pg-ha-01 info
```

Check SSH from a database node to the Raspberry Pi repository:

```bash
sudo -u postgres ssh postgres@172.0.0.5 true
```

## HAProxy health checks

Vora RW endpoint:

```bash
nc -vz 172.0.0.9 5000
```

Vora PgBouncer endpoint:

```bash
nc -vz 172.0.0.9 6432
```

Lenovo fallback RW endpoint:

```bash
nc -vz 172.0.0.4 5000
```

Lenovo fallback PgBouncer endpoint:

```bash
nc -vz 172.0.0.4 6432
```

HAProxy metrics:

```bash
curl http://172.0.0.9:8404/metrics
curl http://172.0.0.4:8404/metrics
```

## Replication note

Replication is asynchronous. Writes continue if the standby is slow or offline, but a failover can lose recent commits that were not replayed on the standby yet. Check lag before planned switchovers:

```sql
SELECT application_name, state, sync_state, replay_lag
FROM pg_stat_replication;
```

## Recommended next hardening steps

- Move secrets to Ansible Vault
- Add TLS to etcd client/peer traffic
- Restrict Patroni REST API with firewall rules
- Add node_exporter on all hosts
- Add S3-compatible backup repository
- Add Keepalived after the cluster base is stable
