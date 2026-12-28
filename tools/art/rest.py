from box import *

import sys
# Folder of in-game screenshots for the back cover.
S = (sys.argv[1] if len(sys.argv) > 1 else str(Path(__file__).resolve().parents[2] / "media/screenshots")) + "/"

def wrap(d, text, fnt, width):
    lines = []
    for para in text.split("\n"):
        line = ""
        for word in para.split():
            t = (line + " " + word).strip()
            if fnt.getlength(t) > width and line:
                lines.append(line); line = word
            else:
                line = t
        lines.append(line)
    return lines

def text(d, xy, s, fnt, fill, width, lead, centre=False, shadow=True):
    x, y = xy
    for line in wrap(d, s, fnt, width):
        px = x + (width - fnt.getlength(line)) / 2 if centre else x
        if shadow:
            d.text((px + 3, y + 4), line, font=fnt, fill=(0, 0, 0))
        d.text((px, y), line, font=fnt, fill=fill)
        y += lead
    return y

def framed(img, name, x, y, w, angle=0.0):
    shot = Image.open(S + name + ".png").convert("RGB").resize((1920, 1080), Image.NEAREST)
    h = int(w * 9 / 16)
    shot = shot.resize((w, h), Image.LANCZOS).convert("RGBA")
    f = Image.new("RGBA", (w + 36, h + 36), (24, 14, 8, 255))
    d = ImageDraw.Draw(f)
    d.rectangle((5, 5, w + 30, h + 30), outline=(212, 166, 66, 255), width=8)
    d.rectangle((14, 14, w + 21, h + 21), outline=(98, 66, 28, 255), width=4)
    f.paste(shot, (18, 18))
    for cx, cy in ((9, 9), (w + 27, 9), (9, h + 27), (w + 27, h + 27)):
        d.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=(70, 200, 150, 255), outline=(212, 166, 66, 255), width=3)
    if angle:
        f = f.rotate(angle, Image.BICUBIC, expand=True)
    shadowed(img, f, (x - (f.width - w - 36) // 2, y - (f.height - h - 36) // 2), blur=20, offset=(12, 18))
    return h + 36

PARCH = (234, 220, 188)
GOLD_T = (246, 200, 92)

def back():
    random.seed(11)
    img = stone(FW, FH, (30, 20, 44), (340, 170))
    head = (FW / 2, 1250)
    # the goddess, faint, behind everything
    faint = figure(goddess.draw, FW, FH, 37.0, FW / 2, 2700, rim=(1.0, 1.0))
    a = np.asarray(faint, np.float32).copy()
    a[..., :3] *= 0.42
    a[..., 3] *= 0.34
    img.alpha_composite(Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA"))
    img = vignette(img, 0.7)
    glow(img, (FW / 2, 200), 1100, (70, 40, 20), 1.0, 0.5)
    d = ImageDraw.Draw(img, "RGBA")
    y = 100
    y += place_text(img, metal("THE HEAVENS HAVE A KEEPER.", font("black", 112), outline=9, bevel=3), FW / 2, y, 2180) + 26
    y += place_text(img, metal("IT DOES NOT INTEND TO LET YOU OUT.", font("cap", 76), SILVER_STOPS, outline=7, bevel=2, edge=(60, 6, 34)), FW / 2, y, 2180) + 40
    intro = ("Beneath the Cathedral of the Sevenfold Light, the dead have begun to keep their hours again. "
             "Prophet Moshe Reed asks one more Pilgrim to go down. The road leads through catacombs, a blackened kingdom, "
             "the frozen north and the war vaults of the reptilians, to a black cube that calls itself the order of heaven. "
             "Min-Hapi, green goddess of seven arms, offers no sword. She offers seven ways of seeing.")
    y = text(d, (170, y), intro, font("body", 56), PARCH, 2060, 68, centre=True) + 34
    shots = (("09_emerald_serpent", "Face the Serpent in the Temple of the Emerald Sun.", -1.6),
             ("08_frozen_pass", "Cross the frozen pass to Hyperborea.", 1.4),
             ("11_malachar", "Step between the circles, or be crushed by certainty.", 1.2),
             ("16_regent", "Confront the Regent of the Black Cube.", -1.4))
    for i, (name, caption, angle) in enumerate(shots):
        x = 160 if i % 2 == 0 else FW - 160 - 984
        yy = y + (i // 2) * 650
        h = framed(img, name, x, yy, 948, angle)
        d = ImageDraw.Draw(img, "RGBA")
        text(d, (x, yy + h + 18), caption, font("ital", 44), GOLD_T, 984, 50, centre=True)
    y += 1300
    d.line([(130, y), (FW - 130, y)], fill=(212, 166, 66, 255), width=5)
    y += 30
    left = ["Six classes, from Temple Knight to Sevenfold Ascetic, with 48 arts and passives",
            "Five Acts and an epilogue, shaped by whom you spare",
            "35 kinds of creature, eleven of them great ones",
            "Seven paths of devotion, earned by deeds rather than slaughter"]
    right = ["Randomised dungeons and more than fifty kinds of gear",
             "Recordings from the war, with lines from the Pleiadian Wars books",
             "Endless Catacombs, a gentle Pilgrimage mode, Hardcore and New Game Plus",
             "Plays entirely offline: no accounts, nothing to buy"]
    bottom = y
    for col, items in enumerate((left, right)):
        x, yy = 140 + col * 1090, y
        for it in items:
            d.polygon([(x + 14, yy + 12), (x + 28, yy + 27), (x + 14, yy + 42), (x, yy + 27)], fill=(70, 210, 155, 255))
            yy = text(d, (x + 50, yy), it, font("body", 45), PARCH, 970, 49) + 12
        bottom = max(bottom, yy)
    y = bottom + 8
    d.rectangle((130, y, FW - 130, FH - 80), fill=(12, 8, 20, 225), outline=(212, 166, 66, 255), width=5)
    d.text((170, y + 20), "SYSTEM REQUIREMENTS", font=font("black", 40), fill=GOLD_T)
    text(d, (170, y + 76), "Windows 10/11, macOS or 64-bit Linux  \u2022  OpenGL 3.3  \u2022  250 MB disk space  \u2022  keyboard and mouse",
         font("bold", 40), PARCH, 2060, 48, shadow=False)
    text(d, (170, y + 126), "Set in the universe of Moshe Reed. Min-Hapi is an original figure of this game. Fonts under the SIL Open Font License.",
         font("ital", 34), (176, 164, 150), 2060, 40, shadow=False)
    assert y + 170 < FH - 80, ("back cover overflows", y)
    d = ImageDraw.Draw(img)
    for inset, col, width in ((0, (20, 12, 8), 30), (30, (196, 150, 60), 10), (50, (60, 40, 18), 4)):
        d.rectangle((inset, inset, FW - 1 - inset, FH - 1 - inset), outline=col, width=width)
    return img

SW = 450

def spine():
    img = stone(SW, FH, (26, 16, 40), (225, 150))
    glow(img, (SW / 2, FH / 2), 900, (30, 70, 52), 1.0)
    title = metal("MIN-HAPI", font("deco", 210), outline=9, bevel=4)
    sub = metal("CATACOMBS OF THE BLACK AEON", font("black", 70), SILVER_STOPS, outline=6, bevel=2, edge=(60, 6, 34))
    run = Image.new("RGBA", (2180, SW))
    place_text(run, title, 1090, 40, 2000)
    place_text(run, sub, 1090, 300, 2000)
    paste(img, run.rotate(-90, expand=True), (0, 470))
    idol = figure(goddess.draw, SW, 420, 6.2, SW / 2, 420, rim=(1.0, 1.0))
    paste(img, idol, (0, 30))
    paste(img, disc_badge(260), ((SW - 260) // 2, FH - 340))
    d = ImageDraw.Draw(img)
    for inset, col, width in ((0, (20, 12, 8), 18), (20, (196, 150, 60), 6)):
        d.rectangle((inset, inset, SW - 1 - inset, FH - 1 - inset), outline=col, width=width)
    return img

def flap():
    img = stone(FW, SW, (26, 16, 40), (300, 150))
    glow(img, (FW / 2, SW / 2), 1000, (30, 70, 52), 1.0, 0.5)
    place_text(img, metal("MIN-HAPI", font("deco", 190), outline=8, bevel=4), FW / 2, 60)
    place_text(img, metal("CATACOMBS OF THE BLACK AEON", font("black", 66), SILVER_STOPS, outline=6, bevel=2, edge=(60, 6, 34)), FW / 2, 300)
    d = ImageDraw.Draw(img)
    for inset, col, width in ((0, (20, 12, 8), 18), (20, (196, 150, 60), 6)):
        d.rectangle((inset, inset, FW - 1 - inset, SW - 1 - inset), outline=col, width=width)
    return img

def bleed(img, b=38):
    """Stretches the edge pixels outward so a cut a little off shows no white."""
    a = np.asarray(img.convert("RGB"))
    return Image.fromarray(np.pad(a, ((b, b), (b, b), (0, 0)), mode="edge"))

if __name__ == "__main__":
    f, b, s = Image.open("front.png").convert("RGBA"), back(), spine()
    b.convert("RGB").save("back.png", dpi=(300, 300))
    s.convert("RGB").save("spine.png", dpi=(300, 300))
    wrap_ = Image.new("RGBA", (FW * 2 + SW, FH))
    for im, x in ((b, 0), (s, FW), (f, FW + SW)):
        wrap_.paste(im, (x, 0))
    bleed(wrap_).save("full_wrap.png", dpi=(300, 300))
    # the whole carton laid flat
    TAB = 150
    W, H = TAB + FW * 2 + SW * 2, FH + SW * 2
    flat = Image.new("RGB", (W, H), (255, 255, 255))
    x0 = TAB
    panels = ((b, x0, SW), (s, x0 + FW, SW), (f, x0 + FW + SW, SW), (s, x0 + FW * 2 + SW, SW),
              (flap(), x0 + FW + SW, 0), (flap().rotate(180), x0 + FW + SW, SW + FH))
    for im, x, y in panels:
        flat.paste(im.convert("RGB"), (x, y))
    d = ImageDraw.Draw(flat)
    d.polygon([(TAB, SW), (0, SW + 120), (0, SW + FH - 120), (TAB, SW + FH)], fill=(225, 225, 225), outline=(120, 120, 120))
    d.text((TAB / 2, H / 2), "GLUE", font=font("bold", 50), fill=(110, 110, 110), anchor="mm")
    for x in (TAB, x0 + FW, x0 + FW + SW, x0 + FW * 2 + SW):
        for y in range(SW, SW + FH, 60):
            d.line([(x, y), (x, y + 30)], fill=(0, 230, 255), width=4)
    for y in (SW, SW + FH):
        for x in range(x0 + FW + SW, x0 + FW * 2 + SW, 60):
            d.line([(x, y), (x + 30, y)], fill=(0, 230, 255), width=4)
    flat.save("box_flat.png", dpi=(300, 300))
    front_rgb = f.convert("RGB")
    front_rgb.save("MinHapi_box_1995.pdf", "PDF", resolution=300, save_all=True,
                   append_images=[b.convert("RGB"), Image.open("full_wrap.png"), flat])
    for n, w in (("back", 1000), ("box_flat", 1800)):
        im = Image.open(n + ".png"); im.resize((w, int(im.height * w / im.width)), Image.LANCZOS).save(n + "_s.png")
