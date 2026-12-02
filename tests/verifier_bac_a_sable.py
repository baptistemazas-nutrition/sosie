import json
import os
import socket
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

if sys.platform != "darwin":
    print("Test réservé à macOS : ignoré ici.")
    sys.exit(0)

from sosie.execution import bac_a_sable_mac

SONDE = r'''
import errno, json, socket, sys
r = {}
def essai(nom, f):
    try:
        f()
        r[nom] = "ok"
    except socket.gaierror:
        r[nom] = "nom_introuvable"
    except OSError as e:
        r[nom] = errno.errorcode.get(e.errno, type(e).__name__) if e.errno else type(e).__name__
def connecter(hote, port):
    def f():
        socket.create_connection((hote, port), timeout=3).close()
    return f
def unix():
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(3)
    s.connect(sys.argv[2])
    s.close()
def ecrire(chemin):
    def f():
        with open(chemin, "w") as fh:
            fh.write("x")
    return f
def lire(chemin):
    def f():
        with open(chemin) as fh:
            fh.read()
    return f
essai("externe", connecter("192.0.2.1", 9))
essai("local_ip", connecter("127.0.0.1", int(sys.argv[1])))
essai("local_nom", connecter("localhost", int(sys.argv[1])))
essai("dns", lambda: socket.getaddrinfo("example.com", 443))
essai("unix", unix)
essai("ecrire_projet", ecrire(sys.argv[3]))
essai("lire_donnees", lire(sys.argv[4]))
essai("ecrire_execution", ecrire(sys.argv[5]))
print(json.dumps(r))
'''

REFUS = ("EPERM", "EACCES")
echecs = []


def controle(condition, message):
    print(("  ✓ " if condition else "  ✗ ") + message)
    if not condition:
        echecs.append(message)


def serveur_tcp():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    s.listen(16)

    def accepter():
        while True:
            try:
                c, _ = s.accept()
                c.close()
            except OSError:
                return

    threading.Thread(target=accepter, daemon=True).start()
    return s


def serveur_unix(chemin):
    s = socket.socket(socket.AF_UNIX)
    s.bind(chemin)
    s.listen(4)

    def accepter():
        while True:
            try:
                c, _ = s.accept()
                c.close()
            except OSError:
                return

    threading.Thread(target=accepter, daemon=True).start()
    return s


with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
    tmp = Path(os.path.realpath(tmp))
    projet = tmp / "projet"
    execution = tmp / "execution"
    (projet / "donnees").mkdir(parents=True)
    (projet / "donnees" / "FICHE_SOSIE.md").write_text("fiche fictive", encoding="utf-8")
    execution.mkdir()
    tcp = serveur_tcp()
    prise = str(tmp / "s.sock")
    unix = serveur_unix(prise)
    port = str(tcp.getsockname()[1])

    def sonder(prefixe):
        commande = [*prefixe, sys.executable, "-c", SONDE, port, prise,
                    str(projet / "ecrit_par_le_script.txt"), str(projet / "donnees" / "FICHE_SOSIE.md"),
                    str(execution / "resultat.txt")]
        sortie = subprocess.run(commande, capture_output=True, text=True, timeout=120)
        try:
            return json.loads(sortie.stdout.strip().splitlines()[-1])
        except (IndexError, ValueError):
            print(sortie.stdout, sortie.stderr)
            return {}

    print("== Isolement par défaut (sosie executer)")
    prefixe, mode, coupe = bac_a_sable_mac(projet, execution, tmp)
    controle(prefixe is not None, f"bac à sable macOS actif (mode {mode})")
    controle(coupe, "Internet annoncé comme coupé")
    r = sonder(prefixe or [])
    print("  résultats :", json.dumps(r, ensure_ascii=False))
    controle(r.get("externe") in REFUS, "connexion vers l'extérieur refusée par macOS")
    controle(r.get("local_ip") == "ok", "connexion locale (127.0.0.1) permise, utile à R et Jupyter")
    controle(r.get("ecrire_projet") in REFUS, "écriture dans le dossier du projet refusée")
    controle(r.get("lire_donnees") in REFUS, "lecture du sosie (donnees/) refusée")
    controle(r.get("ecrire_execution") == "ok", "écriture dans le dossier de l'exécution permise")
    controle(not (projet / "ecrit_par_le_script.txt").exists(), "aucun fichier écrit dans le projet")
    controle(r.get("local_nom") == "ok", "connexion locale par le nom localhost permise (R en parallèle)")
    controle(r.get("dns") not in ("ok", None), f"résolution d'un nom de domaine impossible ({r.get('dns')})")
    controle(r.get("unix") in REFUS, "prise Unix refusée, comme l'annonce la documentation")

    print("== Avec --internet")
    prefixe, mode, coupe = bac_a_sable_mac(projet, execution, tmp, internet=True)
    controle(prefixe is not None and not coupe, f"bac à sable actif, Internet laissé ouvert (mode {mode})")
    r = sonder(prefixe or [])
    print("  résultats :", json.dumps(r, ensure_ascii=False))
    controle(r.get("externe") not in REFUS, "connexion vers l'extérieur non bloquée par macOS")
    controle(r.get("ecrire_projet") in REFUS, "écriture dans le projet toujours refusée")
    tcp.close()
    unix.close()

print()
print("Isolement : tout est bon." if not echecs else f"{len(echecs)} problème(s) d'isolement.")
sys.exit(1 if echecs else 0)
