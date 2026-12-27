#!/usr/bin/env python3
"""
High-Poly 3D PBR Sculptor for Great Song Heavy Infantry (重装步人甲 / song_heavy_inf.glb)
Faithfully sculpted from the user's Song Dynasty Burenjia reference photograph:
  - Undulating wide-brim felt Fanyangli war hat with black edge, radial seams, lush crimson plume & yellow gourd
  - Sculpted bearded veteran head with UV-painted Song facial features
  - Woven oatmeal raw-linen cross-collar wrap coat with cloth folds, draped sleeves & knotted waist sash
  - High-detail normal-mapped dark-iron lamellar breastplate, double-tier hip tassets & long split knee-length skirt
    with individual gleaming silver-white lamellar lacing rows, stitched brown leather borders & shaggy fur hem
  - Riveted iron forearm bracers & sculpted off-white cloth war boots
  - Right hand gripping diagonal mahogany-shafted Song spear with leaf steel blade & fluted iron butt-cap
  - Left hand resting on black-scabbarded Song waist saber
Exports standard glTF 2.0 binary: assets/models/units/song_heavy_inf.glb
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter
from glb_sculptor import GLBBuilder, height_to_normal_map


def bake_lamellar_pbr(size=512):
    """Bake crisp Song dark-iron lamellar armor Albedo + Normal map with silver lacing & leather trim."""
    alb = Image.new("RGB", (size, size), (46, 41, 36))
    hgt = Image.new("L", (size, size), 70)
    ad = ImageDraw.Draw(alb)
    hd = ImageDraw.Draw(hgt)

    rows = 10
    cols = 28
    row_h = size // rows
    col_w = size // cols

    for r in range(rows):
        y0 = r * row_h
        y1 = y0 + row_h - 3
        # Horizontal dark overlap shadow between rows
        ad.rectangle((0, y1, size, y0 + row_h), fill=(22, 19, 16))
        hd.rectangle((0, y1, size, y0 + row_h), fill=25)
        for c in range(cols):
            x0 = c * col_w + 1
            x1 = x0 + col_w - 2
            # Individual dark iron lamellar plate with metallic highlight
            shade = 48 + ((r * 7 + c * 13) % 14)
            ad.rectangle((x0, y0 + 2, x1, y1 - 1), fill=(shade, shade - 4, shade - 8))
            ad.line((x0, y0 + 2, x1, y0 + 2), fill=(88, 84, 78))
            hd.rectangle((x0, y0 + 2, x1, y1 - 1), fill=175)
            # Gleaming silver-white vertical lacing stitches (iconic Song 步人甲 look!)
            cx = (x0 + x1) // 2
            ad.rectangle((cx - 2, y0 + 7, cx + 2, y0 + row_h // 2 + 2), fill=(225, 222, 212))
            hd.rectangle((cx - 2, y0 + 7, cx + 2, y0 + row_h // 2 + 2), fill=245)
            # Small lower rivet dot
            ad.ellipse((cx - 2, y1 - 9, cx + 2, y1 - 5), fill=(195, 190, 180))
            hd.ellipse((cx - 2, y1 - 9, cx + 2, y1 - 5), fill=230)

    # Bottom stitched brown leather border (v near 0/bottom of skirt)
    b_h = 34
    ad.rectangle((0, size - b_h, size, size), fill=(104, 62, 36))
    hd.rectangle((0, size - b_h, size, size), fill=205)
    for sx in range(4, size, 12):
        ad.line((sx, size - b_h + 7, sx + 6, size - b_h + 7), fill=(198, 178, 148), width=2)
        ad.line((sx, size - 8, sx + 6, size - 8), fill=(198, 178, 148), width=2)

    hgt_blur = hgt.filter(ImageFilter.GaussianBlur(radius=0.8))
    return alb, height_to_normal_map(hgt_blur, strength=3.4)


def bake_linen_pbr(size=512):
    """Bake woven oatmeal raw-linen/hemp fabric Albedo + Normal map with cloth fold shading."""
    rng = random.Random(1234)
    alb = Image.new("RGB", (size, size), (206, 176, 152))
    hgt = Image.new("L", (size, size), 128)
    apx = alb.load()
    hpx = hgt.load()

    for y in range(size):
        fold = math.sin((y / float(size)) * math.tau * 3.0) * 8.0
        for x in range(size):
            v_fold = math.sin((x / float(size)) * math.tau * 5.0) * 11.0
            weave = 9 if ((x // 2 + y // 2) % 2 == 0) else -9
            jitter = rng.randint(-6, 6)
            d = int(v_fold + fold * 0.4 + weave * 0.6 + jitter)
            apx[x, y] = (
                max(0, min(255, 204 + d)),
                max(0, min(255, 173 + d)),
                max(0, min(255, 150 + d)),
            )
            hpx[x, y] = max(0, min(255, 128 + weave * 3 + int(v_fold * 2.2)))

    return alb, height_to_normal_map(hgt.filter(ImageFilter.GaussianBlur(0.6)), strength=2.2)


def bake_bracer_pbr(size=256):
    """Bake dark forged steel bracer with bright raised steel rivets."""
    alb = Image.new("RGB", (size, size), (64, 66, 68))
    hgt = Image.new("L", (size, size), 115)
    ad = ImageDraw.Draw(alb)
    hd = ImageDraw.Draw(hgt)
    for r in range(6):
        y = 20 + r * 38
        ad.line((0, y + 18, size, y + 18), fill=(36, 38, 40), width=2)
        for c in range(10):
            x = 12 + c * 25 + (12 if r % 2 else 0)
            ad.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(214, 218, 224))
            hd.ellipse((x - 5, y - 5, x + 5, y + 5), fill=250)
    return alb, height_to_normal_map(hgt.filter(ImageFilter.GaussianBlur(0.7)), strength=3.2)


def bake_fur_pbr(size=256):
    """Bake shaggy off-white fur hem texture + normal map."""
    rng = random.Random(5678)
    alb = Image.new("RGB", (size, size), (222, 212, 194))
    hgt = Image.new("L", (size, size), 120)
    ad = ImageDraw.Draw(alb)
    hd = ImageDraw.Draw(hgt)
    for _ in range(900):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        dx = rng.randint(-4, 4)
        dy = rng.randint(10, 26)
        v = rng.randint(175, 242)
        ad.line((x, y, x + dx, min(size - 1, y + dy)), fill=(v, v - 8, v - 22), width=2)
        hd.line((x, y, x + dx, min(size - 1, y + dy)), fill=rng.randint(155, 245), width=2)
    return alb, height_to_normal_map(hgt.filter(ImageFilter.GaussianBlur(0.6)), strength=2.4)


def bake_face_albedo(size=256):
    """Bake bearded Song veteran face texture mapped onto the front of the sculpted head."""
    img = Image.new("RGB", (size, size), (214, 168, 134))
    d = ImageDraw.Draw(img)
    # Front of ellipsoid sits near u=0.25 (z+) -> x = 0.25 * size
    cx = int(size * 0.25)
    # Eyebrows
    d.line((cx - 26, 108, cx - 8, 114), fill=(32, 24, 20), width=5)
    d.line((cx + 8, 114, cx + 26, 108), fill=(32, 24, 20), width=5)
    # Eyes
    d.ellipse((cx - 24, 118, cx - 10, 128), fill=(242, 238, 232))
    d.ellipse((cx - 19, 120, cx - 14, 126), fill=(26, 20, 18))
    d.ellipse((cx + 10, 118, cx + 24, 128), fill=(242, 238, 232))
    d.ellipse((cx + 14, 120, cx + 19, 126), fill=(26, 20, 18))
    # Nose bridge shadow
    d.line((cx, 124, cx, 146), fill=(176, 130, 98), width=4)
    # Mustache & goatee beard (classic Song veteran!)
    d.arc((cx - 22, 150, cx + 22, 174), 190, 350, fill=(28, 22, 20), width=6)
    d.polygon([(cx - 18, 166), (cx + 18, 166), (cx + 10, 198), (cx, 206), (cx - 10, 198)], fill=(28, 22, 20))
    # Hair on back of head
    d.rectangle((int(size * 0.45), 60, size, 190), fill=(32, 26, 22))
    return img.filter(ImageFilter.GaussianBlur(0.5))


def bake_hat_felt_pbr(size=256):
    """Bake pale oatmeal felt with radial dark stitched seams for the Fanyangli war hat."""
    rng = random.Random(9012)
    alb = Image.new("RGB", (size, size), (218, 204, 190))
    hgt = Image.new("L", (size, size), 140)
    apx = alb.load()
    hpx = hgt.load()
    for y in range(size):
        for x in range(size):
            j = rng.randint(-6, 6)
            apx[x, y] = (218 + j, 203 + j, 189 + j)
            hpx[x, y] = 140 + j * 2
    ad = ImageDraw.Draw(alb)
    hd = ImageDraw.Draw(hgt)
    # 6 radial stitched seams around the crown
    for i in range(6):
        sx = int((i / 6.0) * size)
        ad.line((sx, 0, sx, size), fill=(72, 62, 56), width=3)
        hd.line((sx, 0, sx, size), fill=65, width=4)
    return alb, height_to_normal_map(hgt.filter(ImageFilter.GaussianBlur(0.6)), strength=2.0)


def xform(x, y, z, ox, oy, oz, co, si, sc):
    return (ox + (x * co + z * si) * sc, oy + y * sc, oz + (-x * si + z * co) * sc)


def sculpt_burenjia_warrior(gb, mats, ox, oy, oz, rot_y=0.0, sc=1.0, is_officer=False):
    co = math.cos(rot_y)
    si = math.sin(rot_y)

    def P(x, y, z):
        return xform(x, y, z, ox, oy, oz, co, si, sc)

    # ------------------------------------------------------------------
    # 1. White cloth war boots (sculpted ankle + flared toe vamp + sole)
    # ------------------------------------------------------------------
    b_boot = gb.bucket(mats["boots"])
    b_dark = gb.bucket(mats["dark"])
    for side in (-0.34, 0.34):
        # Sole
        b_dark.add_tube_path(
            [P(side, 0.04, -0.22), P(side, 0.04, 0.22), P(side, 0.06, 0.56)],
            [(0.22 * sc, 0.05 * sc), (0.24 * sc, 0.05 * sc), (0.18 * sc, 0.04 * sc)],
            seg=12
        )
        # Foot + shaft
        b_boot.add_tube_path(
            [P(side, 0.14, -0.18), P(side, 0.16, 0.24), P(side, 0.13, 0.54)],
            [(0.20 * sc, 0.14 * sc), (0.22 * sc, 0.15 * sc), (0.15 * sc, 0.10 * sc)],
            seg=14
        )
        b_boot.add_tube_path(
            [P(side, 0.16, 0.0), P(side, 0.56, 0.02), P(side, 1.05, 0.0)],
            [0.21 * sc, 0.23 * sc, 0.26 * sc],
            seg=14
        )

    # ------------------------------------------------------------------
    # 2. Long split knee-length lamellar armor skirt + fur bottom hem + double-tier hip tassets
    # ------------------------------------------------------------------
    b_lam = gb.bucket(mats["lamellar"])
    b_fur = gb.bucket(mats["fur"])

    # Shaggy off-white fur hem ring at bottom of skirt
    fur_rings = []
    for vi in range(5):
        t = vi / 4.0
        yy = 0.72 + t * 0.24
        rr_x = 0.90 - t * 0.04
        rr_z = 0.76 - t * 0.03
        ring = []
        for ui in range(28):
            ang = (ui / 28.0) * math.tau
            wobble = 1.0 + 0.04 * math.sin(ang * 9.0 + vi)
            ring.append(P(math.cos(ang) * rr_x * wobble, yy, math.sin(ang) * rr_z * wobble))
        fur_rings.append(ring)
    b_fur.add_grid(fur_rings, closed_u=True, u_scale=4.0, v_scale=1.0, flip=True)

    # Main conical pleated lamellar skirt (smooth 32-seg loft with subtle pleats & center front slit)
    skirt_rings = []
    for vi in range(9):
        t = vi / 8.0
        yy = 0.90 + t * 1.98
        rx = 0.88 - t * 0.20
        rz = 0.74 - t * 0.18
        ring = []
        for ui in range(32):
            ang = (ui / 32.0) * math.tau
            # Subtle vertical armor-panel curvature
            pleat = 1.0 + 0.025 * math.cos(ang * 4.0)
            ring.append(P(math.cos(ang) * rx * pleat, yy, math.sin(ang) * rz * pleat))
        skirt_rings.append(ring)
    b_lam.add_grid(skirt_rings, closed_u=True, u_scale=3.0, v_scale=1.0, flip=True)

    # Upper double-tier hip lamellar tassets (left & right front flaps matching photo!)
    for side in (-1.0, 1.0):
        tasset_rings = []
        for vi in range(5):
            t = vi / 4.0
            yy = 2.12 + t * 0.86
            r_out = 0.86 - t * 0.14
            ring = []
            for ui in range(10):
                # Cover front-left or front-right arc
                u_frac = ui / 9.0
                if side > 0:
                    ang = 0.08 + u_frac * 1.35
                else:
                    ang = math.pi - 0.08 - u_frac * 1.35
                ring.append(P(math.cos(ang) * r_out, yy, math.sin(ang) * r_out * 0.88))
            tasset_rings.append(ring)
        b_lam.add_grid(tasset_rings, closed_u=False, u_scale=1.0, v_scale=0.5, flip=(side > 0))

    # Inner lamellar breastplate (visible inside the V-neck of the linen coat)
    chest_rings = []
    for vi in range(6):
        t = vi / 5.0
        yy = 2.95 + t * 1.65
        rx = 0.64 + math.sin(t * math.pi) * 0.12
        rz = 0.50 + math.sin(t * math.pi) * 0.08
        ring = []
        for ui in range(24):
            ang = (ui / 24.0) * math.tau
            ring.append(P(math.cos(ang) * rx, yy, math.sin(ang) * rz))
        chest_rings.append(ring)
    b_lam.add_grid(chest_rings, closed_u=True, u_scale=2.0, v_scale=0.65, flip=True)

    # White under-collar
    b_boot.add_tube_path([P(0.0, 4.55, 0.04), P(0.0, 4.82, 0.04)], [0.34 * sc, 0.30 * sc], seg=14)

    # ------------------------------------------------------------------
    # 3. Woven Oatmeal Raw-Linen Cross-Collar Wrap Coat + Wide Sleeves + Knotted Waist Sash
    # ------------------------------------------------------------------
    b_lin = gb.bucket(mats["linen"])

    # Back & side draped coat body (open V-front so dark lamellar chest peeks through!)
    coat_rings = []
    for vi in range(8):
        t = vi / 7.0
        yy = 2.68 + t * 1.96
        rx = 0.84 + math.sin(t * math.pi) * 0.16
        rz = 0.64 + math.sin(t * math.pi) * 0.12
        # V-neck opening widens upward on z+ front
        v_gap = 0.12 + t * 0.42
        ring = []
        for ui in range(22):
            # Sweep from right-front lapel around back to left-front lapel
            frac = ui / 21.0
            ang = (math.pi * 0.5 - v_gap) - frac * (math.tau - 2.0 * v_gap)
            fold = 1.0 + 0.04 * math.sin(ang * 7.0 + t * 2.0)
            ring.append(P(math.cos(ang) * rx * fold, yy, math.sin(ang) * rz * fold))
        coat_rings.append(ring)
    b_lin.add_grid(coat_rings, closed_u=False, u_scale=2.2, v_scale=1.2, flip=False)

    # Broad folded cross-collar lapels (左右宽交领)
    b_lin.add_tube_path(
        [P(0.32, 4.62, 0.24), P(0.36, 3.85, 0.64), P(-0.14, 3.05, 0.66)],
        [(0.22 * sc, 0.09 * sc), (0.26 * sc, 0.10 * sc), (0.24 * sc, 0.09 * sc)],
        seg=12
    )
    b_lin.add_tube_path(
        [P(-0.32, 4.62, 0.24), P(-0.34, 3.85, 0.60), P(0.18, 3.02, 0.62)],
        [(0.22 * sc, 0.09 * sc), (0.26 * sc, 0.10 * sc), (0.24 * sc, 0.09 * sc)],
        seg=12
    )

    # Knotted cloth waist sash + two hanging sash tails
    sash_rings = []
    for vi in range(4):
        t = vi / 3.0
        yy = 2.94 + t * 0.28
        rr_x = 0.88 + math.sin(t * math.pi) * 0.05
        rr_z = 0.70 + math.sin(t * math.pi) * 0.05
        ring = [P(math.cos(ui / 24.0 * math.tau) * rr_x, yy, math.sin(ui / 24.0 * math.tau) * rr_z) for ui in range(24)]
        sash_rings.append(ring)
    b_lin.add_grid(sash_rings, closed_u=True, u_scale=2.0, v_scale=0.3, flip=True)
    # Central waist knot & loops + dangling ends
    kn = P(-0.08, 3.06, 0.72)
    b_lin.add_ellipsoid(kn[0], kn[1], kn[2], 0.22 * sc, 0.17 * sc, 0.16 * sc, 12, 8)
    b_lin.add_tube_path(
        [P(-0.08, 3.04, 0.72), P(-0.38, 2.58, 0.80), P(-0.46, 2.02, 0.84)],
        [(0.11 * sc, 0.06 * sc), (0.12 * sc, 0.05 * sc), (0.09 * sc, 0.04 * sc)], seg=10
    )
    b_lin.add_tube_path(
        [P(-0.02, 3.04, 0.72), P(0.20, 2.66, 0.79), P(0.28, 2.26, 0.82)],
        [(0.11 * sc, 0.06 * sc), (0.11 * sc, 0.05 * sc), (0.08 * sc, 0.04 * sc)], seg=10
    )

    # ------------------------------------------------------------------
    # 4. Wide Linen Half-Sleeves + Studded Iron Bracers + Anatomical Hands
    # ------------------------------------------------------------------
    b_brc = gb.bucket(mats["bracer"])
    b_skin = gb.bucket(mats["skin"])

    # Right arm (gripping diagonal spear across chest)
    b_lin.add_tube_path(
        [P(0.76, 4.34, 0.02), P(1.12, 3.82, 0.16), P(1.24, 3.44, 0.30)],
        [0.34 * sc, 0.40 * sc, 0.44 * sc], seg=14
    )
    b_brc.add_tube_path(
        [P(1.18, 3.48, 0.32), P(0.92, 3.48, 0.64), P(0.66, 3.52, 0.86)],
        [0.24 * sc, 0.21 * sc, 0.18 * sc], seg=14, u_scale=1.5, v_scale=1.0
    )
    rh = P(0.56, 3.54, 0.94)
    b_skin.add_ellipsoid(rh[0], rh[1], rh[2], 0.18 * sc, 0.16 * sc, 0.18 * sc, 10, 8)

    # Left arm (resting on waist saber hilt)
    b_lin.add_tube_path(
        [P(-0.76, 4.34, 0.02), P(-1.12, 3.80, 0.12), P(-1.22, 3.38, 0.24)],
        [0.34 * sc, 0.40 * sc, 0.44 * sc], seg=14
    )
    b_brc.add_tube_path(
        [P(-1.16, 3.40, 0.26), P(-0.86, 3.16, 0.56), P(-0.56, 3.04, 0.82)],
        [0.24 * sc, 0.21 * sc, 0.18 * sc], seg=14, u_scale=1.5, v_scale=1.0
    )
    lh = P(-0.46, 3.02, 0.90)
    b_skin.add_ellipsoid(lh[0], lh[1], lh[2], 0.18 * sc, 0.16 * sc, 0.18 * sc, 10, 8)

    # ------------------------------------------------------------------
    # 5. Sculpted Bearded Song Head + Undulating Wide-Brim Fanyangli Hat + Red Plume + Gourd
    # ------------------------------------------------------------------
    b_face = gb.bucket(mats["face"])
    hd = P(0.0, 5.18, 0.04)
    b_face.add_ellipsoid(hd[0], hd[1], hd[2], 0.42 * sc, 0.50 * sc, 0.44 * sc, 20, 14)

    # Iconic Song Fanyangli war hat: smooth undulating wide brim (sinusoidal wave!) + black edge + domed felt crown
    b_hat = gb.bucket(mats["hat"])
    b_red = gb.bucket(mats["crimson"])
    b_gold = gb.bucket(mats["gold"])

    # Crown dome
    crown_rings = []
    for vi in range(8):
        t = vi / 7.0
        phi = t * (math.pi * 0.5)
        rr = max(0.02, math.cos(phi) * 0.68)
        yy = 5.44 + math.sin(phi) * 0.56
        ring = [P(math.cos(ui / 24.0 * math.tau) * rr, yy, math.sin(ui / 24.0 * math.tau) * rr * 1.04) for ui in range(24)]
        crown_rings.append(ring)
    b_hat.add_grid(crown_rings, closed_u=True, u_scale=1.0, v_scale=1.0, flip=True)

    # Undulating wide felt brim (curved up on sides, dipped front & back — exact silhouette from photo!)
    brim_rings = []
    for vi in range(5):
        t = vi / 4.0
        rr = 0.64 + t * 0.68
        ring = []
        for ui in range(32):
            ang = (ui / 32.0) * math.tau
            # Upward curl on left/right sides (cos(2*ang)), slight droop at outer rim
            wave_y = 5.48 - t * 0.12 + math.cos(ang * 2.0) * (0.14 * t * t)
            ring.append(P(math.cos(ang) * rr, wave_y, math.sin(ang) * rr * 0.96))
        brim_rings.append(ring)
    b_hat.add_grid(brim_rings, closed_u=True, u_scale=2.0, v_scale=0.5, flip=True)

    # Thick black bound hat-rim piping along outer edge
    rim_pts = []
    for ui in range(33):
        ang = (ui / 32.0) * math.tau
        rr = 1.33
        wave_y = 5.36 + math.cos(ang * 2.0) * 0.14
        rim_pts.append(P(math.cos(ang) * rr, wave_y, math.sin(ang) * rr * 0.96))
    b_dark.add_tube_path(rim_pts, [0.055 * sc] * len(rim_pts), seg=8, cap_start=False, cap_end=False)

    # Vivid crimson-red fluffy horsehair plume (multi-layered sculpted tufts!)
    pl_c = P(0.0, 6.26, 0.02)
    b_red.add_ellipsoid(pl_c[0], pl_c[1], pl_c[2], 0.30 * sc, 0.44 * sc, 0.34 * sc, 14, 10)
    for ti in range(5):
        ang = (ti / 5.0) * math.tau
        b_red.add_tube_path(
            [P(0.0, 6.02, 0.0), P(math.cos(ang) * 0.24, 6.45, math.sin(ang) * 0.24), P(math.cos(ang) * 0.38, 6.62, math.sin(ang) * 0.32 - 0.12)],
            [0.14 * sc, 0.16 * sc, 0.05 * sc], seg=8
        )
    # Red chin cords
    b_red.add_tube_path([P(0.42, 5.42, 0.14), P(0.32, 4.95, 0.36), P(0.10, 4.62, 0.54)], [0.03 * sc] * 3, seg=6)
    b_red.add_tube_path([P(-0.42, 5.42, 0.14), P(-0.32, 4.95, 0.36), P(-0.10, 4.62, 0.54)], [0.03 * sc] * 3, seg=6)

    # Double yellow gourd ornament behind plume (seen in photo!)
    if is_officer:
        g1 = P(-0.32, 6.18, -0.14)
        g2 = P(-0.36, 6.48, -0.14)
        b_gold.add_ellipsoid(g1[0], g1[1], g1[2], 0.16 * sc, 0.18 * sc, 0.16 * sc, 10, 8)
        b_gold.add_ellipsoid(g2[0], g2[1], g2[2], 0.12 * sc, 0.15 * sc, 0.12 * sc, 10, 8)

    # ------------------------------------------------------------------
    # 6. Diagonal Dark-Burgundy Long Song Spear (Leaf Steel Blade + Fluted Iron Butt-Cap)
    # ------------------------------------------------------------------
    b_wood = gb.bucket(mats["spear_wood"])
    b_steel = gb.bucket(mats["steel"])
    # Shaft passes cleanly through right hand (0.56, 3.54, 0.94)
    p_bot = P(1.62, 0.45, 0.96)
    p_top = P(-0.56, 6.85, 0.88)
    b_wood.add_tube_path([p_bot, P(0.56, 3.54, 0.94), p_top], [0.085 * sc, 0.082 * sc, 0.075 * sc], seg=12)
    # Iron butt-cap (枪镦)
    b_steel.add_tube_path(
        [p_bot, P(1.78, -0.02, 0.97), P(1.90, -0.35, 0.98)],
        [0.105 * sc, 0.095 * sc, 0.015 * sc], seg=10
    )
    # Leaf-shaped double-edged steel spearhead (枪头)
    b_steel.add_tube_path(
        [p_top, P(-0.74, 7.38, 0.87), P(-0.92, 7.92, 0.86), P(-1.14, 8.62, 0.85)],
        [(0.09 * sc, 0.09 * sc), (0.18 * sc, 0.045 * sc), (0.13 * sc, 0.035 * sc), (0.015 * sc, 0.012 * sc)],
        seg=10
    )

    # ------------------------------------------------------------------
    # 7. Black-Scabbarded Song Waist Saber (Left Hand on Hilt)
    # ------------------------------------------------------------------
    b_dark.add_tube_path(
        [P(-0.34, 3.16, 0.96), P(-0.98, 2.52, 0.64), P(-1.98, 1.56, 0.14)],
        [(0.08 * sc, 0.05 * sc), (0.075 * sc, 0.048 * sc), (0.06 * sc, 0.04 * sc)], seg=10
    )
    b_steel.add_tube_path(
        [P(-0.34, 3.16, 0.96), P(-0.16, 3.34, 1.04)],
        [0.085 * sc, 0.075 * sc], seg=8
    )


def sculpt_pedestal(gb, mats):
    """Sculpt carved octagonal gilded-bronze & dark-slate Song war-chess pedestal."""
    b_gold = gb.bucket(mats["gold"])
    b_slate = gb.bucket(mats["dark"])
    # Outer beveled gold rim (8-sided)
    rings_g = []
    for y, r in [(0.0, 3.25), (0.10, 3.15), (0.16, 2.95)]:
        rings_g.append([(math.cos(i / 8.0 * math.tau + math.pi / 8.0) * r, y, math.sin(i / 8.0 * math.tau + math.pi / 8.0) * r) for i in range(8)])
    b_gold.add_grid(rings_g, closed_u=True, flip=True)
    # Inner dark slate top
    rings_s = [
        [(math.cos(i / 8.0 * math.tau + math.pi / 8.0) * 2.92, 0.16, math.sin(i / 8.0 * math.tau + math.pi / 8.0) * 2.92) for i in range(8)],
        [(math.cos(i / 8.0 * math.tau + math.pi / 8.0) * 0.05, 0.17, math.sin(i / 8.0 * math.tau + math.pi / 8.0) * 0.05) for i in range(8)],
    ]
    b_slate.add_grid(rings_s, closed_u=True, flip=True)


def main():
    os.makedirs("assets/models/units", exist_ok=True)
    gb = GLBBuilder()

    lam_alb, lam_nrm = bake_lamellar_pbr(512)
    lin_alb, lin_nrm = bake_linen_pbr(512)
    brc_alb, brc_nrm = bake_bracer_pbr(256)
    fur_alb, fur_nrm = bake_fur_pbr(256)
    hat_alb, hat_nrm = bake_hat_felt_pbr(256)
    face_alb = bake_face_albedo(256)

    mats = {
        "lamellar":   gb.add_material("SongLamellarIron", (1, 1, 1, 1), metallic=0.68, roughness=0.38, albedo_img=lam_alb, normal_img=lam_nrm),
        "linen":      gb.add_material("SongRawLinen",     (1, 1, 1, 1), metallic=0.02, roughness=0.90, albedo_img=lin_alb, normal_img=lin_nrm),
        "bracer":     gb.add_material("StuddedBracer",    (1, 1, 1, 1), metallic=0.78, roughness=0.32, albedo_img=brc_alb, normal_img=brc_nrm),
        "fur":        gb.add_material("FurHem",           (1, 1, 1, 1), metallic=0.00, roughness=0.94, albedo_img=fur_alb, normal_img=fur_nrm),
        "hat":        gb.add_material("FanyangliFelt",    (1, 1, 1, 1), metallic=0.00, roughness=0.88, albedo_img=hat_alb, normal_img=hat_nrm),
        "face":       gb.add_material("VeteranFace",      (1, 1, 1, 1), metallic=0.00, roughness=0.72, albedo_img=face_alb),
        "skin":       gb.add_material("Skin",             (0.84, 0.66, 0.52, 1.0), metallic=0.0, roughness=0.72),
        "boots":      gb.add_material("WhiteClothBoots",  (0.91, 0.90, 0.85, 1.0), metallic=0.0, roughness=0.86),
        "crimson":    gb.add_material("CrimsonPlume",     (0.82, 0.14, 0.12, 1.0), metallic=0.0, roughness=0.76),
        "dark":       gb.add_material("BlackTrimSlate",   (0.14, 0.15, 0.17, 1.0), metallic=0.22, roughness=0.62),
        "spear_wood": gb.add_material("MahoganyShaft",    (0.36, 0.13, 0.15, 1.0), metallic=0.05, roughness=0.58),
        "steel":      gb.add_material("ForgedSteel",      (0.56, 0.60, 0.65, 1.0), metallic=0.86, roughness=0.28),
        "gold":       gb.add_material("ImperialGold",     (0.92, 0.74, 0.24, 1.0), metallic=0.84, roughness=0.26),
    }

    sculpt_pedestal(gb, mats)
    # 3-man Song Heavy Infantry wedge formation (unit height ~ 2.4m in standard glTF meters)
    Y = 0.17
    sculpt_burenjia_warrior(gb, mats,  0.00, Y,  0.62, rot_y= 0.00, sc=0.40, is_officer=True)
    sculpt_burenjia_warrior(gb, mats, -1.26, Y, -0.58, rot_y= 0.16, sc=0.35, is_officer=False)
    sculpt_burenjia_warrior(gb, mats,  1.26, Y, -0.58, rot_y=-0.16, sc=0.35, is_officer=False)

    out_path = "assets/models/units/song_heavy_inf.glb"
    tris, nbytes = gb.export_glb(out_path)
    print(f"SUCCESS: Exported {out_path} ({tris:,} triangles, {nbytes/1024:.1f} KB, 6 embedded PBR textures)")


if __name__ == "__main__":
    main()
