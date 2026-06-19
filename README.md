# postgres-ha-infra

Infrastructure-as-code starter kit for a Patroni-based PostgreSQL HA cluster in the current environment.

## Scope

This repository contains:

- Ansible playbook for the HA core installed directly on hosts
- Coolify compose stack for observability and admin services
- Architecture and operations documentation

## Topology

- `vora` `172.0.0.9` -> PostgreSQL + Patroni + etcd + HAProxy + PgBouncer
- `lenovo` `172.0.0.4` -> PostgreSQL + Patroni + etcd + HAProxy + PgBouncer
- `rpi` `172.0.0.5` -> etcd witness + pgBackRest repository host
- `Hostinger` -> optional public edge only

The former `sfree1` and `sfree2` nodes are no longer part of the inventory.

## Repository layout

```text
ansible/
  inventory.ini
  group_vars/all.yml
  site.yml
coolify/
  docker-compose.yml
  prometheus/
docs/
  architecture.md
  deployment-guide.md
  operations.md
scripts/
  bootstrap-controller.sh
```

## First steps

1. Review `ansible/inventory.ini`
2. Review `ansible/group_vars/all.yml`
3. Replace all `CHANGE_ME_*` placeholders
4. Confirm WireGuard/private routing for `172.0.0.9`, `172.0.0.4`, and `172.0.0.5`
5. Add any extra trusted VPN client IPs to `postgres_allowed_cidrs`
6. Run `scripts/bootstrap-controller.sh`
7. Deploy `coolify/docker-compose.yml` in Coolify

## Important notes

This project intentionally keeps the HA control plane outside Coolify. Coolify is used only for supporting services, not for Patroni, etcd or PostgreSQL itself.

PostgreSQL replication is asynchronous in this two-data-node design. That prioritizes write availability, but a failover can lose the most recent commits if the primary dies before WAL reaches the standby.
