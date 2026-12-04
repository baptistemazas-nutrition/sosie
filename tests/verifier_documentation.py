import argparse
import html
import importlib.util
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import tomllib
import zlib
from pathlib import Path

import numpy as np

DEPOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(DEPOT / "src"))

from sosie import __version__
from sosie.cli import construire_analyseur
from sosie.config import SEUIL_DEFAUT
from sosie.execution import MANIFESTE_EXECUTION
from sosie.formats import format_de
from sosie.verification import BLOQUE, OK, REVOIR, VOIR, verifier

DOCS = ["README.md", "LISEZMOI.md", "docs/index.html", "macos/mode-emploi.html", "docs/mode-emploi-complet.html",
        "macos/lisezmoi.html"]
INTERDITS = {
    "launchpad": "Launchpad n'existe plus depuis macOS 26 : parle du Dock ou de Spotlight",
    "spotlight ne l": "le marqueur .metadata_never_index ne suffit plus : conseille d'exclure le coffre de Spotlight",
    "l'exclut de spotlight": "le marqueur .metadata_never_index ne suffit plus : conseille d'exclure le coffre de Spotlight",
    "même décennie": "la démonstration tire les dates dans toute la période observée",
    "d'office": "chaque assistant lit un fichier de consignes précis : nomme-le",
    "chaque action du menu": "toutes les actions du menu n'ont pas de commande équivalente",
    "l'ia ne peut pas les lancer": "sosie etat et sosie coffre fermer restent permis à une IA",
    "clic droit → ouvrir → ouvrir": "depuis macOS 15 il faut passer par « Ouvrir quand même »",
    "confidentialité de la recherche": "dans Réglages Système › Spotlight, le bouton s'appelle « Recherche et confidentialité… »",
}
OBLIGATOIRES = {
    "LISEZMOI.md": ["Ouvrir quand même", "Recherche et confidentialité", "--internet", "Exclure le coffre de Spotlight",
                    "Exécuter quand même", "sosie seance", "Accès refusé", "Assistant › None"],
    "docs/index.html": ["Ouvrir quand même", "Recherche et confidentialité", "Exécuter quand même", "Windows"],
    "macos/mode-emploi.html": ["Recherche et confidentialité", "Assistant › None", "Windows"],
    "README.md": ["windows/installer.ps1", "macos/installer-en-ligne.sh"],
}
LIGNES_INSTALLATION = {"macos/installer-en-ligne.sh", "windows/installer.ps1"}
TAMPONS = {"t-ok": OK, "t-revoir": REVOIR, "t-bloque": BLOQUE, "t-voir": VOIR}

echecs = []


def controle(condition, message):
    print(("  ✓ " if condition else "  ✗ ") + message)
    if not condition:
        echecs.append(message)


def normaliser(texte):
    texte = html.unescape(texte).replace("’", "'").replace(" ", " ").replace(" ", " ")
    return re.sub(r"\s+", " ", texte).strip()


def lire(rel):
    return (DEPOT / rel).read_text(encoding="utf-8")


def extraits_de_code(rel):
    texte = lire(rel)
    if rel.endswith(".md"):
        blocs = re.findall(r"```.*?\n(.*?)```", texte, flags=re.S)
        texte = re.sub(r"```.*?```", "", texte, flags=re.S)
        morceaux = re.findall(r"`([^`\n]+)`", texte)
        for b in blocs:
            morceaux += b.splitlines()
        return morceaux
    texte = re.sub(r"<style.*?</style>|<script.*?</script>", "", texte, flags=re.S)
    morceaux = []
    for bloc in re.findall(r"<(?:code|pre)[^>]*>(.*?)</(?:code|pre)>", texte, flags=re.S):
        bloc = html.unescape(re.sub(r"<[^>]+>", "", bloc))
        morceaux += bloc.splitlines()
    return morceaux


def options(analyseur):
    trouvees = set()
    for action in analyseur._actions:
        trouvees.update(action.option_strings)
        if isinstance(action, argparse._SubParsersAction):
            for sous in action.choices.values():
                trouvees |= options(sous)
    return trouvees


def choix_positionnels(analyseur):
    for action in analyseur._actions:
        if isinstance(action, argparse._SubParsersAction):
            return set(action.choices)
        if not action.option_strings and action.choices:
            return set(action.choices)
    return None


def verifier_commandes():
    print("== Commandes citées dans la documentation")
    analyseur = construire_analyseur()
    sous = next(a for a in analyseur._actions if isinstance(a, argparse._SubParsersAction))
    vues = 0
    for rel in DOCS:
        for morceau in extraits_de_code(rel):
            for m in re.finditer(r"(?<![\w/.-])sosie((?: +[^ ]+)+)", morceau):
                commande = re.split(r" {2,}", m.group(0))[0]
                mots = [w.strip("«»\"'(),;:") for w in commande.split()[1:]]
                mots = [w[:-1] if w.endswith(".") and not w.startswith(".") and "." not in w[:-1] else w for w in mots]
                if not mots or mots[0] in ("…", "...") or mots[0].startswith("<"):
                    continue
                vues += 1
                if mots[0].startswith("-"):
                    controle(mots[0] in options(analyseur), f"{rel} : option « sosie {mots[0]} » inconnue")
                    continue
                nom = mots[0]
                if nom not in sous.choices:
                    controle(False, f"{rel} : commande « sosie {nom} » inconnue")
                    continue
                sousanalyseur = sous.choices[nom]
                choix = choix_positionnels(sousanalyseur)
                if choix and len(mots) > 1 and re.fullmatch(r"[a-zé]+", mots[1]):
                    if mots[1] not in choix:
                        controle(False, f"{rel} : « sosie {nom} {mots[1]} » inconnu")
                connues = options(sousanalyseur)
                for mot in mots[1:]:
                    option = mot.split("=")[0].rstrip(",;.)")
                    if option.startswith("--") and option != "--" and option not in connues:
                        controle(False, f"{rel} : option {option} inconnue pour « sosie {nom} »")
    controle(vues > 20, f"{vues} commandes citées, toutes reconnues par sosie")


def libelles_interface():
    texte = lire("interface/interface.js") + lire("interface/index.html")
    propre = re.sub(r"\$\{icone\([^)]*\)\}", "", texte)
    propre = re.sub(r"<svg.*?</svg>", "", propre, flags=re.S)
    boutons = re.findall(r">([^<>{}`$]+?)</button>", propre)
    titres = re.findall(r"<(h1|h3|strong)[^>]*>([^<>{}`$]+?)</\1>", propre)
    return [normaliser(x) for x in boutons], [normaliser(x) for _, x in titres], texte


def verifier_menu():
    print("== Libellés de la fenêtre de l'application")
    libelles, boutons, texte = libelles_interface()
    interface = libelles + boutons
    debuts = {" ".join(x.split()[:2]).lower() for x in libelles + boutons if len(x.split()) >= 2}
    cites = 0
    inconnus = []
    for rel in DOCS:
        brut = lire(rel)
        candidats = re.findall(r"«\s*([^»]+?)\s*»", brut)
        candidats += re.findall(r'<span class="(?:chemin|menu)">(.*?)</span>', brut)
        candidats += re.findall(r"\*\*([^*]+)\*\*", brut) if rel.endswith(".md") else []
        for c in candidats:
            c = normaliser(re.sub(r"<[^>]+>", "", c)).rstrip(" .")
            if len(c.split()) < 2 or " ".join(c.split()[:2]).lower() not in debuts:
                continue
            cites += 1
            if not any(x.lower().startswith(c.lower()) for x in interface):
                inconnus.append(f"{rel} : « {c} »")
    for inconnu in inconnus:
        controle(False, f"{inconnu} ne correspond à aucun libellé de l'application")
    controle(cites >= 5 and not inconnus, f"{cites} libellés cités, tous présents dans l'application")
    print("== Actions appelées par l'application")
    hote = lire("macos/Sosie.applescript")
    actions = set(re.findall(r'liste: \["([a-z-]+)"', texte)) | set(re.findall(r'commande\("([a-z-]+)"', texte))
    actions |= set(re.findall(r'shell\(\{"([a-z-]+)"\}\)', hote)) | set(re.findall(r'aide & " ([a-z-]+)', hote))
    script = lire("macos/sosie-app.sh")
    cas = set(re.findall(r"^  ([a-z-]+)\)", script, flags=re.M))
    manquantes = sorted(actions - cas)
    controle(len(actions) > 15 and not manquantes, f"{len(actions)} actions de la fenêtre toutes définies dans sosie-app.sh"
             + (f" (manquantes : {', '.join(manquantes)})" if manquantes else ""))
    windows = lire("windows/sosie-app.ps1")

    def cas_windows(fonction):
        corps = windows.split(f"function {fonction}", 1)[1].split("\nfunction ", 1)[0]
        return set(re.findall(r'^\s+"([a-z-]+)" \{', corps, flags=re.M))

    commandes = set(re.findall(r'commande\("([a-z-]+)"', texte)) - {"spotlight-ouvrir"}
    taches = set(re.findall(r'liste: \["([a-z-]+)"', texte))
    manquantes = sorted((commandes - cas_windows("Commande-Interface")) | (taches - cas_windows("Executer-Requete")))
    controle(len(commandes) > 6 and len(taches) > 6 and not manquantes,
             f"{len(commandes)} commandes et {len(taches)} actions de la fenêtre toutes définies dans sosie-app.ps1"
             + (f" (manquantes : {', '.join(manquantes)})" if manquantes else ""))


def verifier_versions():
    print("== Versions")
    projet = tomllib.loads(lire("pyproject.toml"))["project"]["version"]
    journal = re.search(r"^## (\d+\.\d+\.\d+)", lire("CHANGELOG.md"), flags=re.M).group(1)
    site = re.search(r"version (\d+\.\d+\.\d+)", normaliser(lire("docs/index.html")))
    controle(projet == __version__, f"pyproject.toml ({projet}) = sosie {__version__}")
    controle(journal == __version__, f"CHANGELOG.md ({journal}) = sosie {__version__}")
    controle(site is not None and site.group(1) == __version__,
             f"site ({site.group(1) if site else 'absent'}) = sosie {__version__}")
    citation = re.search(r"^version: *\"?(\d+\.\d+\.\d+)", lire("CITATION.cff"), flags=re.M)
    controle(citation is not None and citation.group(1) == __version__,
             f"CITATION.cff ({citation.group(1) if citation else 'absent'}) = sosie {__version__}")
    controle(SEUIL_DEFAUT == 11, "seuil par défaut de 11, comme l'écrivent la documentation et le site")


def verifier_formulations():
    print("== Formulations dépassées ou inexactes")
    trouvees = 0
    for rel in DOCS + ["Installer Sosie.command", "installer.sh", "macos/Sosie.applescript", "macos/sosie-app.sh"]:
        texte = normaliser(re.sub(r"<[^>]+>", " ", lire(rel))).lower()
        for motif, raison in INTERDITS.items():
            if motif in texte:
                trouvees += 1
                controle(False, f"{rel} : « {motif} » à remplacer ({raison})")
    controle(trouvees == 0, "aucune formulation dépassée")
    for rel, attendus in OBLIGATOIRES.items():
        texte = normaliser(re.sub(r"<[^>]+>", " ", lire(rel)))
        for attendu in attendus:
            controle(attendu in texte, f"{rel} mentionne « {attendu} »")


def verifier_liens():
    print("== Liens internes, images et polices du site")
    domaines = ("https://github.com/baptistemazas-nutrition/", "https://baptistemazas-nutrition.github.io/")
    for rel in ("docs/index.html", "docs/mode-emploi-complet.html"):
        texte = lire(rel)
        ids = set(re.findall(r'\bid="([^"]+)"', texte))
        absentes = sorted(a for a in set(re.findall(r'href="#([^"]+)"', texte)) if a not in ids)
        controle(not absentes, f"{rel} : ancres internes toutes présentes" + (f" (absentes : {absentes})" if absentes else ""))
        cibles = set(re.findall(r'(?:src|href)="([^"#:]+)(?:#[^"]*)?"', texte))
        cibles |= {c for c in re.findall(r"url\((?:'|\")?([^'\")]+)(?:'|\")?\)", texte) if not c.startswith(("data:", "http", "#"))}
        manquantes = sorted(c for c in cibles if not c.startswith("//") and not (DEPOT / Path(rel).parent / c).exists())
        controle(not manquantes, f"{rel} : {len(cibles)} fichiers liés, tous présents" + (f" (absents : {manquantes})" if manquantes else ""))
        externes = [u for u in re.findall(r'<(?:script|link|img|iframe|source)\b[^>]*?(?:src|href)="(https?://[^"]+)"', texte)
                    if not u.startswith(domaines)]
        controle(not externes, f"{rel} : aucune ressource chargée depuis un autre site" + (f" ({externes})" if externes else ""))
    for rel in ("README.md", "LISEZMOI.md"):
        manquantes = [c for c in re.findall(r"\]\(((?!https?:|#|mailto:)[^)\s]+)\)", lire(rel)) if not (DEPOT / c).exists()]
        controle(not manquantes, f"{rel} : liens locaux tous présents" + (f" (absents : {manquantes})" if manquantes else ""))


def convertisseur():
    if importlib.util.find_spec("markdown"):
        return [sys.executable]
    uv = shutil.which("uv") or str(Path.home() / ".local" / "bin" / "uv")
    if Path(uv).exists():
        return [uv, "run", "--quiet", "--no-project", "--with", "markdown==3.11", "python"]
    return None


def verifier_guides():
    print("== Guides HTML à jour par rapport à LISEZMOI.md")
    python = convertisseur()
    if python is None:
        controle(False, "module markdown introuvable : installe-le (uv) pour comparer les guides")
        return
    with tempfile.TemporaryDirectory() as tmp:
        a, b = Path(tmp) / "a.html", Path(tmp) / "b.html"
        outil = str(DEPOT / "outils" / "convertir_lisezmoi.py")
        subprocess.run([*python, outil, "LISEZMOI.md", "macos/mode-emploi.html", str(a)], cwd=DEPOT, check=True,
                       capture_output=True)
        subprocess.run([*python, outil, "LISEZMOI.md", "macos/mode-emploi.html", str(b), "index.html",
                        "Revenir au site"], cwd=DEPOT, check=True, capture_output=True)
        controle(a.read_bytes() == (DEPOT / "macos/lisezmoi.html").read_bytes(), "macos/lisezmoi.html régénéré")
        controle(b.read_bytes() == (DEPOT / "docs/mode-emploi-complet.html").read_bytes(), "docs/mode-emploi-complet.html régénéré")


def verifier_formats():
    print("== Formats annoncés")
    for ext in (".csv", ".txt", ".xlsx", ".xls", ".sas7bdat", ".xpt", ".sav", ".dta", ".parquet", ".feather", ".rds",
                ".rdata", ".sqlite", ".json"):
        controle(format_de(Path("fichier" + ext)) is not None, f"{ext} reconnu")


def png(chemin, largeur, hauteur):
    brut = b"".join(b"\x00" + b"\xff" * largeur for _ in range(hauteur))

    def bloc(genre, donnees):
        return struct.pack(">I", len(donnees)) + genre + donnees + struct.pack(">I", zlib.crc32(genre + donnees) & 0xFFFFFFFF)

    chemin.write_bytes(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", largeur, hauteur, 8, 0, 0, 0, 0))
                       + bloc(b"IDAT", zlib.compress(brut, 9)) + bloc(b"IEND", b""))


def verifier_demonstration():
    print("== Verdicts de la démonstration du site, rejoués avec sosie")
    texte = lire("docs/index.html")
    documents = re.findall(r'<span class="nom-fichier">(?:<svg.*?</svg>)?([^<]+)</span>\s*<div class="contenu">\s*'
                           r'<pre>(.*?)</pre>\s*<span class="tampon (t-[a-z]+)"', texte, flags=re.S)
    controle(len(documents) == 4, f"{len(documents)} fichiers de démonstration trouvés sur le site")
    rng = np.random.default_rng(7)
    noms = ["LEBLANC", "FAVRE", "NGUYEN", "BENALI", "ROCHE", "VASSEUR", "TESSIER", "MARECHAL", "COLIN", "PICARD",
            "AUBERT", "LACROIX", "RENAUD", "SCHMITT", "BARON", "CARON", "HUET", "COSTE", "MOREL", "GIRARD"]
    prenoms = ["Bruno", "Cécile", "Didier", "Émilie", "Fabrice", "Ginette", "Hervé", "Isabelle", "Jérôme", "Karima",
               "Laurent", "Mireille", "Noël", "Odile", "Pascal", "Rachida", "Sylvain", "Thérèse", "Yannick", "Agnès"]
    personnes = {42: ("DUPUIS", "Aurélie"), 107: ("KONATE", "Mamadou")}
    with tempfile.TemporaryDirectory() as tmp:
        projet = Path(tmp) / "projet"
        execution = Path(tmp) / "execution"
        (execution / "donnees").mkdir(parents=True)
        projet.mkdir()
        lignes = ["id_patient;nom;prenom;sexe;centre;groupe;poids"]
        for i in range(1, 313):
            nom, prenom = personnes.get(i, (noms[(i // 20) % 20], prenoms[i % 20]))
            lignes.append(f"SEMA-{i:04d};{nom};{prenom};{rng.choice(['F', 'M'])};{rng.choice(['A', 'B', 'C'])};"
                          f"{rng.choice(['contrôle', 'intervention'])};{rng.normal(110, 15):.1f}")
        (execution / "donnees" / "patients.csv").write_text("\n".join(lignes) + "\n", encoding="utf-8")
        (execution / MANIFESTE_EXECUTION).write_text(json.dumps({"fichiers_avant": {}, "code_retour": 0,
                                                                  "scripts": ["scripts/analyse.R"]}), encoding="utf-8")
        attendus = {}
        for nom, contenu, tampon in documents:
            nom = normaliser(nom)
            if nom.endswith(".png"):
                png(execution / nom, 1200, 800)
            else:
                (execution / nom).write_text(html.unescape(contenu).strip() + "\n", encoding="utf-8")
            attendus[nom] = TAMPONS[tampon]
        resultats, _, _ = verifier(execution, projet, 11)
        obtenus = {r["fichier"]: r["statut"] for r in resultats}
        for nom, attendu in attendus.items():
            controle(obtenus.get(nom) == attendu, f"{nom} : le site annonce {attendu}, sosie répond {obtenus.get(nom)}")


def verifier_donnees_illisibles():
    print("== Vraies données illisibles pendant la vérification : rien n'est classé ✅")
    with tempfile.TemporaryDirectory() as tmp:
        projet = Path(tmp) / "projet"
        execution = Path(tmp) / "execution"
        (execution / "donnees").mkdir(parents=True)
        projet.mkdir()
        lignes = ["id_patient;groupe"] + [f"P-{i:04d};{'A' if i % 2 else 'B'}" for i in range(1, 313)]
        (execution / "donnees" / "patients.csv").write_text("\n".join(lignes) + "\n", encoding="utf-8")
        (execution / "donnees" / "visites.parquet").write_bytes(b"PAR1 fichier endommage")
        (execution / "donnees" / "notes.json").write_text('{"etude": {"version": 2}}', encoding="utf-8")
        (projet / "donnees").mkdir()
        (projet / "donnees" / "visites.parquet").write_bytes(b"sosie de visites.parquet")
        (execution / MANIFESTE_EXECUTION).write_text(json.dumps({"fichiers_avant": {}, "code_retour": 0}), encoding="utf-8")
        (execution / "table1.csv").write_text("groupe,n\nA,154\nB,158\n", encoding="utf-8")
        resultats, _, copies = verifier(execution, projet, 11)
        r = resultats[0] if resultats else {"statut": None, "raisons": []}
        controle(r["statut"] == REVOIR and any("contrôle incomplet" in x for x in r["raisons"]) and not copies,
                 f"table1.csv classé {r['statut']} et gardé dans le coffre : {'; '.join(r['raisons'])}")
        (projet / "donnees" / "visites.parquet").unlink()
        (execution / "donnees" / "visites.parquet").unlink()
        resultats, _, copies = verifier(execution, projet, 11)
        r = resultats[0] if resultats else {"statut": None, "raisons": []}
        controle(r["statut"] == OK and copies == ["table1.csv"],
                 f"un fichier jamais reproduit dans le sosie (JSON non tabulaire) ne bloque rien : table1.csv classé {r['statut']}")


def verifier_installation_en_une_ligne():
    print("== Installation en une ligne : les fichiers téléchargés existent")
    motif = re.compile(r"https://raw\.githubusercontent\.com/baptistemazas-nutrition/sosie/main/([\w./-]+)")
    for rel in DOCS:
        cites = set(motif.findall(lire(rel)))
        for chemin in sorted(cites):
            controle((DEPOT / chemin).is_file(), f"{rel} : {chemin} existe dans le dépôt")
        if rel in ("README.md", "LISEZMOI.md", "docs/index.html", "docs/mode-emploi-complet.html"):
            controle(LIGNES_INSTALLATION <= cites, f"{rel} : installation en une ligne pour Mac et pour Windows")
    amorce = (DEPOT / "windows" / "installer.ps1").read_bytes()
    controle(all(o < 128 for o in amorce), "windows/installer.ps1 en ASCII (lu sans erreur d'accents par « irm | iex »)")
    for rel in ("windows/Installer Sosie.ps1", "windows/sosie-app.ps1", "tests/verifier_application_windows.ps1"):
        controle((DEPOT / rel).read_bytes().startswith(b"\xef\xbb\xbf"), f"{rel} : UTF-8 avec BOM, accents lus par Windows PowerShell")


verifier_versions()
verifier_installation_en_une_ligne()
verifier_commandes()
verifier_menu()
verifier_formulations()
verifier_liens()
verifier_guides()
verifier_formats()
verifier_demonstration()
verifier_donnees_illisibles()
print()
print("Documentation : tout est cohérent." if not echecs else f"{len(echecs)} incohérence(s) entre la documentation et le code.")
sys.exit(1 if echecs else 0)
