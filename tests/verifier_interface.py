import shutil
import sys
import tempfile
from pathlib import Path

from playwright.sync_api import sync_playwright

DEPOT = Path(__file__).resolve().parent.parent
ATTENDUS = ("etat=ok", "tache=ok", "polices=ok", "parcours=ok")


def navigateur(p):
    for chemin in ("/usr/bin/google-chrome", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"):
        if Path(chemin).exists():
            return p.chromium.launch(executable_path=chemin)
    return p.chromium.launch()


def main():
    echecs = []
    with tempfile.TemporaryDirectory() as tmp:
        dossier = Path(tmp) / "interface"
        shutil.copytree(DEPOT / "interface", dossier)
        (dossier / "polices").mkdir(exist_ok=True)
        for police in (DEPOT / "docs" / "polices").glob("*.woff2"):
            shutil.copy(police, dossier / "polices")
        with sync_playwright() as p:
            chrome = navigateur(p)
            for plateforme in ("mac", "windows"):
                for sombre in (False, True):
                    page = chrome.new_page(viewport={"width": 1120, "height": 740}, locale="fr-FR",
                                           color_scheme="dark" if sombre else "light")
                    erreurs = []
                    page.on("pageerror", lambda e, erreurs=erreurs: erreurs.append(str(e)))
                    page.on("console", lambda m, erreurs=erreurs: erreurs.append(m.text) if m.type == "error" else None)
                    page.goto((dossier / "index.html").as_uri() + f"?demo=vide&essai&plateforme={plateforme}")
                    page.wait_for_function("window.sosieResultatEssai !== undefined", timeout=300000)
                    resultat = page.evaluate("window.sosieResultatEssai")
                    nom = f"{plateforme}{', sombre' if sombre else ''}"
                    manquants = [a for a in ATTENDUS if a not in resultat.split()]
                    print(f"  {'✓' if not manquants and not erreurs else '✗'} {nom} : {resultat}")
                    for e in erreurs:
                        print(f"      erreur : {e}")
                    if manquants or erreurs:
                        echecs.append(nom)
                    page.close()
            chrome.close()
    if echecs:
        print(f"\nFenêtre : échec ({', '.join(echecs)}).")
        return 1
    print("\nFenêtre : chaque bouton marche, sur le parcours complet (aperçu de démonstration).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
