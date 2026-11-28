$ErrorActionPreference = "Stop"

$usersUrl = "http://127.0.0.1:8081"
$eventsUrl = "http://127.0.0.1:8082"
$ticketsUrl = "http://127.0.0.1:8083"
$ordersUrl = "http://127.0.0.1:8084"

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "    TicketDuoc - Automated Flow Test" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

try {
    # 1. Create User
    Write-Host "[1/6] Creating User..." -ForegroundColor Yellow
    $userBody = @{ name = "Automated User"; email = "auto@example.com" } | ConvertTo-Json
    $user = Invoke-RestMethod -Uri "$usersUrl/users" -Method Post -ContentType "application/json" -Body $userBody
    $userId = $user.id
    Write-Host "      SUCCESS: Created User ID = $userId ($($user.name))" -ForegroundColor Green

    # 2. Create Event
    Write-Host "[2/6] Creating Event..." -ForegroundColor Yellow
    $eventBody = @{
        name = "Rock Fest 2026"
        description = "Live show"
        venue = "Duoc Stadium"
        date = "2026-11-15T21:00:00"
        totalSeats = 250
    } | ConvertTo-Json
    $event = Invoke-RestMethod -Uri "$eventsUrl/events" -Method Post -ContentType "application/json" -Body $eventBody
    $eventId = $event.id
    Write-Host "      SUCCESS: Created Event ID = $eventId ($($event.name), $($event.availableSeats) seats)" -ForegroundColor Green

    # 3. Create Ticket
    Write-Host "[3/6] Creating Ticket..." -ForegroundColor Yellow
    $ticketBody = @{
        eventId = $eventId
        seat = "VIP-01"
        price = 120.0
    } | ConvertTo-Json
    $ticket = Invoke-RestMethod -Uri "$ticketsUrl/tickets" -Method Post -ContentType "application/json" -Body $ticketBody
    $ticketId = $ticket.id
    Write-Host "      SUCCESS: Created Ticket ID = $ticketId (Seat: $($ticket.seat), Price: $($ticket.price), Status: $($ticket.status))" -ForegroundColor Green

    # 4. Create Order (Triggers HTTP calls to Users & Tickets)
    Write-Host "[4/6] Creating Order (communicating with Users & Tickets)..." -ForegroundColor Yellow
    $orderBody = @{
        userId = $userId
        ticketId = $ticketId
    } | ConvertTo-Json
    $order = Invoke-RestMethod -Uri "$ordersUrl/orders" -Method Post -ContentType "application/json" -Body $orderBody
    $orderId = $order.id
    Write-Host "      SUCCESS: Created Order ID = $orderId (Status: $($order.status), Total: $($order.totalPrice))" -ForegroundColor Green

    # 5. Verify Ticket is RESERVED
    Write-Host "[5/6] Verifying Ticket was auto-reserved..." -ForegroundColor Yellow
    $ticketCheck = Invoke-RestMethod -Uri "$ticketsUrl/tickets/$ticketId" -Method Get
    if ($ticketCheck.status -eq "RESERVED") {
        Write-Host "      SUCCESS: Ticket status is RESERVED!" -ForegroundColor Green
    } else {
        throw "Ticket status is $($ticketCheck.status), expected RESERVED"
    }

    # 6. Cancel Order
    Write-Host "[6/6] Cancelling Order..." -ForegroundColor Yellow
    $cancelled = Invoke-RestMethod -Uri "$ordersUrl/orders/$orderId/cancel" -Method Put
    if ($cancelled.status -eq "CANCELLED") {
        Write-Host "      SUCCESS: Order status is CANCELLED!" -ForegroundColor Green
    } else {
        throw "Order status is $($cancelled.status), expected CANCELLED"
    }

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host "  ALL TESTS PASSED! MICROSERVICES WORKING 100%" -ForegroundColor Green
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host ""

} catch {
    Write-Host ""
    Write-Host "TEST FAILED: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
}
