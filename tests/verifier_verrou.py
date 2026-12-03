import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

DEPOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(DEPOT / "src"))
TMP = Path(tempfile.mkdtemp(prefix="sosie-verrou-"))
os.environ["XDG_CONFIG_HOME"] = str(TMP / "config")
os.environ["SOSIE_COFFRE"] = str(TMP / "Coffre")

from sosie.cli import FICHIERS_CONSIGNES, ecrire_consignes
from sosie.config import MODELE_CONSIGNES, coffre_ferme, coffre_ouvert, fermer_coffre, ouvrir_coffre

WINDOWS = sys.platform == "win32"

echecs = []


def verifier(condition, message):
    print(("  OK   " if condition else "  ÉCHEC ") + message)
    if not condition:
        echecs.append(message)


ADMIN = not WINDOWS and os.geteuid() == 0
COFFRE = Path(os.environ["SOSIE_COFFRE"])
(COFFRE / "PROJET").mkdir(parents=True)
VRAIES = COFFRE / "PROJET" / "vraies.csv"
VRAIES.write_text("id;nom\n1;NOMREEL\n", encoding="utf-8")


def lisible():
    try:
        VRAIES.read_text(encoding="utf-8")
        return True
    except PermissionError:
        return False


print("1. Coffre fermé à clé")
fermer_coffre()
verifier(coffre_ferme(), "fermé à clé (droits 000 sur Mac et Linux, accès réservé au système sur Windows)")
verifier(ADMIN or not lisible(), "fermé : vraies données illisibles pour tout programme")
with coffre_ouvert():
    verifier(not coffre_ferme() and lisible(), "pendant une commande sosie : ouvert")
verifier(coffre_ferme(), "après la commande : refermé à clé")
with coffre_ouvert() as etat:
    etat["laisser_ouvert"] = True
verifier(not coffre_ferme(), "« sosie coffre ouvrir » : reste ouvert")
fermer_coffre()
verifier(coffre_ferme(), "« sosie coffre fermer » : refermé")

print("2. Une commande sosie en cours garde le coffre ouvert")
code = (f"import sys, time\nsys.path.insert(0, {str(DEPOT / 'src')!r})\n"
        "from sosie.config import coffre_ouvert\nwith coffre_ouvert():\n    time.sleep(4)\n")
autre = subprocess.Popen([sys.executable, "-c", code])
time.sleep(1.5)
verifier(not coffre_ferme(), "ouvert par l'autre commande")
fermer_coffre()
verifier(not coffre_ferme(), "« sosie coffre fermer » attend la fin de l'autre commande")
autre.wait()
verifier(coffre_ferme(), "refermé à clé quand l'autre commande a fini")

print("3. IA détectées")
MARQUEURS = ("CLAUDECODE", "CLAUDE_CODE", "CLAUDE_CODE_CHILD_SESSION", "AI_AGENT", "AGENT", "TERM_PROGRAM", "CODEX_THREAD_ID",
             "CODEX_SANDBOX", "CODEX_CI", "GEMINI_CLI", "CURSOR_AGENT", "CURSOR_EXTENSION_HOST_ROLE", "CURSOR_TRACE_ID",
             "COPILOT_CLI", "OPENCODE", "OPENCODE_CLIENT", "AMP_CURRENT_THREAD_ID", "ANTIGRAVITY_AGENT", "AUGMENT_AGENT",
             "GROK_SESSION_ID", "GROK_AGENT", "SOSIE_SANS_CONTROLE_PARENT", "TERMINAL_EMULATOR", "GITHUB_ACTIONS")
BASE = {k: v for k, v in os.environ.items() if k not in MARQUEURS}
BASE["PYTHONPATH"] = str(DEPOT / "src")
if not WINDOWS:
    BASE["HOME"] = str(TMP)
CODE = "from sosie.config import ia_detectee; print(ia_detectee() or '')"
CODE_ORIGINE = ("from sosie.config import origine_commande, confirmation_requise; "
                "g, n = origine_commande(); print(g, n or '', confirmation_requise() or '', sep='|')")


def lancer_via(ancetre, code, env):
    if WINDOWS:
        dossier = TMP / ("faux-" + ancetre)
        dossier.mkdir(exist_ok=True)
        faux = dossier / (ancetre + ".exe")
        shutil.copy2(Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32" / "cmd.exe", faux)
        script = TMP / "code_essai.py"
        script.write_text(code, encoding="utf-8")
        commande = f'"{faux}" /d /c ""{sys.executable}" "{script}""'
    else:
        lanceur = TMP / "lanceur.sh"
        lanceur.write_text('#!/bin/bash\nnom="$1"\nshift\nexec -a "$nom" bash -c \'"$@"; exit $?\' bash "$@"\n',
                           encoding="utf-8")
        lanceur.chmod(0o755)
        commande = [str(lanceur), ancetre, sys.executable, "-c", code]
    return subprocess.run(commande, env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL).stdout.strip()


def detecte(variables, ancetre=None):
    env = dict(BASE, **variables)
    if ancetre:
        return lancer_via(ancetre, CODE, env)
    env["SOSIE_SANS_CONTROLE_PARENT"] = "1"
    return subprocess.run([sys.executable, "-c", CODE], env=env, capture_output=True, text=True).stdout.strip()


cas = [
    ({}, "", "terminal ordinaire"),
    ({"CODEX_THREAD_ID": "t1"}, "Codex", "Codex (CODEX_THREAD_ID)"),
    ({"CODEX_SANDBOX": "seatbelt"}, "Codex", "Codex (bac à sable)"),
    ({"GEMINI_CLI": "1"}, "Gemini CLI", "Gemini CLI"),
    ({"CURSOR_AGENT": "1", "TERM_PROGRAM": "vscode"}, "Cursor", "agent de Cursor"),
    ({"CURSOR_EXTENSION_HOST_ROLE": "agent-exec"}, "Cursor", "agent de Cursor (extension)"),
    ({"AI_AGENT": "github-copilot"}, "Copilot", "Copilot (AI_AGENT)"),
    ({"AI_AGENT": "github_copilot_vscode_agent", "TERM_PROGRAM": "vscode"}, "Copilot", "agent Copilot de VS Code"),
    ({"OPENCODE": "1"}, "OpenCode", "OpenCode"),
    ({"AGENT": "amp"}, "Amp", "Amp"),
    ({"CLAUDECODE": "1"}, "Claude Code", "Claude Code"),
    ({"CLAUDECODE": "1", "TERM_PROGRAM": "vscode"}, "", "terminal de VS Code ouvert depuis Claude Code (humain)"),
    ({"AI_AGENT": "claude-code/2", "TERM_PROGRAM": "vscode"}, "", "terminal de VS Code avec AI_AGENT hérité (humain)"),
    ({"CURSOR_TRACE_ID": "abc", "TERM_PROGRAM": "vscode"}, "", "terminal de Cursor tapé par un humain"),
]
for variables, attendu, quoi in cas:
    obtenu = detecte(variables)
    verifier(obtenu == attendu, f"{quoi} : « {obtenu or 'aucune IA'} »")
for programme, attendu in (("codex", "Codex"), ("gemini", "Gemini CLI"), ("cursor-agent", "Cursor"), ("aider", "Aider")):
    obtenu = detecte({}, programme)
    verifier(obtenu == attendu, f"lancé depuis le programme « {programme} » : « {obtenu or 'aucune IA'} »")
NODE = shutil.which("node")
if NODE:
    paquet = TMP / "node_modules" / "@openai" / "codex" / "bin"
    paquet.mkdir(parents=True)
    (paquet / "codex.js").write_text(
        "const r = require('child_process').spawnSync(process.argv[2], ['-c', process.argv[3]], {encoding: 'utf8'});\n"
        "process.stdout.write(r.stdout || '');\n", encoding="utf-8")
    env = dict(BASE)
    obtenu = subprocess.run([NODE, str(paquet / "codex.js"), sys.executable, CODE], env=env, capture_output=True,
                            text=True).stdout.strip()
    verifier(obtenu == "Codex", f"lancé par node depuis le paquet @openai/codex : « {obtenu or 'aucune IA'} »")
else:
    print("  ·    node absent : détection des IA écrites en JavaScript non testée ici")

print("4. Confirmation humaine avant d'ouvrir le coffre")
hors_temp = str(Path.home() / "Coffre_essai_confirmation")
env = dict(BASE, SOSIE_COFFRE=hors_temp, SOSIE_SANS_CONTROLE_PARENT="")
genre, nom, raison = (lancer_via("code", CODE_ORIGINE, env).split("|") + ["", "", ""])[:3]
verifier(genre == "editeur" and nom == "VS Code" and "VS Code" in raison,
         f"commande venue de VS Code : confirmation demandée (« {raison or 'aucune'} »)")
env_temp = dict(BASE, SOSIE_SANS_CONTROLE_PARENT="")
genre, nom, raison = (lancer_via("code", CODE_ORIGINE, env_temp).split("|") + ["", "", ""])[:3]
verifier(not raison, "coffre d'essai dans le dossier temporaire : pas de confirmation")
env_ci = dict(env, GITHUB_ACTIONS="true")
genre, nom, raison = (lancer_via("code", CODE_ORIGINE, env_ci).split("|") + ["", "", ""])[:3]
verifier(not raison, "intégration continue (GitHub Actions) : pas de confirmation")
if sys.platform == "darwin":
    appli = str(Path.home() / "Applications" / "Sosie.app" / "Contents" / "MacOS" / "applet")
    genre, nom, raison = (lancer_via(appli, CODE_ORIGINE, env).split("|") + ["", "", ""])[:3]
    verifier(genre == "application" and not raison, "commande venue de l'application Sosie : pas de confirmation")
    script = "bash " + str(Path.home() / "Applications" / "Sosie.app" / "Contents" / "Resources" / "sosie-app.sh")
    genre, nom, raison = (lancer_via(script, CODE_ORIGINE, env).split("|") + ["", "", ""])[:3]
    verifier(genre != "application" and raison, f"script de l'application lancé hors de l'application : confirmation demandée (« {raison or 'aucune'} »)")

print("5. Consignes pour toutes les IA")
projet = TMP / "projet"
projet.mkdir()
statuts = ecrire_consignes(projet, "ESSAI", 11)
for fichier, destinataire in FICHIERS_CONSIGNES:
    texte = (projet / fichier).read_text(encoding="utf-8")
    verifier(statuts.get(fichier) == "cree" and texte.startswith(f"# Consignes pour {destinataire} — projet ESSAI")
             and "fermé à clé" in texte, f"{fichier} créé")
VERSION_132 = MODELE_CONSIGNES.replace(
    "(pas de `chmod` ni d'`icacls`, même après un « Permission denied » ou un « Accès refusé »)",
    "(pas de `chmod`, même après un « Permission denied »)",
).replace(
    "- En Python, utiliser l'environnement `.venv` du projet s'il existe (`.venv/bin/python` sur Mac, "
    "`.venv\\Scripts\\python.exe` sur Windows).",
    "- En Python, utiliser `.venv/bin/python` s'il existe.",
)
verifier(VERSION_132 != MODELE_CONSIGNES and "icacls" not in VERSION_132, "consignes de la version 1.3.2 reconstituées")
(projet / "AGENTS.md").write_text(VERSION_132.format(destinataire="l'IA", nom="ESSAI", utilisateur="l'utilisateur", seuil=11),
                                  encoding="utf-8")
statuts = ecrire_consignes(projet, "ESSAI", 11)
verifier(statuts.get("AGENTS.md") == "mis_a_jour" and "icacls" in (projet / "AGENTS.md").read_text(encoding="utf-8"),
         "AGENTS.md de la version 1.3.2 mis à jour")
ancien = VERSION_132.format(destinataire="Claude", nom="ESSAI", utilisateur="l'utilisateur", seuil=11)
ancien = ancien.replace(
    "un coffre fermé à clé auquel tu n'as pas accès. N'essaie jamais de l'ouvrir ni d'en changer les droits "
    "(pas de `chmod`, même après un « Permission denied »), et ne lance jamais",
    "un coffre auquel tu n'as pas accès. N'essaie jamais d'y accéder et ne lance jamais",
).replace("c'est le verrou du coffre qui doit bloquer", "c'est Claude Code et macOS qui doivent bloquer")
verifier("fermé à clé" not in ancien and "Claude Code et macOS" in ancien, "consignes de la version 1.2 reconstituées")
(projet / "CLAUDE.md").write_text("Mes notes\n\n" + ancien + "\nNote finale\n", encoding="utf-8")
statuts = ecrire_consignes(projet, "ESSAI", 11)
texte = (projet / "CLAUDE.md").read_text(encoding="utf-8")
verifier(statuts.get("CLAUDE.md") == "mis_a_jour" and "fermé à clé" in texte and "Claude Code et macOS" not in texte
         and texte.startswith("Mes notes") and texte.rstrip().endswith("Note finale"), "ancien CLAUDE.md mis à jour, notes gardées")
ecrire_consignes(projet, "ESSAI", 20)
verifier(all("inférieurs à 20" in (projet / f).read_text(encoding="utf-8") for f, _ in FICHIERS_CONSIGNES),
         "nouveau seuil reporté dans les trois fichiers")

ouvrir_coffre()
shutil.rmtree(TMP, ignore_errors=True)
print()
print("Verrou, détection et consignes : " + ("tout est bon." if not echecs else f"{len(echecs)} échec(s)."))
sys.exit(1 if echecs else 0)
