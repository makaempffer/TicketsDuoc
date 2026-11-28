#!/bin/bash
set -e

SERVICE=$1
REPLICAS=$2

if [ -z "$SERVICE" ] || [ -z "$REPLICAS" ]; then
  echo "Usage: ./scale.sh <service-name> <replicas>"
  exit 1
fi

docker service scale "ticketduoc_${SERVICE}=${REPLICAS}"
docker stack services ticketduoc
