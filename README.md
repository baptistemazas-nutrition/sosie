<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/visuels/banniere-sombre.png">
  <img src="docs/visuels/banniere-clair.png" width="100%" alt="Sosie : ton code avec l'IA, tes données sans elle.">
</picture>

<p align="center">
  <a href="https://baptistemazas-nutrition.github.io/sosie/"><b>Site et démonstration interactive</b></a>&nbsp;&nbsp;&nbsp;&nbsp;
  <a href="LISEZMOI.md">Mode d'emploi complet</a>&nbsp;&nbsp;&nbsp;&nbsp;
  <a href="CHANGELOG.md">Nouveautés</a>
</p>

**Ton code avec l'IA. Tes données sans elle.**

Sosie range les vraies données dans un **coffre fermé à clé**, fabrique un **sosie** fictif de la base (mêmes fichiers, mêmes colonnes, mêmes formats et mêmes pièges, aucune vraie personne) sur lequel l'IA écrit ton code, lance ce code sur les vraies données, sur ton ordinateur, puis **vérifie** ce qu'il produit avant de le lui montrer. Claude, ChatGPT, Copilot, Mistral, Gemini… : l'IA de ton choix.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/visuels/cycle-sombre.png">
  <img src="docs/visuels/cycle-clair.png" width="100%" alt="Le cycle en quatre temps. 1, le coffre : tes vraies données, fermées à clé sur ton ordinateur. 2, le sosie : un double fictif sur lequel l'IA écrit et teste ton code. 3, l'exécution : ton code, repris sur tes vraies données, chez toi. 4, la vérification : si tu veux, seuls les résultats sans risque vont à l'IA.">
</picture>

## Installer (Mac ou Windows, une ligne à copier)

**Sur Mac** : ouvre le Terminal (⌘ Espace, « Terminal »), colle cette ligne et appuie sur Entrée.

```
curl -fsSL https://raw.githubusercontent.com/baptistemazas-nutrition/sosie/main/macos/installer-en-ligne.sh | bash
```

**Sur Windows 10 ou 11** : appuie sur Windows + R, colle cette ligne et appuie sur Entrée. Pas besoin d'être administrateur du PC.

```
powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/baptistemazas-nutrition/sosie/main/windows/installer.ps1 | iex"
```

En quelques minutes (connexion Internet nécessaire), l'installation :
- installe l'outil `sosie` (Python 3.12 et ses bibliothèques, dans un environnement isolé) ;
- crée le coffre (`~/Coffre`, ou `C:\Users\toi\Coffre`), le ferme à clé et règle en plus Claude Code ;
- installe l'application **Sosie** (Dock sur Mac ; Bureau et menu Démarrer sur Windows) ;
- fait un essai complet sur des données fictives, puis l'efface.

Ensuite, ouvre **Sosie** › **Nouveau projet** et choisis ta base : elle part dans le coffre et le sosie est fabriqué. Chaque projet a sa page, en trois étapes : *tes vraies données, au coffre* ; *ton code, avec l'IA*, dans l'outil de ton choix (VS Code, RStudio, Positron…) ; *ton code, sur les vraies données* : ton IA fermée, tu le reprends sur ta vraie base, dans ton logiciel. Pour montrer des résultats à l'IA, « Lancer un script… » les fait vérifier d'abord. Pour essayer sans risque : *Projet d'exemple*, avec des données fictives et un script prêt à lancer. Sur Mac, fais une fois Réglages › *Exclure le coffre de Spotlight*.

Autres façons : télécharger l'archive ZIP (ou cloner le dépôt dans GitHub Desktop), puis double-cliquer sur `Installer Sosie.command` (Mac) ou `windows\Installer Sosie.cmd` (Windows). Le compte rendu est dans `journaux/installation.txt` (Mac, non suivi par git) ou `%LOCALAPPDATA%\Sosie\journaux\installation.txt` (Windows). `sh installer.sh` installe seulement l'outil en ligne de commande (Mac, Linux).

**Mettre à jour** : Sosie › Réglages › *Réparer ou mettre à jour Sosie* télécharge la dernière version, réinstalle tout et rouvre Sosie. Sur la page de chaque projet, refais ensuite le sosie (*Refaire le sosie*) pour profiter des corrections.

## Au quotidien

| Sur la page du projet, dans Sosie | Équivalent dans le terminal de VS Code |
|---|---|
| Refaire le sosie | `sosie creer` |
| Lancer un script… | `sosie executer scripts/analyse.R` puis `sosie verifier` |
| Voir les vrais résultats | `sosie coffre ouvrir`, puis le dossier `executions/…/resultats` du coffre du projet |
| Revérifier les résultats | `sosie verifier` |
| Vérifier la protection | `sosie etat` |
| Ouvrir le coffre du projet…, puis Refermer le coffre à clé | `sosie coffre ouvrir` puis `sosie coffre fermer` |
| Travailler sur les vraies données…, puis Ouvrir dans RStudio | `sosie seance --rstudio` |
| Récupérer une copie hors du coffre… | `sosie coffre ouvrir`, copie du dossier `donnees/` du coffre du projet, puis `sosie coffre fermer` |

Ces commandes, sauf `sosie etat` et `sosie coffre fermer`, refusent de tourner si c'est une IA qui les lance : c'est toi qui touches aux vraies données. Lancées depuis le terminal d'un éditeur où une IA peut taper des commandes (VS Code…), elles demandent d'abord ta confirmation dans une fenêtre. Sur Mac, le script tourne dans un bac à sable de macOS, sans accès à Internet ; sur Windows, Sosie vérifie avant qu'il ne fait pas appel à Internet. L'IA ne lit que `donnees/` (le sosie) et `resultats_verifies/`.

## D'où vient la méthode

Écrire le code sur des données fictives, l'exécuter sur les vraies sans les regarder, contrôler chaque résultat avant qu'il sorte : les grandes plateformes de données de santé travaillent déjà ainsi. Sosie réunit ces briques sur un seul ordinateur, Mac ou PC, sans équipe dédiée, avec un coffre pensé pour les assistants d'IA qui savent lire le disque.

- [OpenSAFELY](https://docs.opensafely.org/ehrql/tutorials/dummy-data/what-is-dummy-data/) (Royaume-Uni) : code mis au point sur des données factices, exécuté à distance, chaque résultat relu avant sa sortie.
- [Simulacrum et le registre du cancer anglais](https://pmc.ncbi.nlm.nih.gov/articles/PMC12446092/) : code écrit sur une copie synthétique publique, lancé sur les vraies données par des analystes habilités (Kafatos et al., *Ther Innov Regul Sci*, 2025).
- [Données synthétiques du SNDS](https://www.data.gouv.fr/datasets/donnees-synthetiques-de-la-base-principales-du-systeme-national-des-donnees-de-sante) (Health Data Hub) : tables fictives pour préparer ses programmes avant l'autorisation d'accès.
- [ACRO](https://github.com/AI-SDC/ACRO), issu du projet SACRO : contrôle automatique des résultats avant leur sortie d'un environnement sécurisé.
- [Gehling et Heinsberg](https://pmc.ncbi.nlm.nih.gov/articles/PMC13791217/) (*Biol Res Nurs*, 2026) : le même principe appliqué à l'IA générative, sous forme de recommandations.

## Documentation

- Site et démonstration interactive : <https://baptistemazas-nutrition.github.io/sosie/>.
- Mode d'emploi rapide : [`macos/mode-emploi.html`](macos/mode-emploi.html) (aussi dans l'application, *Mode d'emploi*).
- Mode d'emploi complet : [`LISEZMOI.md`](LISEZMOI.md) — formats, options, vérification, pseudonymisation, limites connues.
- Historique des versions : [`CHANGELOG.md`](CHANGELOG.md).

## Organisation du dépôt

| Dossier ou fichier | Contenu |
|---|---|
| `src/sosie/` | l'outil (profil des données, génération du sosie, exécution, vérification, formats) |
| `installer.sh` | installation de l'outil seul, avec des versions de bibliothèques figées (`contraintes.txt`, `construction.txt`) |
| `Installer Sosie.command` | installation complète sur Mac : outil, application, vérifications, essai |
| `macos/` | l'application Mac : menu AppleScript, script d'actions, icône, modes d'emploi, installation en une ligne |
| `windows/` | l'application Windows (PowerShell, fenêtres Windows), l'installation complète et l'installation en une ligne |
| `docs/` | le site (GitHub Pages), ses caractères sous licence OFL et ses visuels |
| `tests/` | cohorte fictive de non-régression, contrôles du verrou du coffre, de la détection des IA et des consignes |
| `outils/` | régénérer l'icône et les visuels (`fabriquer_visuels.py`), et les modes d'emploi HTML (`convertir_lisezmoi.py`) |

## Sécurité

- Ce dépôt ne contient **aucune donnée réelle**, et le `.gitignore` refuse les fichiers de données. Les tests fabriquent leurs propres données fictives.
- Le coffre est fermé à clé (droits d'accès retirés sur Mac, accès réservé au système sur Windows) dès que Sosie ne s'en sert pas : toute lecture y est alors refusée, à une IA comme à tout programme lancé avec ton compte. Les commandes de Sosie qui touchent aux vraies données refusent de tourner quand une IA les lance (Claude Code, Codex, Copilot, Cursor, Gemini…) et, lancées depuis un éditeur où une IA peut taper des commandes, demandent une confirmation dans une fenêtre ; Sosie écrit ses consignes dans `CLAUDE.md`, `AGENTS.md` et `GEMINI.md`. Sur Mac, les scripts lancés sur les vraies données tournent dans un bac à sable de macOS, sans accès à Internet ; sur Windows, qui ne le permet pas, Sosie cherche avant le lancement les accès à Internet du script. Avec Claude Code s'ajoutent des règles d'interdiction et, sur Mac, un bac à sable qui bloque vraiment l'accès. N'ajoute jamais le dossier `Coffre` à un outil d'IA.
- Ce verrou protège des erreurs, pas d'un programme décidé à le contourner : un logiciel lancé avec ton compte pourrait remettre les droits du coffre. Le détail est dans la partie « La protection » du [mode d'emploi complet](LISEZMOI.md).
- Par défaut, `sosie configurer` active le bac à sable de Claude Code dans tous les projets, pour qu'aucun ne puisse lire le coffre. Pour le limiter aux projets Sosie : `sosie configurer --bac-a-sable projets`.

## Développement

- `sosie autotest` : contrôle rapide de bout en bout.
- `tests/lancer_tests.sh` : non-régression complète sur une cohorte fictive de 312 patients (une dizaine de formats), puis cohérence entre la documentation, le site et le code (`tests/verifier_documentation.py`, qui rejoue aussi la démonstration du site avec le vrai sosie). À lancer dans le Terminal : sosie refuse volontairement de tourner sous Claude Code.
- GitHub Actions : à chaque envoi, installation, analyse statique et non-régression sous Linux ; pour chaque pull request (ou à la main), sur un Mac Apple silicon et un Mac Intel : installation complète (et en une ligne), non-régression, bac à sable et coupure d'Internet (`tests/verifier_bac_a_sable.py`) et toutes les actions de l'application sur des données fictives (`tests/verifier_application.sh`), et R, Quarto, R Markdown et Jupyter dans le bac à sable (`tests/verifier_documents.sh`) ; sur Windows : installation en une ligne sans droits d'administrateur, toutes les actions de l'application (`tests/verifier_application_windows.ps1`), verrou du coffre, détection des IA et non-régression.
- [`VERIFICATION.md`](VERIFICATION.md) : chaque promesse du site et des modes d'emploi, avec le code qui la tient et le test qui la contrôle.
- Identité visuelle : `outils/visuels.html` est la source de l'icône, des bannières et de l'image d'aperçu ; `python3 outils/fabriquer_visuels.py` les régénère (Playwright et Pillow).
- Conventions : textes et code en français, pas de commentaires dans le code, version dans `src/sosie/__init__.py` et `pyproject.toml`.

## Comment citer

Pour citer Sosie dans un article, une thèse ou un mémoire, en précisant la version utilisée :

Mazas B. Sosie : travailler avec l'IA sur des bases de données de santé, sans jamais lui montrer les vraies [logiciel]. 2026. https://github.com/baptistemazas-nutrition/sosie

Le fichier [CITATION.cff](CITATION.cff) donne ces informations dans un format que lisent les gestionnaires de références comme Zotero ; sur GitHub, le bouton « Cite this repository » les met en forme (APA, BibTeX). Le code est archivé à long terme par [Software Heritage](https://archive.softwareheritage.org/browse/origin/?origin_url=https://github.com/baptistemazas-nutrition/sosie).

## Licence

© 2026 Baptiste Mazas. Sosie est un logiciel libre et gratuit, publié sous licence [GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0) : chacun peut l'installer, l'utiliser, l'étudier, le modifier et le partager sans rien payer. En échange, toute version modifiée diffusée, y compris lorsqu'elle est proposée en ligne comme un service, doit rester sous la même licence et publier son code : personne ne peut en faire un produit fermé. Les caractères EB Garamond et Atkinson Hyperlegible restent sous leur propre licence libre (OFL, voir `docs/polices/`).

Vous souhaitez développer ce projet avec moi ? Écrivez-moi sur [LinkedIn](https://www.linkedin.com/in/baptiste-mazas-577219182/).
