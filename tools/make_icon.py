#!/usr/bin/env python3
"""Erzeugt res/app.ico (eigenes Motiv: blaue Kachel mit Tachonadel und Häkchen)."""
from PIL import Image, ImageDraw
import math, os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 256
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle([8, 8, S - 8, S - 8], radius=48, fill=(18, 24, 32, 255), outline=(0, 158, 220, 255), width=10)
cx, cy, r = S // 2, 150, 82
# Skala (Bogen) in drei Abschnitten
for a0, a1, col in ((200, 250, (90, 100, 112)), (250, 300, (0, 158, 220)), (300, 340, (40, 200, 120))):
    d.arc([cx - r, cy - r, cx + r, cy + r], a0, a1, fill=col, width=20)
# Nadel
ang = math.radians(305)
d.line([cx, cy, cx + int(math.cos(ang) * (r - 14)), cy + int(math.sin(ang) * (r - 14))], fill=(235, 240, 245), width=12)
d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=(235, 240, 245))
# Häkchen unten
d.line([(84, 205), (114, 228), (172, 188)], fill=(40, 200, 120), width=16, joint='curve')
img.save(os.path.join(root, 'res', 'app.ico'), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
img.save(os.path.join(root, 'res', 'app_256.png'))
print('ok')
