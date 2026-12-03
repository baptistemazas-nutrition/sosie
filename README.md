<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/visuels/banniere-sombre.png">
  <img src="docs/visuels/banniere-clair.png" width="100%" alt="Sosie : travailler avec l'IA sur des bases de données de santé, sans jamais lui montrer les vraies.">
</picture>

<p align="center">
  <a href="https://baptistemazas-nutrition.github.io/sosie/"><b>Site et démonstration interactive</b></a>&nbsp;&nbsp;&nbsp;&nbsp;
  <a href="LISEZMOI.md">Mode d'emploi complet</a>&nbsp;&nbsp;&nbsp;&nbsp;
  <a href="CHANGELOG.md">Nouveautés</a>
</p>

Sosie range les vraies données dans un **coffre fermé à clé**, fabrique un **sosie** fictif de la base (mêmes fichiers, mêmes colonnes, mêmes formats et mêmes pièges, aucune vraie personne), lance sur les vraies données les scripts que l'IA a écrits sur le sosie, puis **vérifie** ce qu'ils produisent avant de le lui montrer. Claude, ChatGPT, Copilot, Mistral, Gemini… : l'IA de ton choix.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/visuels/cycle-sombre.png">
  <img src="docs/visuels/cycle-clair.png" width="100%" alt="Le cycle en quatre temps. 1, le coffre : tes vraies données, fermées à clé sur ton Mac. 2, le sosie : un jumeau fictif sur lequel l'IA écrit et teste le script. 3, l'exécution : tu lances ce script sur les vraies données. 4, la vérification : seuls les résultats jugés sans risque reviennent à l'IA.">
</picture>

## Installer sur un Mac

1. Dans **GitHub Desktop** : *File › Clone Repository…* › `sosie`.
2. Dans le dossier cloné, double-clique sur **`Installer Sosie.command`**.
   En quelques minutes (connexion Internet nécessaire), l'installation :
   - installe l'outil `sosie` (Python 3.12 et ses bibliothèques, dans un environnement isolé) ;
   - crée le coffre `~/Coffre`, le ferme à clé et règle en plus Claude Code ;
   - installe l'application **Sosie** dans `~/Applications` et l'ajoute au Dock ;
   - fait un essai complet sur des données fictives (coupure d'Internet comprise), puis l'efface.

   Le compte rendu est dans `journaux/installation.txt` (non suivi par git).
3. Une fois pour toutes, exclus le coffre de Spotlight : *Réglages Système › Spotlight*, bouton *Recherche et confidentialité…* en bas, puis `+` › dossier `Coffre`.
4. Ouvre **Sosie** › **Nouveau projet**, donne un nom, choisis ta base : elle part dans le coffre, le sosie est fabriqué et le projet s'ouvre dans VS Code.

**Mettre à jour** : Sosie › *Réparer ou mettre à jour sosie* télécharge la dernière version et réinstalle tout (ou, dans GitHub Desktop, *Fetch origin* puis *Pull*, et de nouveau `Installer Sosie.command`). Dans chaque projet, refais ensuite le sosie (*Refaire le sosie d'un projet*) pour profiter des corrections.

Sans Mac ou sans l'application : `sh installer.sh` installe seulement l'outil en ligne de commande.

## Au quotidien

| Dans l'application Sosie | Équivalent dans le terminal de VS Code |
|---|---|
| Refaire le sosie d'un projet | `sosie creer` |
| Lancer un script sur les vraies données | `sosie executer scripts/analyse.R` puis `sosie verifier` |
| Vérifier les derniers résultats | `sosie verifier` |
| État et protection d'un projet | `sosie etat` |
| Ouvrir le coffre d'un projet, puis le refermer | `sosie coffre ouvrir` puis `sosie coffre fermer` |

Ces commandes, sauf `sosie etat` et `sosie coffre fermer`, refusent de tourner si c'est une IA qui les lance : c'est toi qui touches aux vraies données. Sur Mac, le script tourne dans un bac à sable de macOS, sans accès à Internet. L'IA ne lit que `donnees/` (le sosie) et `resultats_verifies/`.

## D'où vient la méthode

Écrire le code sur des données fictives, l'exécuter sur les vraies sans les regarder, contrôler chaque résultat avant qu'il sorte : les grandes plateformes de données de santé travaillent déjà ainsi. Sosie réunit ces briques sur un seul Mac, sans équipe dédiée, avec un coffre pensé pour les assistants d'IA qui savent lire le disque.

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
| `macos/` | l'application : menu AppleScript, script d'actions, icône, modes d'emploi |
| `docs/` | le site (GitHub Pages), ses caractères sous licence OFL et ses visuels |
| `tests/` | cohorte fictive de non-régression, contrôles du verrou du coffre, de la détection des IA et des consignes |
| `outils/` | régénérer l'icône et les visuels (`fabriquer_visuels.py`), et les modes d'emploi HTML (`convertir_lisezmoi.py`) |

## Sécurité

- Ce dépôt ne contient **aucune donnée réelle**, et le `.gitignore` refuse les fichiers de données. Les tests fabriquent leurs propres données fictives.
- Le coffre est fermé à clé (droits d'accès retirés) dès que Sosie ne s'en sert pas : toute lecture y est alors refusée, à une IA comme à tout programme lancé avec ton compte. Les commandes de Sosie qui touchent aux vraies données refusent de tourner quand une IA les lance (Claude Code, Codex, Copilot, Cursor, Gemini…), et Sosie écrit ses consignes dans `CLAUDE.md`, `AGENTS.md` et `GEMINI.md`. Sur Mac, les scripts lancés sur les vraies données tournent dans un bac à sable de macOS, sans accès à Internet. Avec Claude Code s'ajoutent des règles d'interdiction et un bac à sable de macOS, qui bloque vraiment l'accès. N'ajoute jamais le dossier `Coffre` à un outil d'IA.
- Ce verrou protège des erreurs, pas d'un programme décidé à le contourner : un logiciel lancé avec ton compte pourrait remettre les droits du coffre. Le détail est dans la partie « La protection » du [mode d'emploi complet](LISEZMOI.md).
- Par défaut, `sosie configurer` active le bac à sable de Claude Code dans tous les projets, pour qu'aucun ne puisse lire le coffre. Pour le limiter aux projets Sosie : `sosie configurer --bac-a-sable projets`.

## Développement

- `sosie autotest` : contrôle rapide de bout en bout.
- `tests/lancer_tests.sh` : non-régression complète sur une cohorte fictive de 312 patients (une dizaine de formats), puis cohérence entre la documentation, le site et le code (`tests/verifier_documentation.py`, qui rejoue aussi la démonstration du site avec le vrai sosie). À lancer dans le Terminal : sosie refuse volontairement de tourner sous Claude Code.
- GitHub Actions : à chaque envoi, installation, analyse statique et non-régression sous Linux ; pour chaque pull request (ou à la main), sur un Mac Apple silicon et un Mac Intel : installation complète, non-régression, bac à sable et coupure d'Internet (`tests/verifier_bac_a_sable.py`) et toutes les actions de l'application sur des données fictives (`tests/verifier_application.sh`), et R, Quarto, R Markdown et Jupyter dans le bac à sable (`tests/verifier_documents.sh`).
- [`VERIFICATION.md`](VERIFICATION.md) : chaque promesse du site et des modes d'emploi, avec le code qui la tient et le test qui la contrôle.
- Identité visuelle : `outils/visuels.html` est la source de l'icône, des bannières et de l'image d'aperçu ; `python3 outils/fabriquer_visuels.py` les régénère (Playwright et Pillow).
- Conventions : textes et code en français, pas de commentaires dans le code, version dans `src/sosie/__init__.py` et `pyproject.toml`.

## Propriété intellectuelle

© 2026 Baptiste Mazas, tous droits réservés. Sosie s'installe et s'utilise librement à titre personnel ou pour les soins, l'enseignement et la recherche académique. Le code, les textes et le design ne peuvent être ni copiés, ni modifiés, ni redistribués, ni exploités commercialement sans mon accord écrit : voir la [licence](LICENSE). Les caractères EB Garamond et Atkinson Hyperlegible, eux, restent sous leur propre licence libre (OFL, voir `docs/polices/`).

Vous souhaitez développer ce projet avec moi, l'intégrer à votre offre ou obtenir une licence ? Écrivez-moi sur [LinkedIn](https://www.linkedin.com/in/baptiste-mazas-577219182/).
