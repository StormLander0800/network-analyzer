<#
.SYNOPSIS
    M.A.Dev Network Analyzer - ferramenta PowerShell para análise rápida de disponibilidade de hosts.

.DESCRIPTION
    Lê uma lista de computadores, servidores, IPs ou ativos de rede e executa testes ICMP
    usando Test-Connection. Gera relatórios em CSV, TXT e JSON, com data/hora,
    status, latência e resumo executivo.

.AUTHOR
    M.A.Dev Tools

.VERSION
    1.0.0
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$InputFile = "computadores.txt",

    [Parameter(Mandatory = $false)]
    [string]$OutputDirectory = "reports",

    [Parameter(Mandatory = $false)]
    [ValidateSet("Professional", "Flash", "Simple")]
    [string]$Mode = "Professional",

    [Parameter(Mandatory = $false)]
    [int]$Count = 1,

    [Parameter(Mandatory = $false)]
    [switch]$ExportJson,

    [Parameter(Mandatory = $false)]
    [switch]$Append
)

function Show-Banner {
    Write-Host ""
    Write-Host "███╗   ███╗      █████╗      ██████╗   ███████╗ ██╗   ██╗" -ForegroundColor Cyan
    Write-Host "████╗ ████║     ██╔══██╗     ██╔══██╗  ██╔════╝ ██║   ██║" -ForegroundColor Cyan
    Write-Host "██╔████╔██║     ███████║     ██║  ██║  █████╗   ██║   ██║" -ForegroundColor Cyan
    Write-Host "██║╚██╔╝██║     ██╔══██║     ██║  ██║  ██╔══╝   ╚██╗ ██╔╝" -ForegroundColor Cyan
    Write-Host "██║ ╚═╝ ██║     ██║  ██║     ██████╔╝  ███████╗  ╚████╔╝" -ForegroundColor Cyan
    Write-Host "╚═╝     ╚═╝     ╚═╝  ╚═╝     ╚═════╝   ╚══════╝   ╚═══╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "                M . A . D E V   •   T O O L S" -ForegroundColor Yellow
    Write-Host "           Network Analyzer • ICMP Availability Report" -ForegroundColor Yellow
    Write-Host ""
}

function Initialize-Environment {
    param(
        [string]$InputFile,
        [string]$OutputDirectory
    )

    if (-not (Test-Path $InputFile)) {
        throw "Arquivo de entrada não encontrado: $InputFile. Crie um arquivo com um host/IP por linha."
    }

    if (-not (Test-Path $OutputDirectory)) {
        New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
    }
}

function Get-TargetList {
    param([string]$InputFile)

    $targets = Get-Content $InputFile | Where-Object {
        -not [string]::IsNullOrWhiteSpace($_) -and -not $_.Trim().StartsWith("#")
    } | ForEach-Object { $_.Trim() } | Sort-Object -Unique

    if ($targets.Count -eq 0) {
        throw "Nenhum alvo válido foi encontrado no arquivo: $InputFile"
    }

    return $targets
}

function Invoke-ProfessionalScan {
    param(
        [string[]]$Targets,
        [int]$Count
    )

    foreach ($target in $Targets) {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $latency = $null
        $status = "Offline"
        $errorMessage = $null

        try {
            $response = Test-Connection -ComputerName $target -Count $Count -ErrorAction Stop
            if ($response) {
                $status = "Online"
                $latency = [math]::Round(($response | Measure-Object -Property ResponseTime -Average).Average, 2)
            }
        }
        catch {
            $errorMessage = $_.Exception.Message
        }

        [PSCustomObject]@{
            Target      = $target
            Status      = $status
            LatencyMs   = $latency
            CheckedAt   = $timestamp
            Mode        = "Professional"
            Error       = $errorMessage
        }
    }
}

function Invoke-FlashScan {
    param(
        [string[]]$Targets,
        [int]$Count
    )

    $job = Test-Connection -ComputerName $Targets -Count $Count -AsJob
    $results = Receive-Job -Job $job -Wait -AutoRemoveJob
    $checkedAt = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    foreach ($target in $Targets) {
        $targetResponses = $results | Where-Object { $_.Address -eq $target -or $_.PSComputerName -eq $target }

        if ($targetResponses) {
            [PSCustomObject]@{
                Target      = $target
                Status      = "Online"
                LatencyMs   = [math]::Round(($targetResponses | Measure-Object -Property ResponseTime -Average).Average, 2)
                CheckedAt   = $checkedAt
                Mode        = "Flash"
                Error       = $null
            }
        }
        else {
            [PSCustomObject]@{
                Target      = $target
                Status      = "Offline"
                LatencyMs   = $null
                CheckedAt   = $checkedAt
                Mode        = "Flash"
                Error       = "Sem resposta ICMP"
            }
        }
    }
}

function Invoke-SimpleScan {
    param(
        [string[]]$Targets,
        [int]$Count
    )

    foreach ($target in $Targets) {
        $status = if (Test-Connection -ComputerName $target -Count $Count -Quiet) { "Online" } else { "Offline" }
        [PSCustomObject]@{
            Target      = $target
            Status      = $status
            LatencyMs   = $null
            CheckedAt   = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            Mode        = "Simple"
            Error       = $null
        }
    }
}

function Export-Reports {
    param(
        [object[]]$Results,
        [string]$OutputDirectory,
        [string]$Mode,
        [switch]$ExportJson,
        [switch]$Append
    )

    $dateStamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $csvPath = Join-Path $OutputDirectory "network-report-$dateStamp.csv"
    $txtPath = Join-Path $OutputDirectory "network-report-$dateStamp.txt"
    $summaryPath = Join-Path $OutputDirectory "network-summary-$dateStamp.txt"

    if ($Append) {
        $csvPath = Join-Path $OutputDirectory "network-report.csv"
        $txtPath = Join-Path $OutputDirectory "network-report.txt"
    }

    $Results | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8 -Append:$Append
    $Results | Format-Table -AutoSize | Out-String | Set-Content -Path $txtPath -Encoding UTF8

    $total = $Results.Count
    $online = ($Results | Where-Object { $_.Status -eq "Online" }).Count
    $offline = ($Results | Where-Object { $_.Status -eq "Offline" }).Count
    $availability = if ($total -gt 0) { [math]::Round(($online / $total) * 100, 2) } else { 0 }

    $summary = @"
M.A.Dev Network Analyzer - Resumo Executivo
===========================================
Modo de execução : $Mode
Total analisado  : $total
Online           : $online
Offline          : $offline
Disponibilidade  : $availability%
Gerado em        : $(Get-Date -Format "dd/MM/yyyy HH:mm:ss")

Arquivos gerados:
- CSV: $csvPath
- TXT: $txtPath
"@

    $summary | Set-Content -Path $summaryPath -Encoding UTF8

    if ($ExportJson) {
        $jsonPath = Join-Path $OutputDirectory "network-report-$dateStamp.json"
        $Results | ConvertTo-Json -Depth 5 | Set-Content -Path $jsonPath -Encoding UTF8
        $summary += "`n- JSON: $jsonPath"
    }

    Write-Host $summary -ForegroundColor Green
}

try {
    Show-Banner
    Initialize-Environment -InputFile $InputFile -OutputDirectory $OutputDirectory
    $targets = Get-TargetList -InputFile $InputFile

    Write-Host "Alvos carregados: $($targets.Count)" -ForegroundColor Yellow
    Write-Host "Modo selecionado: $Mode" -ForegroundColor Yellow
    Write-Host ""

    $results = switch ($Mode) {
        "Professional" { Invoke-ProfessionalScan -Targets $targets -Count $Count }
        "Flash"        { Invoke-FlashScan -Targets $targets -Count $Count }
        "Simple"       { Invoke-SimpleScan -Targets $targets -Count $Count }
    }

    Export-Reports -Results $results -OutputDirectory $OutputDirectory -Mode $Mode -ExportJson:$ExportJson -Append:$Append
}
catch {
    Write-Error "Falha na execução: $($_.Exception.Message)"
    exit 1
}
