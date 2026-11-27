$proc = Start-Process -FilePath $env:INST_JAVA -ArgumentList '-jar', 'packwiz-installer-bootstrap.jar', 'https://raw.githubusercontent.com/TFGM-update/client/main/pack.toml' -Wait -PassThru
if ($proc.ExitCode -ne 0) { exit $proc.ExitCode }

$listPath = Join-Path $PWD 'config\mods_whitelist.txt'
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