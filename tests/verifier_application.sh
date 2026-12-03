#!/bin/bash
set -u
DEPOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$DEPOT/macos/sosie-app.sh"
PY="${SOSIE_PYTHON:-$HOME/.local/share/uv/tools/sosie/bin/python}"
SOSIE="$HOME/.local/bin/sosie"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sosie-appli.XXXXXX")"
NOM="ESSAI_APPLI_$$"
PARENT="$TMP/projets"
RACINE="$PARENT/$NOM"
COFFRE="$("$PY" -c 'from sosie.config import chemin_coffre; print(chemin_coffre())')"

echouer() { echo "ÉCHEC : $*"; exit 1; }
bien() { echo "  ✓ $*"; }
ferme() { "$PY" -c 'import sys; from sosie.config import coffre_ferme; sys.exit(0 if coffre_ferme() else 1)'; }
app() { bash "$APP" "$@" < /dev/null; }
dans_le_coffre() {
  "$SOSIE" coffre ouvrir --silencieux
  local r=1
  if [ -e "$COFFRE/$1" ]; then r=0; fi
  "$SOSIE" coffre fermer --silencieux
  return "$r"
}
nettoyer() {
  "$SOSIE" coffre ouvrir --silencieux
  rm -rf "${COFFRE:?}/$NOM" "${COFFRE:?}/EXEMPLE_SOSIE"
  "$SOSIE" coffre fermer --silencieux
  rm -rf "$TMP"
}
trap nettoyer EXIT

"$PY" "$DEPOT/tests/fabriquer_donnees_essai.py" "$TMP/vraies" > /dev/null || echouer "données fictives"
ferme || echouer "coffre ouvert avant l'essai"

echo "== Version et noms"
[ "$(app version)" = "$("$SOSIE" --version | head -n 1)" ] || echouer "version affichée par l'application"
[ "$(app nettoyer-nom '  Mon projet/2026 ')" = "Mon_projet-2026" ] || echouer "nettoyage du nom de projet"
bien "version et nom de projet"

echo "== Nouveau projet (première base de données), en copiant le fichier"
app nouveau "$NOM" "$PARENT" copier "$TMP/vraies/patients.csv" || echouer "Nouveau projet"
[ -f "$RACINE/donnees/patients.csv" ] || echouer "sosie absent du projet"
[ -f "$RACINE/donnees/FICHE_SOSIE.md" ] || echouer "fiche absente du projet"
[ -f "$TMP/vraies/patients.csv" ] || echouer "l'original a disparu alors qu'on a choisi Copier"
dans_le_coffre "$NOM/donnees/patients.csv" || echouer "vraies données absentes du coffre"
grep -q "SEMA-0042" "$RACINE/donnees/patients.csv" && echouer "un vrai identifiant est dans le sosie"
ferme || echouer "coffre ouvert après « Nouveau projet »"
bien "projet créé, vraies données dans le coffre, sosie dans le projet, coffre refermé"

echo "== Ajouter de vraies données à un projet, en déplaçant le fichier"
app ajouter "$RACINE" deplacer "$TMP/vraies/visites.xlsx" || echouer "Ajouter de vraies données"
[ -f "$RACINE/donnees/visites.xlsx" ] || echouer "sosie de visites.xlsx absent"
[ -e "$TMP/vraies/visites.xlsx" ] && echouer "l'original est resté alors qu'on a choisi Déplacer"
dans_le_coffre "$NOM/donnees/visites.xlsx" || echouer "visites.xlsx absent du coffre"
ferme || echouer "coffre ouvert après « Ajouter »"
bien "données ajoutées et sosie refait"

echo "== Lancer un script sur les vraies données, puis vérifier"
mkdir -p "$RACINE/scripts"
cat > "$RACINE/scripts/analyse.py" <<'PEOF'
import csv
import os
from collections import Counter

with open("donnees/patients.csv", encoding="cp1252", newline="") as f:
    lignes = list(csv.DictReader(f, delimiter=";"))
os.makedirs("resultats", exist_ok=True)
with open("resultats/effectifs_par_sexe.csv", "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f)
    w.writerow(["sexe", "n"])
    for k, v in sorted(Counter(l["sexe"] for l in lignes).items()):
        w.writerow([k, v])
with open("resultats/liste.csv", "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id_patient", "nom"])
    for l in lignes:
        w.writerow([l["id_patient"], l["nom"]])
PEOF
app executer "$RACINE" "$RACINE/scripts/analyse.py" || echouer "Lancer un script sur les vraies données"
find "$RACINE/resultats_verifies" -name effectifs_par_sexe.csv | grep -q . || echouer "résultat agrégé non transmis"
find "$RACINE/resultats_verifies" -name liste.csv | grep -q . && echouer "liste nominative transmise à l'IA"
grep -rq "SEMA-0" "$RACINE/resultats_verifies" && echouer "un vrai identifiant est dans resultats_verifies"
[ -e "$RACINE/resultats/liste.csv" ] && echouer "le script a écrit les vraies données dans le projet"
ferme || echouer "coffre ouvert après l'exécution"
bien "script exécuté dans le coffre, agrégat transmis, liste nominative retenue"

echo "== Vérifier les derniers résultats, État, Refaire le sosie"
app verifier "$RACINE" || echouer "Vérifier les derniers résultats"
app etat "$RACINE" > "$TMP/etat.txt" || echouer "État et protection"
app creer "$RACINE" || echouer "Refaire le sosie"
ferme || echouer "coffre ouvert après ces actions"
bien "vérification, état et sosie refait"

echo "== Liste des projets"
app lister | grep -q "^$NOM" || echouer "le projet n'apparaît pas dans la liste de l'application"
ferme || echouer "coffre ouvert après la liste"
bien "projet listé"

echo "== Essayer avec des données d'exemple"
app exemple "$PARENT" || echouer "Essayer avec des données d'exemple"
[ -f "$PARENT/EXEMPLE_SOSIE/donnees/FICHE_SOSIE.md" ] || echouer "projet d'exemple sans sosie"
ferme || echouer "coffre ouvert après l'exemple"
bien "projet d'exemple prêt"

echo "== Travailler sur les vraies données, sans IA"
case "$(app rstudio)" in oui|non) ;; *) echouer "détection de RStudio" ;; esac
app seance "$RACINE" dossier || echouer "séance sur les vraies données"
ferme || echouer "coffre ouvert après la séance"
"$SOSIE" coffre ouvrir --silencieux
copie="$(find "$COFFRE/$NOM/seances" -name "*.Rproj" 2>/dev/null | head -n 1)"
if [ -z "$copie" ] || ! grep -q "SaveWorkspace: No" "$copie"; then
  "$SOSIE" coffre fermer --silencieux
  echouer "séance : projet RStudio absent ou enregistrant .RData"
fi
find "$COFFRE/$NOM/seances" -path "*/donnees/*" -type f | grep -q . || { "$SOSIE" coffre fermer --silencieux; echouer "séance : vraies données absentes"; }
"$SOSIE" coffre fermer --silencieux
bien "copie de travail préparée dans le coffre, coffre refermé"

echo "== Fenêtre de l'application : état en JSON, séance laissée ouverte jusqu'au bouton"
app etat-interface > "$TMP/etat.json" || echouer "état pour la fenêtre"
"$PY" - "$TMP/etat.json" "$RACINE" <<'PEOF' || echouer "état pour la fenêtre : JSON inattendu"
import json
import os
import sys

d = json.load(open(sys.argv[1], encoding="utf-8"))
if d["plateforme"] != "mac" or not d["coffre"]["existe"] or not d["coffre"]["ferme"]:
    sys.exit(f"coffre : {d['coffre']}")
projet = [p for p in d["projets"] if os.path.realpath(p["racine"]) == os.path.realpath(sys.argv[2])]
if not projet or not projet[0]["sosie_le"] or projet[0]["fichiers_reels"] < 1:
    sys.exit(f"projet : {projet}")
PEOF
ferme || echouer "coffre ouvert après l'état pour la fenêtre"
[ "$(app etat-coffre)" = "ferme" ] || echouer "état du coffre fermé"
SOSIE_INTERFACE=1 app seance "$RACINE" dossier > /dev/null || echouer "séance lancée depuis la fenêtre"
if ferme; then echouer "séance lancée depuis la fenêtre : le coffre devrait rester ouvert"; fi
[ "$(app etat-coffre)" = "ouvert" ] || echouer "état du coffre ouvert"
seance="$(find "$COFFRE/$NOM/seances" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)"
[ -f "$seance/.Rprofile" ] || { app fermer-coffre; echouer "séance : .Rprofile de Sosie absent"; }
app fermer-coffre
ferme || echouer "coffre ouvert après « fermer-coffre »"
bien "état en JSON, séance laissée ouverte puis refermée par le bouton"

echo "== Téléchargement de la dernière version (Réparer ou mettre à jour)"
source_telechargee="$(app telecharger)" || echouer "téléchargement de la dernière version"
[ -f "$source_telechargee/Installer Sosie.command" ] || echouer "archive téléchargée incomplète"
[ -f "$source_telechargee/installer.sh" ] || echouer "installer.sh absent de l'archive"
rm -rf "$(dirname "$source_telechargee")"
bien "dernière version téléchargée et décompressée"

echo
echo "Application : toutes les actions fonctionnent."
