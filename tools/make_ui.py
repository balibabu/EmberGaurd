import os

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "art", "sheets")
MARGINS = (40, 115, 40, 40)


def nine_slice(source, width, height):
    left, top, right, bottom = MARGINS
    sw, sh = source.size
    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    pieces = [
        (0, 0, left, top, 0, 0, left, top),
        (left, 0, sw - right, top, left, 0, width - right, top),
        (sw - right, 0, sw, top, width - right, 0, width, top),
        (0, top, left, sh - bottom, 0, top, left, height - bottom),
        (left, top, sw - right, sh - bottom, left, top, width - right, height - bottom),
        (sw - right, top, sw, sh - bottom, width - right, top, width, height - bottom),
        (0, sh - bottom, left, sh, 0, height - bottom, left, height),
        (left, sh - bottom, sw - right, sh, left, height - bottom, width - right, height),
        (sw - right, sh - bottom, sw, sh, width - right, height - bottom, width, height),
    ]
    for sx0, sy0, sx1, sy1, dx0, dy0, dx1, dy1 in pieces:
        piece = source.crop((sx0, sy0, sx1, sy1))
        piece = piece.resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS)
        out.paste(piece, (dx0, dy0))
    return out


def main():
    source = Image.open(os.path.join(OUT, "panel.png")).convert("RGBA")
    nine_slice(source, 720, 600).save(os.path.join(OUT, "panel_dialog.png"), optimize=True)
    nine_slice(source, 720, 1032).save(os.path.join(OUT, "panel_tall.png"), optimize=True)
    os.remove(os.path.join(OUT, "panel.png"))
    print("panels written")


if __name__ == "__main__":
    main()
