"""Draws results/chart.png (before vs after per case) from results/results.csv.
Usage: python tools/make_chart.py   (needs Pillow: pip install pillow)"""
import csv, os, sys
from PIL import Image, ImageDraw, ImageFont

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rows = list(csv.DictReader(open(os.path.join(root, "results", "results.csv"), encoding="utf-8")))
if not rows:
    sys.exit("results.csv is empty: run the bench first")

def font(size, bold=False):
    for name in (["DejaVuSans-Bold.ttf", "arialbd.ttf"] if bold else ["DejaVuSans.ttf", "arial.ttf"]):
        for d in ("/usr/share/fonts/truetype/dejavu", "C:/Windows/Fonts", "/Library/Fonts", ""):
            try:
                return ImageFont.truetype(os.path.join(d, name), size)
            except OSError:
                pass
    return ImageFont.load_default()

W, row_h, top, left = 1600, 150, 150, 520
H = top + row_h * len(rows) + 90
img = Image.new("RGB", (W, H), "white")
d = ImageDraw.Draw(img)
d.text((60, 40), "SQL Server tuning: query time before and after", font=font(40, True), fill="#0f172a")
d.text((60, 95), "Median of warm runs, milliseconds. Each case scaled to its own 'before' time.", font=font(22), fill="#64748b")
bar_w = W - left - 300
for i, r in enumerate(rows):
    y = top + i * row_h
    before, after, gain = float(r["before_ms"]), float(r["after_ms"]), float(r["time_gain_pct"])
    title, tf = r["title"], font(24, True)
    while d.textlength(title, font=tf) > left - 90 and len(title) > 4:
        title = title[:-2].rstrip() + "…" if not title.endswith("…") else title[:-2].rstrip() + "…"
    d.text((60, y + 18), title, font=tf, fill="#0f172a")
    d.text((60, y + 58), f"{gain:.0f}% faster", font=font(26, True), fill="#059669")
    scale = bar_w / max(before, after, 0.001)
    d.rectangle([left, y + 15, left + max(4, before * scale), y + 55], fill="#f43f5e")
    d.text((left + max(4, before * scale) + 12, y + 22), f"before {before:,.1f} ms", font=font(22), fill="#334155")
    d.rectangle([left, y + 70, left + max(4, after * scale), y + 110], fill="#10b981")
    d.text((left + max(4, after * scale) + 12, y + 77), f"after {after:,.1f} ms", font=font(22), fill="#334155")
img.save(os.path.join(root, "results", "chart.png"))
print("saved results/chart.png")
