$ErrorActionPreference = "Continue"
$Depot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$App = Join-Path $env:LOCALAPPDATA "Sosie\application\sosie-app.ps1"
if (-not (Test-Path -LiteralPath $App)) { $App = Join-Path $Depot "windows\sosie-app.ps1" }
$Sosie = Join-Path $env:USERPROFILE ".local\bin\sosie.exe"
$Coffre = Join-Path $env:USERPROFILE "Coffre"
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$env:PYTHONUTF8 = "1"
try { [Console]::OutputEncoding = $Utf8 } catch { }
$script:echecs = 0

function Verifier([bool]$Condition, [string]$Message) {
    if ($Condition) {
        Write-Host "  OK   $Message"
    } else {
        Write-Host "  ÉCHEC $Message" -ForegroundColor Red
        $script:echecs++
    }
}

function Coffre-Ferme {
    try {
        Get-ChildItem -LiteralPath $Coffre -Force -ErrorAction Stop | Out-Null
        return $false
    } catch {
        return $true
    }
}

function Action([hashtable]$Demande) {
    $f = Join-Path $env:TEMP ("sosie-essai-" + [guid]::NewGuid().ToString("N") + ".json")
    [IO.File]::WriteAllText($f, ($Demande | ConvertTo-Json -Depth 5), $Utf8)
    $null | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $App -Requete $f | Out-Host
    return $LASTEXITCODE
}

function Simple([string]$Nom, [string]$Valeur = "") {
    if ($Valeur) {
        return @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $App -Action $Nom -Valeur $Valeur)
    }
    return @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $App -Action $Nom)
}

$Parent = Join-Path $env:TEMP ("sosie-app-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force -Path $Parent | Out-Null

Write-Host "1. Syntaxe des scripts PowerShell"
foreach ($f in Get-ChildItem -LiteralPath (Join-Path $Depot "windows") -Filter "*.ps1") {
    $erreurs = $null
    [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$erreurs) | Out-Null
    Verifier ($erreurs.Count -eq 0) "$($f.Name) : $($erreurs.Count) erreur(s) de syntaxe $($erreurs | ForEach-Object { $_.Message })"
    $octets = [IO.File]::ReadAllBytes($f.FullName)
    $ascii = -not ($octets | Where-Object { $_ -gt 127 })
    $bom = $octets.Length -ge 3 -and $octets[0] -eq 0xEF -and $octets[1] -eq 0xBB -and $octets[2] -eq 0xBF
    Verifier ($ascii -or $bom) "$($f.Name) : accents lisibles par Windows PowerShell (ASCII ou UTF-8 avec BOM)"
}

Write-Host "2. Actions simples"
$version = [string](Simple "version" | Select-Object -First 1)
Verifier ($version -match "^sosie \d") "version : $version"
$nom = [string](Simple "nettoyer-nom" " Mon projet: 2026/ " | Select-Object -First 1)
Verifier ($nom -eq "Mon_projet-_2026-") "nom de projet nettoyé : $nom"
$nom = [string](Simple "nettoyer-nom" "con" | Select-Object -First 1)
Verifier ($nom -eq "con_projet") "nom réservé par Windows évité : $nom"
$dossier = [string](Simple "dossier-projets" | Select-Object -First 1)
Verifier ($dossier -like "*Projets sosie") "dossier des projets par défaut : $dossier"

Write-Host "3. Projet d'exemple"
$code = Action @{ action = "exemple"; parent = $Parent }
$exemple = Join-Path $Parent "EXEMPLE_SOSIE"
Verifier ($code -eq 0) "exemple : code $code"
Verifier (Test-Path -LiteralPath (Join-Path $exemple "donnees\FICHE_SOSIE.md")) "exemple : sosie fabriqué"
Verifier (Coffre-Ferme) "exemple : coffre refermé à clé"
$liste = @(Simple "lister")
Verifier ([bool]($liste | Where-Object { $_ -like "EXEMPLE_SOSIE`t*" })) "le projet apparaît dans la liste de l'application"

Write-Host "4. Lancer un script sur les vraies données"
$script = @'
import csv
import os

with open("donnees/patients.csv", encoding="cp1252", newline="") as f:
    n = sum(1 for _ in csv.DictReader(f, delimiter=";"))
os.makedirs("resultats", exist_ok=True)
with open("resultats/effectif.csv", "w", encoding="utf-8") as f:
    f.write(f"n\n{n}\n")
'@
[IO.File]::WriteAllText((Join-Path $exemple "scripts\effectif.py"), $script, $Utf8)
$code = Action @{ action = "executer"; racine = $exemple; script = (Join-Path $exemple "scripts\effectif.py") }
Verifier ($code -eq 0) "exécution : code $code"
Verifier ([bool](Get-ChildItem -LiteralPath (Join-Path $exemple "resultats_verifies") -Recurse -Filter "effectif.csv" -ErrorAction SilentlyContinue)) "résultat vérifié rapporté dans le projet"
Verifier (Coffre-Ferme) "exécution : coffre refermé à clé"

Write-Host "5. Nouveau projet avec de vraies données copiées, puis ajoutées par déplacement"
$donnees = Join-Path $Parent "a_ranger"
New-Item -ItemType Directory -Force -Path $donnees | Out-Null
$lignes = @("id;age;sexe") + (1..60 | ForEach-Object { "P{0:D3};{1};{2}" -f $_, (30 + $_ % 40), @("F", "M")[$_ % 2] })
[IO.File]::WriteAllLines((Join-Path $donnees "cohorte.csv"), [string[]]$lignes, $Utf8)
$code = Action @{ action = "nouveau"; nom = "ESSAI_APPLICATION"; parent = $Parent; mode = "copier"; fichiers = @((Join-Path $donnees "cohorte.csv")) }
$projet = Join-Path $Parent "ESSAI_APPLICATION"
Verifier ($code -eq 0) "nouveau projet : code $code"
Verifier (Test-Path -LiteralPath (Join-Path $projet "donnees\cohorte.csv")) "nouveau projet : sosie de cohorte.csv"
Verifier (Test-Path -LiteralPath (Join-Path $donnees "cohorte.csv")) "copier : l'original reste en place"
Verifier (Coffre-Ferme) "nouveau projet : coffre refermé à clé"
[IO.File]::WriteAllLines((Join-Path $donnees "visites.csv"), [string[]](@("id;visite") + (1..60 | ForEach-Object { "P{0:D3};{1}" -f $_, ($_ % 3 + 1) })), $Utf8)
$code = Action @{ action = "ajouter"; racine = $projet; mode = "deplacer"; fichiers = @((Join-Path $donnees "visites.csv")) }
Verifier ($code -eq 0) "ajout : code $code"
Verifier (-not (Test-Path -LiteralPath (Join-Path $donnees "visites.csv"))) "déplacer : plus d'original hors du coffre"
Verifier (Test-Path -LiteralPath (Join-Path $projet "donnees\visites.csv")) "ajout : sosie de visites.csv"
Verifier (Coffre-Ferme) "ajout : coffre refermé à clé"
& $Sosie coffre ouvrir --silencieux
$range = Join-Path $Coffre "ESSAI_APPLICATION\donnees\visites.csv"
Verifier (Test-Path -LiteralPath $range) "les vraies données sont dans le coffre"
& $Sosie coffre fermer --silencieux
$lisible = $true
try { Get-Content -LiteralPath $range -TotalCount 1 -ErrorAction Stop | Out-Null } catch { $lisible = $false }
Verifier (-not $lisible) "coffre fermé : les vraies données déplacées sont illisibles"

Write-Host "6. Refaire le sosie, vérifier, état"
Verifier ((Action @{ action = "creer"; racine = $projet }) -eq 0) "refaire le sosie"
Verifier ((Action @{ action = "verifier"; racine = $exemple }) -eq 0) "vérifier les derniers résultats"
Verifier ((Action @{ action = "etat"; racine = $exemple }) -eq 0) "état du projet"
Verifier (Coffre-Ferme) "coffre refermé à clé après ces actions"

Write-Host "7. Séance sans IA sur les vraies données"
$code = Action @{ action = "seance"; racine = $exemple; rstudio = $false }
Verifier ($code -eq 0) "séance : code $code"
Verifier (Coffre-Ferme) "séance terminée : coffre refermé à clé"
& $Sosie coffre ouvrir --silencieux
$copie = @(Get-ChildItem -LiteralPath (Join-Path $Coffre "EXEMPLE_SOSIE\seances") -Recurse -File -Filter "patients.csv" -ErrorAction SilentlyContinue)
Verifier ($copie.Count -gt 0) "séance : vraies données copiées dans le coffre"
$rproj = @(Get-ChildItem -LiteralPath (Join-Path $Coffre "EXEMPLE_SOSIE\seances") -Recurse -File -Filter "*.Rproj" -ErrorAction SilentlyContinue)
Verifier (($rproj.Count -gt 0) -and ((Get-Content -LiteralPath $rproj[0].FullName -Raw) -match "SaveWorkspace: No")) "séance : projet RStudio sans .RData"

Write-Host "8. Fenêtres de l'application (fermées automatiquement)"
$fenetres = [string](Simple "essai-fenetres" | Select-Object -Last 1)
Verifier ($fenetres -eq "Déplacer|ESSAI|Nouveau projet") "boutons, saisie et liste : $fenetres"

Write-Host "9. Fenêtre de confirmation"
$debut = Get-Date
$py = Join-Path $env:APPDATA "uv\tools\sosie\Scripts\python.exe"
$sortie = [string](& $py -c "from sosie.config import fenetre_confirmation; print(fenetre_confirmation('essai', 'test automatique', delai=3))")
$duree = ((Get-Date) - $debut).TotalSeconds
Verifier (($sortie.Trim() -in @("False", "None")) -and $duree -lt 60) "sans réponse, la fenêtre refuse ($($sortie.Trim()), $([int]$duree) s)"

& $Sosie coffre ouvrir --silencieux
Remove-Item -LiteralPath (Join-Path $Coffre "EXEMPLE_SOSIE") -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath (Join-Path $Coffre "ESSAI_APPLICATION") -Recurse -Force -ErrorAction SilentlyContinue
& $Sosie coffre fermer --silencieux
Remove-Item -LiteralPath $Parent -Recurse -Force -ErrorAction SilentlyContinue
Verifier (Coffre-Ferme) "fin : coffre fermé à clé"

Write-Host ""
if ($script:echecs -gt 0) {
    Write-Host "Application Windows : $($script:echecs) échec(s)." -ForegroundColor Red
    exit 1
}
Write-Host "Application Windows : tout est bon."
exit 0
