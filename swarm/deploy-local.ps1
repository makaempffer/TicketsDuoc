$ErrorActionPreference = "Stop"

$swarmState = docker info --format "{{.Swarm.LocalNodeState}}"
if ($swarmState -ne "active") {
    docker swarm init
}

docker tag ticketduoc-users-service:latest ghcr.io/makaempffer/ticketduoc-users:latest
docker tag ticketduoc-events-service:latest ghcr.io/makaempffer/ticketduoc-events:latest
docker tag ticketduoc-tickets-service:latest ghcr.io/makaempffer/ticketduoc-tickets:latest
docker tag ticketduoc-orders-service:latest ghcr.io/makaempffer/ticketduoc-orders:latest

$root = Split-Path -Parent $PSScriptRoot
docker stack deploy --resolve-image=never -c "$root\docker-compose.swarm.yml" ticketduoc
docker stack services ticketduoc
