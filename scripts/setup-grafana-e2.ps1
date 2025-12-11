try {
    $headers = @{
        'Accept' = 'application/json'
    }

    $auth = 'admin:admin'
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($auth)
    $base64 = [System.Convert]::ToBase64String($bytes)
    $headers.Authorization = 'Basic ' + $base64
    $headers['Content-Type'] = 'application/json'

    $datasourceObj = @{
        name = 'Prometheus'
        type = 'prometheus'
        access = 'proxy'
        url = 'http://prometheus:9090'
        isDefault = $true
        jsonData = @{
            timeInterval = '15s'
            queryTimeout = '60s'
        }
    }

    $datasource = $datasourceObj | ConvertTo-Json -Depth 10

    # Opcional: verificar se Grafana está pronto
    try {
        $health = Invoke-RestMethod -Uri 'http://localhost:3000/api/health' -Method Get -Headers $headers -TimeoutSec 5
        Write-Host "Grafana health:" ($health | ConvertTo-Json -Depth 2)
    } catch {
        Write-Host 'Grafana health check falhou — Grafana pode nao estar pronta.' -ForegroundColor Yellow
    }

    $response = Invoke-RestMethod -Uri 'http://localhost:3000/api/datasources' -Method Post -Headers $headers -Body $datasource -ContentType 'application/json' -TimeoutSec 30
    Write-Host 'Datasource Prometheus configurado com sucesso! ID:' $response.id -ForegroundColor Green
} catch {
    Write-Host 'Erro ao configurar datasource:' $_.Exception.Message -ForegroundColor Red

    $resp = $_.Exception.Response
    if ($resp -ne $null) {
        try {
            $status = $resp.StatusCode.value__
            Write-Host 'HTTP status code:' $status -ForegroundColor Yellow
            if ($status -eq 409) {
                Write-Host 'Datasource ja existe, continuando...' -ForegroundColor Yellow
            }
        } catch {
            Write-Host 'Nao foi possivel obter o status HTTP da resposta.' -ForegroundColor Yellow
        }
    } else {
        Write-Host 'Sem resposta HTTP (conexao recusada/timeout).' -ForegroundColor Yellow
    }
}
