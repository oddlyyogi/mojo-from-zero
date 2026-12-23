"""Paint a sunset over mountains and save it as photo.ppm."""
import math
import random

WIDTH, HEIGHT = 1536, 1024
random.seed(7)


def ridge(x, base, size, seed):
    waves = math.sin(x / 170 + seed) + 0.5 * math.sin(x / 61 + seed * 3)
    return base - size * (waves + 0.2 * math.sin(x / 13 + seed * 7))


LAYERS = [
    (560, 70, 1.0, (120, 80, 130)),
    (680, 80, 2.4, (80, 52, 104)),
    (820, 90, 4.1, (38, 26, 60)),
]
STARS = {(random.randrange(WIDTH), random.randrange(300)) for _ in range(260)}


def pixel(x, y, tops):
    color = None
    for top, (_, _, _, paint) in zip(tops, LAYERS):
        if y > top:
            color = paint
    if color is None:
        t = min(y / 620, 1)
        color = (40 + 215 * t, 40 + 120 * t, 110 - 20 * t)
        far = math.hypot(x - 1000, y - 430)
        if far < 80:
            color = (255, 236, 170)
        elif far < 320:
            glow = (320 - far) / 240 * 70
            color = (color[0] + glow, color[1] + glow, color[2] + glow / 2)
        elif (x, y) in STARS:
            color = (255, 255, 255)
    grain = random.gauss(0, 9)
    return bytes(max(0, min(255, int(c + grain))) for c in color)


with open("photo.ppm", "wb") as f:
    f.write(f"P6\n{WIDTH} {HEIGHT}\n255\n".encode())
    tops = [[ridge(x, b, s, seed) for b, s, seed, _ in LAYERS] for x in range(WIDTH)]
    for y in range(HEIGHT):
        f.write(b"".join(pixel(x, y, tops[x]) for x in range(WIDTH)))
print("saved photo.ppm", WIDTH, "x", HEIGHT)
