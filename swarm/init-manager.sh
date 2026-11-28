#!/bin/bash
set -e

ADVERTISE_ADDR=${1:-$(hostname -I | awk '{print $1}')}

docker swarm init --advertise-addr "$ADVERTISE_ADDR" || true

echo "Worker join command:"
docker swarm join-token worker -q | xargs -I {} echo "docker swarm join --token {} $ADVERTISE_ADDR:2377"

echo "Manager join command:"
docker swarm join-token manager -q | xargs -I {} echo "docker swarm join --token {} $ADVERTISE_ADDR:2377"
