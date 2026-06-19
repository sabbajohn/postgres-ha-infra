#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGETS="postgres_nodes:etcd_nodes:backup_repo"

apt-get update
apt-get install -y ansible

cd "$ROOT_DIR/ansible"
ansible "$TARGETS" -i inventory.ini -m ping
ansible-playbook -i inventory.ini site.yml
