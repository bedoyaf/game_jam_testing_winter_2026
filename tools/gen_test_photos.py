"""Generate placeholder "city photos" for playtesting the headline/ranking phase.

These are TEST ASSETS ONLY: they stand in for the photos the real photo phase produces.
Run from the project root:  python3 tools/gen_test_photos.py
Writes JPGs to assets/sprites/test_photos/.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

W, H = 800, 600
SS = 2  # supersampling factor for smooth edges
OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "test_photos"


def s(v):
    return int(v * SS)


def box(x0, y0, x1, y1):
    return [s(x0), s(y0), s(x1), s(y1)]


def sky(d, top, bottom, horizon=380):
    for y in range(s(horizon)):
        t = y / s(horizon)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        d.line([0, y, s(W), y], fill=c)


def skyline(d, rng, base_y, color, window_color, count=9):
    x = -20
    while x < W:
        bw = rng.randint(60, 130)
        bh = rng.randint(120, 300)
        d.rectangle(box(x, base_y - bh, x + bw, base_y), fill=color)
        for wy in range(base_y - bh + 14, base_y - 14, 22):
            for wx in range(x + 10, x + bw - 14, 18):
                if rng.random() < 0.55:
                    d.rectangle(box(wx, wy, wx + 8, wy + 11), fill=window_color)
        x += bw + rng.randint(2, 10)


def road(d, y=380, color=(70, 70, 76)):
    d.rectangle(box(0, y, W, H), fill=color)
    d.rectangle(box(0, y, W, y + 14), fill=(150, 148, 140))  # curb / sidewalk edge
    for x in range(0, W, 90):
        d.rectangle(box(x, y + 120, x + 50, y + 128), fill=(230, 220, 120))


def person(d, x, y, scale=1.0, shirt=(200, 60, 60), skin=(235, 190, 150), arm_up=False, lean=0.0):
    k = scale
    hx = x + lean * 20 * k
    d.line([s(x - 8 * k), s(y), s(x - 12 * k), s(y + 40 * k)], fill=(40, 40, 60), width=s(7 * k))
    d.line([s(x + 8 * k), s(y), s(x + 12 * k), s(y + 40 * k)], fill=(40, 40, 60), width=s(7 * k))
    d.rounded_rectangle(box(hx - 15 * k, y - 50 * k, hx + 15 * k, y + 4 * k), radius=s(8 * k), fill=shirt)
    if arm_up:
        d.line([s(hx + 12 * k), s(y - 44 * k), s(hx + 34 * k), s(y - 80 * k)], fill=skin, width=s(6 * k))
    else:
        d.line([s(hx + 13 * k), s(y - 44 * k), s(hx + 20 * k), s(y - 10 * k)], fill=skin, width=s(6 * k))
    d.line([s(hx - 13 * k), s(y - 44 * k), s(hx - 20 * k), s(y - 10 * k)], fill=skin, width=s(6 * k))
    d.ellipse(box(hx - 13 * k, y - 78 * k, hx + 13 * k, y - 52 * k), fill=skin)


def car(d, x, y, color, scale=1.0):
    k = scale
    d.rounded_rectangle(box(x, y - 40 * k, x + 170 * k, y), radius=s(12 * k), fill=color)
    d.rounded_rectangle(box(x + 35 * k, y - 72 * k, x + 125 * k, y - 36 * k), radius=s(14 * k), fill=color)
    d.rectangle(box(x + 45 * k, y - 66 * k, x + 78 * k, y - 40 * k), fill=(170, 210, 230))
    d.rectangle(box(x + 84 * k, y - 66 * k, x + 116 * k, y - 40 * k), fill=(170, 210, 230))
    for wx in (x + 35 * k, x + 135 * k):
        d.ellipse(box(wx - 18 * k, y - 18 * k, wx + 18 * k, y + 18 * k), fill=(25, 25, 25))
        d.ellipse(box(wx - 8 * k, y - 8 * k, wx + 8 * k, y + 8 * k), fill=(150, 150, 150))


def bird(d, x, y, scale=1.0, body=(130, 130, 145)):
    k = scale
    d.ellipse(box(x - 30 * k, y - 18 * k, x + 22 * k, y + 18 * k), fill=body)
    d.ellipse(box(x + 8 * k, y - 34 * k, x + 34 * k, y - 8 * k), fill=body)
    d.polygon([(s(x + 33 * k), s(y - 24 * k)), (s(x + 46 * k), s(y - 20 * k)), (s(x + 33 * k), s(y - 16 * k))], fill=(240, 170, 40))
    d.ellipse(box(x + 21 * k, y - 27 * k, x + 27 * k, y - 21 * k), fill=(240, 120, 20))
    d.polygon([(s(x - 28 * k), s(y)), (s(x - 50 * k), s(y - 6 * k)), (s(x - 44 * k), s(y + 10 * k))], fill=body)
    d.line([s(x - 4 * k), s(y + 16 * k), s(x - 6 * k), s(y + 30 * k)], fill=(240, 120, 60), width=s(3 * k))
    d.line([s(x + 6 * k), s(y + 16 * k), s(x + 6 * k), s(y + 30 * k)], fill=(240, 120, 60), width=s(3 * k))


def mosquito(d, x, y, scale=1.0):
    k = scale
    for a in (-0.5, 0.5):
        wx = x + math.cos(a - math.pi / 2) * 60 * k
        d.ellipse(box(wx - 70 * k, y - 70 * k + a * 10, wx + 20 * k, y - 20 * k), fill=(210, 225, 235))
    d.ellipse(box(x - 90 * k, y - 14 * k, x + 10 * k, y + 14 * k), fill=(60, 50, 40))
    d.ellipse(box(x, y - 22 * k, x + 40 * k, y + 18 * k), fill=(50, 40, 35))
    d.line([s(x + 38 * k), s(y), s(x + 110 * k), s(y + 30 * k)], fill=(30, 25, 20), width=s(4 * k))
    for i in range(3):
        lx = x - 40 * k + i * 22 * k
        d.line([s(lx), s(y + 8 * k), s(lx - 30 * k), s(y + 70 * k)], fill=(40, 35, 30), width=s(3 * k))
        d.line([s(lx), s(y + 8 * k), s(lx + 25 * k), s(y + 75 * k)], fill=(40, 35, 30), width=s(3 * k))
    d.ellipse(box(x + 18 * k, y - 14 * k, x + 32 * k, y), fill=(180, 30, 30))


def finish(img, name, rng, blur_dir=None):
    img = img.resize((W, H), Image.LANCZOS)
    if blur_dir:
        img = img.filter(ImageFilter.GaussianBlur(0.8))
    # photo look: grain + vignette + timestamp
    px = img.load()
    cx, cy = W / 2, H / 2
    maxd = math.hypot(cx, cy)
    for y in range(H):
        for x in range(W):
            r, g, b = px[x, y]
            v = 1.0 - 0.45 * (math.hypot(x - cx, y - cy) / maxd) ** 2.2
            n = rng.randint(-10, 10)
            px[x, y] = (max(0, min(255, int(r * v) + n)), max(0, min(255, int(g * v) + n)), max(0, min(255, int(b * v) + n)))
    d = ImageDraw.Draw(img)
    d.text((W - 150, H - 30), "2026 11 28  14:%02d" % rng.randint(0, 59), fill=(255, 160, 40))
    img.save(OUT / f"{name}.jpg", quality=85)
    print("wrote", name)


def canvas():
    img = Image.new("RGB", (s(W), s(H)))
    return img, ImageDraw.Draw(img)


def photo_pigeon_on_car(rng):
    img, d = canvas()
    sky(d, (120, 170, 220), (220, 230, 240))
    skyline(d, rng, 380, (120, 110, 120), (240, 220, 140))
    road(d)
    car(d, 230, 520, (40, 90, 200), 1.9)
    bird(d, 410, 340, 1.6)
    for i, x in enumerate((90, 150, 640, 710)):
        person(d, x, 520, 1.3, shirt=[(220, 60, 60), (60, 160, 90), (230, 170, 40), (150, 70, 170)][i], arm_up=True)
    finish(img, "pigeon_on_car", rng)


def photo_giant_mosquito(rng):
    img, d = canvas()
    sky(d, (250, 150, 90), (255, 210, 150))
    skyline(d, rng, 420, (80, 60, 80), (255, 200, 100))
    road(d, 420, (60, 55, 60))
    for x in (120, 300, 520, 660):
        person(d, x, 560, 0.9, shirt=(rng.randint(60, 220), rng.randint(60, 220), rng.randint(60, 220)), arm_up=rng.random() < 0.5)
    mosquito(d, 420, 220, 2.6)
    finish(img, "giant_mosquito", rng)


def photo_cat_on_lamp(rng):
    img, d = canvas()
    sky(d, (60, 70, 120), (150, 130, 170))
    skyline(d, rng, 380, (50, 50, 70), (255, 230, 120))
    road(d, 380, (55, 55, 62))
    d.rectangle(box(390, 120, 404, 470), fill=(40, 40, 40))
    d.rectangle(box(350, 110, 450, 124), fill=(40, 40, 40))
    d.ellipse(box(420, 120, 470, 150), fill=(255, 240, 180))
    # cat
    d.ellipse(box(330, 70, 410, 116), fill=(240, 140, 50))
    d.ellipse(box(390, 50, 430, 90), fill=(240, 140, 50))
    d.polygon([(s(393), s(60)), (s(398), s(38)), (s(408), s(56))], fill=(240, 140, 50))
    d.polygon([(s(414), s(56)), (s(424), s(38)), (s(428), s(62))], fill=(240, 140, 50))
    d.line([s(335), s(95), s(300), s(60)], fill=(240, 140, 50), width=s(9))
    car(d, 60, 520, (200, 40, 40), 1.4)
    car(d, 520, 530, (230, 200, 40), 1.4)
    for x in (300, 470):
        person(d, x, 500, 1.1, arm_up=True, shirt=(60, 120, 200))
    finish(img, "cat_on_lamp", rng)


def photo_ducks_traffic(rng):
    img, d = canvas()
    sky(d, (150, 200, 240), (230, 240, 250), 300)
    skyline(d, rng, 300, (150, 140, 130), (200, 220, 240))
    road(d, 300, (80, 80, 86))
    for i in range(4):
        car(d, 40 + i * 190, 360, [(200, 40, 40), (40, 160, 80), (40, 90, 200), (240, 240, 240)][i], 1.0)
    bird(d, 250, 480, 1.4, body=(140, 100, 60))
    for i in range(5):
        bird(d, 340 + i * 75, 500 + (i % 2) * 8, 0.75, body=(240, 210, 60))
    person(d, 700, 560, 1.4, shirt=(250, 120, 0), arm_up=True)
    finish(img, "ducks_traffic", rng)


def photo_dog_chasing_bus(rng):
    img, d = canvas()
    sky(d, (170, 200, 220), (220, 225, 230))
    skyline(d, rng, 380, (110, 120, 130), (220, 230, 240))
    road(d)
    d.rounded_rectangle(box(380, 280, 780, 500), radius=s(18), fill=(240, 190, 30))
    for wx in range(400, 760, 60):
        d.rectangle(box(wx, 300, wx + 45, 360), fill=(160, 200, 220))
    for wx in (450, 700):
        d.ellipse(box(wx - 32, 468, wx + 32, 532), fill=(25, 25, 25))
    # dog mid-leap
    d.ellipse(box(120, 380, 260, 450), fill=(150, 100, 60))
    d.ellipse(box(240, 350, 300, 400), fill=(150, 100, 60))
    d.polygon([(s(250), s(355)), (s(262), s(330)), (s(270), s(360))], fill=(110, 70, 40))
    d.line([s(130), s(420), s(80), s(470)], fill=(150, 100, 60), width=s(12))
    d.line([s(240), s(430), s(290), s(470)], fill=(150, 100, 60), width=s(12))
    d.line([s(125), s(400), s(90), s(370)], fill=(150, 100, 60), width=s(8))
    person(d, 60, 560, 1.3, shirt=(90, 90, 200), arm_up=True, lean=0.6)
    finish(img, "dog_chasing_bus", rng, blur_dir=True)


def photo_banana_fountain(rng):
    img, d = canvas()
    sky(d, (110, 180, 230), (210, 235, 250), 330)
    skyline(d, rng, 330, (190, 170, 150), (120, 150, 180))
    d.rectangle(box(0, 330, W, H), fill=(190, 185, 175))
    d.ellipse(box(220, 380, 580, 470), fill=(120, 120, 130))
    d.ellipse(box(240, 390, 560, 455), fill=(90, 160, 210))
    d.rectangle(box(390, 250, 410, 425), fill=(130, 130, 140))
    for a in range(-4, 5):
        d.arc(box(400 + a * 22 - 60, 240, 400 + a * 22 + 60, 420), 200, 340, fill=(200, 230, 250), width=s(3))
    # slipping person, horizontal mid-air
    d.rounded_rectangle(box(520, 300, 610, 330), radius=s(12), fill=(200, 60, 140))
    d.ellipse(box(608, 296, 640, 328), fill=(235, 190, 150))
    d.line([s(522), s(312), s(470), s(260)], fill=(40, 40, 60), width=s(9))
    d.line([s(522), s(320), s(480), s(285)], fill=(40, 40, 60), width=s(9))
    d.chord(box(560, 470, 620, 500), 0, 180, fill=(250, 220, 60))
    for x in (100, 170, 700):
        person(d, x, 540, 1.2, shirt=(rng.randint(40, 220), 120, 160), arm_up=True)
    finish(img, "banana_fountain", rng)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for i, fn in enumerate([photo_pigeon_on_car, photo_giant_mosquito, photo_cat_on_lamp,
                            photo_ducks_traffic, photo_dog_chasing_bus, photo_banana_fountain]):
        fn(random.Random(1000 + i))
