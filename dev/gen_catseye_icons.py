#!/usr/bin/env python3
"""CatsEye のモードのアイコン（0.1.353〜、T-28）を自分で描く。
ACE＝緑の宝石、CW＝ピンク〜ラベンダーの宝石、WEW＝黒猫の顔。図形を 1024px に描いてから縮める（透過）。
出力:
  assets/marks/example/ce_<mode>.png            64px  頭上の印（未受注）
  assets/marks/example/ce_<mode>_<state>.png    64px  頭上の印（状態の小さな札を右下に。札は同じフォルダの自作の状態の絵）
  assets/icons/ce_<mode>_32.png                 32px  本・トラッカー・地図（ImGui）
  （引数で場所を渡せば）256px の元絵と見本
使い方: python3 dev/gen_catseye_icons.py [見本を置くフォルダ]
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
S = 1024
MODES = ('ace', 'cw', 'wew')
STATES = ('progress', 'complete', 'blocked', 'unavailable', 'repeat')

def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))

def gem(pal):
    """丸いブリリアントカットを正面から。光は左上から"""
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = cy = S / 2
    R = S * 0.44
    out_w = S * 0.028
    # 縁（細い濃い色）
    d.ellipse([cx - R - out_w, cy - R - out_w, cx + R + out_w, cy + R + out_w], fill=pal['outline'])
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=pal['mid'])
    light = (-0.70, -0.72)   # 左上
    n = 16
    rt = R * 0.52           # テーブル（八角形）の半径
    rk = R * 0.80           # スターの先
    def shade(ang, base_hi, base_lo, k=1.0):
        nx, ny = math.cos(ang), math.sin(ang)
        t = (nx * light[0] + ny * light[1]) * 0.5 + 0.5
        t = max(0.0, min(1.0, t * k))
        return lerp(base_lo, base_hi, t)
    # 外周のファセット（ガードルとスターの間）
    for i in range(n):
        a0 = -math.pi / 2 + i * 2 * math.pi / n
        a1 = a0 + 2 * math.pi / n
        am = (a0 + a1) / 2
        p0 = (cx + R * math.cos(a0), cy + R * math.sin(a0))
        p1 = (cx + R * math.cos(a1), cy + R * math.sin(a1))
        r_in = rk if i % 2 == 0 else rt * 1.02
        pm = (cx + r_in * math.cos(am), cy + r_in * math.sin(am))
        d.polygon([p0, p1, pm], fill=shade(am, pal['hi'], pal['lo']))
        # 隣との間（ガードルの上の三角）
        q = (cx + rt * math.cos(a1), cy + rt * math.sin(a1))
        d.polygon([p1, pm, q], fill=shade(am + 0.6, pal['hi'], pal['lo'], 0.9))
        q0 = (cx + rt * math.cos(a0), cy + rt * math.sin(a0))
        d.polygon([p0, pm, q0], fill=shade(am - 0.6, pal['hi'], pal['lo'], 1.1))
    # スター（テーブルの外の 8 つの三角）
    for i in range(8):
        a0 = -math.pi / 2 + i * 2 * math.pi / 8 + math.pi / 8
        a1 = a0 + 2 * math.pi / 8
        am = (a0 + a1) / 2
        p0 = (cx + rt * math.cos(a0), cy + rt * math.sin(a0))
        p1 = (cx + rt * math.cos(a1), cy + rt * math.sin(a1))
        pm = (cx + rk * 0.98 * math.cos(am), cy + rk * 0.98 * math.sin(am))
        d.polygon([p0, p1, pm], fill=shade(am, pal['star_hi'], pal['star_lo']))
    # テーブル（左上が明るい）
    oct_pts = [(cx + rt * math.cos(-math.pi / 2 + math.pi / 8 + i * math.pi / 4),
                cy + rt * math.sin(-math.pi / 2 + math.pi / 8 + i * math.pi / 4)) for i in range(8)]
    mask = Image.new('L', (S, S), 0)
    ImageDraw.Draw(mask).polygon(oct_pts, fill=255)
    # 斜めのグラデーション（やさしく）
    grad = Image.new('RGBA', (S, S))
    gp = grad.load()
    for yy in range(int(cy - rt) - 2, int(cy + rt) + 3):
        for xx in range(int(cx - rt) - 2, int(cx + rt) + 3):
            t = ((xx - (cx - rt)) + (yy - (cy - rt))) / (4 * rt)
            t = max(0.0, min(1.0, t))
            gp[xx, yy] = lerp(pal['table_hi'], pal['table_lo'], t) + (255,)
    im.paste(grad, (0, 0), mask)
    # ファセットの線（うすい明るい線）
    lw = max(2, int(S * 0.006))
    lines = Image.new('RGBA', (S, S), (0, 0, 0, 0))   # 半透明の線は別の層に描いて重ねる（下が透けないように）
    d = ImageDraw.Draw(lines)
    d.line(oct_pts + [oct_pts[0]], fill=pal['edge'], width=lw)
    for i in range(n):
        a = -math.pi / 2 + i * 2 * math.pi / n
        d.line([(cx + rt * math.cos(a + math.pi / 16 * 0), cy + rt * math.sin(a)), (cx + R * math.cos(a), cy + R * math.sin(a))],
               fill=pal['edge_dim'], width=lw)
    im.alpha_composite(lines)
    # 光の照り返し（左上の白い弧）と、きらめき
    gl = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.pieslice([cx - R * 0.92, cy - R * 0.92, cx + R * 0.92, cy + R * 0.92], 195, 255, fill=(255, 255, 255, 70))
    gd.ellipse([cx - R * 0.70, cy - R * 0.70, cx + R * 0.70, cy + R * 0.70], fill=(0, 0, 0, 0))
    gl = gl.filter(ImageFilter.GaussianBlur(S * 0.01))
    im.alpha_composite(gl)
    sparkle(im, cx - R * 0.42, cy - R * 0.44, R * 0.36)
    dot = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(dot)
    d.ellipse([cx - R * 0.10 - R * 0.07, cy - R * 0.62 - R * 0.07, cx - R * 0.10 + R * 0.07, cy - R * 0.62 + R * 0.07], fill=(255, 255, 255, 230))
    im.alpha_composite(dot)
    # 縁をもう一度（ファセットがはみ出さないように切る）
    clip = Image.new('L', (S, S), 0)
    ImageDraw.Draw(clip).ellipse([cx - R - out_w, cy - R - out_w, cx + R + out_w, cy + R + out_w], fill=255)
    im.putalpha(Image.composite(im.getchannel('A'), Image.new('L', (S, S), 0), clip))
    ring = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(ring).ellipse([cx - R - out_w / 2, cy - R - out_w / 2, cx + R + out_w / 2, cy + R + out_w / 2],
                                 outline=pal['outline'], width=int(out_w))
    im.alpha_composite(ring)
    return im

def sparkle(im, x, y, r):
    """白い 4 つ角のきらめき"""
    sp = Image.new('RGBA', im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sp)
    w = r * 0.18
    d.polygon([(x, y - r), (x + w, y - w), (x + r, y), (x + w, y + w), (x, y + r), (x - w, y + w), (x - r, y), (x - w, y - w)],
              fill=(255, 255, 255, 255))
    glow = sp.filter(ImageFilter.GaussianBlur(r * 0.12))
    im.alpha_composite(glow)
    im.alpha_composite(sp)

def cat():
    """黒猫の顔を正面から。耳の内側はピンクがかった白、口元・頬は白、目は小さく明るい赤"""
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    cx, cy = S / 2, S * 0.56
    black = (24, 22, 28, 255)
    rim = (236, 230, 244, 255)       # 暗い所でも見えるように、外側にうすい縁
    ear_in = (250, 214, 226, 255)
    white = (250, 248, 252, 255)
    hw, hh = S * 0.40, S * 0.34       # 顔（横長の楕円）
    ears = [
        [(cx - hw * 0.92, cy - hh * 0.30), (cx - hw * 0.78, cy - hh * 1.42), (cx - hw * 0.18, cy - hh * 0.80)],
        [(cx + hw * 0.92, cy - hh * 0.30), (cx + hw * 0.78, cy - hh * 1.42), (cx + hw * 0.18, cy - hh * 0.80)],
    ]
    def shape(dr, grow, col):
        dr.ellipse([cx - hw - grow, cy - hh - grow, cx + hw + grow, cy + hh + grow], fill=col)
        for e in ears:
            c = (sum(p[0] for p in e) / 3, sum(p[1] for p in e) / 3)
            pts = []
            for p in e:
                vx, vy = p[0] - c[0], p[1] - c[1]
                L = math.hypot(vx, vy)
                pts.append((p[0] + vx / L * grow * 1.6, p[1] + vy / L * grow * 1.6))
            dr.polygon(pts, fill=col)
    d = ImageDraw.Draw(im)
    shape(d, S * 0.028, rim)
    shape(d, 0, black)
    # 耳の内側
    for e in ears:
        c = (sum(p[0] for p in e) / 3, sum(p[1] for p in e) / 3)
        inner = [(c[0] + (p[0] - c[0]) * 0.55, c[1] + (p[1] - c[1]) * 0.55 + S * 0.012) for p in e]
        d.polygon(inner, fill=ear_in)
    # 口元・頬の白（2 つのふくらみ＋あご）
    mw, mh = hw * 0.36, hh * 0.34
    my = cy + hh * 0.42
    d.ellipse([cx - mw * 1.70, my - mh, cx + mw * 0.10, my + mh], fill=white)
    d.ellipse([cx - mw * 0.10, my - mh, cx + mw * 1.70, my + mh], fill=white)
    d.ellipse([cx - mw * 0.9, my - mh * 0.2, cx + mw * 0.9, my + mh * 1.35], fill=white)
    # 頬のすじ（白）
    lw = int(S * 0.018)
    for sgn in (-1, 1):
        for k, dy in enumerate((-0.10, 0.06)):
            x0 = cx + sgn * hw * 0.62
            d.line([(x0, cy + hh * dy), (x0 + sgn * hw * 0.30, cy + hh * (dy - 0.06 + k * 0.10))], fill=white, width=lw)
    # 鼻（ピンク）と口
    nose_y = my - mh * 0.62
    d.polygon([(cx - S * 0.032, nose_y - S * 0.016), (cx + S * 0.032, nose_y - S * 0.016), (cx, nose_y + S * 0.026)], fill=(240, 120, 150, 255))
    # 目（小さく明るい赤、光る）
    ey = cy - hh * 0.12
    for sgn in (-1, 1):
        ex = cx + sgn * hw * 0.40
        glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([ex - S * 0.075, ey - S * 0.06, ex + S * 0.075, ey + S * 0.06], fill=(255, 60, 110, 150))
        im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(S * 0.02)))
        d = ImageDraw.Draw(im)
        d.ellipse([ex - S * 0.050, ey - S * 0.040, ex + S * 0.050, ey + S * 0.040], fill=(255, 50, 96, 255))
        d.ellipse([ex - S * 0.016, ey - S * 0.034, ex + S * 0.016, ey + S * 0.034], fill=(60, 0, 20, 255))
        d.ellipse([ex - S * 0.034, ey - S * 0.030, ex - S * 0.012, ey - S * 0.008], fill=(255, 255, 255, 255))
    return im

PAL = {
    'ace': dict(outline=(20, 92, 62, 255), mid=(46, 184, 120), hi=(150, 240, 196), lo=(22, 128, 84),
                star_hi=(196, 252, 222), star_lo=(40, 160, 108), table_hi=(214, 255, 234), table_lo=(70, 200, 140),
                edge=(230, 255, 242, 200), edge_dim=(200, 255, 225, 90)),
    'cw': dict(outline=(132, 82, 156, 255), mid=(222, 166, 226), hi=(255, 222, 244), lo=(170, 132, 214),
               star_hi=(255, 236, 248), star_lo=(196, 150, 222), table_hi=(255, 240, 250), table_lo=(214, 170, 236),
               edge=(255, 248, 255, 210), edge_dim=(255, 240, 255, 90)),
}

def master(mode):
    if mode == 'wew':
        return cat()
    return gem(PAL[mode])

def down(im, px):
    return im.resize((px, px), Image.LANCZOS)

def with_badge(base64, state):
    b = Image.open(os.path.join(ROOT, 'assets', 'marks', 'example', state + '.png')).convert('RGBA')
    b = b.resize((30, 30), Image.LANCZOS)
    out = base64.copy()
    out.alpha_composite(b, (64 - 30, 64 - 30))
    return out

def main():
    prev_dir = sys.argv[1] if len(sys.argv) > 1 else None
    marks_dir = os.path.join(ROOT, 'assets', 'marks', 'example')
    icons_dir = os.path.join(ROOT, 'assets', 'icons')
    os.makedirs(icons_dir, exist_ok=True)
    big = {}
    for m in MODES:
        im = master(m)
        big[m] = im
        b64 = down(im, 64)
        b64.save(os.path.join(marks_dir, 'ce_%s.png' % m), optimize=True)
        for st in STATES:
            with_badge(b64, st).save(os.path.join(marks_dir, 'ce_%s_%s.png' % (m, st)), optimize=True)
        down(im, 32).save(os.path.join(icons_dir, 'ce_%s_32.png' % m), optimize=True)
        if prev_dir:
            os.makedirs(prev_dir, exist_ok=True)
            down(im, 256).save(os.path.join(prev_dir, 'ce_%s_256.png' % m), optimize=True)
    if prev_dir:
        preview(big, prev_dir)

def preview(big, prev_dir):
    W, H = 3 * 300 + 40, 860
    pv = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pv)
    d.rectangle([0, 0, W, 330], fill=(246, 244, 240, 255))
    d.rectangle([0, 330, W, H], fill=(28, 30, 38, 255))
    for i, m in enumerate(MODES):
        x = 20 + i * 300
        pv.alpha_composite(down(big[m], 256), (x + 22, 30))
        d.text((x + 130, 296), m.upper(), fill=(40, 40, 40, 255), anchor='mm')
        pv.alpha_composite(down(big[m], 256), (x + 22, 350))
        # 実際の大きさ（64・32・16）
        xx = x + 30
        for px in (64, 32, 16):
            pv.alpha_composite(down(big[m], 64 if px == 64 else 32).resize((px, px), Image.LANCZOS) if px != 64 else down(big[m], 64), (xx, 640))
            xx += px + 16
        # 状態の札つき（64）
        xx = x + 10
        b64 = down(big[m], 64)
        for st in STATES:
            pv.alpha_composite(with_badge(b64, st).resize((48, 48), Image.LANCZOS), (xx, 740))
            xx += 54
    d.text((20, 620), '64 / 32 / 16 px', fill=(220, 220, 220, 255))
    d.text((20, 720), 'overhead with state badge (progress, complete, blocked, unavailable, repeat)', fill=(220, 220, 220, 255))
    pv.save(os.path.join(prev_dir, 'catseye_mode_icons_preview.png'), optimize=True)

if __name__ == '__main__':
    main()
