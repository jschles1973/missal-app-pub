# Makes the four repeating surface textures of the themes as small transparent tiles
# (R22.3, design §9.1, task 10.3). Run once from the repository root: python3 tools/make_textures.py

import random
from pathlib import Path

from PIL import Image

SIZE = 120  # divisible by 3, so the 3-pixel threads repeat without a seam
OUT = Path("app/assets/themes/textures")


def tile(pixel):
    """A SIZE x SIZE tile whose every pixel is pixel(x, y) -> (r, g, b, a)."""
    im = Image.new("RGBA", (SIZE, SIZE))
    im.putdata([pixel(x, y) for y in range(SIZE) for x in range(SIZE)])
    return im


def noise(light, dark, strength):
    """Fine fibre noise: a few light or dark specks."""
    n = random.random()
    if n < 0.5:
        return dark + (int(strength * (0.5 - n) * 2),)
    return light + (int(strength * 0.6 * (n - 0.5) * 2),)


def weave(x, y):
    # Vespers: crossing diagonal threads, from Jason's stylesheet.
    if (x - y) % 3 == 0:
        return (0, 0, 0, 40)
    if (x + y) % 3 == 0:
        return (255, 255, 255, 10)
    return noise((255, 255, 255), (0, 0, 0), 30)


def linen(x, y):
    # Linen: faint warp and weft threads.
    if y % 3 == 0:
        return (122, 100, 64, 22)
    if x % 3 == 0:
        return (122, 100, 64, 18)
    return noise((255, 255, 255), (110, 84, 48), 26)


def paper(x, y):
    # Parchment and Season: warm fibres, a few longer strands.
    if random.random() < 0.004:
        return (120, 82, 36, 60)
    return noise((255, 250, 235), (130, 92, 44), 34)


def grain(x, y):
    # Night Chapel: dark stone grain.
    return noise((255, 240, 220), (0, 0, 0), 40)


def main():
    random.seed(22)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in [("weave", weave), ("linen", linen), ("paper", paper), ("grain", grain)]:
        path = OUT / f"{name}.png"
        tile(fn).save(path, optimize=True)
        print(path, path.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
