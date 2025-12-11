param(
    [string]$prom = "http://localhost:9090",
    [switch]$FailOnDown = $false
)

try {
    $uri = "$prom/api/v1/query?query=up"
    Write-Host "3. Health checks:"
    $resp = Invoke-RestMethod -Uri $uri -Method Get -Headers @{ Accept = 'application/json' } -TimeoutSec 15

    if ($null -eq $resp) {
        Write-Host "Erro: resposta vazia do Prometheus" -ForegroundColor Yellow
        exit 1
    }
    if ($resp.status -ne 'success') {
        Write-Host "Erro: Prometheus retornou status: $($resp.status)" -ForegroundColor Yellow
        exit 1
    }

    $results = $resp.data.result
    if ($null -eq $results -or $results.Count -eq 0) {
        Write-Host "Nenhum dado encontrado para query 'up'." -ForegroundColor Yellow
        exit 0
    }

    Write-Host "Status dos serviços:"
    $downCount = 0
    $upCount = 0

    foreach ($r in $results) {
        # metric pode ser PSCustomObject; obtenha nomes de propriedades
        $metric = $r.metric
        $propNames = @()
        if ($metric -ne $null) {
            $propNames = $metric.PSObject.Properties.Name
        }

        $job = if ($propNames -contains 'job') { $metric.job } else { 'unknown' }
        $instance = if ($propNames -contains 'instance') { $metric.instance } else { 'unknown' }

        # valor vem como ["ts", "0"|"1"] normalmente; converta seguro para double
        $valueRaw = $null
        if ($r.value -and $r.value.Count -ge 2) {
            $valueRaw = $r.value[1]
        } elseif ($r.values -and $r.values.Count -ge 1) {
            # fallback se for range vector
            $first = $r.values[0]
            if ($first -and $first.Count -ge 2) { $valueRaw = $first[1] }
        }

        $isUp = $false
        if ($null -ne $valueRaw) {
            try {
                $num = [double]::Parse([string]$valueRaw, [System.Globalization.CultureInfo]::InvariantCulture)
                $isUp = ($num -ge 1.0)
            } catch {
                # se nao der pra parsear, compare como string '1'
                $isUp = ([string]$valueRaw -eq '1' -or [string]$valueRaw -eq '1.0')
            }
        } else {
            # sem valor -> considerar DOWN
            $isUp = $false
        }

        if ($isUp) {
            Write-Host "  ✓ UP  $job ($instance)" -ForegroundColor Green
            $upCount++
        } else {
            Write-Host "  ✗ DOWN $job ($instance)" -ForegroundColor Red
            $downCount++
        }
    }

    Write-Host ""
    Write-Host ("Resumo: {0} UP, {1} DOWN" -f $upCount, $downCount)
    if ($downCount -gt 0) {
        Write-Host "Alguns serviços estao DOWN." -ForegroundColor Yellow
        if ($FailOnDown) { exit 2 } else { exit 0 }
    } else {
        Write-Host "Todos os servicos UP." -ForegroundColor Green
        exit 0
    }

} catch {
    Write-Host "Erro ao consultar Prometheus: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}