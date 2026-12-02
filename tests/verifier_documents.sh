#!/bin/bash
set -u
SOSIE="$HOME/.local/bin/sosie"
UV="$HOME/.local/bin/uv"
PY="${SOSIE_PYTHON:-$HOME/.local/share/uv/tools/sosie/bin/python}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sosie-documents.XXXXXX")"
NOM="ESSAI_DOCUMENTS_$$"
COFFRE="$("$PY" -c 'from sosie.config import chemin_coffre; print(chemin_coffre())')"

echouer() { echo "ÉCHEC : $*"; exit 1; }
bien() { echo "  ✓ $*"; }
ferme() { "$PY" -c 'import sys; from sosie.config import coffre_ferme; sys.exit(0 if coffre_ferme() else 1)'; }
nettoyer() {
  "$SOSIE" coffre ouvrir --silencieux
  rm -rf "${COFFRE:?}/$NOM"
  "$SOSIE" coffre fermer --silencieux
  rm -rf "$TMP"
}
trap nettoyer EXIT

lancer() {
  local nom="$1"
  shift
  if "$SOSIE" executer "$@" > "$TMP/$nom.txt" 2>&1; then
    return 0
  fi
  cat "$TMP/$nom.txt"
  return 1
}

command -v Rscript > /dev/null || echouer "R est absent"
command -v quarto > /dev/null || echouer "Quarto est absent"
cd "$TMP" || echouer "dossier temporaire"
"$SOSIE" projet "$NOM" --exemple --ne-pas-ouvrir > /dev/null || echouer "projet d'exemple"
cd "$TMP/$NOM" || echouer "dossier du projet"
"$SOSIE" creer > /dev/null || echouer "fabrication du sosie"
"$UV" venv -q --python 3.12 .venv || echouer "environnement Python du projet"
"$UV" pip install -q --python .venv/bin/python ipykernel jupyter-client jupyter-core nbclient nbformat pyyaml jupyter-cache \
  || echouer "Jupyter dans l'environnement du projet"
mkdir -p scripts

cat > scripts/analyse.R <<'REOF'
p <- read.csv2("donnees/patients.csv", fileEncoding = "latin1")
dir.create("resultats", showWarnings = FALSE)
write.csv(as.data.frame(table(sexe = p$sexe)), "resultats/sexe.csv", row.names = FALSE)
REOF
cat > scripts/parallele.R <<'REOF'
library(parallel)
grappe <- makeCluster(2)
x <- parLapply(grappe, 1:4, function(i) i * 2)
stopCluster(grappe)
dir.create("resultats", showWarnings = FALSE)
writeLines(as.character(sum(unlist(x))), "resultats/parallele.txt")
REOF
cat > scripts/internet.R <<'REOF'
download.file("https://cloud.r-project.org/", tempfile(), quiet = TRUE)
REOF
cat > scripts/pool.py <<'PEOF'
import os
from multiprocessing import Pool


def double(x):
    return 2 * x


if __name__ == "__main__":
    with Pool(2) as pool:
        total = sum(pool.map(double, range(4)))
    os.makedirs("resultats", exist_ok=True)
    with open("resultats/pool.txt", "w") as f:
        f.write(str(total))
PEOF
cat > rapport.qmd <<'QEOF'
---
title: "Rapport"
format: html
---

```{r}
p <- read.csv2("donnees/patients.csv", fileEncoding = "latin1")
table(p$sexe)
```
QEOF
cat > rapport_rmd.Rmd <<'QEOF'
---
title: "Rapport"
output: html_document
---

```{r}
p <- read.csv2("donnees/patients.csv", fileEncoding = "latin1")
table(p$sexe)
```
QEOF
cat > carnet.qmd <<'QEOF'
---
title: "Carnet"
format: html
jupyter: python3
---

```{python}
import csv
with open("donnees/patients.csv", encoding="cp1252", newline="") as f:
    print(sum(1 for _ in csv.reader(f, delimiter=";")))
```
QEOF

echo "== Script R"
lancer analyse scripts/analyse.R || echouer "script R"
grep -q "Internet est coupé" "$TMP/analyse.txt" || echouer "Internet n'a pas été coupé pour le script R"
"$SOSIE" verifier > /dev/null || echouer "vérification du script R"
find resultats_verifies -name sexe.csv | grep -q . || echouer "résultat du script R non transmis"
bien "script R exécuté, Internet coupé, résultat vérifié et transmis"

echo "== R en parallèle (connexions locales)"
lancer parallele scripts/parallele.R || echouer "R en parallèle"
bien "makeCluster et parLapply fonctionnent dans le bac à sable"

echo "== Python avec multiprocessing"
lancer pool scripts/pool.py || echouer "multiprocessing"
bien "multiprocessing.Pool fonctionne dans le bac à sable"

echo "== Quarto avec R (knitr)"
lancer quarto_r rapport.qmd || echouer "Quarto avec R"
bien "document Quarto avec R rendu"

echo "== R Markdown"
lancer rmd rapport_rmd.Rmd || echouer "R Markdown"
bien "document R Markdown rendu"

echo "== Quarto avec Python (Jupyter)"
lancer quarto_py carnet.qmd || echouer "Quarto avec Jupyter"
bien "document Quarto avec Python rendu"

echo "== Accès à Internet refusé, puis autorisé avec --internet"
if lancer internet scripts/internet.R > /dev/null; then
  echouer "le script a pu télécharger une page malgré la coupure d'Internet"
fi
grep -q "Le script a voulu accéder à Internet" "$TMP/internet.txt" || { cat "$TMP/internet.txt"; echouer "pas d'explication sur la coupure d'Internet"; }
bien "téléchargement refusé, et sosie explique pourquoi"
lancer internet_ouvert --internet scripts/internet.R || echouer "--internet n'a pas rouvert Internet"
grep -q "Internet est ouvert au script" "$TMP/internet_ouvert.txt" || echouer "pas d'avertissement avec --internet"
bien "--internet rouvre l'accès, avec un avertissement"

ferme || echouer "coffre ouvert à la fin"
echo
echo "R, Quarto, R Markdown et Jupyter : tout fonctionne dans le bac à sable."
