#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
docker stack deploy -c "$SCRIPT_DIR/../docker-compose.swarm.yml" ticketduoc
docker stack services ticketduoc
