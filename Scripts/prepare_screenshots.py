#!/usr/bin/env python3
import json, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

raw_dir, out_dir = sys.argv[1], sys.argv[2]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
raw_out = os.path.join(out_dir, "raw")
mkt_en = os.path.join(out_dir, "marketing", "en")
mkt_de = os.path.join(out_dir, "marketing", "de")
for d in (raw_out, mkt_en, mkt_de):
    os.makedirs(d, exist_ok=True)

TARGET = (1290, 2796)
FONT_PATH = os.path.join(root, "Resources/Fonts/Cinzel.ttf")

CAPTIONS = {
    "shot_1_battle": {
        "en": ("MARCH THROUGH 8 REALMS", "Auto-battle, tap strikes & epic skills — 100% offline"),
        "de": ("EROFERE 8 REICHE", "Auto-Kampf, Tipp-Schläge & mächtige Skills — offline"),
    },
    "shot_2_heroes": {
        "en": ("RECRUIT 10 UNIQUE HEROES", "Unlock perks, ×2 milestones & Commander upgrades"),
        "de": ("REKRUTIERE 10 HELDEN", "Schalte Perks, ×2-Meilensteine & Kommandanten frei"),
    },
    "shot_3_gear": {
        "en": ("FORGE LEGENDARY LOOT", "Open treasure chests & upgrade mythic equipment"),
        "de": ("SCHMIEDE LEGENDÄRE BEUTE", "Öffne Schatztruhen & verbessere mythische Ausrüstung"),
    },
    "shot_4_rekindle": {
        "en": ("REKINDLE THE SUNSTONE", "Prestige for Sunshards & master 3 talent trees"),
        "de": ("ENTFACHE DEN SONNENSTEIN", "Prestige für Sonnensplitter & 3 Talentbäume"),
    },
    "shot_5_offline": {
        "en": ("EARN WHILE YOU SLEEP", "Come back to huge offline gold & battle rewards"),
        "de": ("VERDIENE IM SCHLAF", "Kehre zurück zu riesigen Offline-Belohnungen"),
    },
    "shot_6_more": {
        "en": ("DAILY QUESTS & REWARDS", "Complete quests, achievements & climb forever"),
        "de": ("TÄGLICHE QUESTS & BEUTE", "Schließe Quests & Erfolge ab — ganz ohne Konto"),
    },
}
# Fix German typo in shot_1_battle
CAPTIONS["shot_1_battle"]["de"] = ("EROBERE 8 FANTASY-REICHE", "Auto-Kampf, Tipp-Schläge & mächtige Skills — offline")

def make_marketing(shot_img, title, subtitle, dst):
    W, H = TARGET
    # Dark-fantasy vertical gradient backdrop
    bg = Image.new("RGB", (W, H), (11, 8, 22))
    draw = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / H
        r = int(16 + 22 * (1 - abs(t - 0.25)))
        g = int(11 + 14 * (1 - abs(t - 0.25)))
        b = int(34 + 38 * (1 - t))
        draw.line([(0, y), (W, y)], fill=(r, g, b))

    # Subtle golden sun glow behind header
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((W // 2 - 520, -180, W // 2 + 520, 720), fill=(245, 185, 66, 52))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    bg = Image.alpha_composite(bg.convert("RGBA"), glow).convert("RGB")
    draw = ImageDraw.Draw(bg)

    # Fonts
    try:
        f_title = ImageFont.truetype(FONT_PATH, 62)
    except Exception:
        f_title = ImageFont.load_default()
    f_sub = None
    for cand in ("/System/Library/Fonts/SFNSRounded.ttf", "/System/Library/Fonts/Helvetica.ttc", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", FONT_PATH):
        if os.path.isfile(cand):
            try:
                f_sub = ImageFont.truetype(cand, 38)
                break
            except Exception:
                pass
    if f_sub is None:
        f_sub = ImageFont.load_default()

    # Centered title & subtitle
    tb = draw.textbbox((0, 0), title, font=f_title)
    tw = tb[2] - tb[0]
    draw.text(((W - tw) // 2, 130), title, font=f_title, fill=(255, 229, 150))

    sb = draw.textbbox((0, 0), subtitle, font=f_sub)
    sw = sb[2] - sb[0]
    draw.text(((W - sw) // 2, 228), subtitle, font=f_sub, fill=(215, 206, 238))

    # Sleek iPhone frame around real gameplay screenshot
    frame_w = 1040
    frame_h = int(frame_w * (H / W))
    fx = (W - frame_w) // 2
    fy = 360

    # Soft drop shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.rounded_rectangle((fx - 18, fy + 16, fx + frame_w + 18, fy + frame_h + 36), radius=82, fill=(0, 0, 0, 175))
    sh = sh.filter(ImageFilter.GaussianBlur(32))
    bg = Image.alpha_composite(bg.convert("RGBA"), sh).convert("RGB")

    # Gold-rimmed obsidian bezel
    draw = ImageDraw.Draw(bg)
    draw.rounded_rectangle((fx - 14, fy - 14, fx + frame_w + 14, fy + frame_h + 14), radius=76, fill=(28, 22, 48), outline=(245, 185, 66), width=4)

    # Rounded mask for screenshot
    inner = shot_img.resize((frame_w, frame_h), Image.Resampling.LANCZOS)
    mask = Image.new("L", (frame_w, frame_h), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((0, 0, frame_w, frame_h), radius=64, fill=255)
    bg.paste(inner, (fx, fy), mask)

    out_rgb = bg.convert("RGB")
    out_rgb.save(dst, format="PNG")
    chk = Image.open(dst)
    assert chk.size == TARGET and chk.mode == "RGB"

manifest_path = os.path.join(raw_dir, "manifest.json")
entries = []
if os.path.isfile(manifest_path):
    m = json.load(open(manifest_path))
    for test in m:
        for att in test.get("attachments", []):
            fn = att.get("exportedFileName")
            name = att.get("suggestedHumanReadableName", "") or fn
            if fn and fn.lower().endswith(".png"):
                entries.append((os.path.join(raw_dir, fn), name))
else:
    for fn in sorted(os.listdir(raw_dir)):
        if fn.lower().endswith(".png"):
            entries.append((os.path.join(raw_dir, fn), fn))

saved = 0
captures = {"en": {}, "de": {}}
for src, name in entries:
    if not os.path.isfile(src):
        continue
    clean = "".join(c if c.isalnum() or c in "-_" else "_" for c in os.path.splitext(name)[0]).strip("_")
    lang = "de" if clean.startswith("de_shot_") else "en"
    if lang == "de":
        clean = clean[3:]
    for key in CAPTIONS:
        if clean.startswith(key):
            im = Image.open(src).convert("RGB")
            if im.size != TARGET:
                im = im.resize(TARGET, Image.Resampling.LANCZOS)
            captures[lang][key] = im
            break

raw_de = os.path.join(raw_out, "de")
os.makedirs(raw_de, exist_ok=True)
for lang, shots in captures.items():
    for key, im in shots.items():
        im.save(os.path.join(raw_out if lang == "en" else raw_de, f"{key}.png"), format="PNG")

for key, im in captures["en"].items():
    make_marketing(im, CAPTIONS[key]["en"][0], CAPTIONS[key]["en"][1], os.path.join(mkt_en, f"{key}.png"))
    de_im = captures["de"].get(key, im)
    make_marketing(de_im, CAPTIONS[key]["de"][0], CAPTIONS[key]["de"][1], os.path.join(mkt_de, f"{key}.png"))
    print("Exported raw + EN/DE marketing for", key)
    saved += 1

print(f"Total screenshot sets exported: {saved}; German captures: {len(captures['de'])}")
assert saved >= 4, f"Expected at least 4 screenshots, got {saved}"
