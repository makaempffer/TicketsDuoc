# Función Serverless (AWS Lambda) - `ticketduoc-order-processor`

## Propósito
Función FaaS en Python 3.12 conectada como consumidora de la cola **AWS SQS** (`ticketduoc-orders-queue`).

Flujo asíncrono:
1. El microservicio `Orders` recibe `POST /orders`, reserva el ticket (`RESERVED`), crea la orden (`PENDING`) y publica un mensaje JSON en SQS.
2. AWS Lambda se dispara automáticamente con el mensaje de la cola.
3. Si `BACKEND_URL` está configurada, la Lambda confirma la venta llamando a `PUT /tickets/{ticketId}/sell` (`SOLD`) y `PUT /orders/{orderId}/confirm` (`CONFIRMED`) a través del API Gateway usando `x-api-key`.
4. Registra el resultado en Amazon CloudWatch Logs.

## Despliegue rápido (AWS Academy)

Ejecutar el script automatizado desde la raíz del proyecto (requiere credenciales activas de AWS CLI):

```bash
export BACKEND_HOST=<IP_PUBLICA_EC2>
chmod +x aws/provision.sh
./aws/provision.sh
```

## Prueba manual de la Lambda

Desde consola o AWS CLI:

```bash
aws lambda invoke \
  --function-name ticketduoc-order-processor \
  --payload '{"Records":[{"body":"{\"orderId\":1,\"userId\":1,\"ticketId\":1,\"totalPrice\":120.0}"}]}' \
  --cli-binary-format raw-in-base64-out \
  response.json
cat response.json
```
