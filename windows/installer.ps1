$ErrorActionPreference = "Stop"

function Installer-Sosie {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = "SilentlyContinue"
    $archive = "https://github.com/baptistemazas-nutrition/sosie/archive/refs/heads/main.zip"
    if ($env:SOSIE_ARCHIVE) { $archive = $env:SOSIE_ARCHIVE }
    Write-Host "Sosie : telechargement de la derniere version..."
    $dossier = Join-Path $env:TEMP ("sosie-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $dossier | Out-Null
    $zip = Join-Path $dossier "sosie.zip"
    if (Test-Path -LiteralPath $archive) {
        Copy-Item -LiteralPath $archive -Destination $zip
    } else {
        Invoke-WebRequest -UseBasicParsing -Uri $archive -OutFile $zip -TimeoutSec 600
    }
    Expand-Archive -LiteralPath $zip -DestinationPath $dossier -Force
    $source = Get-ChildItem -LiteralPath $dossier -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "windows\Installer Sosie.ps1") } | Select-Object -First 1
    if (-not $source) { throw "archive incomplete" }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $source.FullName "windows\Installer Sosie.ps1")
    $code = $LASTEXITCODE
    Remove-Item -LiteralPath $dossier -Recurse -Force -ErrorAction SilentlyContinue
    if ($env:CI) { exit $code }
}

try {
    Installer-Sosie
} catch {
    Write-Host ("Echec de l'installation de Sosie : " + $_.Exception.Message) -ForegroundColor Red
    Write-Host "Verifie ta connexion Internet, puis recommence."
    if (-not $env:CI) { Read-Host "Appuie sur Entree pour fermer cette fenetre" | Out-Null }
    exit 1
}
