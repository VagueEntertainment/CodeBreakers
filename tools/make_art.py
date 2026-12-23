#!/usr/bin/env python3
"""Makes the Godot game's art in assets/ from legacy-qt/ (337): copies what the Qt version showed, blurs its three
backgrounds as it did, packs the column animation's 79 frames into one atlas, and fixes the splash's spelling
("Entertaiment") from its own letters. Needs Pillow. Run from anywhere:
  python3 tools/make_art.py
"""
import shutil
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OLD = ROOT / "legacy-qt"
IMG = ROOT / "assets/img"

COPIES = {
    "Font/ROBOTICA.TTF": "font/robotica.ttf",
    "Sounds/220181__gameaudio__computer-beep-1.wav": "sounds/beep.wav",
    "Sounds/220166__gameaudio__button-confirm-spacey.wav": "sounds/confirm.wav",
    "Sounds/269184__mickleness__chat-message-5-trade-mine.mp3": "sounds/message.mp3",
    "Img/Grid.png": "img/grid.png",
    "Img/edit.svg": "img/edit.svg",
    "Img/lock.png": "img/lock.png",
    "Img/timerround.png": "img/timerround.png",
    "Img/logo1-alpha.png": "img/logo1-alpha.png",
    "Img/RB1.png": "img/RB1.png",
}
for n in "123":
    for tier, name in (("", "teal"), ("y", "yellow"), ("r", "red")):
        COPIES[f"Img/Border{n}{tier}.png"] = f"img/panels/border{n}_{name}.png"
for folder in ("Img/RB", "Img/RB/MP", "Img/RB/Info"):
    for f in (OLD / folder).glob("*.png"):
        # A robot's number leads its poses: 2_Open.png is robot 2's
        name = f.stem.replace("BeatBox", "rb1").replace("-", "_").lower()
        COPIES[f"{folder}/{f.name}"] = "img/robots/%s.png" % (name if not name[0].isdigit() else "robot" + name)


def blurred(name, out):
    # Qt's GaussianBlur had radius 8 over 10 samples: about this much on a 1920 wide picture
    im = Image.open(OLD / "Img" / name).convert("RGB").filter(ImageFilter.GaussianBlur(4))
    im.save(IMG / out, quality=92)


def column_atlas():
    frames = [Image.open(OLD / f"Img/columnlock/{i:04}.png").convert("RGBA") for i in range(1, 80)]
    w, h = frames[0].size
    atlas = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        atlas.paste(f, (i * w, 0))
    atlas.save(IMG / "columnlock.png", optimize=True)


def splash():
    """Puts the missing n between the i and the m: a copy of the word's last n. The rest makes room for it."""
    old = Image.open(OLD / "Img/splash.png").convert("RGB")
    new = old.copy()
    top, bottom = 555, 800               # the word's rows; Vague's g hangs into them, down to 596
    left, right = 118, 30                # how far "Entertai" and "ment" move
    new.paste((0, 0, 0), (0, top, 1920, bottom))
    new.paste(old.crop((500, top, 760, 596)), (500, top))                      # the g stays
    for x0, x1, y in ((240, 400, top), (400, 1150, 596), (1150, 1210, top)):   # E, nterta, i
        new.paste(old.crop((x0, y, x1, bottom)), (x0 - left, y))
    new.paste(old.crop((1595, 600, 1735, bottom)), (1092, 600))                # the n
    new.paste(old.crop((1215, 600, 1870, bottom)), (1215 + right, 600))        # ment
    new.save(IMG / "splash.png", optimize=True)


if __name__ == "__main__":
    for src, dst in COPIES.items():
        (ROOT / "assets" / dst).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(OLD / src, ROOT / "assets" / dst)
    blurred("background.png", "background_hall.webp")
    blurred("background-s1.png", "background_door.webp")
    blurred("ps1.png", "background_lobby.webp")
    column_atlas()
    splash()
    print("assets made from legacy-qt")
