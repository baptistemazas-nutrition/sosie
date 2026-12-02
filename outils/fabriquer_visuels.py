from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

depot = Path(__file__).resolve().parents[1]
source = depot / "outils" / "visuels.html"
docs = depot / "docs"
macos = depot / "macos"
visuels = docs / "visuels"

cadres = {
    "icone": (macos / "icone.png", 1),
    "toucher": (docs / "icone-toucher.png", 1),
    "apercu": (docs / "apercu.png", 1),
    "banniere-clair": (visuels / "banniere-clair.png", 2),
    "banniere-sombre": (visuels / "banniere-sombre.png", 2),
    "cycle-clair": (visuels / "cycle-clair.png", 2),
    "cycle-sombre": (visuels / "cycle-sombre.png", 2),
}


def lancer(p):
    for chemin in ("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/usr/bin/google-chrome"):
        if Path(chemin).exists():
            return p.chromium.launch(executable_path=chemin, args=["--force-color-profile=srgb"])
    return p.chromium.launch(args=["--force-color-profile=srgb"])


visuels.mkdir(parents=True, exist_ok=True)
with sync_playwright() as p:
    navigateur = lancer(p)
    for echelle in (1, 2):
        page = navigateur.new_page(viewport={"width": 1400, "height": 1100}, device_scale_factor=echelle)
        page.goto(source.as_uri())
        page.evaluate("document.fonts.ready.then(() => document.fonts.size)")
        for identifiant, (sortie, voulue) in cadres.items():
            if voulue == echelle:
                page.locator(f"#{identifiant}").screenshot(path=str(sortie), omit_background=True)
                Image.open(sortie).save(sortie, optimize=True)
                print("écrit :", sortie.relative_to(depot))
        page.close()
    navigateur.close()

icone = Image.open(macos / "icone.png").convert("RGBA")
icone.save(macos / "applet.icns", sizes=[(16, 16), (32, 32), (64, 64), (128, 128), (256, 256), (512, 512), (1024, 1024)])
icone.resize((512, 512), Image.LANCZOS).save(docs / "icone.png", optimize=True)
print("écrit : macos/applet.icns, docs/icone.png")
