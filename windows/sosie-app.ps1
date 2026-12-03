param(
    [string]$Action = "",
    [string]$Requete = "",
    [string]$Valeur = ""
)

$ErrorActionPreference = "Continue"
$Ressources = Split-Path -Parent $PSCommandPath
$DossierConfig = if ($env:XDG_CONFIG_HOME) { Join-Path $env:XDG_CONFIG_HOME "sosie" } else { Join-Path $env:USERPROFILE ".config\sosie" }
$ConfigApp = Join-Path $DossierConfig "application.txt"
$ArchiveSosie = if ($env:SOSIE_ARCHIVE) { $env:SOSIE_ARCHIVE } else { "https://github.com/baptistemazas-nutrition/sosie/archive/refs/heads/main.zip" }
$Utf8SansBom = New-Object System.Text.UTF8Encoding($false)
$env:PYTHONUTF8 = "1"
try { [Console]::OutputEncoding = $Utf8SansBom } catch { }
$script:CoffreAFermer = $false
$script:FermetureAuto = $false

function Trouver-Sosie {
    $candidats = @()
    if ($env:UV_TOOL_BIN_DIR) { $candidats += (Join-Path $env:UV_TOOL_BIN_DIR "sosie.exe") }
    if ($env:XDG_BIN_HOME) { $candidats += (Join-Path $env:XDG_BIN_HOME "sosie.exe") }
    $candidats += (Join-Path $env:USERPROFILE ".local\bin\sosie.exe")
    foreach ($c in $candidats) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    $commande = Get-Command "sosie.exe" -ErrorAction SilentlyContinue
    if ($commande) { return $commande.Source }
    return $null
}

$Sosie = Trouver-Sosie

function Titre([string]$Texte) {
    Write-Host ""
    Write-Host $Texte -ForegroundColor Magenta
    Write-Host ""
}

function Bien([string]$Texte) { Write-Host "✓ $Texte" -ForegroundColor Green }
function Alerte([string]$Texte) { Write-Host "⚠  $Texte" -ForegroundColor Yellow }
function Erreur([string]$Texte) { Write-Host "✗ $Texte" -ForegroundColor Red }

function Finir([int]$Code = 0, [switch]$SansAttente) {
    if ($script:CoffreAFermer -and $Sosie) {
        & $Sosie coffre fermer --silencieux
    }
    Write-Host ""
    if (-not $SansAttente -and -not $env:CI -and -not $env:SOSIE_INTERFACE) {
        Read-Host "Appuie sur Entrée pour fermer cette fenêtre" | Out-Null
    }
    exit $Code
}

function Exiger-Sosie {
    if (-not $Sosie) {
        Erreur "sosie n'est pas installé. Ouvre Sosie, puis Réglages › « Réparer ou mettre à jour Sosie »."
        Finir 1
    }
}

function Lire-Reglage([string]$Cle) {
    if (-not (Test-Path -LiteralPath $ConfigApp)) { return "" }
    foreach ($ligne in [IO.File]::ReadAllLines($ConfigApp, [Text.Encoding]::UTF8)) {
        if ($ligne.StartsWith("$Cle=")) { return $ligne.Substring($Cle.Length + 1) }
    }
    return ""
}

function Ecrire-Reglage([string]$Cle, [string]$Valeur) {
    New-Item -ItemType Directory -Force -Path $DossierConfig | Out-Null
    $lignes = @()
    if (Test-Path -LiteralPath $ConfigApp) {
        $lignes = @([IO.File]::ReadAllLines($ConfigApp, [Text.Encoding]::UTF8) | Where-Object { -not $_.StartsWith("$Cle=") })
    }
    $lignes += "$Cle=$Valeur"
    [IO.File]::WriteAllLines($ConfigApp, [string[]]$lignes, $Utf8SansBom)
}

function Lire-Chaine-Toml([string]$Fichier, [string]$Cle) {
    if (-not (Test-Path -LiteralPath $Fichier)) { return "" }
    foreach ($ligne in [IO.File]::ReadAllLines($Fichier, [Text.Encoding]::UTF8)) {
        $m = [regex]::Match($ligne, '^\s*' + [regex]::Escape($Cle) + '\s*=\s*"(.*)"\s*$')
        if ($m.Success) { return [regex]::Unescape($m.Groups[1].Value) }
    }
    return ""
}

function Chemin-Coffre {
    if ($env:SOSIE_COFFRE) { return $env:SOSIE_COFFRE }
    $c = Lire-Chaine-Toml (Join-Path $DossierConfig "config.toml") "coffre"
    if ($c) {
        if ($c.StartsWith("~")) { return $env:USERPROFILE + $c.Substring(1) }
        return $c
    }
    return (Join-Path $env:USERPROFILE "Coffre")
}

function Coffre-Projet([string]$Racine) {
    $c = Lire-Chaine-Toml (Join-Path $Racine "sosie.toml") "coffre"
    if ($c) { return $c }
    return (Join-Path (Chemin-Coffre) (Split-Path -Leaf $Racine))
}

function Lister-Projets {
    $projets = @()
    if (-not $Sosie) { return $projets }
    $lignes = & $Sosie coffre projets 2>$null
    foreach ($l in @($lignes)) {
        $morceaux = ([string]$l).Split("`t")
        if ($morceaux.Count -ge 2 -and $morceaux[0]) {
            $projets += [pscustomobject]@{ Nom = $morceaux[0]; Racine = $morceaux[1] }
        }
    }
    return $projets
}

function Dossier-Projets {
    $d = Lire-Reglage "dossier_projets"
    if ($d -and (Test-Path -LiteralPath $d)) { return $d }
    return (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Projets sosie")
}

function Nettoyer-Nom([string]$Nom) {
    $n = $Nom.Trim()
    $n = [regex]::Replace($n, '\s+', '_')
    $n = [regex]::Replace($n, '[\\/:*?"<>|]', '-')
    $n = $n.TrimStart('.', '~').TrimEnd('.', ' ')
    if ($n -match '^(?i)(con|prn|aux|nul|com[1-9]|lpt[1-9])$') { $n = $n + "_projet" }
    return $n
}

function Chemin-RStudio {
    foreach ($base in @("$env:LOCALAPPDATA\Programs", $env:ProgramFiles, $env:ProgramW6432)) {
        if ($base -and (Test-Path -LiteralPath (Join-Path $base "RStudio\rstudio.exe"))) { return (Join-Path $base "RStudio\rstudio.exe") }
    }
    return $null
}

function RStudio-Installe {
    return [bool](Chemin-RStudio)
}

function Ouvrir-VSCode([string]$Racine) {
    $candidats = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe")
    foreach ($c in $candidats) {
        if (Test-Path -LiteralPath $c) {
            Start-Process -FilePath $c -ArgumentList "`"$Racine`""
            Bien "Projet ouvert dans VS Code : $Racine"
            return
        }
    }
    $code = Get-Command "code.cmd" -ErrorAction SilentlyContinue
    if ($code) {
        Start-Process -FilePath $code.Source -ArgumentList "`"$Racine`"" -WindowStyle Hidden
        Bien "Projet ouvert dans VS Code : $Racine"
        return
    }
    Start-Process -FilePath "explorer.exe" -ArgumentList "`"$Racine`""
    Alerte "VS Code est introuvable : le projet est ouvert dans l'Explorateur."
}

function Reinitialiser-Droits([string]$Chemin) {
    & icacls $Chemin /reset /T /C /Q 2>$null | Out-Null
}

function Transferer([string]$Mode, [string]$Source, [string]$Destination, [string]$Archives) {
    $Source = $Source.TrimEnd('\')
    if (-not (Test-Path -LiteralPath $Source)) {
        Erreur "Introuvable : $Source"
        return $false
    }
    $nom = Split-Path -Leaf $Source
    $cible = Join-Path $Destination $nom
    try {
        if (Test-Path -LiteralPath $cible) {
            New-Item -ItemType Directory -Force -Path $Archives -ErrorAction Stop | Out-Null
            Move-Item -LiteralPath $cible -Destination $Archives -Force -ErrorAction Stop
            Alerte "L'ancienne version de « $nom » est rangée dans le coffre : $Archives"
        }
        if ($Mode -eq "copier") {
            Copy-Item -LiteralPath $Source -Destination $cible -Recurse -Force -ErrorAction Stop
            Bien "Copié dans le coffre : $nom"
            Alerte "L'original est toujours ici : $Source (supprime-le quand tu n'en as plus besoin)."
        } elseif ([IO.Path]::GetPathRoot($Source) -ne [IO.Path]::GetPathRoot($Destination)) {
            Copy-Item -LiteralPath $Source -Destination $cible -Recurse -Force -ErrorAction Stop
            Remove-Item -LiteralPath $Source -Recurse -Force -ErrorAction Stop
            Bien "Déplacé dans le coffre : $nom"
        } else {
            Move-Item -LiteralPath $Source -Destination $Destination -Force -ErrorAction Stop
            Bien "Déplacé dans le coffre : $nom"
        }
    } catch {
        Erreur "« $nom » n'a pas pu être mis dans le coffre : $($_.Exception.Message)"
        return $false
    }
    Reinitialiser-Droits $cible
    return $true
}

function Importer([string]$Mode, [string]$Destination, [string[]]$Fichiers) {
    & $Sosie coffre ouvrir --silencieux
    if ($LASTEXITCODE -ne 0) { return $false }
    $script:CoffreAFermer = $true
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    $archives = Join-Path (Split-Path -Parent $Destination) ("archives\" + (Get-Date -Format "yyyy-MM-dd_HH'h'mmss"))
    $echecs = 0
    foreach ($f in $Fichiers) {
        if (-not (Transferer $Mode $f $Destination $archives)) { $echecs++ }
    }
    if ($echecs -gt 0) {
        Erreur "$echecs élément(s) n'ont pas pu être mis dans le coffre."
        Alerte "Si un fichier est ouvert dans un autre logiciel (Excel…), ferme-le et recommence."
        return $false
    }
    return $true
}

function Fabriquer([string]$Racine) {
    Push-Location -LiteralPath $Racine
    & $Sosie creer
    $code = $LASTEXITCODE
    Pop-Location
    return ($code -eq 0)
}

function Creer-Projet([string]$Nom, [string]$Parent, [switch]$Exemple) {
    $arguments = @("projet", $Nom, "--dossier", $Parent, "--ne-pas-ouvrir")
    if ($Exemple) { $arguments += "--exemple" }
    $couper = $false
    & $Sosie @arguments | ForEach-Object {
        if ([string]$_ -match "tapes suivantes") { $couper = $true }
        if (-not $couper) { Write-Host $_ }
    }
    return ($LASTEXITCODE -eq 0)
}

function Conseils-IA {
    Titre "C'est prêt"
    Write-Host "VS Code s'ouvre sur le projet. Ouvre ton assistant d'IA (Copilot, Claude, Codex…) et demande-lui par exemple :"
    Write-Host "  « Lis donnees/FICHE_SOSIE.md et propose-moi un plan d'analyse. »"
    Write-Host ""
    Write-Host "Quand un script tourne sur le sosie : dans Sosie, page du projet › « Lancer un script… »."
}

function Action-Nouveau($r) {
    Exiger-Sosie
    $nom = [string]$r.nom
    $parent = [string]$r.parent
    $mode = [string]$r.mode
    $fichiers = @($r.fichiers | Where-Object { $_ })
    Titre "Nouveau projet « $nom »"
    try {
        New-Item -ItemType Directory -Force -Path $parent -ErrorAction Stop | Out-Null
    } catch {
        Erreur "Impossible de créer le dossier $parent"
        Finir 1
    }
    if (-not (Creer-Projet $nom $parent)) { Finir 1 }
    $racine = Join-Path $parent $nom
    $destination = Join-Path (Coffre-Projet $racine) "donnees"
    if ($fichiers.Count -eq 0) {
        & $Sosie coffre ouvrir --silencieux
        if ($LASTEXITCODE -ne 0) { Finir 1 }
        Start-Process -FilePath "explorer.exe" -ArgumentList "`"$destination`""
        Titre "Dernière étape"
        Write-Host "Dépose tes vraies données dans la fenêtre de l'Explorateur qui vient de s'ouvrir (c'est le coffre),"
        Write-Host "puis, dans Sosie, « Fabriquer le sosie » : le coffre se refermera alors à clé."
        Finir 0
    }
    Titre "Rangement des vraies données dans le coffre"
    if (-not (Importer $mode $destination $fichiers)) { Finir 1 }
    Titre "Fabrication du sosie"
    if (-not (Fabriquer $racine)) { Finir 1 }
    if (-not $env:SOSIE_INTERFACE) {
        Ouvrir-VSCode $racine
        Conseils-IA
    }
    Finir 0
}

function Action-Ajouter($r) {
    Exiger-Sosie
    $racine = [string]$r.racine
    $fichiers = @($r.fichiers | Where-Object { $_ })
    $destination = Join-Path (Coffre-Projet $racine) "donnees"
    Titre "Ajout de vraies données au projet « $(Split-Path -Leaf $racine) »"
    if (-not (Importer ([string]$r.mode) $destination $fichiers)) { Finir 1 }
    Titre "Fabrication du sosie"
    if (-not (Fabriquer $racine)) { Finir 1 }
    Bien "Sosie à jour : l'IA voit la nouvelle structure dans donnees/."
    Finir 0
}

function Action-Creer($r) {
    Exiger-Sosie
    $racine = [string]$r.racine
    Titre "Fabrication du sosie de « $(Split-Path -Leaf $racine) »"
    if (Fabriquer $racine) { Finir 0 }
    Finir 1
}

function Action-Executer($r) {
    Exiger-Sosie
    $racine = ([string]$r.racine).TrimEnd('\')
    $cible = [string]$r.script
    if ($cible.StartsWith($racine + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $cible = $cible.Substring($racine.Length + 1)
    }
    Push-Location -LiteralPath $racine
    Titre "Exécution de $cible sur les VRAIES données"
    & $Sosie executer $cible
    $code = $LASTEXITCODE
    Titre "Vérification avant de montrer quoi que ce soit à l'IA"
    & $Sosie verifier
    Pop-Location
    Finir $code
}

function Action-Verifier($r) {
    Exiger-Sosie
    $racine = [string]$r.racine
    Push-Location -LiteralPath $racine
    Titre "Vérification des derniers résultats de « $(Split-Path -Leaf $racine) »"
    & $Sosie verifier
    $code = $LASTEXITCODE
    Pop-Location
    Finir $code
}

function Action-Etat($r) {
    Exiger-Sosie
    Push-Location -LiteralPath ([string]$r.racine)
    & $Sosie etat
    $code = $LASTEXITCODE
    Pop-Location
    Finir $code
}

function Action-Seance($r) {
    Exiger-Sosie
    $racine = [string]$r.racine
    $arguments = @("seance", "--ouvrir")
    if ($r.rstudio) { $arguments = @("seance", "--rstudio") }
    if ($env:SOSIE_INTERFACE) {
        Push-Location -LiteralPath $racine
        & $Sosie @($arguments + "--laisser-ouvert")
        $code = $LASTEXITCODE
        Pop-Location
        Finir $code
    }
    $script:CoffreAFermer = $true
    Push-Location -LiteralPath $racine
    & $Sosie @arguments
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { Finir $code }
    Bien "Coffre refermé à clé."
    Start-Sleep -Seconds 2
    Finir 0 -SansAttente
}

function Action-Exemple($r) {
    Exiger-Sosie
    $parent = [string]$r.parent
    $nom = "EXEMPLE_SOSIE"
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    Titre "Projet d'exemple (données entièrement fictives)"
    if (-not (Creer-Projet $nom $parent -Exemple)) { Finir 1 }
    Titre "Fabrication du sosie"
    if (-not (Fabriquer (Join-Path $parent $nom))) { Finir 1 }
    if (-not $env:SOSIE_INTERFACE) {
        Ouvrir-VSCode (Join-Path $parent $nom)
        Conseils-IA
    }
    Finir 0
}

function Telecharger-Version([string]$Dossier) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $ProgressPreference = "SilentlyContinue"
        $zip = Join-Path $Dossier "sosie.zip"
        if (Test-Path -LiteralPath $ArchiveSosie) {
            Copy-Item -LiteralPath $ArchiveSosie -Destination $zip -ErrorAction Stop
        } else {
            Invoke-WebRequest -UseBasicParsing -Uri $ArchiveSosie -OutFile $zip -TimeoutSec 600 -ErrorAction Stop
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $Dossier -Force -ErrorAction Stop
        $trouve = Get-ChildItem -LiteralPath $Dossier -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "windows\Installer Sosie.ps1") } | Select-Object -First 1
        if ($trouve) { return $trouve.FullName }
    } catch {
    }
    return $null
}

function Action-Reparer {
    Titre "Téléchargement de la dernière version de sosie"
    $tmp = Join-Path $env:TEMP ("sosie-installation-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $source = Telecharger-Version $tmp
    if ($source) {
        Bien "Dernière version téléchargée depuis GitHub."
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $source "windows\Installer Sosie.ps1")
        exit $LASTEXITCODE
    }
    Alerte "Téléchargement impossible (Internet coupé ?) : je répare la version déjà installée."
    $depot = Lire-Reglage "depot"
    if ($depot -and (Test-Path -LiteralPath (Join-Path $depot "windows\Installer Sosie.ps1"))) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $depot "windows\Installer Sosie.ps1")
        exit $LASTEXITCODE
    }
    Erreur "Installateur introuvable : télécharge Sosie depuis son site, puis lance son installation."
    Finir 1
}

function Executer-Requete([string]$Chemin) {
    $r = $null
    try {
        $r = [IO.File]::ReadAllText($Chemin, [Text.Encoding]::UTF8) | ConvertFrom-Json
    } catch {
    }
    Remove-Item -LiteralPath $Chemin -Force -ErrorAction SilentlyContinue
    try { $Host.UI.RawUI.WindowTitle = "Sosie" } catch { }
    if (-not $r) {
        Erreur "Demande illisible : relance l'action depuis Sosie."
        Finir 1
    }
    switch ([string]$r.action) {
        "nouveau" { Action-Nouveau $r }
        "ajouter" { Action-Ajouter $r }
        "creer" { Action-Creer $r }
        "executer" { Action-Executer $r }
        "verifier" { Action-Verifier $r }
        "etat" { Action-Etat $r }
        "seance" { Action-Seance $r }
        "exemple" { Action-Exemple $r }
        "reparer" { Action-Reparer }
        "version" {
            if ($Sosie) { & $Sosie --version 2>$null | Select-Object -First 1 | Write-Host } else { Write-Host "absent" }
        }
        default {
            Erreur "Action inconnue : $($r.action)"
            Finir 2
        }
    }
    Finir 0
}

function Lancer($Demande, [switch]$Rouvrir) {
    if ($Rouvrir) { $env:SOSIE_ROUVRIR = "1" }
    $fichier = Join-Path $env:TEMP ("sosie-" + [guid]::NewGuid().ToString("N") + ".json")
    [IO.File]::WriteAllText($fichier, ($Demande | ConvertTo-Json -Depth 5), $Utf8SansBom)
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Requete `"$fichier`""
    Start-Process -FilePath "powershell.exe" -ArgumentList $arguments
}

function Charger-Fenetres {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
}

function Couleur([string]$Hex) {
    return [System.Drawing.ColorTranslator]::FromHtml($Hex)
}

function Nouvelle-Boite([string]$Texte) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Sosie"
    $f.StartPosition = "CenterScreen"
    $f.FormBorderStyle = "FixedDialog"
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.TopMost = $true
    $f.ShowInTaskbar = $true
    $f.BackColor = Couleur "#f7f4fc"
    $f.ForeColor = Couleur "#1e1433"
    $f.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $f.AutoSize = $true
    $f.AutoSizeMode = "GrowAndShrink"
    $f.Padding = New-Object System.Windows.Forms.Padding(22, 14, 22, 18)
    $icone = Join-Path $Ressources "sosie.ico"
    if (Test-Path -LiteralPath $icone) {
        try { $f.Icon = New-Object System.Drawing.Icon($icone) } catch { }
    }
    $pile = New-Object System.Windows.Forms.FlowLayoutPanel
    $pile.FlowDirection = "TopDown"
    $pile.WrapContents = $false
    $pile.AutoSize = $true
    $pile.AutoSizeMode = "GrowAndShrink"
    $f.Controls.Add($pile)
    $entete = New-Object System.Windows.Forms.Panel
    $entete.Size = New-Object System.Drawing.Size(560, 50)
    $entete.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 6)
    $entete.Add_Paint({
        param($emetteur, $evenement)
        $g = $evenement.Graphics
        $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
        $police = New-Object System.Drawing.Font("Georgia", 22)
        $double = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#c9b8f6"))
        $encre = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#1e1433"))
        $g.DrawString("Sosie", $police, $double, 5, 4)
        $g.DrawString("Sosie", $police, $encre, 0, 4)
        $police.Dispose()
        $double.Dispose()
        $encre.Dispose()
    })
    $pile.Controls.Add($entete)
    $etiquette = New-Object System.Windows.Forms.Label
    $etiquette.AutoSize = $true
    $etiquette.MaximumSize = New-Object System.Drawing.Size(560, 0)
    $etiquette.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 12)
    $etiquette.Text = $Texte
    $pile.Controls.Add($etiquette)
    return @{ Fenetre = $f; Pile = $pile }
}

function Ajouter-Boutons($Boite, [string[]]$Boutons, [string]$Defaut, [string]$Annulation) {
    $f = $Boite.Fenetre
    $rang = New-Object System.Windows.Forms.FlowLayoutPanel
    $rang.FlowDirection = "RightToLeft"
    $rang.WrapContents = $false
    $rang.AutoSize = $true
    $rang.AutoSizeMode = "GrowAndShrink"
    $rang.MinimumSize = New-Object System.Drawing.Size(560, 0)
    $rang.Margin = New-Object System.Windows.Forms.Padding(0, 8, 0, 0)
    for ($i = $Boutons.Count - 1; $i -ge 0; $i--) {
        $texte = $Boutons[$i]
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $texte
        $b.Tag = $texte
        $b.AutoSize = $true
        $b.MinimumSize = New-Object System.Drawing.Size(112, 36)
        $b.Padding = New-Object System.Windows.Forms.Padding(10, 2, 10, 2)
        $b.Margin = New-Object System.Windows.Forms.Padding(8, 0, 0, 0)
        $b.FlatStyle = "Flat"
        $b.Cursor = [System.Windows.Forms.Cursors]::Hand
        if ($texte -eq $Defaut) {
            $b.BackColor = Couleur "#6b3fd4"
            $b.ForeColor = [System.Drawing.Color]::White
            $b.FlatAppearance.BorderColor = Couleur "#5631b4"
            $f.AcceptButton = $b
        } else {
            $b.BackColor = [System.Drawing.Color]::White
            $b.ForeColor = Couleur "#1e1433"
            $b.FlatAppearance.BorderColor = Couleur "#d9ccfa"
        }
        if ($texte -eq $Annulation) { $f.CancelButton = $b }
        $b.Add_Click({
            $fenetre = $this.FindForm()
            $fenetre.Tag = $this.Tag
            $fenetre.Close()
        })
        $rang.Controls.Add($b)
    }
    $Boite.Pile.Controls.Add($rang)
}

function Montrer($Boite) {
    $f = $Boite.Fenetre
    $f.Add_Shown({ $this.Activate() })
    if ($script:FermetureAuto) {
        $minuterie = New-Object System.Windows.Forms.Timer
        $minuterie.Interval = 400
        $minuterie.Tag = $f
        $minuterie.Add_Tick({
            $this.Stop()
            $this.Tag.AcceptButton.PerformClick()
        })
        $minuterie.Start()
    }
    [void]$f.ShowDialog()
    return $f.Tag
}

function Choisir-Bouton([string]$Texte, [string[]]$Boutons, [string]$Defaut, [string]$Annulation) {
    $boite = Nouvelle-Boite $Texte
    Ajouter-Boutons $boite $Boutons $Defaut $Annulation
    $reponse = Montrer $boite
    $boite.Fenetre.Dispose()
    return $reponse
}

function Demander-Texte([string]$Texte, [string]$Initial = "") {
    $boite = Nouvelle-Boite $Texte
    $zone = New-Object System.Windows.Forms.TextBox
    $zone.Width = 560
    $zone.Text = $Initial
    $zone.Font = New-Object System.Drawing.Font("Segoe UI", 11)
    $boite.Pile.Controls.Add($zone)
    Ajouter-Boutons $boite @("Annuler", "Continuer") "Continuer" "Annuler"
    $reponse = Montrer $boite
    $valeur = $zone.Text
    $boite.Fenetre.Dispose()
    if ($reponse -eq "Continuer") { return $valeur }
    return $null
}

function Choisir-Dans-Liste([string]$Texte, [string[]]$Elements, [string]$Valider = "Continuer", [string]$Annuler = "Annuler") {
    $boite = Nouvelle-Boite $Texte
    $liste = New-Object System.Windows.Forms.ListBox
    $liste.Font = New-Object System.Drawing.Font("Segoe UI", 11)
    $liste.IntegralHeight = $false
    $liste.Width = 560
    $liste.Height = [Math]::Min($Elements.Count, 13) * 25 + 8
    $liste.BorderStyle = "FixedSingle"
    $liste.Items.AddRange([object[]]$Elements)
    if ($Elements.Count -gt 0) { $liste.SelectedIndex = 0 }
    $liste.Tag = $Valider
    $liste.Add_DoubleClick({
        $fenetre = $this.FindForm()
        $fenetre.Tag = $this.Tag
        $fenetre.Close()
    })
    $boite.Pile.Controls.Add($liste)
    Ajouter-Boutons $boite @($Annuler, $Valider) $Valider $Annuler
    $reponse = Montrer $boite
    $choix = $liste.SelectedItem
    $boite.Fenetre.Dispose()
    if ($reponse -eq $Valider -and $null -ne $choix) { return [string]$choix }
    return $null
}

function Nouveau-Proprietaire {
    $p = New-Object System.Windows.Forms.Form
    $p.TopMost = $true
    $p.ShowInTaskbar = $false
    $p.Opacity = 0
    $p.StartPosition = "CenterScreen"
    $p.Size = New-Object System.Drawing.Size(1, 1)
    $p.Show()
    $p.Activate()
    return $p
}

function Choisir-Fichiers([string]$Titre, [string]$Depart, [switch]$Plusieurs, [string]$Filtre = "Tous les fichiers (*.*)|*.*") {
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Title = $Titre
    $d.Multiselect = [bool]$Plusieurs
    $d.Filter = $Filtre
    if ($Depart -and (Test-Path -LiteralPath $Depart)) { $d.InitialDirectory = $Depart }
    $proprietaire = Nouveau-Proprietaire
    $resultat = $d.ShowDialog($proprietaire)
    $proprietaire.Close()
    if ($resultat -eq [System.Windows.Forms.DialogResult]::OK) { return [string[]]$d.FileNames }
    return [string[]]@()
}

function Choisir-Dossier([string]$Texte) {
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $Texte
    $d.ShowNewFolderButton = $true
    $proprietaire = Nouveau-Proprietaire
    $resultat = $d.ShowDialog($proprietaire)
    $proprietaire.Close()
    if ($resultat -eq [System.Windows.Forms.DialogResult]::OK) { return $d.SelectedPath }
    return $null
}

function Choisir-Projet([string]$Question) {
    $projets = @(Lister-Projets)
    if ($projets.Count -eq 0) {
        Choisir-Bouton "Aucun projet pour l'instant : commence par « Nouveau projet »." @("OK") "OK" "OK" | Out-Null
        return $null
    }
    $noms = [string[]]@($projets | ForEach-Object { $_.Nom })
    $choix = Choisir-Dans-Liste $Question $noms "Choisir" "Annuler"
    if (-not $choix) { return $null }
    foreach ($p in $projets) {
        if ($p.Nom -eq $choix) { return $p.Racine }
    }
    return $null
}

function Choisir-Donnees([string]$Question) {
    $texte = $Question + "`n`nChoisis le ou les fichiers (CSV, Excel, SAS, SPSS, Stata, Parquet, R…) ou le dossier qui les contient. Ils iront dans le coffre, que tu ne montreras jamais à l'IA."
    $b = Choisir-Bouton $texte @("Plus tard", "Un dossier…", "Des fichiers…") "Des fichiers…" "Plus tard"
    if ($b -eq "Un dossier…") {
        $d = Choisir-Dossier "Choisis le dossier de tes vraies données :"
        if ($d) { return [string[]]@($d) }
        return [string[]]@()
    }
    if ($b -eq "Des fichiers…") {
        return (Choisir-Fichiers "Choisis le ou les fichiers de vraies données (Ctrl-clic pour en choisir plusieurs)" "" -Plusieurs)
    }
    return [string[]]@()
}

function Choisir-Mode {
    $texte = "Sosie va DÉPLACER ces données dans le coffre : de vraies données ne doivent exister qu'à un seul endroit, jamais montré à l'IA.`n`nChoisis « Copier » seulement si tu dois garder l'original où il est (pense à le supprimer ensuite)."
    $b = Choisir-Bouton $texte @("Annuler", "Copier", "Déplacer") "Déplacer" "Annuler"
    if ($b -eq "Copier") { return "copier" }
    if ($b -eq "Déplacer") { return "deplacer" }
    return $null
}

function Gui-Nouveau {
    $nom = Demander-Texte "Nom du nouveau projet (par exemple SEMASEARCH) :"
    if ($null -eq $nom) { return }
    $nom = Nettoyer-Nom $nom
    if (-not $nom) {
        Choisir-Bouton "Il faut un nom de projet." @("OK") "OK" "OK" | Out-Null
        return
    }
    $parent = Dossier-Projets
    $texte = "Le dossier de travail du projet sera créé ici :`n`n" + (Join-Path $parent $nom) + "`n`nC'est ce dossier que tu ouvriras dans VS Code pour travailler avec l'IA : il ne contiendra que le sosie (données fictives), tes scripts et les résultats vérifiés. Les vraies données iront dans le coffre."
    $b = Choisir-Bouton $texte @("Annuler", "Autre emplacement…", "Continuer") "Continuer" "Annuler"
    if ($b -eq "Autre emplacement…") {
        $d = Choisir-Dossier "Dans quel dossier créer le projet « $nom » ?"
        if (-not $d) { return }
        $parent = $d.TrimEnd('\')
        Ecrire-Reglage "dossier_projets" $parent
    } elseif ($b -ne "Continuer") {
        return
    }
    $fichiers = [string[]]@(Choisir-Donnees "Où sont les vraies données de « $nom » ?")
    $mode = "deplacer"
    if ($fichiers.Count -gt 0) {
        $mode = Choisir-Mode
        if (-not $mode) { return }
    }
    Lancer @{ action = "nouveau"; nom = $nom; parent = $parent; mode = $mode; fichiers = $fichiers }
}

function Gui-Ajouter {
    $racine = Choisir-Projet "À quel projet ajouter de vraies données ?"
    if (-not $racine) { return }
    $fichiers = [string[]]@(Choisir-Donnees "Quelles vraies données ajouter ?")
    if ($fichiers.Count -eq 0) {
        $donnees = Join-Path (Coffre-Projet $racine) "donnees"
        & $Sosie coffre ouvrir --silencieux
        New-Item -ItemType Directory -Force -Path $donnees | Out-Null
        Start-Process -FilePath "explorer.exe" -ArgumentList "`"$donnees`""
        $b = Choisir-Bouton "Le dossier des vraies données du projet est ouvert dans l'Explorateur (c'est le coffre) : dépose-y tes fichiers, puis clique sur « Refaire le sosie ». Le coffre se refermera ensuite à clé." @("Fermer le coffre", "Refaire le sosie") "Refaire le sosie" "Fermer le coffre"
        if ($b -eq "Refaire le sosie") {
            Lancer @{ action = "creer"; racine = $racine }
        } else {
            & $Sosie coffre fermer --silencieux
        }
        return
    }
    $mode = Choisir-Mode
    if (-not $mode) { return }
    Lancer @{ action = "ajouter"; racine = $racine; mode = $mode; fichiers = $fichiers }
}

function Gui-Script {
    $racine = Choisir-Projet "Dans quel projet est le script à lancer ?"
    if (-not $racine) { return }
    $depart = Join-Path $racine "scripts"
    if (-not (Test-Path -LiteralPath $depart)) { $depart = $racine }
    $filtre = "Scripts (*.R, *.py, *.qmd, *.Rmd, *.ipynb)|*.R;*.py;*.qmd;*.Rmd;*.ipynb|Tous les fichiers (*.*)|*.*"
    $fichiers = @(Choisir-Fichiers "Choisis le script à lancer sur les VRAIES données (R, Python, Quarto…)" $depart -Filtre $filtre)
    if ($fichiers.Count -eq 0) { return }
    Lancer @{ action = "executer"; racine = $racine; script = $fichiers[0] }
}

function Gui-Seance {
    $racine = Choisir-Projet "Sur quel projet travailler avec les vraies données, sans IA ?"
    if (-not $racine) { return }
    $texte = "Sosie va préparer dans le coffre une copie de travail : tes scripts et les vraies données, aux mêmes noms que le sosie. Tu pourras les ouvrir avec RStudio, SPSS, Stata, jamovi, JASP… sans assistant d'IA.`n`nFerme d'abord les outils d'IA (VS Code, ChatGPT…). Quand tu auras fini, reviens dans la fenêtre de Sosie et appuie sur Entrée : le coffre se refermera à clé."
    if (RStudio-Installe) {
        $b = Choisir-Bouton $texte @("Annuler", "Ouvrir le dossier", "Ouvrir dans RStudio") "Ouvrir dans RStudio" "Annuler"
    } else {
        $b = Choisir-Bouton $texte @("Annuler", "Ouvrir le dossier") "Ouvrir le dossier" "Annuler"
    }
    if ($b -eq "Ouvrir dans RStudio") {
        Lancer @{ action = "seance"; racine = $racine; rstudio = $true }
    } elseif ($b -eq "Ouvrir le dossier") {
        Lancer @{ action = "seance"; racine = $racine; rstudio = $false }
    }
}

function Gui-Coffre {
    $racine = Choisir-Projet "Ouvrir le coffre de quel projet ? Ne le montre jamais à une IA."
    if (-not $racine) { return }
    & $Sosie coffre ouvrir --silencieux
    if ($LASTEXITCODE -ne 0) { return }
    $dossier = Coffre-Projet $racine
    Start-Process -FilePath "explorer.exe" -ArgumentList "`"$dossier`""
    Choisir-Bouton "Le coffre du projet est ouvert dans l'Explorateur. Ne le montre jamais à une IA.`n`nQuand tu as fini, clique sur « Fermer le coffre » : il se referme à clé et les programmes lancés avec ton compte, IA comprises, ne peuvent plus le lire." @("Fermer le coffre") "Fermer le coffre" "Fermer le coffre" | Out-Null
    & $Sosie coffre fermer --silencieux
}

function Menu-Principal {
    if (-not $Sosie) {
        $b = Choisir-Bouton "sosie n'est pas encore installé sur ce PC (ou son installation est abîmée).`n`nL'installer maintenant ? Il faut une connexion Internet ; cela prend quelques minutes." @("Plus tard", "Installer") "Installer" "Plus tard"
        if ($b -eq "Installer") { Lancer @{ action = "reparer" } }
        return
    }
    $version = [string](& $Sosie --version 2>$null | Select-Object -First 1)
    $actions = @(
        "Nouveau projet (première base de données)",
        "Ajouter de vraies données à un projet",
        "Refaire le sosie d'un projet",
        "Lancer un script sur les vraies données",
        "Vérifier les derniers résultats",
        "Travailler sur les vraies données, sans IA (RStudio, SPSS, Stata…)",
        "Ouvrir un projet dans VS Code",
        "Ouvrir le coffre d'un projet (vraies données)",
        "État et protection d'un projet",
        "Essayer avec des données d'exemple",
        "Mode d'emploi",
        "Réparer ou mettre à jour sosie"
    )
    $choix = Choisir-Dans-Liste "$version : que veux-tu faire ?" $actions "Continuer" "Quitter"
    if (-not $choix) { return }
    $n = [array]::IndexOf($actions, $choix)
    if ($n -eq 0) { Gui-Nouveau }
    elseif ($n -eq 1) { Gui-Ajouter }
    elseif ($n -eq 2) {
        $racine = Choisir-Projet "Refaire le sosie de quel projet ? Sosie relit les vraies données du coffre."
        if ($racine) { Lancer @{ action = "creer"; racine = $racine } }
    }
    elseif ($n -eq 3) { Gui-Script }
    elseif ($n -eq 4) {
        $racine = Choisir-Projet "Vérifier les derniers résultats de quel projet ?"
        if ($racine) { Lancer @{ action = "verifier"; racine = $racine } }
    }
    elseif ($n -eq 5) { Gui-Seance }
    elseif ($n -eq 6) {
        $racine = Choisir-Projet "Ouvrir quel projet dans VS Code ?"
        if ($racine) { Ouvrir-VSCode $racine | Out-Null }
    }
    elseif ($n -eq 7) { Gui-Coffre }
    elseif ($n -eq 8) {
        $racine = Choisir-Projet "État de quel projet ?"
        if ($racine) { Lancer @{ action = "etat"; racine = $racine } }
    }
    elseif ($n -eq 9) { Lancer @{ action = "exemple"; parent = (Dossier-Projets) } }
    elseif ($n -eq 10) {
        $guide = Join-Path $Ressources "mode-emploi.html"
        if (Test-Path -LiteralPath $guide) { Start-Process -FilePath $guide }
    }
    elseif ($n -eq 11) { Lancer @{ action = "reparer" } }
}

$script:Taches = @{}
$script:Vue = $null
$script:Fenetre = $null
$script:Quitter = $false

function VSCode-Installe {
    foreach ($c in @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe")) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $true }
    }
    return [bool](Get-Command "code.cmd" -ErrorAction SilentlyContinue)
}

function Etat-Interface {
    $json = ""
    if ($Sosie) {
        try { $json = ([string]::Join("`n", @(& $Sosie coffre projets --json 2>$null))).Trim() } catch { $json = "" }
    }
    if (-not $json.StartsWith("{")) {
        $version = "absent"
        if ($Sosie) { $version = ([string](& $Sosie --version 2>$null | Select-Object -First 1)) -replace '^sosie ', '' }
        $coffre = Chemin-Coffre
        $json = @{ version = $version; coffre = @{ chemin = $coffre; existe = (Test-Path -LiteralPath $coffre); ferme = $false }; projets = @() } | ConvertTo-Json -Depth 6 -Compress
    }
    $extra = @{ plateforme = "windows"; rstudio = (RStudio-Installe); vscode = (VSCode-Installe); dossier_projets = (Dossier-Projets); dossier_memorise = [bool](Lire-Reglage "dossier_projets") } | ConvertTo-Json -Compress
    return $extra.Substring(0, $extra.Length - 1) + "," + $json.Substring(1)
}

function Demande-Depuis-Liste($Liste) {
    $l = @($Liste | ForEach-Object { [string]$_ })
    switch ($l[0]) {
        "nouveau" { return @{ action = "nouveau"; nom = $l[1]; parent = $l[2]; mode = $l[3]; fichiers = @($l | Select-Object -Skip 4) } }
        "ajouter" { return @{ action = "ajouter"; racine = $l[1]; mode = $l[2]; fichiers = @($l | Select-Object -Skip 3) } }
        "executer" { return @{ action = "executer"; racine = $l[1]; script = $l[2] } }
        "seance" { return @{ action = "seance"; racine = $l[1]; rstudio = ($l[2] -eq "rstudio") } }
        "exemple" { return @{ action = "exemple"; parent = $l[1] } }
        default { return @{ action = $l[0]; racine = $(if ($l.Count -gt 1) { $l[1] } else { "" }) } }
    }
}

function Demarrer-Tache($Liste) {
    $dossier = Join-Path $env:TEMP ("sosie-tache-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $dossier | Out-Null
    $journal = Join-Path $dossier "journal.txt"
    $requete = Join-Path $dossier "demande.json"
    [IO.File]::WriteAllText($requete, ((Demande-Depuis-Liste $Liste) | ConvertTo-Json -Depth 5), $Utf8SansBom)
    [IO.File]::WriteAllText($journal, "", $Utf8SansBom)
    $powershell = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = Join-Path $env:SystemRoot "System32\cmd.exe"
    $info.Arguments = "/d /s /c `"`"$powershell`" -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Requete `"$requete`" > `"$journal`" 2>&1`""
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.EnvironmentVariables["SOSIE_INTERFACE"] = "1"
    $processus = [System.Diagnostics.Process]::Start($info)
    $script:Taches[$dossier] = @{ Processus = $processus; Journal = $journal }
    return $dossier
}

function Suivre-Tache([string]$Cle, [long]$Depuis) {
    $t = $script:Taches[$Cle]
    if (-not $t) { throw "Action introuvable." }
    $fini = $t.Processus.HasExited
    $octets = [byte[]]@()
    $flux = [IO.File]::Open($t.Journal, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $reste = $flux.Length - $Depuis
        if ($reste -gt 0) {
            $flux.Seek($Depuis, [IO.SeekOrigin]::Begin) | Out-Null
            $octets = New-Object byte[] ([int]$reste)
            $total = 0
            while ($total -lt $reste) {
                $n = $flux.Read($octets, $total, [int]($reste - $total))
                if ($n -le 0) { break }
                $total += $n
            }
            if ($total -eq 0) { $octets = [byte[]]@() }
            elseif ($total -lt $reste) { $octets = [byte[]]($octets[0..($total - 1)]) }
        }
    } finally {
        $flux.Close()
    }
    $utile = $octets.Length
    if (-not $fini -and $utile -gt 0) { $utile = [Array]::LastIndexOf($octets, [byte]10) + 1 }
    $texte = ""
    if ($utile -gt 0) { $texte = $Utf8SansBom.GetString($octets, 0, $utile) }
    $code = $null
    if ($fini) { $code = $t.Processus.ExitCode }
    return @{ texte = $texte; position = $Depuis + $utile; fini = $fini; code = $code }
}

function Tache-En-Cours {
    foreach ($t in $script:Taches.Values) {
        if (-not $t.Processus.HasExited) { return $true }
    }
    return $false
}

function Chemin-Complet([string]$Chemin) {
    return ([IO.Path]::GetFullPath($Chemin).TrimEnd('\') + '\')
}

function Commande-Interface($Liste) {
    $l = @($Liste | ForEach-Object { [string]$_ })
    $valeur = $(if ($l.Count -gt 1) { $l[1] } else { "" })
    $retour = ""
    switch ($l[0]) {
        "ouvrir-vscode" { Ouvrir-VSCode $valeur | Out-Null }
        "montrer" {
            if (-not (Test-Path -LiteralPath $valeur)) { throw "Introuvable : $valeur" }
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$valeur`""
        }
        "montrer-resultats" {
            $d = Join-Path $valeur "resultats_verifies"
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$d`""
        }
        "mode-emploi" {
            $guide = Join-Path $Ressources "mode-emploi.html"
            if (Test-Path -LiteralPath $guide) { Start-Process -FilePath $guide }
        }
        "fermer-coffre" { if ($Sosie) { & $Sosie coffre fermer --silencieux | Out-Null } }
        "memoriser-dossier" { Ecrire-Reglage "dossier_projets" $valeur }
        "ouvrir-donnees" {
            Exiger-Sosie-Interface
            & $Sosie coffre ouvrir --silencieux | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Le coffre n'a pas pu être ouvert." }
            $d = Join-Path (Coffre-Projet $valeur) "donnees"
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$d`""
        }
        "ouvrir-resultats-reels" {
            Exiger-Sosie-Interface
            & $Sosie coffre ouvrir --silencieux | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Le coffre n'a pas pu être ouvert." }
            $derniere = Get-ChildItem -LiteralPath (Join-Path (Coffre-Projet $valeur) "executions") -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
            if (-not $derniere) { throw "Aucun lancement pour l'instant." }
            $cible = Join-Path $derniere.FullName "resultats"
            if (-not (Test-Path -LiteralPath $cible)) { $cible = $derniere.FullName }
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$cible`""
        }
        "ouvrir-rstudio" {
            $rstudio = Chemin-RStudio
            if (-not $rstudio) { throw "RStudio est introuvable." }
            $rproj = Get-ChildItem -LiteralPath $valeur -Filter "*.Rproj" -File -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -First 1
            if ($rproj) { $rproj = $rproj.FullName } else {
                $rproj = Join-Path $valeur ((Split-Path -Leaf $valeur) + ".Rproj")
                [IO.File]::WriteAllText($rproj, "Version: 1.0`r`n`r`nRestoreWorkspace: No`r`nSaveWorkspace: No`r`nAlwaysSaveHistory: No`r`n`r`nEnableCodeIndexing: Yes`r`nUseSpacesForTab: Yes`r`nNumSpacesForTab: 2`r`nEncoding: UTF-8`r`n", $Utf8SansBom)
            }
            Start-Process -FilePath $rstudio -ArgumentList "`"$rproj`""
        }
        "exporter-donnees" {
            Exiger-Sosie-Interface
            $destination = $(if ($l.Count -gt 2) { $l[2] } else { "" })
            if (-not $destination -or -not (Test-Path -LiteralPath $destination -PathType Container)) { throw "Dossier introuvable : $destination" }
            $complet = Chemin-Complet $destination
            if ($complet.StartsWith((Chemin-Complet $valeur), [StringComparison]::OrdinalIgnoreCase)) { throw "Choisis un dossier hors du projet : l'IA lit tout ce qui s'y trouve." }
            if ($complet.StartsWith((Chemin-Complet (Chemin-Coffre)), [StringComparison]::OrdinalIgnoreCase)) { throw "Choisis un dossier hors du coffre." }
            & $Sosie coffre ouvrir --silencieux | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Le coffre n'a pas pu être ouvert." }
            $cible = Join-Path $destination ((Split-Path -Leaf $valeur) + " - vraies données")
            try {
                $source = Join-Path (Coffre-Projet $valeur) "donnees"
                if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw "Ce projet n'a pas encore de vraies données au coffre." }
                if (Test-Path -LiteralPath $cible) { $cible = $cible + " " + (Get-Date -Format "yyyy-MM-dd_HH'h'mmss") }
                [IO.Directory]::CreateDirectory($cible) | Out-Null
                Get-ChildItem -LiteralPath $source -Force | Where-Object { -not $_.Name.StartsWith(".") } | ForEach-Object {
                    Copy-Item -LiteralPath $_.FullName -Destination $cible -Recurse -Force -ErrorAction Stop
                }
            } finally {
                & $Sosie coffre fermer --silencieux | Out-Null
            }
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$cible`""
            $retour = $cible
        }
        "ouvrir-coffre" {
            Exiger-Sosie-Interface
            & $Sosie coffre ouvrir --silencieux | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Le coffre n'a pas pu être ouvert." }
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$(Coffre-Projet $valeur)`""
        }
        default { throw "Action inconnue : $($l[0])" }
    }
    return $retour
}

function Exiger-Sosie-Interface {
    if (-not $Sosie) { throw "sosie n'est pas installé : Réglages › Réparer ou mettre à jour Sosie." }
}

function Repondre($Numero, [bool]$Reussi, $Valeur, [string]$Message) {
    $json = @{ numero = $Numero; ok = $Reussi; valeur = $Valeur; erreur = $Message } | ConvertTo-Json -Depth 8 -Compress
    $script:Vue.CoreWebView2.PostWebMessageAsJson($json)
}

function Traiter-Interface($m) {
    $quoi = [string]$m.quoi
    switch ($quoi) {
        "etat" { return (Etat-Interface) }
        "commande" { return (Commande-Interface $m.liste) }
        "tache" { return (Demarrer-Tache $m.liste) }
        "suivre" { return (Suivre-Tache ([string]$m.tache) ([long]$m.position)) }
        "choisir-fichiers" {
            $depart = [string]$m.depart
            if ($m.multiple) { return ,[string[]]@(Choisir-Fichiers ([string]$m.invite) $depart -Plusieurs) }
            return ,[string[]]@(Choisir-Fichiers ([string]$m.invite) $depart)
        }
        "choisir-dossier" {
            $d = Choisir-Dossier ([string]$m.invite)
            if ($d) { return [string]$d }
            return ""
        }
        "terminal" {
            $liste = @($m.liste | ForEach-Object { [string]$_ })
            Lancer (Demande-Depuis-Liste $liste) -Rouvrir:([bool]$m.rouvrir)
            $script:Quitter = $true
            return ""
        }
        "pret" {
            if (Test-Path -LiteralPath (Join-Path $DossierConfig "essai-interface")) { return "essai" }
            return ""
        }
        "resultat-essai" {
            [IO.File]::WriteAllText((Join-Path $DossierConfig "essai-interface-resultat.txt"), [string]$m.texte + "`r`n", $Utf8SansBom)
            return ""
        }
        default { throw "Demande inconnue : $quoi" }
    }
}

function Message-Interface([string]$Json) {
    $m = $null
    try { $m = $Json | ConvertFrom-Json } catch { return }
    $script:Quitter = $false
    try {
        $valeur = Traiter-Interface $m
        Repondre $m.numero $true $valeur ""
    } catch {
        Repondre $m.numero $false $null ([string]$_.Exception.Message)
    }
    if ($script:Quitter) { $script:Fenetre.Close() }
}

function Charger-WebView2 {
    $dossier = Join-Path $Ressources "webview2"
    $core = Join-Path $dossier "Microsoft.Web.WebView2.Core.dll"
    $winforms = Join-Path $dossier "Microsoft.Web.WebView2.WinForms.dll"
    if (-not (Test-Path -LiteralPath $core) -or -not (Test-Path -LiteralPath $winforms)) { return $false }
    $architecture = "win-x86"
    if ([Environment]::Is64BitProcess) {
        $architecture = "win-x64"
        if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { $architecture = "win-arm64" }
    }
    try {
        Add-Type -LiteralPath $core
        Add-Type -LiteralPath $winforms
        [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::SetLoaderDllFolderPath((Join-Path $dossier "runtimes\$architecture\native"))
        $version = [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::GetAvailableBrowserVersionString()
        return [bool]$version
    } catch {
        return $false
    }
}

function Preparer-Ecran {
    $script:Echelle = 1.0
    try {
        if (-not ("Sosie.Ecran" -as [type])) {
            Add-Type -Namespace Sosie -Name Ecran -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr contexte);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr fenetre, int attribut, ref int valeur, int taille);
'@
        }
        $fait = $false
        try { $fait = [Sosie.Ecran]::SetProcessDpiAwarenessContext([IntPtr](-2)) } catch { }
        if (-not $fait) { [Sosie.Ecran]::SetProcessDPIAware() | Out-Null }
        $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
        $script:Echelle = [Math]::Max(1.0, $g.DpiX / 96.0)
        $g.Dispose()
    } catch { }
}

function Colorer-Barre($Fenetre) {
    try {
        foreach ($paire in @(@(20, 1), @(35, 0x0058182E), @(36, 0x00FFFFFF), @(34, 0x0058182E))) {
            $valeur = [int]$paire[1]
            [Sosie.Ecran]::DwmSetWindowAttribute($Fenetre.Handle, [int]$paire[0], [ref]$valeur, 4) | Out-Null
        }
    } catch { }
}

function Interface-Fenetre {
    if (-not (Test-Path -LiteralPath (Join-Path $Ressources "interface\index.html"))) { return $false }
    if (-not (Charger-WebView2)) { return $false }
    $script:Echec = $false
    Preparer-Ecran
    $e = $script:Echelle
    $zone = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $largeur = [int][Math]::Min(1120 * $e, $zone.Width - 40 * $e)
    $hauteur = [int][Math]::Min(740 * $e, $zone.Height - 60 * $e)
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Sosie"
    $f.StartPosition = "CenterScreen"
    $f.ClientSize = New-Object System.Drawing.Size($largeur, $hauteur)
    $f.MinimumSize = New-Object System.Drawing.Size([int][Math]::Min(920 * $e, $largeur), [int][Math]::Min(640 * $e, $hauteur))
    $f.BackColor = Couleur "#2e1858"
    $f.add_Load({ Colorer-Barre $script:Fenetre })
    $icone = Join-Path $Ressources "sosie.ico"
    if (Test-Path -LiteralPath $icone) {
        try { $f.Icon = New-Object System.Drawing.Icon($icone) } catch { }
    }
    $vue = New-Object Microsoft.Web.WebView2.WinForms.WebView2
    $vue.Dock = "Fill"
    try { $vue.DefaultBackgroundColor = Couleur "#2e1858" } catch { }
    $proprietes = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
    $proprietes.UserDataFolder = Join-Path $env:LOCALAPPDATA "Sosie\webview2-donnees"
    $vue.CreationProperties = $proprietes
    $f.Controls.Add($vue)
    $script:Vue = $vue
    $script:Fenetre = $f
    $vue.add_CoreWebView2InitializationCompleted({
        param($expediteur, $e)
        if (-not $e.IsSuccess) {
            $script:Echec = $true
            $script:Fenetre.Close()
            return
        }
        $c = $script:Vue.CoreWebView2
        $c.Settings.AreDevToolsEnabled = $false
        $c.Settings.IsStatusBarEnabled = $false
        $c.Settings.AreDefaultContextMenusEnabled = $false
        $c.Settings.IsZoomControlEnabled = $false
        try { $c.Settings.AreBrowserAcceleratorKeysEnabled = $false } catch { }
        $c.SetVirtualHostNameToFolderMapping("sosie.local", (Join-Path $Ressources "interface"), [Microsoft.Web.WebView2.Core.CoreWebView2HostResourceAccessKind]::Allow)
        $c.add_WebMessageReceived({
            param($s, $m)
            Message-Interface $m.WebMessageAsJson
        })
        $c.add_NewWindowRequested({
            param($s, $a)
            $a.Handled = $true
        })
        $c.Navigate("https://sosie.local/index.html")
    })
    $f.add_Shown({ $script:Vue.EnsureCoreWebView2Async($null) | Out-Null })
    $f.add_FormClosing({
        param($s, $e)
        if ($script:Echec -or $script:Quitter) { return }
        if (Tache-En-Cours) {
            $r = [System.Windows.Forms.MessageBox]::Show($script:Fenetre, "Une action de Sosie est en cours. Si tu quittes maintenant, elle continue sans que tu puisses la suivre.", "Sosie", "OKCancel", "Warning")
            if ($r -ne [System.Windows.Forms.DialogResult]::OK) {
                $e.Cancel = $true
                return
            }
        }
        if ($Sosie) { & $Sosie coffre fermer --silencieux | Out-Null }
    })
    [System.Windows.Forms.Application]::Run($f)
    return (-not $script:Echec)
}

if ($Requete) {
    Executer-Requete $Requete
    exit 0
}

if ($Action) {
    switch ($Action) {
        "version" {
            if ($Sosie) { & $Sosie --version 2>$null | Select-Object -First 1 } else { Write-Output "absent" }
        }
        "lister" {
            foreach ($p in @(Lister-Projets)) { Write-Output ("{0}`t{1}" -f $p.Nom, $p.Racine) }
        }
        "dossier-projets" { Write-Output (Dossier-Projets) }
        "nettoyer-nom" { Write-Output (Nettoyer-Nom $Valeur) }
        "coffre-projet" { Write-Output (Coffre-Projet $Valeur) }
        "essai-fenetres" {
            Charger-Fenetres
            $script:FermetureAuto = $true
            $r1 = Choisir-Bouton "Essai des fenêtres de Sosie" @("Annuler", "Copier", "Déplacer") "Déplacer" "Annuler"
            $r2 = Demander-Texte "Nom du nouveau projet :" "ESSAI"
            $r3 = Choisir-Dans-Liste "Que veux-tu faire ?" @("Nouveau projet", "Mode d'emploi") "Continuer" "Quitter"
            Write-Output "$r1|$r2|$r3"
        }
        "telecharger" {
            $d = Join-Path $env:TEMP ("sosie-telechargement-" + [guid]::NewGuid().ToString("N"))
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            $source = Telecharger-Version $d
            if ($source) { Write-Output $source } else { exit 1 }
        }
        default {
            Write-Error "Action inconnue : $Action"
            exit 2
        }
    }
    exit 0
}

Charger-Fenetres
if (-not (Interface-Fenetre)) {
    Menu-Principal
}
