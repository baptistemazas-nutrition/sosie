#!/bin/bash
set -u
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/sosie"
APP="${SOSIE_APP:-$HOME/Applications/Sosie.app}"
INTERFACE="$APP/Contents/Resources/interface"
CAPTURE="${1:-/tmp/sosie-interface.png}"
mkdir -p "$CONFIG"
rm -f "$CONFIG/essai-interface-resultat.txt"

echouer() {
  echo "ÉCHEC : $*"
  rm -f "$CONFIG/essai-interface"
  osascript -e 'tell application id "fr.sosie.application" to quit' >/dev/null 2>&1 || true
  exit 1
}

echo "== Fichiers de l'interface dans l'application"
for f in index.html interface.css interface.js polices/eb-garamond.woff2 polices/atkinson-hyperlegible-next.woff2; do
  [ -f "$INTERFACE/$f" ] || echouer "$f absent de $INTERFACE"
done
echo "  ✓ page, styles, script et polices présents"

echo "== Auto-essai de la fenêtre : pont, polices, puis chaque bouton sur un parcours complet (données fictives)"
touch "$CONFIG/essai-interface"
open "$APP" || echouer "l'application ne s'ouvre pas"
for _ in $(seq 1 900); do
  [ -s "$CONFIG/essai-interface-resultat.txt" ] && break
  sleep 1
done
rm -f "$CONFIG/essai-interface"
osascript -e 'tell application id "fr.sosie.application" to activate' >/dev/null 2>&1 || true
sleep 2
screencapture -x "$CAPTURE" >/dev/null 2>&1 || true
resultat="$(cat "$CONFIG/essai-interface-resultat.txt" 2>/dev/null)"
echo "  résultat : ${resultat:-aucun}"
for attendu in etat=ok tache=ok polices=ok parcours=ok; do
  case " $resultat " in
    *" $attendu "*) echo "  ✓ $attendu" ;;
    *) echouer "$attendu manquant" ;;
  esac
done

echo "== Fermeture"
osascript -e 'tell application id "fr.sosie.application" to quit' >/dev/null 2>&1 || true
for _ in $(seq 1 30); do
  pgrep -f "Sosie.app/Contents/MacOS" >/dev/null || break
  sleep 1
done
if pgrep -f "Sosie.app/Contents/MacOS" >/dev/null; then
  echouer "l'application ne s'est pas fermée"
fi
echo "  ✓ application fermée"
echo "Interface : tout est bon."
