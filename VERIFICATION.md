# Ce que Sosie promet, et comment c'est vérifié

Chaque promesse du [site](https://baptistemazas-nutrition.github.io/sosie/), du README et des modes d'emploi est
reprise ici, avec le code qui la tient et le contrôle automatique qui la vérifie. Les contrôles tournent dans
GitHub Actions (onglet *Actions* du dépôt) : sous Linux à chaque envoi, et sur deux Mac pour chaque pull request
(Apple silicon avec la dernière version de macOS, Intel avec macOS 15) : installation complète, application, bac à sable. Dernière relecture complète : 2 décembre 2026, version 1.3.2.

Les contrôles n'utilisent que des données fictives (`tests/fabriquer_donnees_essai.py`, `sosie autotest`).

## Le coffre

| Promesse | Code | Contrôle |
|---|---|---|
| Le coffre `~/Coffre` est fermé à clé (droits 000) dès que Sosie ne s'en sert pas : les programmes lancés avec ton compte, IA comprises, ne peuvent pas le lire | `src/sosie/config.py` : `fermer_coffre`, `ouvrir_coffre`, `coffre_ouvert` | `tests/verifier_verrou.py` (droits 000, lecture refusée, refermé après chaque commande, commandes simultanées) ; `tests/lancer_tests.sh` (parcours complet, coffre fermé à chaque étape) ; installation sur Mac : `coffre_ferme=oui`, `coffre_lisible=non`, `coffre_ferme_apres_essai=oui` ; `sosie autotest` |
| Sosie l'ouvre le temps de ses actions, puis le referme | `src/sosie/cli.py` : `main`, `besoin_du_coffre` | mêmes contrôles ; `tests/verifier_application.sh` vérifie le coffre fermé après chaque action de l'application |
| Un fichier témoin permet de tester la protection | `src/sosie/config.py` : `creer_temoin` | installation : `temoin=present` ; `tests/lancer_tests.sh` : témoin illisible coffre fermé |

## Les IA

| Promesse | Code | Contrôle |
|---|---|---|
| Les commandes qui touchent aux vraies données refusent de tourner quand une IA les lance : `configurer`, `projet`, `creer` (sauf `--depuis-schema`, sans vraie donnée), `executer`, `verifier`, `schema`, `pseudonymiser`, `reidentifier`, `desinstaller`, `coffre ouvrir`, `coffre projets`. Restent permises, car elles n'ouvrent pas le coffre : `etat`, `coffre`, `coffre fermer`, `autotest` | `src/sosie/config.py` : `dans_une_ia`, `refuser_si_ia` ; appels dans `src/sosie/cli.py` | `tests/verifier_verrou.py` (IA reconnues par leurs variables et par les programmes parents) ; `tests/lancer_tests.sh` (Codex, Gemini, Cursor, Copilot, OpenCode : coffre et exécution refusés) ; installation : `refus_autres_ia=oui` |
| Consignes pour l'IA dans `CLAUDE.md` (Claude Code), `GEMINI.md` (Gemini CLI) et `AGENTS.md` (Codex, Cursor, GitHub Copilot) | `src/sosie/cli.py` : `ecrire_consignes` | `tests/verifier_verrou.py` (création, mise à jour, seuil repris) ; `tests/lancer_tests.sh` ; installation : `consignes_ia=oui` |
| Avec Claude Code : règles d'interdiction et bac à sable de macOS | `src/sosie/cli.py` : `proteger_claude` ; `src/sosie/config.py` | installation : réglages relevés dans le journal (`claude_sandbox`, `claude_regles_coffre`) et, si Claude Code est installé, essai réel de lecture du témoin (`claude_protection`) |

## Le sosie

| Promesse | Code | Contrôle |
|---|---|---|
| Aucun vrai identifiant ni vrai nom ; textes libres remplacés ; modalités portées par moins de 11 individus remplacées par `MODALITE_RARE` | `src/sosie/generation.py` : `fabriquer_sosie` ; `src/sosie/profil.py` | `sosie autotest` ; `tests/verifier_sosie.py` (cohorte fictive de 312 patients) ; installation : `essai_fuite_noms=aucune`, `essai_fuite_ids=aucune` |
| Mêmes fichiers, colonnes, types, formats et jointures | idem | `sosie autotest` (jointures, visites dans l'ordre, nombres à virgule) ; `tests/verifier_sosie.py` |
| Formats : CSV et TXT, Excel, SAS, SPSS, Stata, Parquet, Feather, R, SQLite, JSON | `src/sosie/formats.py` : `EXTENSIONS`, `lire_fichier`, `ecrire_fichier` | `sosie autotest` (chaque format lu, reproduit et relu) ; `tests/verifier_documentation.py` (extensions annoncées reconnues) |
| Seuil de 11 individus par défaut | `src/sosie/config.py` : `SEUIL_DEFAUT` | `tests/verifier_documentation.py` |

## L'exécution sur les vraies données

| Promesse | Code | Contrôle |
|---|---|---|
| Le script tourne sur une copie, dans le coffre ; ce qu'il produit y reste jusqu'à la vérification | `src/sosie/execution.py` : `executer` | `tests/lancer_tests.sh` ; installation : `essai_executer_py=0` ; `tests/verifier_application.sh` (rien n'est écrit dans le projet) |
| Sur Mac, bac à sable de macOS : le script ne peut ni écrire dans le dossier du projet, ni relire le sosie | `src/sosie/execution.py` : `profil_sbpl`, `essai_bac_a_sable`, `bac_a_sable_mac` | `tests/verifier_bac_a_sable.py` (sur Mac) ; `sosie autotest` sur Mac |
| Sur Mac, Internet est coupé pour le script ; les connexions locales (R en parallèle, Jupyter) restent permises ; `--internet` l'autorise, avec un avertissement | `src/sosie/execution.py` : `RESEAU_SBPL`, `internet_bloque`, `bac_a_sable_mac` ; `src/sosie/cli.py` : `cmd_executer`, `diagnostiquer_echec` | `tests/verifier_bac_a_sable.py` (connexion extérieure refusée par macOS, résolution des noms de domaine et prises Unix refusées, connexion locale permise par adresse et par le nom `localhost`, et l'inverse avec `--internet`) ; installation : `essai_internet_coupe=oui` (un vrai script, lancé par `sosie executer`, tente de sortir) ; `sosie autotest` sur Mac |
| Dans ce bac à sable, les outils d'analyse fonctionnent : script R, R en parallèle (`makeCluster`), Python avec `multiprocessing`, documents Quarto avec R ou avec Python (Jupyter), R Markdown ; un téléchargement est refusé et Sosie explique pourquoi ; `--internet` le permet, avec un avertissement | `src/sosie/execution.py` : `commande_pour`, `environnement_execution` | `tests/verifier_documents.sh` (sur Mac, avec R, Pandoc et Quarto installés) ; installation : `essai_executer_R=0` |
| Si macOS refuse ce bac à sable, Sosie le dit avant de lancer le script | `src/sosie/execution.py` : `executer` (messages « Isolement macOS indisponible », « Internet n'a pas pu être coupé ici ») | lecture du code |

## La vérification des résultats

| Promesse | Code | Contrôle |
|---|---|---|
| ⛔ pour les vrais identifiants, noms et dates de naissance ; ⚠️ pour les effectifs inférieurs à 11 et les lignes individuelles ; 👁 pour les images et documents ; ✅ seulement pour ce qui passe tous les contrôles | `src/sosie/verification.py` : `verifier`, `verifier_fichier` | `tests/verifier_documentation.py` (les quatre fichiers de la démonstration du site, rejoués avec le vrai sosie : mêmes verdicts) ; installation : `essai_liste_bloquee=oui` ; `tests/verifier_application.sh` (agrégat transmis, liste nominative retenue) |
| Si des vraies données reproduites dans le sosie ne peuvent plus être relues au moment de la vérification, rien n'est classé ✅ | `src/sosie/verification.py` : `construire_sensibles`, `MOTIF_ILLISIBLES` | `tests/verifier_documentation.py` (fichier endommagé : ⚠️ ; fichier jamais reproduit, comme un JSON non tabulaire : sans effet) |
| Seuls les fichiers ✅ (ou forcés après relecture) sont copiés dans `resultats_verifies/` ; les détails avec les valeurs restent dans le coffre | `src/sosie/verification.py` : `verifier` | `tests/lancer_tests.sh` ; `tests/verifier_application.sh` ; installation |

## L'application

| Promesse | Code | Contrôle |
|---|---|---|
| Chaque choix du menu lance une action qui existe | `macos/Sosie.applescript`, `macos/sosie-app.sh` | `tests/verifier_documentation.py` (toutes les actions appelées sont définies) ; installation : `application=ok` (application compilée et installée) |
| Les actions fonctionnent de bout en bout : nouveau projet (copier ou déplacer la base), ajout de données, script sur les vraies données, vérification, état, sosie refait, données d'exemple, liste des projets | `macos/sosie-app.sh` | `tests/verifier_application.sh` (sur Mac, données fictives) |
| « Réparer ou mettre à jour sosie » installe la dernière version : par git si le dossier d'installation est un clone, sinon en la téléchargeant sur GitHub ; sans Internet, la version installée est réparée | `macos/sosie-app.sh` : `action_reparer`, `telecharger_version` | `tests/verifier_application.sh` (téléchargement et décompression de la dernière version) ; installation complète sur Mac |

## La documentation et le site

| Promesse | Contrôle |
|---|---|
| Les commandes et options citées existent ; les libellés du menu cités sont ceux de l'application ; la version affichée est la bonne | `tests/verifier_documentation.py` |
| Les modes d'emploi HTML sont à jour par rapport à `LISEZMOI.md` | `tests/verifier_documentation.py` (régénération et comparaison) |
| Le site ne charge rien depuis un autre site ; ses liens internes, images et caractères existent | `tests/verifier_documentation.py` |
| Aucune formulation dépassée (Launchpad, ancien chemin de Spotlight, ouverture par clic droit seul…) | `tests/verifier_documentation.py` |
| macOS 12 ou plus récent : les bibliothèques figées dans `contraintes.txt` existent pour macOS 12 (pyarrow 26.0.1 en demande 12 au minimum ; numpy, pandas, pyreadstat et pyreadr, moins) | vérifié sur PyPI le 2 décembre 2026 ; les contrôles automatiques tournent sur macOS 15 (Intel) et sur la dernière version de macOS (Apple silicon) |

## Sources citées par le site et les modes d'emploi

Vérifiées le 2 décembre 2026.

- OpenSAFELY : code mis au point sur des données factices, exécuté à distance, résultats relus avant leur sortie ([documentation](https://docs.opensafely.org/ehrql/tutorials/dummy-data/what-is-dummy-data/)).
- Kafatos et al., *Ther Innov Regul Sci*, 2025 : modèle Simulacrum du registre du cancer anglais, 18 projets, 2,3 mois en moyenne du début du code à la sortie des résultats ([résumé](https://healthdatainsight.org.uk/leveraging-synthetic-data-to-facilitate-research-a-collaborative-model-for-analyzing-sensitive-national-cancer-registry-data-in-england/)).
- Base ParaBios de la Plateforme des données de santé : créée le 6 juillet 2026, Licence Ouverte 2.0, archive d'environ 1,5 Go, 8 fichiers Parquet au schéma SNDS 2023 (6 tables DCIR, `IR_BEN_R`, `IR_IMB_R`), sans PMSI, « n'intègre pas de cohérence médicale » ([data.gouv.fr](https://www.data.gouv.fr/datasets/base-parabios-extraction-synthetique-vraisemblable-du-snds)).
- Données synthétiques de la base principale du SNDS, 50 patients fictifs ([data.gouv.fr](https://www.data.gouv.fr/datasets/donnees-synthetiques-de-la-base-principales-du-systeme-national-des-donnees-de-sante)).
- ACRO, issu du projet SACRO ([dépôt](https://github.com/AI-SDC/ACRO)).
- Gehling et Heinsberg, *Biol Res Nurs*, 2026 (doi:10.1177/10998004261489817) : l'IA écrit et corrige le code sur un jeu synthétique aux mêmes noms et types de variables ; le code tourne ensuite sur les vraies données dans un environnement restreint, sans accès inutile aux fichiers ni au réseau ([article](https://pmc.ncbi.nlm.nih.gov/articles/PMC13791217/)).
- Apple, exclure un dossier de Spotlight : *Réglages Système › Spotlight › Recherche et confidentialité…* (libellé relevé sur un Mac en français sous macOS 26) ([guide d'utilisation du Mac](https://support.apple.com/guide/mac-help/mchl1bb43b84/mac)).

## Ce que Sosie ne garantit pas

- Sosie n'est pas une certification d'anonymat : le sosie garde des informations tirées des vraies données (effectifs, plages de valeurs, modalités fréquentes) ; son usage se valide avec ton DPO.
- La vérification repose sur des règles : elle peut manquer une valeur identifiante transformée (recodée, tronquée), et le « secret secondaire » (une case masquée qui se recalcule) reste à ta charge. Les images et documents (👁) ne sont pas vérifiés automatiquement.
- Le verrou du coffre protège des erreurs, pas d'un programme décidé à le contourner : un logiciel lancé avec ton compte peut remettre les droits du coffre. Les programmes du système (sauvegardes Time Machine, logiciels de sécurité gérés par l'hôpital) peuvent le lire : chiffre tes sauvegardes.
- La coupure d'Internet et le bac à sable n'existent que sur Mac. Si macOS refuse le bac à sable, le script tourne quand même, avec un avertissement ; `--internet` rouvre l'accès à Internet. Les prises Unix étant refusées, un script qui en dépend (rare : `multiprocessing.Manager` en Python) échoue sans `--internet`.
- Sur Linux, l'outil sert aux tests : pas de bac à sable, pas de coupure d'Internet.
- Un fichier du coffre que Sosie ne sait pas lire (JSON non tabulaire, fichier vide…) n'est ni reproduit dans le sosie ni comparé aux résultats ; la fiche du sosie le signale.
- Les contrôles automatiques tournent sur les Mac de GitHub (dernière version de macOS sur Apple silicon, macOS 15 sur Intel), pas sur chaque version depuis macOS 12.
