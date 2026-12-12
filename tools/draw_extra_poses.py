"""Draws the cat poses that PixelLab could not make without adding its own desk,
by painting props by hand onto the existing cat_work frames, and takes the
painted hands off the room's wall clock (Office draws them by the game time).

    python3 tools/draw_extra_poses.py   (needs Pillow)

Writes assets/sprites/cat_call.png (4 frames: phone to the ear, nodding),
assets/sprites/cat_box.png (4 frames: walking out with a box, a cactus and the
goldfish) and rewrites assets/sprites/room.png without clock hands. Running it
twice gives the same files.
"""
from pathlib import Path

from PIL import Image

SPRITES = Path(__file__).resolve().parent.parent / "assets" / "sprites"
FRAME = 96

INK = (3, 4, 5, 255)
FUR = (39, 36, 43, 255)
GLOVE = (249, 250, 249, 255)
GLOVE_SHADE = (205, 208, 212, 255)
RED = (196, 58, 52, 255)
RED_DARK = (128, 34, 36, 255)
BOX = (204, 152, 96, 255)
BOX_DARK = (156, 106, 62, 255)
BOX_INK = (52, 34, 22, 255)
POT = (183, 96, 52, 255)
CACTUS = (84, 150, 72, 255)
CACTUS_DARK = (46, 96, 48, 255)
GLASS = (168, 214, 236, 255)
GLASS_EDGE = (98, 150, 184, 255)
FISH = (243, 146, 40, 255)
FACE = (227, 217, 206, 255)


def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def rect(img, x0, y0, x1, y1, fill, edge=None):
    """Filled box from (x0, y0) to (x1, y1) inclusive, with an optional 1 px edge."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            on_edge = x in (x0, x1) or y in (y0, y1)
            px(img, x, y, edge if (edge and on_edge) else fill)


def disc(img, cx, cy, r, fill, edge):
    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= r - 0.5:
                px(img, x, y, fill)
            elif d <= r + 0.5:
                px(img, x, y, edge)


def line(img, x0, y0, x1, y1, c, width=1):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        x = round(x0 + (x1 - x0) * i / n)
        y = round(y0 + (y1 - y0) * i / n)
        for dx in range(width):
            px(img, x + dx, y, c)


def glove(img, x, y):
    """A small round white glove, 5×5, top-left at (x, y)."""
    rect(img, x, y, x + 4, y + 4, GLOVE, INK)
    px(img, x, y, (0, 0, 0, 0))
    px(img, x + 4, y + 4, (0, 0, 0, 0))
    px(img, x + 3, y + 3, GLOVE_SHADE)


def shift_rows(img, y0, y1, dy):
    """Moves rows y0..y1 down by dy (the nod)."""
    part = img.crop((0, y0, img.width, y1 + 1))
    rect(img, 0, y0, img.width - 1, y0 + dy - 1, (0, 0, 0, 0))
    img.paste(part, (0, y0 + dy))


def shift_block(img, x0, y0, x1, y1, dx):
    part = img.crop((x0, y0, x1 + 1, y1 + 1))
    rect(img, x0, y0, x1, y1, (0, 0, 0, 0))
    img.alpha_composite(part, (x0 + dx, y0))


def work_frames():
    strip = Image.open(SPRITES / "cat_work.png").convert("RGBA")
    return [strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)) for i in range(2)]


def call_frame(base, nod):
    img = base.copy()
    if nod:
        shift_rows(img, 0, 35, 1)
    d = 1 if nod else 0
    # Arm from the shoulder up to the ear, then the glove round the handset.
    line(img, 37, 42, 30, 28 + d, FUR, 3)
    line(img, 36, 43, 29, 29 + d, INK)
    # A red desk-phone handset against the side of the head.
    rect(img, 27, 11 + d, 33, 15 + d, RED, INK)   # earpiece
    rect(img, 29, 15 + d, 32, 29 + d, RED, INK)   # handle
    rect(img, 27, 28 + d, 33, 32 + d, RED, INK)   # mouthpiece
    line(img, 31, 16 + d, 31, 28 + d, RED_DARK)
    glove(img, 26, 20 + d)
    # The curly cord, down to the phone behind the desk.
    for i, y in enumerate(range(33 + d, 64)):
        px(img, 30 - (i // 3) % 2 * 2 - i // 6, y, RED_DARK)
    return img


def box_frame(base, step):
    img = base.copy()
    # Legs: a short shuffle, one leg forward on steps 1 and 3.
    if step == 1:
        shift_block(img, 38, 66, 50, 84, -2)
    elif step == 3:
        shift_block(img, 51, 66, 66, 84, 2)
    # The box in both arms, over the shirt.
    rect(img, 30, 45, 66, 63, BOX, BOX_INK)
    rect(img, 31, 46, 65, 47, BOX_DARK)
    line(img, 48, 48, 48, 62, BOX_DARK)
    line(img, 36, 54, 42, 54, BOX_DARK)  # a scrap of tape
    glove(img, 27, 50)
    glove(img, 65, 50)
    # A potted cactus on the left...
    rect(img, 34, 39, 41, 45, POT, BOX_INK)
    rect(img, 36, 29, 39, 39, CACTUS, CACTUS_DARK)
    rect(img, 33, 32, 35, 35, CACTUS, CACTUS_DARK)
    px(img, 37, 31, CACTUS_DARK)
    px(img, 38, 35, CACTUS_DARK)
    # ...and the goldfish in its bowl on the right.
    disc(img, 57, 39, 6, GLASS, GLASS_EDGE)
    rect(img, 54, 39, 57, 40, FISH)
    px(img, 58, 38, FISH)
    px(img, 58, 41, FISH)
    px(img, 55, 39, INK)
    line(img, 52, 37, 62, 37, (210, 236, 248, 255))  # water line
    if step % 2 == 1:  # a bob on every step
        shift_rows(img, 0, FRAME - 2, 1)
    return img


def strip(frames, name):
    out = Image.new("RGBA", (FRAME * len(frames), FRAME))
    for i, f in enumerate(frames):
        out.paste(f, (i * FRAME, 0))
    out.save(SPRITES / name)


def clear_clock_hands():
    """Paints the face colour over the room clock's hands, inside radius 7.5 of its
    centre; the hour ticks sit further out and stay."""
    room = Image.open(SPRITES / "room.png").convert("RGBA")
    cx, cy = 260, 44
    for y in range(cy - 8, cy + 9):
        for x in range(cx - 8, cx + 9):
            if (x - cx) ** 2 + (y - cy) ** 2 <= 56:  # radius 7.5
                room.putpixel((x, y), FACE)
    room.save(SPRITES / "room.png")


if __name__ == "__main__":
    a, b = work_frames()
    strip([call_frame(a, False), call_frame(b, True), call_frame(a, False), call_frame(b, True)], "cat_call.png")
    strip([box_frame(a, s) for s in range(4)], "cat_box.png")
    clear_clock_hands()
