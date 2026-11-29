"""Mockup: 'Equip Ward-Kite?' panel, composed from real game captures, fonts, icons and card renders."""
import sys, os
from PIL import Image, ImageDraw, ImageFont
import numpy as np
SP = os.path.dirname(os.path.abspath(__file__))
R = '/Users/borgerding/workspace/Labyrinth.worktrees/release'
CH = Image.open(SP + '/character.png').convert('RGB')
SC = Image.open(os.path.dirname(SP) + '/inbox1124d/eco03_scavenger.png').convert('RGB')
F_DISP = R + '/fonts/LabyrinthCrumble-Display.ttf'
F_UI = R + '/fonts/LabyrinthCrumble-UI.ttf'
F_TXT = R + '/fonts/LabyrinthCrumble-Text.ttf'
GOLD, KICK, SECT, NAME, MUTED, RULE = '#f0cf8a', '#b5a58a', '#c9a25e', '#efe3c8', '#7f7262', '#2b241d'
cards_dir = sys.argv[1] if len(sys.argv) > 1 else None
out_path = sys.argv[2] if len(sys.argv) > 2 else SP + '/wear_mock.png'

def font(path, size):
    return ImageFont.truetype(path, size)

def spaced(d, xy, text, f, fill, track):
    x, y = xy
    for ch in text:
        d.text((x, y), ch, font=f, fill=fill)
        x += d.textlength(ch, font=f) + track
    return x

def spaced_len(d, text, f, track):
    return sum(d.textlength(c, font=f) + track for c in text) - track

# --- backdrop: the game's top bar over its modal darkness ---------------------------------------------
img = Image.new('RGB', (1920, 1080), (6, 5, 5))
img.paste(CH.crop((0, 0, 1920, 84)), (0, 0))

# --- panel: the Character panel's own frame, cut down to size (corners, studs and lines untouched) ---------
SX0, SY0, SX1, SY1 = 209, 89, 1711, 991          # outer gold edge of the Character panel
W, H = 1160, 716
src = CH.crop((SX0, SY0, SX1 + 1, SY1 + 1))
sw, sh = src.size
half_w, half_h = W // 2, H // 2
cols = Image.new('RGB', (W, sh))
cols.paste(src.crop((0, 0, half_w, sh)), (0, 0))
cols.paste(src.crop((sw - (W - half_w), 0, sw, sh)), (half_w, 0))
panel = Image.new('RGB', (W, H))
panel.paste(cols.crop((0, 0, W, half_h)), (0, 0))
panel.paste(cols.crop((0, sh - (H - half_h), W, sh)), (0, half_h))
# interior: repaint inside the frame band with the panel's own vertical gradient (sampled from a content-free column)
prof = np.array(CH.crop((1696, SY0, 1697, SY1 + 1)).convert('RGB')).reshape(-1, 3).astype(float)
ys = np.linspace(0, len(prof) - 1, H)
grad = np.array([prof[int(round(y))] for y in ys])
arr = np.array(panel).astype(float)
orig = arr.copy()
INSET = 9
for y in range(INSET, H - INSET):
    arr[y, INSET:W - INSET] = grad[y]
C = 30   # keep the frame's inner corner brackets
for xa in (0, W - C):
    arr[H - C:H, xa:xa + C] = orig[H - C:H, xa:xa + C]
    # top corners hold header text in the source, so mirror the bottom bracket up (frame band itself untouched)
    src_c = orig[H - C:H, xa:xa + C][::-1][INSET:C, INSET:C - INSET]
    gold = (src_c[..., 0] > 40) & (src_c[..., 0] - src_c[..., 2] > 14)
    dst = arr[INSET:C, xa + INSET:xa + C - INSET]
    dst[gold] = src_c[gold]
panel = Image.fromarray(arr.astype(np.uint8))
PX, PY = (1920 - W) // 2, 186
img.paste(panel, (PX, PY))
d = ImageDraw.Draw(img)

# --- header ------------------------------------------------------------------------------------------------
x0 = PX + 32
spaced(d, (x0, PY + 30), 'NEW GEAR · OFFHAND', font(F_UI, 15), KICK, 3)
d.text((x0, PY + 46), 'Equip Ward-Kite?', font=font(F_DISP, 44), fill=GOLD)

# --- columns -----------------------------------------------------------------------------------------------
COLW, GAP = 516, 64
colx = [x0, x0 + COLW + GAP]
sect_y = PY + 128
def section(x, label):
    f = font(F_UI, 15)
    end = spaced(d, (x, sect_y), label, f, SECT, 3)
    d.line((end + 10, sect_y + 9, x + COLW, sect_y + 9), fill=RULE, width=1)
section(colx[0], 'EQUIPPED')
section(colx[1], 'NEW')
# divider between the columns
dx = x0 + COLW + GAP // 2
d.line((dx, sect_y + 4, dx, PY + 600), fill=RULE, width=1)

# socket ring from the Pack tile (Ward-Kite's), with each gear's own icon set inside
ring = CH.crop((677, 320, 726, 369))
def socket_with(icon_name):
    s = ring.copy().convert('RGBA')
    m = Image.new('L', s.size, 0); ImageDraw.Draw(m).ellipse((6, 6, 42, 42), fill=255)
    inner = Image.new('RGBA', s.size, (14, 11, 9, 255)); s.paste(inner, (0, 0), m)
    ic = Image.open(R + '/assets/art/equipment/%s.png' % icon_name).convert('RGBA').resize((40, 40), Image.LANCZOS)
    s.alpha_composite(ic, (4, 4))
    return s
tile_y = sect_y + 26
TILE_H = 72
def tile(x, kicker, name, icon, new=False):
    d.rectangle((x, tile_y, x + COLW - 1, tile_y + TILE_H - 1), fill=(18, 16, 12), outline=(52, 44, 34))
    img.paste(socket_with(icon), (x + 12, tile_y + 12), socket_with(icon))
    spaced(d, (x + 76, tile_y + 14), kicker, font(F_UI, 14), MUTED, 3)
    d.text((x + 76, tile_y + 32), name, font=font(F_UI, 22), fill=NAME)
    if new:
        badge = CH.crop((1013, 306, 1057, 327))
        img.paste(badge, (x + COLW - 14 - badge.width, tile_y + 14))
tile(colx[0], 'OFFHAND · COMMON', 'Splintered Shield', 'splintered_shield')
tile(colx[1], 'OFFHAND · COMMON', 'Ward-Kite', 'ward_kite')

# --- the cards each piece puts in your deck (real CardWidget renders, actual 250x352) ----------------------
card_y = tile_y + TILE_H + 18
ids = [['brace', 'guarded_step'], ['kite_bash', 'warded_advance']]
for c, pair in enumerate(ids):
    for k, cid in enumerate(pair):
        cx = colx[c] + k * (250 + 16)
        p = cards_dir and os.path.join(cards_dir, cid + '.png')
        if p and os.path.exists(p):
            card = Image.open(p).convert("RGBA"); img.paste(card, (cx - 12, card_y - 22), card)
        else:
            d.rectangle((cx, card_y, cx + 249, card_y + 351), outline=(90, 80, 60)); d.text((cx + 20, card_y + 160), cid, fill=MUTED)

# --- buttons: the game's button plate (Scavenger), focus marker on Equip -------------------------------------
def plate(src_box, width, text, active):
    b = SC.crop(src_box)
    bw, bh = b.size
    capL, capR = 40, 30
    mid = b.crop((capL, 0, capL + 16, bh)) if not active else b.crop((201, 0, 215, bh))
    out = Image.new('RGB', (width, bh))
    out.paste(b.crop((0, 0, capL, bh)), (0, 0))
    x = capL
    while x < width - capR:
        out.paste(mid, (x, 0)); x += mid.width
    out.paste(b.crop((bw - capR, 0, bw, bh)), (width - capR, 0))
    od = ImageDraw.Draw(out)
    f = font(F_UI, 23)
    tw = od.textlength(text, font=f)
    tx, ty = (width - tw) / 2, bh / 2 - 15
    od.text((tx + 1, ty + 2), text, font=f, fill=(20, 12, 8))
    od.text((tx, ty), text, font=f, fill=NAME)
    return out
btn_y = card_y + 352 + 30
eq = plate((659, 965, 906, 1015), 230, 'Equip', True)
kp = plate((1664, 967, 1857, 1016), 230, 'Keep in Pack', False)
# focus underline exactly as the active Scavenger button draws it
ul = SC.crop((684, 1008, 880, 1012))
bx = PX + (W - (230 * 2 + 20)) // 2
img.paste(eq, (bx, btn_y)); img.paste(kp, (bx + 250, btn_y))
img.save(out_path)
print(out_path, 'panel', (PX, PY, PX + W, PY + H), 'buttons bottom', btn_y + 50)
