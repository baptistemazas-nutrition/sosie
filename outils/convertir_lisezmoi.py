import re
import sys
from pathlib import Path

import markdown

PROTEGES = {"script", "style", "code", "pre", "kbd"}


def soigner(texte):
    texte = texte.replace("'", "’")
    texte = re.sub(r" ([;!?])", " \\1", texte)
    return texte.replace(" :", " :").replace("« ", "« ").replace(" »", " »")


def typographie(html):
    pile = []
    sortie = []
    for morceau in re.split(r"(<[^>]+>)", html):
        balise = re.match(r"<(/?)([a-zA-Z0-9]+)", morceau)
        if balise:
            if balise.group(2).lower() in PROTEGES:
                if balise.group(1):
                    if pile:
                        pile.pop()
                elif not morceau.endswith("/>"):
                    pile.append(balise.group(2).lower())
            sortie.append(morceau)
        else:
            sortie.append(morceau if pile else soigner(morceau))
    return "".join(sortie)


source = Path(sys.argv[1]).read_text(encoding="utf-8")
corps = typographie(markdown.markdown(source, extensions=["tables", "fenced_code", "sane_lists", "toc"]))
corps = corps.replace("<pre>", '<pre tabindex="0">')
modele = Path(sys.argv[2]).read_text(encoding="utf-8")
retour = sys.argv[4] if len(sys.argv) > 4 else "mode-emploi.html"
libelle = sys.argv[5] if len(sys.argv) > 5 else "Revenir au mode d’emploi rapide"
style = re.search(r"<style>(.*?)</style>", modele, re.S).group(1)
entete = re.search(r'<header class="bandeau">.*?</header>', modele, re.S).group(0)
entete = re.sub(r'(<p class="sous-titre">).*?(</p>)', r"\1Mode d’emploi complet\2", entete, flags=re.S)
page = f"""<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Sosie — mode d’emploi complet</title>
<style>{style}</style>
</head>
<body>
{entete}
<main class="long"><a class="retour" href="{retour}">{libelle}</a>
{corps}
</main>
<footer>Sosie, outil local&nbsp;: aucune vraie donnée ne quitte ton Mac.</footer>
</body>
</html>
"""
Path(sys.argv[3]).write_text(page, encoding="utf-8")
print(len(page))
