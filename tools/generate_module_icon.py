#!/usr/bin/env python3
"""Generate the training module's icon for the station planner.

The game's module icons are 256 x 256 renders of the module on a transparent
background (assets/textures/ui/stationmodules/<macro>.gz, gzipped DXT5 DDS
with mipmaps), looked up as icon "module_<macro>". The training module is a
copy of struct_arg_base_01, so its icon is the game's icon of that module with
the window areas of the mod's mesh painted over it: the mesh is projected with
the camera of the game's render (CAMERA, fitted on the icon's silhouette and
checked against its white stripe decals), and its visible window triangles get
the window texture (generic_p1_fx), tinted by the hull colour underneath and lit
by the texture's glow map.

Writes (do not edit by hand):
- mod/assets/textures/ui/stationmodules/arck_training_module_macro.gz;
- mod/libraries/icons.xml.

Requires the mesh of tools/generate_module_mesh.py.

Usage: tools/generate_module_icon.py [--png DIR]   (--png: the icon and a side
by side comparison with the game's icon, enlarged)
"""

import argparse
import gzip
import io
import math
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from xmf import Mesh, POSITION, TEXCOORD  # noqa: E402

GAME = '/home/claude/x4/unpacked'
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MESH = os.path.join(ROOT, 'mod/assets/structures/connectionmodules/arck_training_module_data')
GAME_ICON = os.path.join(GAME, 'assets/textures/ui/stationmodules/struct_arg_base_01_macro.gz')
WINDOW_DIFFUSE_MAP = os.path.join(GAME, 'assets/textures/generic/generic_p1_fx_diff.gz')
WINDOW_GLOW_MAP = os.path.join(GAME, 'assets/textures/generic/generic_p1_fx_glow.gz')
MACRO = 'arck_training_module_macro'
ICON_FILE = os.path.join(ROOT, 'mod/assets/textures/ui/stationmodules/%s.gz' % MACRO)
ICONS_XML = os.path.join(ROOT, 'mod/libraries/icons.xml')

SIZE = 256
SUPERSAMPLING = 4
# Camera of the game's render: yaw, pitch, roll (radians, applied y, x, then z),
# pixels per metre, image centre of the module's origin, camera distance (m).
CAMERA = (2.51728, 0.65601, 0.01143, 0.47271, 124.152, 134.295, 1431.1)
# Window shading: diffuse x hull colour around the pixel / HULL_LEVEL, plus glow.
WINDOW_GAIN = 1.1
WINDOW_GLOW = 1.6
HULL_LEVEL = 0.35


def read_texture(path, mode):
    return Image.open(io.BytesIO(gzip.open(path).read())).convert(mode)


def rotation(yaw, pitch, roll):
    cy, sy, cp, sp, cr, sr = (math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch),
                              math.cos(roll), math.sin(roll))
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rx = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]])
    rz = np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
    return rz @ rx @ ry


def project(points, scale):
    """Positions (n x 3) -> image x, y (pixels at `scale` x SIZE) and depth (larger = nearer)."""
    yaw, pitch, roll, ppm, cx, cy, distance = CAMERA
    q = points @ rotation(yaw, pitch, roll).T
    k = distance / (distance - q[:, 2])
    return (q[:, 0] * ppm * k + cx) * scale, (-q[:, 1] * ppm * k + cy) * scale, q[:, 2]


def load(name):
    """Positions, UVs (first set), triangles and window flags of a mesh."""
    mesh = Mesh(os.path.join(MESH, name))
    vb = mesh.vertices
    raw = np.frombuffer(bytes(vb.data), dtype=np.uint8).reshape(-1, vb.item_size)
    pos, uv = vb.offset_of(POSITION)[1], vb.offset_of(TEXCOORD, 0)[1]
    points = np.ascontiguousarray(raw[:, pos:pos + 12]).view('<f4').reshape(-1, 3).astype(float)
    uvs = np.ascontiguousarray(raw[:, uv:uv + 8]).view('<f4').reshape(-1, 2).astype(float)
    triangles = np.array(mesh.indices()).reshape(-1, 3)
    windows = np.zeros(len(triangles), bool)
    first, count, name_ = mesh.materials[-1]
    if name_ == 'generic.generic_p1_fx' and len(mesh.materials) > 2:   # the mod's window material
        windows[first // 3:(first + count) // 3] = True
    return points, uvs, triangles, windows


def render_window_uv():
    """Window UV of each visible pixel (NaN elsewhere), z-buffered over the hull."""
    n = SIZE * SUPERSAMPLING
    depth = np.full((n, n), -np.inf)
    uv = np.full((n, n, 2), np.nan)
    for name, has_windows in (('part_main-lod0.xmf', True), ('detail_s_main-lod0.xmf', False)):
        points, uvs, triangles, windows = load(name)
        if not has_windows:
            windows[:] = False
        x, y, z = project(points, SUPERSAMPLING)
        for tri, is_window in zip(triangles, windows):
            tx, ty = x[tri], y[tri]
            x0, x1 = max(0, int(math.floor(tx.min()))), min(n - 1, int(math.ceil(tx.max())))
            y0, y1 = max(0, int(math.floor(ty.min()))), min(n - 1, int(math.ceil(ty.max())))
            if x0 > x1 or y0 > y1:
                continue
            den = (ty[1] - ty[2]) * (tx[0] - tx[2]) + (tx[2] - tx[1]) * (ty[0] - ty[2])
            if abs(den) < 1e-9:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            l0 = ((ty[1] - ty[2]) * (gx - tx[2]) + (tx[2] - tx[1]) * (gy - ty[2])) / den
            l1 = ((ty[2] - ty[0]) * (gx - tx[2]) + (tx[0] - tx[2]) * (gy - ty[2])) / den
            l2 = 1 - l0 - l1
            pz = l0 * z[tri[0]] + l1 * z[tri[1]] + l2 * z[tri[2]]
            d = depth[y0:y1 + 1, x0:x1 + 1]
            hit = (l0 >= 0) & (l1 >= 0) & (l2 >= 0) & (pz > d)
            d[hit] = pz[hit]
            target = uv[y0:y1 + 1, x0:x1 + 1]
            if is_window:
                for k in range(2):
                    c = uvs[tri, k]
                    target[hit, k] = (l0 * c[0] + l1 * c[1] + l2 * c[2])[hit]
            else:
                target[hit] = np.nan
    return uv


def compose():
    """The game's icon with the visible window areas painted over (RGBA image)."""
    n = SIZE * SUPERSAMPLING
    icon = read_texture(GAME_ICON, 'RGBA')
    out = np.array(icon.resize((n, n), Image.BICUBIC)).astype(float) / 255
    hull = np.array(icon.convert('RGB').filter(ImageFilter.GaussianBlur(3)).resize((n, n), Image.BICUBIC)) / 255
    diffuse = np.array(read_texture(WINDOW_DIFFUSE_MAP, 'RGB')).astype(float) / 255
    glow = np.array(read_texture(WINDOW_GLOW_MAP, 'RGB')).astype(float) / 255
    uv = render_window_uv()
    mask = np.isfinite(uv[..., 0])
    h, w = diffuse.shape[:2]
    u = (np.mod(uv[..., 0][mask], 1) * (w - 1)).astype(int)
    v = (np.mod(uv[..., 1][mask], 1) * (h - 1)).astype(int)
    colour = diffuse[v, u] * WINDOW_GAIN * hull[mask] / HULL_LEVEL + glow[v, u] * WINDOW_GLOW
    out[..., :3][mask] = np.clip(colour, 0, 1)
    return Image.fromarray((out * 255).round().astype(np.uint8), 'RGBA').resize((SIZE, SIZE), Image.LANCZOS), icon


# --- DXT5 (BC3) encoding ------------------------------------------------------

def to565(c):
    c = np.clip(np.round(c), 0, 255).astype(np.int32)
    return ((c[..., 0] >> 3) << 11) | ((c[..., 1] >> 2) << 5) | (c[..., 2] >> 3)


def from565(v):
    r, g, b = (v >> 11) & 31, (v >> 5) & 63, v & 31
    return np.stack([(r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2)], -1).astype(float)


def encode_dxt5(rgba):
    """RGBA array (h x w x 4, multiples of 4) -> DXT5 blocks (bytes)."""
    h, w = rgba.shape[:2]
    blocks = rgba.reshape(h // 4, 4, w // 4, 4, 4).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 4).astype(float)
    # Alpha: 8-value mode (a0 > a1), 3-bit indices.
    alpha = blocks[..., 3]
    a0, a1 = alpha.max(1), alpha.min(1)
    a1 = np.where(a0 == a1, np.maximum(a0 - 1, 0), a1)
    a0 = np.where(a0 == a1, a1 + 1, a0)
    weights = np.array([0, 7, 1, 2, 3, 4, 5, 6]) / 7.0     # palette entry k = a0 * (1 - wk) + a1 * wk
    palette = a0[:, None] * (1 - weights) + a1[:, None] * weights
    aidx = np.abs(alpha[:, :, None] - palette[:, None, :]).argmin(2).astype(np.uint64)
    abits = np.zeros(len(blocks), np.uint64)
    for i in range(16):
        abits |= aidx[:, i] << np.uint64(3 * i)
    # Colour: endpoints on the principal axis, 4-colour mode (c0 > c1), 2-bit indices.
    rgb = blocks[..., :3]
    mean = rgb.mean(1, keepdims=True)
    cov = np.einsum('bki,bkj->bij', rgb - mean, rgb - mean)
    axis = np.linalg.eigh(cov)[1][..., -1]
    proj = np.einsum('bki,bi->bk', rgb - mean, axis)
    e0 = mean[:, 0] + axis * proj.max(1)[:, None]
    e1 = mean[:, 0] + axis * proj.min(1)[:, None]
    c0, c1 = to565(e0), to565(e1)
    swap = c0 < c1
    c0, c1 = np.where(swap, c1, c0), np.where(swap, c0, c1)
    p0, p1 = from565(c0), from565(c1)
    colours = np.stack([p0, p1, (2 * p0 + p1) / 3, (p0 + 2 * p1) / 3], 1)
    cidx = ((rgb[:, :, None, :] - colours[:, None, :, :]) ** 2).sum(-1).argmin(2).astype(np.uint32)
    cidx[c0 == c1] = 0
    cbits = np.zeros(len(blocks), np.uint32)
    for i in range(16):
        cbits |= cidx[:, i] << np.uint32(2 * i)
    out = bytearray()
    for k in range(len(blocks)):
        out += struct.pack('<BB', int(a0[k]), int(a1[k])) + int(abits[k]).to_bytes(6, 'little')
        out += struct.pack('<HHI', int(c0[k]), int(c1[k]), int(cbits[k]))
    return bytes(out)


def dds_dxt5(image):
    """Square RGBA image -> DXT5 DDS with its full mipmap chain (as the game's icons)."""
    size = image.size[0]
    levels = int(math.log2(size)) + 1
    header = struct.pack('<4s7I44x', b'DDS ', 124, 0x000A1007, size, size, (size // 4) ** 2 * 16, 0, levels)
    header += struct.pack('<2I4s5I', 32, 0x4, b'DXT5', 0, 0, 0, 0, 0)
    header += struct.pack('<5I', 0x00401008, 0, 0, 0, 0)
    data = b''
    for level in range(levels):
        s = max(1, size >> level)
        mip = image.resize((s, s), Image.LANCZOS) if s != size else image
        padded = Image.new('RGBA', (max(4, s), max(4, s)))
        padded.paste(mip, (0, 0))
        data += encode_dxt5(np.array(padded))
    return header + data


ICONS_TEMPLATE = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Arck Training: icon of the training module in the station planner (looked up as "module_<macro>").
     Generated by tools/generate_module_icon.py: do not edit by hand. -->
<diff>
  <add sel="/icons">
    <icon name="module_%s" texture="extensions\\arck_training\\assets\\textures\\ui\\stationmodules\\%s.tga" height="256" width="256"></icon>
  </add>
</diff>
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--png', help='directory for the previews')
    args = parser.parse_args()
    image, game_icon = compose()
    dds = dds_dxt5(image)
    os.makedirs(os.path.dirname(ICON_FILE), exist_ok=True)
    with gzip.open(ICON_FILE, 'wb', compresslevel=9) as f:
        f.write(dds)
    with open(ICONS_XML, 'w', encoding='utf-8') as f:
        f.write(ICONS_TEMPLATE % (MACRO, MACRO))
    print('%s: %d bytes (DDS %d bytes)' % (os.path.relpath(ICON_FILE, ROOT), os.path.getsize(ICON_FILE), len(dds)))
    if args.png:
        os.makedirs(args.png, exist_ok=True)
        decoded = Image.open(io.BytesIO(dds)).convert('RGBA')     # what the game will show
        decoded.save(os.path.join(args.png, 'icone-256.png'))
        side = Image.new('RGBA', (2 * SIZE, SIZE), (40, 40, 50, 255))
        for k, img in enumerate((game_icon, decoded)):
            side.alpha_composite(img, (k * SIZE, 0))
        side.resize((4 * SIZE, 2 * SIZE), Image.LANCZOS).save(os.path.join(args.png, 'icone-comparaison.png'))


if __name__ == '__main__':
    main()
