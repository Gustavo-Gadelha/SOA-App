param(
    [string]$prom = "http://localhost:9090"
)

$metrics = @(
    'requests_total',
    'user_registrations_total',
    'post_creations_total',
    'request_latency_seconds_count'
)

Write-Host "2. Métricas personalizadas:"

foreach ($metric in $metrics) {
    Write-Host "Verificando $metric..."
    try {
        $query = [Uri]::EscapeDataString($metric)
        $uri = "$prom/api/v1/query?query=$query"

        $resp = Invoke-RestMethod -Uri $uri -Method Get -Headers @{ Accept = 'application/json' } -TimeoutSec 10

        if ($null -eq $resp) {
            Write-Host "  $metric - Erro: resposta vazia" -ForegroundColor Yellow
            continue
        }

        if ($resp.status -ne 'success') {
            Write-Host "  $metric - Erro na resposta do Prometheus: $($resp.status)" -ForegroundColor Yellow
            continue
        }

        if ($null -ne $resp.data.result -and $resp.data.result.Count -gt 0) {
            Write-Host "  $metric - OK" -ForegroundColor Green
        } else {
            Write-Host "  $metric - Nao encontrado" -ForegroundColor Red
        }

    } catch {
        Write-Host "  $metric - Erro ao consultar Prometheus: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

exit 0
