import importlib.util
import os

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LAYERS = os.path.join(ROOT, "tools", "sprite_pack", "layers")
OUT = os.path.join(ROOT, "assets", "art", "background")
ORDER = ["portrait_0_sky.png", "portrait_1_far_trees.png", "portrait_2_clearing.png", "portrait_3_foreground.png"]


def load_generator():
    path = os.path.join(ROOT, "tools", "sprite_pack", "make_sprites.py")
    spec = importlib.util.spec_from_file_location("sprite_pack_generator", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def stack(names):
    canvas = None
    for name in names:
        layer = Image.open(os.path.join(LAYERS, name)).convert("RGBA")
        if canvas is None:
            canvas = layer
        else:
            canvas.alpha_composite(layer)
    return canvas


def main():
    generator = load_generator()
    os.makedirs(LAYERS, exist_ok=True)
    for name, image in generator.background(1080, 1920):
        image.save(os.path.join(LAYERS, f"portrait_{name}.png"), optimize=True)
    back = stack(ORDER[:2])
    if back.getextrema()[3][0] == 255:
        back = back.convert("RGB")
    back.save(os.path.join(OUT, "portrait_back.png"), optimize=True)
    stack(ORDER[2:]).save(os.path.join(OUT, "portrait_front.png"), optimize=True)
    open(os.path.join(LAYERS, ".gdignore"), "w").close()
    print("wrote", OUT)


if __name__ == "__main__":
    main()
