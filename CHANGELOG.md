# Historique des versions

## 1.7.0 — décembre 2026

- **L'IA écrit ton code ; ensuite, il est à toi.** La page du projet le dit sans détour. Étape 2, *ton code, avec l'IA* : dans l'outil de ton choix (VS Code, RStudio, Positron, Cursor…), sur le sosie. Étape 3, *ton code, sur les vraies données* : ton IA fermée, tu reprends ton code sur tes vraies données, dans ton logiciel habituel.
- **« Ouvrir dans RStudio »** à côté de « Ouvrir dans VS Code » quand RStudio est installé : le projet s'ouvre avec son fichier `.Rproj` (créé s'il manque), pour que `donnees/…` se lise tel quel. « Ouvrir le dossier du projet » sert pour tout autre logiciel.
- **« Travailler sur les vraies données… »** : après un rappel de fermer ses outils d'IA, Sosie ouvre dans RStudio, ou dans le Finder (l'Explorateur sur Windows), une copie de travail préparée dans le coffre : tes scripts et tes vraies données, aux mêmes noms que le sosie. Ton code s'y lance sans rien changer.
- **Le coffre n'est pas une prison** : « Récupérer une copie hors du coffre… » copie tes vraies données dans le dossier de ton choix, puis referme le coffre à clé et ouvre la copie. Sosie refuse le dossier du projet (l'IA le lit) et le coffre lui-même, et rappelle que la copie n'est plus protégée : à garder loin des outils d'IA, à supprimer quand on n'en a plus besoin.
- **Le lancement vérifié devient facultatif** : « Lancer un script… » passe dans l'encadré « Montrer des résultats à l'IA », pour faire interpréter des résultats réels par l'IA : Sosie lance le script dans le coffre et ne lui copie que les résultats sans risque.
- Guides, site et README suivent ce parcours. Le parcours automatique de la fenêtre essaie les nouveaux boutons, dont la copie hors du coffre (refusée dans le projet, réussie ailleurs, coffre refermé ensuite), dans l'aperçu et dans la vraie application sur Mac et sur Windows.

## 1.6.0 — décembre 2026

- **Un slogan, et un seul parcours** : « Ton code avec l'IA. Tes données sans elle. » La page d'accueil, chaque page de projet, le site, les guides et les images suivent les mêmes trois étapes : *tes vraies données, au coffre* ; *ton code, avec l'IA* ; *ton code, sur les vraies données*. L'étape à faire est mise en avant ; quand le sosie est prêt et qu'aucun script n'existe encore, Sosie propose une première demande à copier pour l'IA.
- **Tes vrais résultats, en un clic** : après un lancement, « Voir les vrais résultats » ouvre le dossier des résultats dans le coffre (après une mise en garde sur les outils d'IA), puis un bouton le referme à clé. « Résultats pour l'IA » ouvre `resultats_verifies/`.
- **Résultats lisibles** : après un lancement ou une vérification, chaque fichier produit s'affiche avec son verdict (✅ partageable, ⚠️ à revoir, ⛔ bloqué) et la raison. Le journal technique se replie sous « Détail technique » ; il s'ouvre de lui-même en cas d'échec, avec la marche à suivre. Pendant une action, la fenêtre montre l'étape en cours ; si tu vas ailleurs dans Sosie, un rappel dans la colonne de gauche ramène à l'action.
- **Nouveau projet plus simple** : on choisit d'abord ses vraies données, le nom du projet est proposé d'après le fichier, et « Créer sans données pour l'instant » remplace « Plus tard ».
- **Projet d'exemple complet** : il contient un script prêt à lancer (`scripts/exemple.py`, sans dépendance) qui produit un résultat partageable et un petit effectif à revoir, pour voir toute la vérification sans écrire une ligne de code. L'entrée de la colonne de gauche s'appelle « Projet d'exemple » et ouvre le projet s'il existe déjà.
- **Plus de VS Code qui s'ouvre tout seul** après la création d'un projet : la fenêtre propose « Ouvrir dans VS Code » (ou le dossier, sans VS Code). Sur Windows, la fenêtre n'annonce plus d'« Internet coupé », qui n'existe que sur Mac.
- **Finitions** : nombre de fichiers au coffre compté dans les sous-dossiers ; typographie française (espaces fines) dans toute la fenêtre ; sur Windows, fenêtre nette sur les écrans haute résolution et barre de titre violette.
- **Chaque bouton est essayé automatiquement** : un parcours complet clique sur tous les boutons de la fenêtre (exemple, lancement, vrais résultats, séance, coffre, nouveau projet, ajout de données, réglages…), dans l'aperçu de démonstration à chaque modification, et dans la vraie application sur Mac et sur Windows, avec des données fictives, à chaque pull request. Un contrôle vérifie aussi que chaque action de la fenêtre existe sur Mac et sur Windows.

## 1.5.0 — décembre 2026

- **Une vraie fenêtre pour l'application Sosie, sur Mac et sur Windows**, aux couleurs de Sosie, à la place des listes de choix. À gauche, le coffre (fermé à clé ou ouvert, avec un bouton pour le refermer) et les projets ; à droite, la page du projet choisi, qui suit le parcours des données : les vraies données au coffre, le sosie, les scripts écrits avec l'IA dans VS Code, puis les vrais résultats, vérifiés. L'étape suivante est mise en avant. Au premier lancement, une page d'accueil explique le principe et propose de créer un premier projet ou d'essayer avec des données d'exemple. Le mode sombre suit celui de l'ordinateur.
- **Les actions se déroulent dans la fenêtre**, journal en direct : nouveau projet, ajout de données, sosie refait, script lancé sur les vraies données puis vérifié, séance sans IA, état du projet. Une fois l'action finie, Sosie propose la suite (ouvrir les résultats vérifiés, ouvrir le projet dans VS Code). Plus de fenêtre de Terminal ou de PowerShell, sauf pour la mise à jour, après laquelle Sosie se rouvre. Quand une séance sans IA ou un réglage laisse le coffre ouvert, un bouton le referme ; quitter Sosie le referme aussi. Les réglages (mise à jour, exclusion du coffre de Spotlight, emplacement des nouveaux projets) ont leur page.
- **Pour tout le monde** : plus aucun exemple ni emplacement propre à un utilisateur. Les nouveaux projets vont par défaut à côté des précédents, sinon dans `Documents/Projets sosie`.
- **Confirmation plus stricte** : seule la fenêtre de Sosie elle-même dispense de confirmer l'ouverture du coffre ; un script de l'application lancé par un autre programme doit être confirmé.
- Sur Windows, la fenêtre utilise le moteur WebView2 de Windows, présent avec Microsoft Edge ; s'il manque, Sosie reprend ses fenêtres de choix.
- **Nouveaux contrôles automatiques** : la fenêtre est ouverte sur Mac et sur Windows à chaque pull request (dialogue avec Sosie, action en arrière-plan, polices), capture d'écran à l'appui ; état des projets ; séance laissée ouverte puis refermée par le bouton ; confirmation demandée à un script de l'application lancé hors de l'application.

## 1.4.1 — décembre 2026

- **Scripts R et fichier de démarrage de R** : quand le `~/.Rprofile` change de dossier (pour activer un projet renv, par exemple), un script lancé sur les vraies données ne trouvait plus `donnees/`, et ce qu'il écrivait dans `resultats/` pouvait atterrir hors du coffre. Sosie lit maintenant ce fichier, puis revient au dossier de la copie avant le script, avec `sosie executer` comme dans une séance sans IA (RStudio) ; les réglages du fichier (paquets, options) restent appliqués. Le fichier de démarrage du projet, ou celui qu'indique `R_PROFILE_USER`, est traité de la même façon.
- **Nouveaux contrôles automatiques** : installation complète sur Mac et sur Windows avec un `~/.Rprofile` qui change de dossier ; non-régression d'un script R et d'une séance avec un tel fichier.

## 1.4.0 — décembre 2026

- **Sosie devient un logiciel libre et gratuit** : licence AGPL-3.0. Le fichier `CITATION.cff` et la rubrique « Comment citer » du README permettent de le citer dans un article, une thèse ou un mémoire ; le code est archivé par Software Heritage.
- **Sosie sur Windows** (10 et 11), sans droits d'administrateur : application avec ses fenêtres Windows (raccourcis sur le Bureau et dans le menu Démarrer), mêmes actions que sur Mac. Le coffre (`C:\Users\toi\Coffre`) est fermé à clé par les droits d'accès de Windows et exclu de la recherche Windows. Windows ne permet ni bac à sable ni coupure d'Internet : avant de lancer un script sur les vraies données, sosie y cherche les accès à Internet (téléchargement, courriel, connexion à un serveur, installation de paquets) et demande confirmation ; pendant l'exécution, il surveille le projet et les dossiers personnels (Bureau, Documents, Téléchargements, OneDrive). Claude Code reçoit ses règles d'interdiction, sans bac à sable (il n'en a pas sur Windows).
- **Installation en une ligne**, sur Mac (Terminal) comme sur Windows (fenêtre « Exécuter ») : pas d'alerte de sécurité, rien à décompresser. L'installation par l'archive ZIP reste possible.
- **Toutes les IA, même inconnues** : quand une commande qui ouvre le coffre vient d'un éditeur où une IA peut taper des commandes (VS Code, Cursor, Windsurf, Positron, RStudio, PyCharm…) ou d'un programme sans terminal, sosie demande d'abord une confirmation dans une fenêtre, à laquelle une IA qui travaille dans un terminal ne peut pas répondre. L'agent de VS Code (`AI_AGENT`), l'application ChatGPT et Mistral Vibe sont reconnus ; la détection des IA marche aussi sur Windows, y compris pour les IA écrites en JavaScript (Codex, Gemini CLI…).
- **Séance sur les vraies données, sans IA** (`sosie seance`, et dans l'application « Travailler sur les vraies données, sans IA ») : copie de travail dans le coffre, avec les scripts et les vraies données aux mêmes noms que le sosie, à ouvrir avec RStudio, SPSS, Stata, jamovi, JASP ou Python. Rien n'est enregistré dans `.RData` ; sosie signale les outils d'IA ouverts et l'assistant de RStudio s'il est activé ; le coffre se referme à clé à la fin.
- **Mac** : nouvelle action « Exclure le coffre de Spotlight », qui ouvre le coffre le temps du réglage (macOS refuse d'ajouter un dossier fermé à clé). Si un essai de l'installation échoue, la fin de son journal (données fictives) s'affiche, et sosie signale les fichiers de démarrage de R (`.Rprofile`, `.Renviron`) qui peuvent faire échouer un script dans le coffre. Messages d'erreur de R en français reconnus.
- **Nouveaux contrôles automatiques** : installation complète sur Windows (en une ligne, sans droits d'administrateur), toutes les actions de l'application Windows, verrou du coffre, détection des IA et fenêtre de confirmation, sur des données fictives ; installation en une ligne sur Mac.

## 1.3.2 — décembre 2026

- **Internet coupé pour les scripts lancés sur les vraies données** : sur Mac, `sosie executer` fait tourner le script dans un bac à sable de macOS qui refuse toute connexion hors du Mac (les connexions locales, utiles à R en parallèle et à Jupyter, restent permises). Le dossier de l'exécution note si Internet était coupé ; `sosie autotest` et l'installation vérifient que la coupure fonctionne sur ton Mac. `sosie executer --internet` l'autorise pour un script relu, avec un avertissement. Si le script échoue faute d'Internet, sosie le dit et explique quoi faire.
- **Vérification plus prudente** : si un fichier de vraies données reproduit dans le sosie ne peut plus être relu au moment de `sosie verifier` (fichier modifié ou endommagé, module manquant), ses noms et identifiants ne peuvent pas être comparés aux résultats ; plus rien n'est alors classé ✅, et sosie le signale. Un fichier que sosie n'a jamais su lire (JSON non tabulaire, fichier vide) reste signalé dans la fiche, sans bloquer la vérification.
- **« Réparer ou mettre à jour sosie » met vraiment à jour**, quelle que soit la façon dont Sosie a été installé : depuis un dossier cloné avec git, ou en téléchargeant la dernière version sur GitHub (installation par l'archive ZIP, ou dossier modifié à la main). Sans Internet, la version installée est réparée et sosie le dit.
- **Documentation et site relus promesse par promesse** : description exacte de ce que le verrou du coffre couvre (programmes lancés avec ton compte ; les sauvegardes Time Machine le copient), des commandes refusées à une IA (`sosie etat` et `sosie coffre fermer` restent permises), de l'ouverture de l'installateur depuis macOS 15 (« Ouvrir quand même »), de l'exclusion du coffre de Spotlight (le marqueur `.metadata_never_index` ne suffit plus), du fichier de consignes lu par chaque assistant ; plus de Launchpad, disparu avec macOS 26. La démonstration du site tire les dates du sosie dans toute la période observée, comme sosie.
- **Nouveaux contrôles automatiques** : cohérence entre la documentation, le site et le code (commandes, options, libellés du menu, version, liens, guides HTML), démonstration du site rejouée avec le vrai sosie, bac à sable et coupure d'Internet testés sur Mac, et toutes les actions de l'application essayées de bout en bout sur des données fictives. L'installation complète sur Mac tourne désormais pour chaque pull request. Le fichier [`VERIFICATION.md`](VERIFICATION.md) relie chaque promesse au code qui la tient et au test qui la contrôle.

## 1.3.1 — décembre 2026

- **Nouvelle identité visuelle, violette** : icône de l'application (un S et son double), site refondu (démonstration, vérification « au tampon », mode sombre, lecture sur téléphone), modes d'emploi et README illustrés. Caractères EB Garamond et Atkinson Hyperlegible, servis par le site lui-même : aucune requête vers un tiers.
- **Protection du coffre décrite au plus juste**, dans l'outil, l'application, les modes d'emploi et le site : tant que le coffre est fermé, toute lecture y est refusée ; ce verrou protège des erreurs, pas d'un programme décidé à le contourner. Le bac à sable de Claude Code reste la barrière la plus forte.
- Nouvelle partie « D'où vient la méthode » : OpenSAFELY, Simulacrum, données synthétiques du SNDS, ACRO, et les recommandations de Gehling et Heinsberg (2026).

## 1.3.0 — novembre 2026

- **Coffre fermé à clé pour toutes les IA** : ses droits d'accès sont retirés dès que sosie ne s'en sert pas ; sosie ne l'ouvre que le temps de ses actions, puis le referme. Aucune IA (Claude, ChatGPT, Copilot, Cursor, Codex, Gemini…) ni aucun autre programme ne peut le lire par erreur. Nouvelles commandes `sosie coffre ouvrir`, `sosie coffre fermer` et `sosie coffre` (état) ; bouton « Fermer le coffre » dans l'application.
- **sosie refuse de tourner quand une IA le lance**, quelle qu'elle soit : Claude Code, Codex, Copilot, Cursor, Gemini, OpenCode, Amp, Aider…
- **Consignes lues d'office par chaque IA** : `AGENTS.md` (Copilot, Cursor, Codex…) et `GEMINI.md` en plus de `CLAUDE.md`, avec le même contenu ; celles des projets existants sont mises à jour au prochain `sosie creer`.
- Tests du verrou, de la détection des IA et des consignes, sous Linux et sur Mac.

## 1.2.1 — novembre 2026

- **Pour toutes les IA, pas seulement Claude** : textes de l'outil, de l'application, des modes d'emploi et du site reformulés (« l'IA » plutôt que « Claude ») ; nouvelle partie « Avec quelle IA ? » (assistants de code comme Claude Code, Copilot, Cursor ou Codex, IA de discussion comme ChatGPT, Mistral ou Gemini) ; le verrou automatique du coffre, propre à Claude Code, est présenté comme tel.
- **Site et démonstration interactive** : https://baptistemazas-nutrition.github.io/sosie/

## 1.2.0 — novembre 2026

Deuxième vague de vérification (7 agents : parcours utilisateur, fuites dans le sosie, contournement du vérificateur, fidélité R/Quarto, fidélité Python/ML, structure et robustesse, revue du code pour Mac).

- **Moins de fuites possibles dans le sosie** : colonne du patient repérée même sans « IPP » (initiales, MRN, nom + prénom + date de naissance) ; une colonne « centre » n'est plus prise pour le patient ; aucune vraie date de naissance recopiée pour un fichier à un seul patient ; ordre des lignes et appartenance aux petites tables mélangés ; dernier contrôle qui masque tout nom ou identifiant réel restant.
- **Sosie plus fidèle** : ordre des visites et doublons réels, prélèvements du même jour, clés DCT du SNDS, dates conventionnelles (9999-12-31), codes 999, manquants SPSS, valeurs `Inf`, classes R (`data.table`, `haven`, `difftime`, `hms`), catégories entières en Python.
- **Vérificateur plus strict et moins de fausses alertes** : Excel commentés, PowerPoint et Word, HTML interactifs, Parquet à listes, tableaux affichés par R (`table`, `survfit`, tibbles, `kable`), petits effectifs en pourcentage ; plus d'alerte sur les médianes, les cumuls, les lieux publics ou les mots courants.
- **Installation** : versions de bibliothèques et outils de construction figés, messages d'erreur en français, consignes de `CLAUDE.md` des projets mises à jour automatiquement.
- **Application Mac** : application « Sosie » (Applications, Launchpad, Dock) avec un menu en français, installation complète en un double-clic (`Installer Sosie.command`) avec essai de bout en bout, mode d'emploi illustré.
- Nouvelles options : `sosie schema --cle-individu`, `sosie creer --cle-individu LIGNE`.

Limites connues : une même clé écrite différemment selon les fichiers (`P-17` ici, `17` là) ne joint qu'environ la moitié des lignes du sosie ; une table d'actes sans colonne patient voit ses modalités rares jugées par séjour ; les liens entre variables (corrélations, IMC = poids/taille²) ne sont pas reproduits.

## 1.1.0 — novembre 2026

Première vague de vérification (10 agents) : corrections de l'installation, de la fabrication du sosie et de la vérification des résultats ; mode d'emploi complété.

## 1.0.0 — novembre 2026

Première version : coffre protégé, sosie fictif (CSV, Excel, SAS, SPSS, Stata, Parquet, R, SQLite, JSON), exécution des scripts sur les vraies données, vérification des résultats avant de les montrer à Claude, pseudonymisation et dictionnaire des variables.
