#!/bin/bash
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/Library/Frameworks/R.framework/Resources/bin:/usr/bin:/bin:/usr/sbin:/sbin"
case "${LANG:-}" in
  *UTF-8*|*utf-8*|*UTF8*|*utf8*) ;;
  *) export LANG="fr_FR.UTF-8" ;;
esac
RESSOURCES="$(cd "$(dirname "$0")" && pwd)"
SOSIE="$HOME/.local/bin/sosie"
if [ ! -x "$SOSIE" ]; then
  SOSIE="$(command -v sosie 2>/dev/null || true)"
fi
CONFIG_APP="${XDG_CONFIG_HOME:-$HOME/.config}/sosie/application.txt"
ARCHIVE_SOSIE="${SOSIE_ARCHIVE:-https://github.com/baptistemazas-nutrition/sosie/archive/refs/heads/main.zip}"
COFFRE_A_FERMER=0

titre() { printf '\n\033[1m%s\033[0m\n\n' "$*"; }
bien() { printf '\033[32m✓\033[0m %s\n' "$*"; }
alerte() { printf '\033[33m⚠\033[0m  %s\n' "$*"; }
erreur() { printf '\033[31m✗\033[0m %s\n' "$*"; }

finir() {
  if [ "$COFFRE_A_FERMER" = 1 ]; then
    "$SOSIE" coffre fermer --silencieux
  fi
  if [ -n "${SOSIE_INTERFACE:-}" ]; then
    exit "${1:-0}"
  fi
  echo
  printf 'Appuie sur Entrée pour fermer cette fenêtre. '
  read -r _
  exit "${1:-0}"
}

exiger_sosie() {
  if [ -z "$SOSIE" ] || [ ! -x "$SOSIE" ]; then
    erreur "sosie n'est pas installé. Ouvre Sosie, puis Réglages › « Réparer ou mettre à jour Sosie »."
    finir 1
  fi
}

coffre() {
  local f="${XDG_CONFIG_HOME:-$HOME/.config}/sosie/config.toml"
  local c=""
  if [ -f "$f" ]; then
    c="$(sed -n 's/^coffre *= *"\(.*\)" *$/\1/p' "$f" | head -n 1)"
  fi
  if [ -z "$c" ]; then
    c="$HOME/Coffre"
  fi
  case "$c" in
    "~"*) c="$HOME${c#\~}" ;;
  esac
  printf '%s\n' "$c"
}

coffre_projet() {
  local c=""
  if [ -f "$1/sosie.toml" ]; then
    c="$(sed -n 's/^coffre *= *"\(.*\)" *$/\1/p' "$1/sosie.toml" | head -n 1)"
  fi
  if [ -z "$c" ]; then
    c="$(coffre)/$(basename "$1")"
  fi
  printf '%s\n' "$c"
}

lister() {
  if [ -n "$SOSIE" ] && [ -x "$SOSIE" ] && [ -d "$(coffre)" ]; then
    "$SOSIE" coffre projets 2>/dev/null || true
  fi
}

ouvrir_coffre() {
  exiger_sosie
  "$SOSIE" coffre ouvrir --silencieux
}

lire_reglage() {
  if [ -f "$CONFIG_APP" ]; then
    sed -n "s/^$1=//p" "$CONFIG_APP" | head -n 1
  fi
}

ecrire_reglage() {
  mkdir -p "$(dirname "$CONFIG_APP")"
  touch "$CONFIG_APP"
  grep -v "^$1=" "$CONFIG_APP" > "$CONFIG_APP.tmp"
  printf '%s=%s\n' "$1" "$2" >> "$CONFIG_APP.tmp"
  mv "$CONFIG_APP.tmp" "$CONFIG_APP"
}

dossier_projets() {
  local d
  d="$(lire_reglage dossier_projets)"
  if [ -z "$d" ] || [ ! -d "$d" ]; then
    d="$HOME/Documents/Projets sosie"
  fi
  printf '%s\n' "$d"
}

chaine_json() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\t'/\\t}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/}"
  printf '"%s"' "$s"
}

booleen() {
  if "$@"; then echo true; else echo false; fi
}

vscode_installe() {
  [ -d "/Applications/Visual Studio Code.app" ] || [ -d "$HOME/Applications/Visual Studio Code.app" ]
}

etat_interface() {
  local sosie_json='{"version":"absent","coffre":{"chemin":"","existe":false,"ferme":false},"projets":[]}' memorise=false
  if [ -n "$SOSIE" ] && [ -x "$SOSIE" ]; then
    sosie_json="$("$SOSIE" coffre projets --json 2>/dev/null)" || sosie_json=""
    case "$sosie_json" in
      "{"*) ;;
      *) sosie_json="{\"version\":$(chaine_json "$("$SOSIE" --version 2>/dev/null | sed -n 's/^sosie //p' | head -n 1)"),\"coffre\":{\"chemin\":$(chaine_json "$(coffre)"),\"existe\":$(booleen test -d "$(coffre)"),\"ferme\":false},\"projets\":[]}" ;;
    esac
  fi
  if [ -n "$(lire_reglage dossier_projets)" ]; then memorise=true; fi
  printf '{"plateforme":"mac","rstudio":%s,"vscode":%s,"dossier_projets":%s,"dossier_memorise":%s,%s\n' \
    "$(booleen test "$(rstudio_installe)" = oui)" "$(booleen vscode_installe)" "$(chaine_json "$(dossier_projets)")" "$memorise" "${sosie_json#\{}"
}

etat_coffre() {
  local c
  c="$(coffre)"
  if [ ! -d "$c" ]; then
    echo absent
  elif [ "$(stat -f %Lp "$c" 2>/dev/null)" = "0" ]; then
    echo ferme
  else
    echo ouvert
  fi
}

montrer() {
  if [ -d "$1" ]; then
    open "$1"
  else
    echo "Introuvable : $1" >&2
    return 1
  fi
}

montrer_resultats() {
  local d="$1/resultats_verifies"
  if [ ! -d "$d" ]; then
    mkdir -p "$d" || return 1
  fi
  open "$d"
}

ouvrir_resultats_reels() {
  local d
  ouvrir_coffre || return 1
  d="$(find "$(coffre_projet "$1")/executions" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -n 1)"
  if [ -z "$d" ]; then
    echo "Aucun lancement pour l'instant." >&2
    return 1
  fi
  if [ -d "$d/resultats" ]; then
    open "$d/resultats"
  else
    open "$d"
  fi
}

ouvrir_rstudio() {
  local racine="$1" rproj
  [ "$(rstudio_installe)" = oui ] || { echo "RStudio est introuvable." >&2; return 1; }
  rproj="$(find "$racine" -maxdepth 1 -name '*.Rproj' 2>/dev/null | sort | head -n 1)"
  if [ -z "$rproj" ]; then
    rproj="$racine/$(basename "$racine").Rproj"
    printf 'Version: 1.0\n\nRestoreWorkspace: No\nSaveWorkspace: No\nAlwaysSaveHistory: No\n\nEnableCodeIndexing: Yes\nUseSpacesForTab: Yes\nNumSpacesForTab: 2\nEncoding: UTF-8\n' > "$rproj" || return 1
  fi
  open -a RStudio "$rproj"
}

chemin_reel() {
  (cd "$1" 2>/dev/null && pwd -P)
}

exporter_donnees() {
  local racine="$1" destination source cible e code=0 coffre_reel
  destination="$(chemin_reel "$2")"
  if [ -z "$destination" ]; then
    echo "Dossier introuvable : $2" >&2
    return 1
  fi
  case "$destination/" in
    "$(chemin_reel "$racine")/"*)
      echo "Choisis un dossier hors du projet : l'IA lit tout ce qui s'y trouve." >&2
      return 1 ;;
  esac
  coffre_reel="$(chemin_reel "$(dirname "$(coffre)")")/$(basename "$(coffre)")"
  case "$destination/" in
    "$coffre_reel/"*)
      echo "Choisis un dossier hors du coffre." >&2
      return 1 ;;
  esac
  ouvrir_coffre || return 1
  source="$(coffre_projet "$racine")/donnees"
  if [ ! -d "$source" ]; then
    "$SOSIE" coffre fermer --silencieux
    echo "Ce projet n'a pas encore de vraies données au coffre." >&2
    return 1
  fi
  cible="$destination/$(basename "$racine") - vraies données"
  if [ -e "$cible" ]; then
    cible="$cible $(date +%Y-%m-%d_%Hh%M%S)"
  fi
  mkdir -p "$cible" || code=1
  if [ "$code" = 0 ]; then
    for e in "$source"/*; do
      [ -e "$e" ] || continue
      ditto "$e" "$cible/$(basename "$e")" || code=1
    done
  fi
  "$SOSIE" coffre fermer --silencieux
  if [ "$code" != 0 ]; then
    echo "La copie n'a pas pu être faite." >&2
    return 1
  fi
  open "$cible"
  printf '%s\n' "$cible"
}

spotlight_ouvrir() {
  exiger_sosie
  "$SOSIE" coffre ouvrir --silencieux || return 1
  open "x-apple.systempreferences:com.apple.Spotlight-Settings.extension"
}

memoriser_dossier() {
  ecrire_reglage dossier_projets "$1"
}

nettoyer_nom() {
  printf '%s' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[[:space:]][[:space:]]*/_/g' -e 's#[/:\\]#-#g' -e 's/^[.~]*//'
}

ouvrir_vscode() {
  if open -b com.microsoft.VSCode "$1" 2>/dev/null; then
    bien "Projet ouvert dans VS Code : $1"
  else
    open "$1"
    alerte "VS Code est introuvable : le projet est ouvert dans le Finder."
  fi
}

transferer() {
  local mode="$1" src="${2%/}" dest="$3" archives="$4" nom
  nom="$(basename "$src")"
  if [ ! -e "$src" ]; then
    erreur "Introuvable : $src"
    return 1
  fi
  if [ -e "$dest/$nom" ]; then
    mkdir -p "$archives" || return 1
    mv "$dest/$nom" "$archives/" || return 1
    alerte "L'ancienne version de « $nom » est rangée dans le coffre : $archives"
  fi
  if [ "$mode" = "copier" ]; then
    ditto "$src" "$dest/$nom" || return 1
    bien "Copié dans le coffre : $nom"
    alerte "L'original est toujours ici : $src (supprime-le quand tu n'en as plus besoin)."
  else
    mv "$src" "$dest/" || return 1
    bien "Déplacé dans le coffre : $nom"
  fi
  return 0
}

importer() {
  local mode="$1" dest="$2" archives echecs=0 src
  shift 2
  archives="$(dirname "$dest")/archives/$(date +%Y-%m-%d_%Hh%M%S)"
  "$SOSIE" coffre ouvrir --silencieux || return 1
  COFFRE_A_FERMER=1
  mkdir -p "$dest" || return 1
  for src in "$@"; do
    transferer "$mode" "$src" "$dest" "$archives" || echecs=$((echecs + 1))
  done
  if [ "$echecs" -gt 0 ]; then
    erreur "$echecs élément(s) n'ont pas pu être mis dans le coffre."
    alerte "Si macOS a refusé l'accès : Réglages Système > Confidentialité et sécurité > Fichiers et dossiers > Terminal."
    return 1
  fi
  return 0
}

fabriquer() {
  cd "$1" || return 1
  "$SOSIE" creer
}

creer_projet() {
  "$SOSIE" projet "$@" 2>&1 | sed '/Étapes suivantes/,$d'
  return "${PIPESTATUS[0]}"
}

conseils_ia() {
  titre "C'est prêt"
  echo "VS Code s'ouvre sur le projet. Ouvre ton assistant d'IA (Claude Code, Copilot…) et demande-lui par exemple :"
  echo "  « Lis donnees/FICHE_SOSIE.md et propose-moi un plan d'analyse. »"
  echo
  echo "Quand un script tourne sur le sosie : dans Sosie, page du projet › « Lancer un script… »."
}

action_nouveau() {
  exiger_sosie
  local nom="$1" parent="$2" mode="$3" racine dest
  shift 3
  titre "Nouveau projet « $nom »"
  mkdir -p "$parent" || { erreur "Impossible de créer le dossier $parent"; finir 1; }
  creer_projet "$nom" --dossier "$parent" --ne-pas-ouvrir || finir 1
  racine="$parent/$nom"
  dest="$(coffre_projet "$racine")/donnees"
  if [ "$#" -eq 0 ]; then
    "$SOSIE" coffre ouvrir --silencieux || finir 1
    open "$dest"
    titre "Dernière étape"
    echo "Dépose tes vraies données dans la fenêtre du Finder qui vient de s'ouvrir (c'est le coffre),"
    echo "puis, dans Sosie, « Fabriquer le sosie » : le coffre se refermera alors à clé."
    finir 0
  fi
  titre "Rangement des vraies données dans le coffre"
  importer "$mode" "$dest" "$@" || finir 1
  titre "Fabrication du sosie"
  fabriquer "$racine" || finir 1
  if [ -z "${SOSIE_INTERFACE:-}" ]; then
    ouvrir_vscode "$racine"
    conseils_ia
  fi
  finir 0
}

action_ajouter() {
  exiger_sosie
  local racine="$1" mode="$2" dest
  shift 2
  dest="$(coffre_projet "$racine")/donnees"
  titre "Ajout de vraies données au projet « $(basename "$racine") »"
  importer "$mode" "$dest" "$@" || finir 1
  titre "Fabrication du sosie"
  fabriquer "$racine" || finir 1
  bien "Sosie à jour : l'IA voit la nouvelle structure dans donnees/."
  finir 0
}

action_creer() {
  exiger_sosie
  titre "Fabrication du sosie de « $(basename "$1") »"
  fabriquer "$1"
  finir $?
}

action_executer() {
  exiger_sosie
  local racine="$1" script="$2" cible code
  cd "$racine" || finir 1
  cible="$script"
  case "$script" in
    "$racine"/*) cible="${script#"$racine"/}" ;;
  esac
  titre "Exécution de $cible sur les VRAIES données"
  "$SOSIE" executer "$cible"
  code=$?
  titre "Vérification avant de montrer quoi que ce soit à l'IA"
  "$SOSIE" verifier
  finir "$code"
}

action_verifier() {
  exiger_sosie
  cd "$1" || finir 1
  titre "Vérification des derniers résultats de « $(basename "$1") »"
  "$SOSIE" verifier
  finir $?
}

action_seance() {
  exiger_sosie
  local racine="$1" outil="$2" code
  cd "$racine" || finir 1
  titre "Séance sur les vraies données de « $(basename "$racine") », sans IA"
  if [ -n "${SOSIE_INTERFACE:-}" ]; then
    if [ "$outil" = "rstudio" ]; then
      "$SOSIE" seance --rstudio --laisser-ouvert
    else
      "$SOSIE" seance --ouvrir --laisser-ouvert
    fi
    finir $?
  fi
  COFFRE_A_FERMER=1
  if [ "$outil" = "rstudio" ]; then
    "$SOSIE" seance --rstudio
  else
    "$SOSIE" seance --ouvrir
  fi
  code=$?
  if [ "$code" = 0 ]; then bien "Coffre refermé à clé."; fi
  finir "$code"
}

action_spotlight() {
  exiger_sosie
  titre "Exclure le coffre de la recherche Spotlight (à faire une fois)"
  "$SOSIE" coffre ouvrir --silencieux || finir 1
  COFFRE_A_FERMER=1
  open "x-apple.systempreferences:com.apple.Spotlight-Settings.extension"
  echo "macOS ne peut pas ajouter le coffre quand il est fermé à clé : il reste ouvert le temps de ce réglage."
  echo
  echo "1. Dans la fenêtre Spotlight qui vient de s'ouvrir, clique sur « Recherche et confidentialité… »."
  echo "2. Clique sur +, puis choisis le dossier Coffre de ton dossier personnel :"
  echo "   $(coffre)"
  echo "   (dans la fenêtre de choix, ⇧⌘H ouvre ton dossier personnel)."
  echo "3. Clique sur OK, puis sur Terminé."
  echo
  printf "Quand c'est fait, appuie sur Entrée : le coffre se refermera à clé. "
  read -r -t 900 _ || true
  "$SOSIE" coffre fermer --silencieux
  COFFRE_A_FERMER=0
  bien "Coffre refermé à clé."
  finir 0
}

rstudio_installe() {
  if [ -d /Applications/RStudio.app ] || [ -d "$HOME/Applications/RStudio.app" ]; then
    echo oui
  else
    echo non
  fi
}

action_etat() {
  exiger_sosie
  cd "$1" || finir 1
  "$SOSIE" etat
  finir $?
}

action_exemple() {
  exiger_sosie
  local parent="$1" nom="EXEMPLE_SOSIE"
  mkdir -p "$parent" || finir 1
  titre "Projet d'exemple (données entièrement fictives)"
  creer_projet "$nom" --dossier "$parent" --exemple --ne-pas-ouvrir || finir 1
  titre "Fabrication du sosie"
  fabriquer "$parent/$nom" || finir 1
  if [ -z "${SOSIE_INTERFACE:-}" ]; then
    ouvrir_vscode "$parent/$nom"
    conseils_ia
  fi
  finir 0
}

git_utilisable() {
  xcode-select -p >/dev/null 2>&1 || [ -x /opt/homebrew/bin/git ] || [ -x /usr/local/bin/git ]
}

telecharger_version() {
  local tmp="$1"
  curl -fsSL --retry 2 --connect-timeout 20 --max-time 600 -o "$tmp/sosie.zip" "$ARCHIVE_SOSIE" || return 1
  ditto -x -k "$tmp/sosie.zip" "$tmp" || return 1
  [ -f "$tmp/sosie-main/Installer Sosie.command" ] || return 1
  printf '%s\n' "$tmp/sosie-main"
}

action_reparer() {
  local tmp depot source
  depot="$(lire_reglage depot)"
  if [ -n "$depot" ] && [ -d "$depot/.git" ] && [ -f "$depot/Installer Sosie.command" ] && git_utilisable; then
    titre "Mise à jour de sosie depuis $depot"
    if GIT_TERMINAL_PROMPT=0 git -C "$depot" pull --ff-only; then
      bien "Dépôt à jour."
      exec bash "$depot/Installer Sosie.command"
    fi
    alerte "Le dossier $depot n'a pas pu être mis à jour (modifié à la main ?) : je télécharge la dernière version."
  fi
  titre "Téléchargement de la dernière version de sosie"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/sosie-installation.XXXXXX")" || finir 1
  if source="$(telecharger_version "$tmp")"; then
    bien "Dernière version téléchargée depuis GitHub."
    exec bash "$source/Installer Sosie.command"
  fi
  alerte "Téléchargement impossible (Internet coupé ou réseau de l'hôpital ?) : je répare la version déjà installée."
  titre "Réparation de sosie"
  if [ ! -f "$RESSOURCES/sosie/installer.sh" ]; then
    erreur "Installateur introuvable dans l'application Sosie."
    finir 1
  fi
  ditto "$RESSOURCES/sosie" "$tmp/sosie" || finir 1
  cd "$tmp/sosie" && sh installer.sh
  finir $?
}

action_version() {
  if [ -n "$SOSIE" ] && [ -x "$SOSIE" ]; then
    "$SOSIE" --version 2>/dev/null | head -n 1
  else
    echo "absent"
  fi
}

action="${1:-}"
shift || true
case "$action" in
  lister) lister ;;
  version) action_version ;;
  dossier-projets) dossier_projets ;;
  memoriser-dossier) memoriser_dossier "$1" ;;
  nettoyer-nom) nettoyer_nom "$1" ;;
  ouvrir-vscode) ouvrir_vscode "$1" > /dev/null ;;
  ouvrir-coffre) ouvrir_coffre && open "$(coffre_projet "$1")" ;;
  ouvrir-donnees) ouvrir_coffre && mkdir -p "$(coffre_projet "$1")/donnees" && open "$(coffre_projet "$1")/donnees" ;;
  fermer-coffre) { [ -n "$SOSIE" ] && [ -x "$SOSIE" ] && "$SOSIE" coffre fermer --silencieux; } || true ;;
  etat-interface) etat_interface ;;
  etat-coffre) etat_coffre ;;
  montrer) montrer "$1" ;;
  montrer-resultats) montrer_resultats "$1" ;;
  ouvrir-resultats-reels) ouvrir_resultats_reels "$1" ;;
  ouvrir-rstudio) ouvrir_rstudio "$1" ;;
  exporter-donnees) exporter_donnees "$1" "$2" ;;
  mode-emploi) open "$RESSOURCES/mode-emploi.html" ;;
  spotlight-ouvrir) spotlight_ouvrir ;;
  nouveau) action_nouveau "$@" ;;
  ajouter) action_ajouter "$@" ;;
  creer) action_creer "$1" ;;
  executer) action_executer "$1" "$2" ;;
  verifier) action_verifier "$1" ;;
  etat) action_etat "$1" ;;
  seance) action_seance "$1" "$2" ;;
  spotlight) action_spotlight ;;
  rstudio) rstudio_installe ;;
  exemple) action_exemple "$1" ;;
  reparer) action_reparer ;;
  telecharger) d="$(mktemp -d "${TMPDIR:-/tmp}/sosie-telechargement.XXXXXX")" && telecharger_version "$d" ;;
  *) echo "Action inconnue : $action" >&2; exit 2 ;;
esac
