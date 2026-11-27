[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$packUrl = 'https://raw.githubusercontent.com/TFGM-update/client/main/pack.toml'
$cachePath = Join-Path $PWD 'last_pack.toml'
$listPath = Join-Path $PWD 'config\mods_whitelist.txt'

$remotePack = $null
try {
    $resp = Invoke-WebRequest -Uri $packUrl -UseBasicParsing -TimeoutSec 5 -Headers @{ 'Cache-Control' = 'no-cache' }
    if ($resp.Content -is [byte[]]) {
        $remotePack = [System.Text.Encoding]::UTF8.GetString($resp.Content)
    } else {
        $remotePack = [string]$resp.Content
    }
    $remotePack = ($remotePack.Trim() -replace "`r`n", "`n")
} catch {
    Write-Host "[UPDATER] GitHub check skipped: $($_.Exception.Message)"
}

$needUpdate = $false
if ($null -ne $remotePack) {
    if (-not [System.IO.File]::Exists($cachePath)) {
        $needUpdate = $true
    } else {
        $localPack = ([System.IO.File]::ReadAllText($cachePath).Trim() -replace "`r`n", "`n")
        if ($localPack -ne $remotePack) {
            $needUpdate = $true
        }
    }
}

if (-not $needUpdate -and [System.IO.File]::Exists($listPath)) {
    [string[]]$checkLines = [System.IO.File]::ReadAllLines($listPath)
    foreach ($modName in $checkLines) {
        if ($modName -and -not (Test-Path -LiteralPath (Join-Path 'mods' $modName))) {
            $needUpdate = $true
            break
        }
    }
}

if ($needUpdate) {
    $proc = Start-Process -FilePath $env:INST_JAVA -ArgumentList '-jar', 'packwiz-installer-bootstrap.jar', $packUrl -Wait -PassThru
    if ($proc.ExitCode -ne 0) { exit $proc.ExitCode }
    if ($null -ne $remotePack) {
        [System.IO.File]::WriteAllText($cachePath, $remotePack)
    }
}

if ([System.IO.File]::Exists($listPath)) {
    [string[]]$lines = [System.IO.File]::ReadAllLines($listPath)
    $allowed = [System.Collections.Generic.HashSet[string]]::new($lines, [System.StringComparer]::OrdinalIgnoreCase)
    if ($allowed.Count -gt 0 -and (Test-Path -LiteralPath 'mods')) {
        Get-ChildItem -LiteralPath 'mods' -Force | ForEach-Object {
            if ($_.PSIsContainer) {
                Remove-Item -LiteralPath $_.FullName -Recurse -Force
            } elseif (-not $allowed.Contains($_.Name)) {
                Write-Host "[MODS GUARD] Removed extra file: $($_.Name)"
                Remove-Item -LiteralPath $_.FullName -Force
            }
        }
    }
}