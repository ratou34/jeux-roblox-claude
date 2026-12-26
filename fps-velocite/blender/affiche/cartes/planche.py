# 🖼️ Range les photos des maps sur les deux grandes images du jeu :  python planche.py <dossier des photos> <dossier de sortie>
# Même ordre et mêmes tailles que src/shared/PhotosCartes.luau. Le dossier contient <Carte>.png.
import os, sys
from PIL import Image, ImageEnhance
PLANCHES = {
    'photos_duels': (340, 218, 'Ruelle Terrasse Fournaise Sas Sanctuaire Crevasse Anneau Atrium Rebond Dedale Fonderie Arche'),
    'photos_grandes': (340, 340, 'Neon Forge Temple Orbite Glacier Toits'),
}
for nom, (w, h, cartes) in PLANCHES.items():
    im = Image.new('RGB', (1024, 1024), (13, 14, 16))
    for i, c in enumerate(cartes.split()):
        f = os.path.join(sys.argv[1], c + '.png')
        if not os.path.exists(f): print('manque', f); continue
        a = Image.open(f).convert('RGB'); r = max(w / a.width, h / a.height); a = a.resize((round(a.width * r), round(a.height * r)), Image.LANCZOS)
        x, y = (a.width - w) // 2, (a.height - h) // 2; a = a.crop((x, y, x + w, y + h))
        im.paste(ImageEnhance.Color(ImageEnhance.Brightness(a).enhance(1.12)).enhance(1.1), (i % 3 * w, i // 3 * h))
    im.save(os.path.join(sys.argv[2], nom + '.png'))
