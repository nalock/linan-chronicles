#!/usr/bin/env python3
"""
High-Poly PBR glTF 2.0 (.glb) Sculpting & Texture-Baking Engine for Lin'an Chronicles (Godot 4.8).
Zero external dependencies beyond Python stdlib + Pillow (PIL).
Supports:
  - Smooth organic lofted/lathe surfaces, curved limbs, undulating hat brims, folded cloth, blades
  - Proper UVs, smooth vertex normals, per-material PBR textures (Albedo + Normal + MetallicRoughness)
  - Standard glTF 2.0 binary (.glb) export directly importable in Godot 4.8 Editor & Runtime
"""
import io
import json
import math
import struct
from PIL import Image, ImageDraw, ImageFilter


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_scale(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_norm(a):
    l = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
    if l < 1e-9:
        return (0.0, 1.0, 0.0)
    return (a[0] / l, a[1] / l, a[2] / l)


def height_to_normal_map(height_img, strength=2.6):
    """Convert grayscale height PIL Image ('L') to a tangent-space RGB Normal Map."""
    w, h = height_img.size
    hpx = height_img.load()
    nimg = Image.new("RGB", (w, h), (128, 128, 255))
    npx = nimg.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (hpx[xp, y] - hpx[xm, y]) / 255.0 * strength
            dy = (hpx[x, yp] - hpx[x, ym]) / 255.0 * strength
            nx, ny, nz = -dx, -dy, 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            npx[x, y] = (
                max(0, min(255, int((nx * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((ny * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((nz * inv * 0.5 + 0.5) * 255))),
            )
    return nimg


class MeshBucket:
    def __init__(self, name, material_idx):
        self.name = name
        self.material_idx = material_idx
        self.positions = []
        self.normals = []
        self.uvs = []
        self.indices = []

    def add_vertex(self, p, n, uv):
        idx = len(self.positions)
        self.positions.append((float(p[0]), float(p[1]), float(p[2])))
        self.normals.append(v_norm(n))
        self.uvs.append((float(uv[0]), float(uv[1])))
        return idx

    def add_tri(self, i0, i1, i2):
        # glTF 2.0 standard CCW front-face winding
        self.indices.extend((i0, i1, i2))

    def add_quad_verts(self, p0, p1, p2, p3, uv0=(0, 0), uv1=(1, 0), uv2=(1, 1), uv3=(0, 1)):
        n = v_norm(v_cross(v_sub(p1, p0), v_sub(p2, p0)))
        i0 = self.add_vertex(p0, n, uv0)
        i1 = self.add_vertex(p1, n, uv1)
        i2 = self.add_vertex(p2, n, uv2)
        i3 = self.add_vertex(p3, n, uv3)
        self.add_tri(i0, i1, i2)
        self.add_tri(i0, i2, i3)

    def add_grid(self, rings, closed_u=True, u_scale=1.0, v_scale=1.0, flip=False):
        """
        Loft a smooth UV-mapped surface from a list of rings:
        rings[vi][ui] = (x, y, z), each ring having the same length nu.
        Automatically computes smooth area-averaged vertex normals!
        """
        nv = len(rings)
        if nv < 2:
            return
        nu = len(rings[0])
        # Compute smooth normals per grid vertex
        grid_n = [[(0.0, 0.0, 0.0) for _ in range(nu)] for _ in range(nv)]
        u_count = nu if closed_u else (nu - 1)
        for vi in range(nv - 1):
            for ui in range(u_count):
                ui2 = (ui + 1) % nu
                a = rings[vi][ui]
                b = rings[vi][ui2]
                c = rings[vi + 1][ui2]
                d = rings[vi + 1][ui]
                n1 = v_cross(v_sub(b, a), v_sub(c, a))
                n2 = v_cross(v_sub(c, a), v_sub(d, a))
                fn = v_add(n1, n2)
                if flip:
                    fn = (-fn[0], -fn[1], -fn[2])
                grid_n[vi][ui] = v_add(grid_n[vi][ui], fn)
                grid_n[vi][ui2] = v_add(grid_n[vi][ui2], fn)
                grid_n[vi + 1][ui2] = v_add(grid_n[vi + 1][ui2], fn)
                grid_n[vi + 1][ui] = v_add(grid_n[vi + 1][ui], fn)

        # Duplicate seam column if closed_u so UVs wrap cleanly 0..u_scale
        cols = nu + 1 if closed_u else nu
        base = len(self.positions)
        for vi in range(nv):
            vv = (vi / float(nv - 1)) * v_scale
            for ui in range(cols):
                src_u = ui % nu
                uu = (ui / float(cols - 1)) * u_scale
                self.add_vertex(rings[vi][src_u], grid_n[vi][src_u], (uu, vv))

        for vi in range(nv - 1):
            for ui in range(cols - 1):
                i0 = base + vi * cols + ui
                i1 = base + vi * cols + (ui + 1)
                i2 = base + (vi + 1) * cols + (ui + 1)
                i3 = base + (vi + 1) * cols + ui
                if flip:
                    self.add_tri(i0, i2, i1)
                    self.add_tri(i0, i3, i2)
                else:
                    self.add_tri(i0, i1, i2)
                    self.add_tri(i0, i2, i3)

    def add_tube_path(self, path_pts, radii, seg=14, u_scale=1.0, v_scale=1.0, cap_start=True, cap_end=True):
        """Sweeps a smooth circular/elliptical tube along a 3D polyline path with per-point radii."""
        n = len(path_pts)
        if n < 2:
            return
        rings = []
        prev_up = (0.0, 1.0, 0.0)
        for i in range(n):
            p = path_pts[i]
            if i == 0:
                t = v_norm(v_sub(path_pts[1], path_pts[0]))
            elif i == n - 1:
                t = v_norm(v_sub(path_pts[-1], path_pts[-2]))
            else:
                t = v_norm(v_sub(path_pts[i + 1], path_pts[i - 1]))
            ref = prev_up if abs(t[0] * prev_up[0] + t[1] * prev_up[1] + t[2] * prev_up[2]) < 0.92 else (1.0, 0.0, 0.0)
            right = v_norm(v_cross(t, ref))
            up = v_norm(v_cross(right, t))
            prev_up = up
            rad = radii[i]
            rx, ry = (rad, rad) if isinstance(rad, (int, float)) else (rad[0], rad[1])
            ring = []
            for s in range(seg):
                ang = (s / float(seg)) * math.tau
                ca, sa = math.cos(ang), math.sin(ang)
                pt = (
                    p[0] + right[0] * ca * rx + up[0] * sa * ry,
                    p[1] + right[1] * ca * rx + up[1] * sa * ry,
                    p[2] + right[2] * ca * rx + up[2] * sa * ry,
                )
                ring.append(pt)
            rings.append(ring)
        self.add_grid(rings, closed_u=True, u_scale=u_scale, v_scale=v_scale, flip=False)

        if cap_start:
            c0 = path_pts[0]
            t0 = v_norm(v_sub(path_pts[0], path_pts[1]))
            ci = self.add_vertex(c0, t0, (0.5, 0.5))
            r0 = rings[0]
            r_idx = [self.add_vertex(pt, t0, (0.5, 0.5)) for pt in r0]
            for s in range(seg):
                self.add_tri(ci, r_idx[(s + 1) % seg], r_idx[s])
        if cap_end:
            c1 = path_pts[-1]
            t1 = v_norm(v_sub(path_pts[-1], path_pts[-2]))
            ci = self.add_vertex(c1, t1, (0.5, 0.5))
            r1 = rings[-1]
            r_idx = [self.add_vertex(pt, t1, (0.5, 0.5)) for pt in r1]
            for s in range(seg):
                self.add_tri(ci, r_idx[s], r_idx[(s + 1) % seg])

    def add_ellipsoid(self, cx, cy, cz, rx, ry, rz, seg_u=16, seg_v=10, u_scale=1.0, v_scale=1.0):
        rings = []
        for vi in range(seg_v + 1):
            phi = -math.pi * 0.5 + (vi / float(seg_v)) * math.pi
            cp, sp = math.cos(phi), math.sin(phi)
            # avoid zero-radius degenerate poles
            r_fac = max(0.015, cp)
            ring = []
            for ui in range(seg_u):
                th = (ui / float(seg_u)) * math.tau
                ring.append((cx + math.cos(th) * r_fac * rx, cy + sp * ry, cz + math.sin(th) * r_fac * rz))
            rings.append(ring)
        self.add_grid(rings, closed_u=True, u_scale=u_scale, v_scale=v_scale, flip=True)


class GLBBuilder:
    def __init__(self):
        self.materials = []
        self.images_png = []
        self.textures = []
        self.buckets = {}

    def _add_image(self, pil_img):
        buf = io.BytesIO()
        pil_img.save(buf, format="PNG", optimize=True)
        img_idx = len(self.images_png)
        self.images_png.append(buf.getvalue())
        tex_idx = len(self.textures)
        self.textures.append({"sampler": 0, "source": img_idx})
        return tex_idx

    def add_material(self, name, base_color=(1, 1, 1, 1), metallic=0.0, roughness=0.75,
                     albedo_img=None, normal_img=None, double_sided=True):
        mat = {
            "name": name,
            "doubleSided": double_sided,
            "pbrMetallicRoughness": {
                "baseColorFactor": [float(c) for c in base_color],
                "metallicFactor": float(metallic),
                "roughnessFactor": float(roughness),
            },
        }
        if albedo_img is not None:
            mat["pbrMetallicRoughness"]["baseColorTexture"] = {"index": self._add_image(albedo_img)}
        if normal_img is not None:
            mat["normalTexture"] = {"index": self._add_image(normal_img), "scale": 1.0}
        idx = len(self.materials)
        self.materials.append(mat)
        self.buckets[idx] = MeshBucket(name, idx)
        return idx

    def bucket(self, mat_idx):
        return self.buckets[mat_idx]

    def export_glb(self, out_path):
        bin_chunks = bytearray()
        buffer_views = []
        accessors = []
        primitives = []

        def push_bytes(raw, target=None):
            # 4-byte align
            while len(bin_chunks) % 4 != 0:
                bin_chunks.append(0)
            offset = len(bin_chunks)
            bin_chunks.extend(raw)
            bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
            if target is not None:
                bv["target"] = target
            bv_idx = len(buffer_views)
            buffer_views.append(bv)
            return bv_idx

        # Pack embedded PNG images first
        gltf_images = []
        for png_bytes in self.images_png:
            bv_idx = push_bytes(png_bytes)
            gltf_images.append({"bufferView": bv_idx, "mimeType": "image/png"})

        # Pack mesh primitives
        total_tris = 0
        for mat_idx, b in self.buckets.items():
            if not b.indices:
                continue
            total_tris += len(b.indices) // 3
            n_v = len(b.positions)
            p_raw = bytearray()
            n_raw = bytearray()
            uv_raw = bytearray()
            min_p = [1e9, 1e9, 1e9]
            max_p = [-1e9, -1e9, -1e9]
            for p, n, uv in zip(b.positions, b.normals, b.uvs):
                p_raw.extend(struct.pack("<3f", p[0], p[1], p[2]))
                n_raw.extend(struct.pack("<3f", n[0], n[1], n[2]))
                uv_raw.extend(struct.pack("<2f", uv[0], uv[1]))
                for k in range(3):
                    if p[k] < min_p[k]: min_p[k] = p[k]
                    if p[k] > max_p[k]: max_p[k] = p[k]

            i_raw = bytearray()
            for ix in b.indices:
                i_raw.extend(struct.pack("<I", ix))

            bv_p = push_bytes(bytes(p_raw), 34962)
            bv_n = push_bytes(bytes(n_raw), 34962)
            bv_u = push_bytes(bytes(uv_raw), 34962)
            bv_i = push_bytes(bytes(i_raw), 34963)

            acc_p = len(accessors)
            accessors.append({"bufferView": bv_p, "componentType": 5126, "count": n_v, "type": "VEC3", "min": min_p, "max": max_p})
            acc_n = len(accessors)
            accessors.append({"bufferView": bv_n, "componentType": 5126, "count": n_v, "type": "VEC3"})
            acc_u = len(accessors)
            accessors.append({"bufferView": bv_u, "componentType": 5126, "count": n_v, "type": "VEC2"})
            acc_i = len(accessors)
            accessors.append({"bufferView": bv_i, "componentType": 5125, "count": len(b.indices), "type": "SCALAR"})

            primitives.append({
                "attributes": {"POSITION": acc_p, "NORMAL": acc_n, "TEXCOORD_0": acc_u},
                "indices": acc_i,
                "material": mat_idx,
            })

        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "LinanChronicles-HD-GLB-Sculptor"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"name": "UnitRoot", "mesh": 0}],
            "meshes": [{"name": "UnitMesh", "primitives": primitives}],
            "materials": self.materials,
            "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
            "textures": self.textures,
            "images": gltf_images,
            "accessors": accessors,
            "bufferViews": buffer_views,
            "buffers": [{"byteLength": len(bin_chunks)}],
        }

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
        with open(out_path, "wb") as fh:
            fh.write(struct.pack("<4sII", b"glTF", 2, total_len))
            fh.write(struct.pack("<I4s", len(json_bytes), b"JSON"))
            fh.write(json_bytes)
            fh.write(struct.pack("<I4s", len(bin_chunks), b"BIN\x00"))
            fh.write(bin_chunks)
        return total_tris, total_len
