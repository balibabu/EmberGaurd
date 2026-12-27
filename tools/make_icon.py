import math
import os

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SHEETS = os.path.join(ROOT, "assets", "art", "sheets")
OUT = os.path.join(ROOT, "assets", "art")
NAVY = (28, 26, 62, 255)


def campfire(size):
    cell = size
    scale = cell / 384.0
    img = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
    fire = Image.open(os.path.join(SHEETS, "fire.png")).crop((0, 0, 384, 384)).resize((cell, cell), Image.LANCZOS)
    back = Image.open(os.path.join(SHEETS, "campfire.png")).crop((0, 0, 384, 384)).resize((cell, cell), Image.LANCZOS)
    front = Image.open(os.path.join(SHEETS, "campfire.png")).crop((384, 0, 768, 384)).resize((cell, cell), Image.LANCZOS)
    img.alpha_composite(back)
    img.alpha_composite(fire)
    img.alpha_composite(front)
    return img, scale


def glow(size, color, strength):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            if d < 1.0:
                a = int(255 * strength * (1.0 - d) ** 2)
                px[x, y] = (color[0], color[1], color[2], a)
    return img


def main():
    size = 1024
    icon = Image.new("RGBA", (size, size), NAVY)
    icon.alpha_composite(glow(size, (255, 150, 60), 0.55))
    fire, scale = campfire(int(900))
    icon.alpha_composite(fire, ((size - fire.width) // 2, (size - fire.width) // 2 - int(90 * scale)))
    icon.save(os.path.join(OUT, "icon.png"))
    icon.resize((192, 192), Image.LANCZOS).save(os.path.join(OUT, "icon_192.png"))

    adaptive = Image.new("RGBA", (448, 448), (0, 0, 0, 0))
    fire, scale = campfire(300)
    adaptive.alpha_composite(glow(448, (255, 150, 60), 0.5))
    adaptive.alpha_composite(fire, ((448 - fire.width) // 2, (448 - fire.height) // 2 - int(30 * scale)))
    adaptive.save(os.path.join(OUT, "icon_adaptive_fg.png"))
    Image.new("RGBA", (448, 448), NAVY).save(os.path.join(OUT, "icon_adaptive_bg.png"))
    print("icons written")


if __name__ == "__main__":
    main()
