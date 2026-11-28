# TicketDuoc

Sistema de venta de tickets basado en microservicios con Spring Boot 4.1.1, PostgreSQL, Docker, Docker Swarm y GitHub Actions.

## Servicios y Puertos

| Servicio | Puerto | Base de Datos |
|---|---|---|
| `users-service` | `8081` | `users_db` (`5432`) |
| `events-service` | `8082` | `events_db` (`5433`) |
| `tickets-service` | `8083` | `tickets_db` (`5434`) |
| `orders-service` | `8084` | `orders_db` (`5435`) |

---

## Ejecución Local con Docker Compose

```bash
docker compose up -d --build
```

Para validar el flujo completo de los microservicios:

```powershell
.\test-flow.cmd
```

---

## Clúster Docker Swarm (Despliegue Distribuido)

### 1. Inicializar el nodo Manager

En el servidor principal (Manager), ejecutar:

```bash
chmod +x swarm/*.sh
./swarm/init-manager.sh <IP_DEL_MANAGER>
```

O manualmente:

```bash
docker swarm init --advertise-addr <IP_DEL_MANAGER>
```

### 2. Añadir nodos Worker o Manager

Para obtener el token e instrucciones de unión desde el Manager:

- **Añadir un nodo Worker** (ejecutar el comando mostrado en el servidor Worker):
  ```bash
  docker swarm join-token worker
  ```

- **Añadir un nodo Manager adicional** (para alta disponibilidad del plano de control):
  ```bash
  docker swarm join-token manager
  ```

Verificar los nodos conectados al clúster desde el Manager:

```bash
docker node ls
```

### 3. Desplegar los servicios distribuidos

Desde el nodo Manager, desplegar el stack usando `docker-compose.swarm.yml`:

```bash
./swarm/deploy.sh
```

O manualmente:

```bash
docker stack deploy -c docker-compose.swarm.yml ticketduoc
docker stack services ticketduoc
```

Para pruebas rápidas en Docker Desktop local usando las imágenes recién compiladas:

```powershell
powershell -ExecutionPolicy Bypass -File .\swarm\deploy-local.ps1
```

### 4. Escalar réplicas dinámicamente

Escalar un servicio hacia arriba o hacia abajo:

```bash
./swarm/scale.sh orders-service 3
./swarm/scale.sh orders-service 1
```

O manualmente:

```bash
docker service scale ticketduoc_orders-service=3
docker service ps ticketduoc_orders-service
```

Para eliminar el stack:

```bash
docker stack rm ticketduoc
```

---

## Decisiones Técnicas en Docker Swarm

- **Escalabilidad (`replicas: 2` en microservicios):** Cada microservicio Java es stateless y corre con múltiples réplicas distribuidas entre los nodos del clúster. Swarm balancea la carga automáticamente mediante su *Routing Mesh* interno sin modificar código.
- **Disponibilidad (`restart_policy` y `update_config`):** Ante fallos de un contenedor (`on-failure`), Swarm reinicia o reprograma la tarea en otro nodo disponible. Las actualizaciones se hacen de a 1 réplica (`parallelism: 1`) con pausa de `10s` para evitar caída total del servicio (*rolling update*).
- **Mantenibilidad y Aislamiento (`overlay` network + volúmenes + `placement`):** Los servicios se comunican por nombre DNS interno dentro de una red `overlay` (`ticketduoc-net`). Las bases de datos mantienen `replicas: 1` fijadas al `manager` con volúmenes persistentes para evitar corrupción o desincronización de datos.
