# Guía Rápida de Despliegue en AWS Academy

Todo el código (Dockerfiles, Docker Swarm, SQS, Lambda, API Gateway y GitHub Actions) ya está listo en el repositorio. Cuando tengas abierto tu **AWS Academy Learner Lab** (botón en verde), sigue exactamente estos 4 pasos.

---

## Paso 1 — Crear 2 instancias EC2 (para Docker Swarm)

En la consola de AWS → **EC2 → Launch instance**, crea **2 instancias** (una será el `Manager` y otra el `Worker`):

- **Name:** `ticketduoc-manager` y `ticketduoc-worker`
- **AMI:** `Ubuntu Server 24.04 LTS` (o `22.04 LTS`)
- **Instance type:** `t3.small` (recomendado para 4 Java + 4 Postgres) o `t3.medium` si te deja el lab
- **Key pair:** Crea o elige una llave `.pem` (la usarás para SSH y GitHub Actions)
- **Network / Security Group** — abrir estos puertos de entrada:
  - `22` (SSH)
  - `8081`, `8082`, `8083`, `8084` (TCP — microservicios / API Gateway)
  - `2377` (TCP), `7946` (TCP y UDP), `4789` (UDP) — comunicación interna Docker Swarm
- **Advanced details → IAM instance profile:** `LabInstanceProfile` *(opcional recomendado)*

---

## Paso 2 — Instalar Docker e iniciar Swarm en las 2 EC2

Conéctate por SSH a **ambas EC2** e instala Docker:

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker ubuntu
newgrp docker
```

1. **En la EC2 Manager:**
   ```bash
   docker swarm init --advertise-addr <IP_PRIVADA_O_PUBLICA_MANAGER>
   ```
   Copia el comando `docker swarm join --token ...` que imprime en pantalla.

2. **En la EC2 Worker:**
   Pega y ejecuta ese comando `docker swarm join --token ...`.

3. **Verifica en el Manager:**
   ```bash
   docker node ls
   ```
   Debes ver ambos nodos en estado `Ready` (uno `Leader`, el otro Worker).

---

## Paso 3 — Configurar GitHub Secrets (para CI/CD automático)

En tu repositorio de GitHub → **Settings → Secrets and variables → Actions → New repository secret**:

1. Entra a **AWS Academy → AWS Details → AWS CLI (Show)** y copia las 3 credenciales actuales:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`
   - `AWS_SESSION_TOKEN`
2. Agrega los datos de tu **EC2 Manager**:
   - `EC2_HOST` → IP pública de `ticketduoc-manager`
   - `EC2_SSH_KEY` → Contenido completo de tu archivo `.pem` (`-----BEGIN RSA PRIVATE KEY----- ...`)

> **Importante en AWS Academy:** cada vez que apagas/reinicias el Lab cambian las 3 credenciales AWS y (si no usas IP elástica) la IP de la EC2. Solo actualizas esos Secrets en GitHub y vuelves a correr el workflow.

---

## Paso 4 — Ejecutar Pipeline y Probar End-to-End

1. Haz `git add . && git commit -m "Evaluacion 3" && git push` (o ejecuta **Run workflow** en la pestaña **Actions** de GitHub).
2. El pipeline ejecutará automáticamente:
   - `build-and-test`: corre `./mvnw test` en los 4 servicios.
   - `build-and-push-images`: construye y sube las 4 imágenes a `ghcr.io`.
   - `provision-cloud`: ejecuta `aws/provision.sh` creando **SQS**, **Lambda** (+ trigger SQS), **API Gateway**, **API Key** y **Usage Plan**. Al final del log imprime `SQS_QUEUE_URL`, `API_GATEWAY_URL` y `API_KEY`.
   - `deploy-swarm`: despliega el stack completo por SSH en tu clúster Docker Swarm.
3. Copia `API_GATEWAY_URL` y `API_KEY` del log del job `provision-cloud` y ejecuta la prueba completa:
   ```powershell
   .\test-cloud-flow.cmd
   ```
   Esto valida:
   - Que sin `x-api-key` el API Gateway bloquea con **403 Forbidden** (`IE12`).
   - Que con `x-api-key` recorre: **API Gateway → Users/Events/Tickets/Orders → SQS → Lambda → `SOLD` + `CONFIRMED`** (`IE11`–`IE15`).

---

## Orden sugerido para el Video (3 a 8 minutos)

1. **Docker local (`IE2`):** Mostrar `Dockerfile` + `docker compose ps` + prueba rápida local.
2. **Docker Swarm (`IE3`, `IE8`, `IE9`):** Mostrar `docker-compose.swarm.yml`, `docker node ls`, `docker stack services ticketduoc`, escalar `docker service scale ticketduoc_orders-service=3` y explicar réplicas/overlay/healthchecks.
3. **CI/CD (`IE6`):** Hacer un commit/push simple o mostrar el pipeline corriendo en GitHub Actions (`build-and-test` → `build-and-push` → `provision-cloud` → `deploy-swarm`).
4. **Cloud: SQS + API Gateway + Lambda (`IE11`–`IE15`):** Mostrar los recursos creados en consola AWS (SQS, Lambda con trigger SQS, API Gateway con API Key), ejecutar `.\test-cloud-flow.cmd` mostrando el `403` sin API Key y el flujo completo hasta `SOLD` / `CONFIRMED`, y mostrar el log en CloudWatch de la Lambda.
