$ErrorActionPreference = "Continue"
$Capture = if ($args.Count -gt 0) { [string]$args[0] } else { Join-Path $env:TEMP "sosie-interface.png" }
$Config = if ($env:XDG_CONFIG_HOME) { Join-Path $env:XDG_CONFIG_HOME "sosie" } else { Join-Path $env:USERPROFILE ".config\sosie" }
$Dossier = Join-Path $env:LOCALAPPDATA "Sosie\application"
$App = Join-Path $Dossier "sosie-app.ps1"
$Essai = Join-Path $Config "essai-interface"
$Resultat = Join-Path $Config "essai-interface-resultat.txt"
$script:echecs = 0

function Verifier([bool]$Condition, [string]$Message) {
    if ($Condition) {
        Write-Host "  OK   $Message"
    } else {
        Write-Host "  ÉCHEC $Message" -ForegroundColor Red
        $script:echecs++
    }
}

Write-Host "== Fichiers de la fenêtre"
foreach ($f in @("interface\index.html", "interface\interface.css", "interface\interface.js", "interface\polices\eb-garamond.woff2",
                 "webview2\Microsoft.Web.WebView2.Core.dll", "webview2\Microsoft.Web.WebView2.WinForms.dll",
                 "webview2\runtimes\win-x64\native\WebView2Loader.dll")) {
    Verifier (Test-Path -LiteralPath (Join-Path $Dossier $f)) "$f présent"
}

Write-Host "== Moteur WebView2 de Windows"
$version = ""
try {
    Add-Type -LiteralPath (Join-Path $Dossier "webview2\Microsoft.Web.WebView2.Core.dll")
    [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::SetLoaderDllFolderPath((Join-Path $Dossier "webview2\runtimes\win-x64\native"))
    $version = [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::GetAvailableBrowserVersionString()
} catch {
    Write-Host "  $($_.Exception.Message)"
}
Verifier ([bool]$version) "WebView2 disponible ($version)"

Write-Host "== Auto-essai de la fenêtre : pont, polices, puis chaque bouton sur un parcours complet (données fictives)"
New-Item -ItemType Directory -Force -Path $Config | Out-Null
Remove-Item -LiteralPath $Resultat -Force -ErrorAction SilentlyContinue
[IO.File]::WriteAllText($Essai, "")
$processus = Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$App`"" -PassThru
for ($i = 0; $i -lt 900; $i++) {
    if ((Test-Path -LiteralPath $Resultat) -and (Get-Item -LiteralPath $Resultat).Length -gt 0) { break }
    Start-Sleep -Seconds 1
}
Remove-Item -LiteralPath $Essai -Force -ErrorAction SilentlyContinue
try { (New-Object -ComObject WScript.Shell).AppActivate($processus.Id) | Out-Null } catch { }
Start-Sleep -Seconds 2
try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $ecran = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $image = New-Object System.Drawing.Bitmap($ecran.Width, $ecran.Height)
    $dessin = [System.Drawing.Graphics]::FromImage($image)
    $dessin.CopyFromScreen($ecran.Location, [System.Drawing.Point]::Empty, $ecran.Size)
    $image.Save($Capture, [System.Drawing.Imaging.ImageFormat]::Png)
    $dessin.Dispose()
    $image.Dispose()
} catch {
    Write-Host "  (capture d'écran impossible : $($_.Exception.Message))"
}
$texte = ""
if (Test-Path -LiteralPath $Resultat) { $texte = [IO.File]::ReadAllText($Resultat).Trim() }
Write-Host "  résultat : $texte"
foreach ($attendu in @("etat=ok", "tache=ok", "polices=ok", "parcours=ok")) {
    Verifier ((" " + $texte + " ").Contains(" $attendu ")) $attendu
}

Write-Host "== Fermeture"
if ($processus -and -not $processus.HasExited) {
    $processus.CloseMainWindow() | Out-Null
    if (-not $processus.WaitForExit(30000)) {
        $processus.Kill()
        Verifier $false "fenêtre fermée normalement"
    } else {
        Verifier $true "fenêtre fermée normalement"
    }
}

Write-Host ""
if ($script:echecs -eq 0) { Write-Host "Fenêtre Windows : tout est bon." } else { Write-Host "$($script:echecs) échec(s)." }
exit $script:echecs
