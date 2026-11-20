"""Assemble the 20 item previews into one labeled sheet."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
PREV = ROOT / "previews"

ITEMS = [
    ("bonk-hammer", "Bonk Hammer"),
    ("boom-blaster", "Boom Blaster"),
    ("punch-glove", "Punch Glove Gun"),
    ("thunder-staff", "Thunder Staff"),
    ("stomp-boots", "Stomp Boots"),
    ("rocket-dash", "Rocket Dash"),
    ("grapple-hook", "Grapple Hook"),
    ("bounce-pad", "Bounce Pad"),
    ("blink-crystal", "Blink Crystal"),
    ("banana-peel", "Banana Peel"),
    ("snap-trap", "Snap Trap"),
    ("spring-mine", "Spring Mine"),
    ("fake-box", "Fake Item Box"),
    ("giant-potion", "Giant Potion"),
    ("bubble-shield", "Bubble Shield"),
    ("speed-soda", "Speed Soda"),
    ("angel-wings", "Angel Wings"),
    ("ice-wall", "Ice Wall"),
    ("meteor-strike", "Meteor Strike"),
    ("tornado-fan", "Tornado Fan"),
]

CELL = 320
LABEL = 40
COLS = 5


def main():
    rows = (len(ITEMS) + COLS - 1) // COLS
    sheet = Image.new("RGB", (COLS * CELL, rows * (CELL + LABEL)), (16, 28, 44))
    font_path = Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    font = ImageFont.truetype(str(font_path), 18) if font_path.exists() else ImageFont.load_default()
    draw = ImageDraw.Draw(sheet)
    for index, (stem, name) in enumerate(ITEMS):
        image = Image.open(PREV / f"{stem}.png").convert("RGB")
        image = image.resize((CELL, CELL), Image.Resampling.LANCZOS)
        col, row = index % COLS, index // COLS
        x, y = col * CELL, row * (CELL + LABEL)
        sheet.paste(image, (x, y))
        draw.text((x + 12, y + CELL + 10), name, fill=(236, 242, 248), font=font)
    out = PREV / "contact-sheet.png"
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
