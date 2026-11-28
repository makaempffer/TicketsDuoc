param(
    [Parameter(Mandatory=$true)]
    [string]$ApiUrl,
    [Parameter(Mandatory=$true)]
    [string]$ApiKey
)

$ErrorActionPreference = "Stop"
$base = $ApiUrl.TrimEnd("/")
$headers = @{ "x-api-key" = $ApiKey }

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  TicketDuoc - Cloud End-to-End Test (AWS)" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

try {
    Write-Host "[1/6] Testing API Gateway protection (no API Key)..." -ForegroundColor Yellow
    try {
        Invoke-RestMethod -Uri "$base/users" -Method Get | Out-Null
        throw "Expected 403 Forbidden when missing API Key"
    } catch {
        if ($_.Exception.Response.StatusCode.value__ -eq 403) {
            Write-Host "      SUCCESS: Blocked with 403 Forbidden" -ForegroundColor Green
        } else {
            throw
        }
    }

    Write-Host "[2/6] Creating User via API Gateway..." -ForegroundColor Yellow
    $userBody = @{ name = "Cloud User"; email = "cloud@example.com" } | ConvertTo-Json
    $user = Invoke-RestMethod -Uri "$base/users" -Method Post -Headers $headers -ContentType "application/json" -Body $userBody
    $userId = $user.id
    Write-Host "      SUCCESS: User ID = $userId" -ForegroundColor Green

    Write-Host "[3/6] Creating Event via API Gateway..." -ForegroundColor Yellow
    $eventBody = @{
        name = "Cloud Fest 2026"
        description = "AWS E2E Event"
        venue = "Cloud Arena"
        date = "2026-12-20T21:00:00"
        totalSeats = 100
    } | ConvertTo-Json
    $event = Invoke-RestMethod -Uri "$base/events" -Method Post -Headers $headers -ContentType "application/json" -Body $eventBody
    $eventId = $event.id
    Write-Host "      SUCCESS: Event ID = $eventId" -ForegroundColor Green

    Write-Host "[4/6] Creating Ticket via API Gateway..." -ForegroundColor Yellow
    $ticketBody = @{ eventId = $eventId; seat = "AWS-1"; price = 99.0 } | ConvertTo-Json
    $ticket = Invoke-RestMethod -Uri "$base/tickets" -Method Post -Headers $headers -ContentType "application/json" -Body $ticketBody
    $ticketId = $ticket.id
    Write-Host "      SUCCESS: Ticket ID = $ticketId (Status: $($ticket.status))" -ForegroundColor Green

    Write-Host "[5/6] Creating Order (API Gateway -> Orders -> SQS)..." -ForegroundColor Yellow
    $orderBody = @{ userId = $userId; ticketId = $ticketId } | ConvertTo-Json
    $order = Invoke-RestMethod -Uri "$base/orders" -Method Post -Headers $headers -ContentType "application/json" -Body $orderBody
    $orderId = $order.id
    Write-Host "      SUCCESS: Order ID = $orderId (Initial Status: $($order.status))" -ForegroundColor Green

    Write-Host "[6/6] Waiting for SQS + Lambda to confirm Order & sell Ticket..." -ForegroundColor Yellow
    $confirmed = $false
    for ($i = 0; $i -lt 12; $i++) {
        Start-Sleep -Seconds 2
        $ticketCheck = Invoke-RestMethod -Uri "$base/tickets/$ticketId" -Method Get -Headers $headers
        $orderCheck = Invoke-RestMethod -Uri "$base/orders/$orderId" -Method Get -Headers $headers
        if ($ticketCheck.status -eq "SOLD" -and $orderCheck.status -eq "CONFIRMED") {
            $confirmed = $true
            break
        }
    }

    if (-not $confirmed) {
        throw "Timeout waiting for Lambda. Ticket=$($ticketCheck.status), Order=$($orderCheck.status)"
    }

    Write-Host "      SUCCESS: Ticket is SOLD and Order is CONFIRMED!" -ForegroundColor Green
    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host "  CLOUD END-TO-END FLOW PASSED 100%" -ForegroundColor Green
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host ""
} catch {
    Write-Host ""
    Write-Host "TEST FAILED: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    exit 1
}
