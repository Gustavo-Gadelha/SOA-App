param(
    [string]$prom = "http://localhost:9090"
)

try {
    $uri = "$prom/api/v1/label/job/values"
    $resp = Invoke-RestMethod -Uri $uri -Method Get -Headers @{ Accept = 'application/json' } -TimeoutSec 10
    Write-Host "Jobs monitorados:"
    if ($null -eq $resp.data -or $resp.data.Count -eq 0) {
        Write-Host "  (nenhum job encontrado)"
    } else {
        foreach ($job in $resp.data) {
            Write-Host "  $job"
        }
    }
} catch {
    Write-Error "Erro ao obter jobs de Prometheus: $($_.Exception.Message)"
    exit 1
}
