$root = $PSScriptRoot

$services = @(
    @{ Name = "Users";   Dir = "$root\Users" },
    @{ Name = "Events";  Dir = "$root\Events" },
    @{ Name = "Tickets"; Dir = "$root\Tickets" },
    @{ Name = "Orders";  Dir = "$root\Orders" }
)

foreach ($svc in $services) {
    Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$($svc.Dir)'; Write-Host '=== $($svc.Name) Service ===' -ForegroundColor Cyan; .\mvnw.cmd spring-boot:run"
    Start-Sleep -Milliseconds 500
}

Write-Host ""
Write-Host "All 4 services starting in separate windows." -ForegroundColor Green
Write-Host "Wait ~30 seconds for all to be ready, then run Bruno." -ForegroundColor Yellow
