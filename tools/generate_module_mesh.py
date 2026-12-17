#!/usr/bin/env python3
"""Generate the training module's mesh from the game's Argon connection module.

Copies `assets/structures/connectionmodules/struct_arg_base_01_data` of the game
into the mod, then rewrites the visible LODs of the hull (`part_main-lod*.xmf`):
on each of the 20 large slanted panels (4 flanks of 5 panels), a
window area is cut out of the triangles. The parts inside it move to a new
material (last in the material table) with planar UVs in metres, so that the
mod's window texture keeps its proportions; the parts outside keep the game's
hull material, with their UVs interpolated. The shape of the mesh is unchanged.

Usage: tools/generate_module_mesh.py [--png DIR]   (--png: top views of the
window areas for each LOD, for checking)
"""

import argparse
import math
import os
import shutil
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from xmf import Mesh, NORMAL, POSITION, TANGENT, TEXCOORD, pack_vector, unpack_vector  # noqa: E402

GAME = '/home/claude/x4/unpacked'
SOURCE = os.path.join(GAME, 'assets/structures/connectionmodules/struct_arg_base_01_data')
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join(ROOT, 'mod/assets/structures/connectionmodules/arck_training_module_data')
LODS = ['part_main-lod%d.xmf' % i for i in range(4)]
# The game's own station windows: rows of windows with lit interiors at the top
# of generic_p1_fx (also used by the lit window strips on the module's sides).
MATERIAL = 'generic.generic_p1_fx'

# Slanted panels: unit normal (+-0.457, +-0.890, 0), plane at 94 m from the axis.
# Panel coordinates: z along the module, d = distance along the slope from the
# module's axis (26 m at the edge of the central face, 108 m at the outer edge).
PANEL_NORMAL = (0.457, 0.890)
MAX_ANGLE = math.radians(15)
# Plane distance of the panel triangles: the simplified LODs 2 and 3 tilt their
# panels slightly; LODs 0 and 1 keep the pillars between panels (88 m) out.
PLANE_DISTANCE = {0: (93.5, 94.5), 1: (93.5, 94.5), 2: (75.0, 100.0), 3: (75.0, 100.0)}
PANEL_CENTRES = (-131.2, -65.6, 0.0, 65.6, 131.2)   # z of the 5 panels of a flank
PANEL_SLOPE = (26.1, 107.9)                         # d range of the panels

# Window area of each panel (user's sketches, 2026-11-21 and 2026-11-22): the
# whole panel length, up to the pillars between panels (the cut follows their
# notches, which are not panel triangles) and, on the end panels, up to the
# white stripe decal (fx_decals, |z| = 154 m); from 20 % to 60 % of the slope
# from the outer edge.
WINDOW_END = 154.0
WINDOW_SLOPE = (PANEL_SLOPE[1] - 0.6 * (PANEL_SLOPE[1] - PANEL_SLOPE[0]),
                PANEL_SLOPE[1] - 0.2 * (PANEL_SLOPE[1] - PANEL_SLOPE[0]))
FX_SCALE = 122.0     # metres per UV unit of generic_p1_fx on the game's module (sides)
# UV origin of each panel's window area in the window block of generic_p1_fx
# (u 0..1, v 0..0.37), shifted from panel to panel to vary the pattern; an area
# covers about 0.54 x 0.27 of the texture.
WINDOW_UV_ORIGINS = ((0.0, 0.02), (0.3, 0.08), (0.46, 0.0), (0.12, 0.06), (0.4, 0.03))

EPSILON = 1e-4


def sub(a, b):
    return [a[k] - b[k] for k in range(3)]


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def dot(a, b):
    return sum(a[k] * b[k] for k in range(3))


def unit(a):
    length = math.sqrt(dot(a, a))
    return [c / length for c in a] if length else a


def panel_frame(normal):
    """Panel axes for a face normal, or None if the face is not a panel face.

    Returns (n, s): the panel normal (signed like the face) and the slope axis
    (in the panel plane, perpendicular to z), oriented the same way on the four
    flanks relative to the stored normal and tangent (see window_vertex()).
    """
    n = [math.copysign(PANEL_NORMAL[0], normal[0]), math.copysign(PANEL_NORMAL[1], normal[1]), 0.0]
    if dot(n, normal) < math.cos(MAX_ANGLE):
        return None
    return n, [n[1], -n[0], 0.0]


def window_areas():
    """Window rectangles in panel coordinates: (z min, z max, d min, d max)."""
    bounds = [-WINDOW_END] + [(a + b) / 2 for a, b in zip(PANEL_CENTRES, PANEL_CENTRES[1:])] + [WINDOW_END]
    return [(bounds[i], bounds[i + 1]) + WINDOW_SLOPE for i in range(len(PANEL_CENTRES))]


def split(polygon, axis, value, keep_below):
    """Clip a convex polygon of (z, d, vertex) points by the half plane
    point[axis] <= value (keep_below) or >= value; vertices are interpolated."""
    result = []
    for i, current in enumerate(polygon):
        nxt = polygon[(i + 1) % len(polygon)]
        a, b = current[axis] - value, nxt[axis] - value
        if not keep_below:
            a, b = -a, -b
        if a <= EPSILON:
            result.append(current)
        if (a < -EPSILON and b > EPSILON) or (a > EPSILON and b < -EPSILON):
            t = a / (a - b)
            result.append(tuple(current[k] + (nxt[k] - current[k]) * t for k in range(2))
                          + (('lerp', current[2], nxt[2], t),))
    return result if len(result) >= 3 else []


def cut(polygon, rect):
    """Split a convex polygon by a rectangle: (inside, [outside pieces])."""
    outside = []
    inside = polygon
    for axis, value, keep_below in ((0, rect[0], False), (0, rect[1], True), (1, rect[2], False), (1, rect[3], True)):
        if not inside:
            break
        piece = split(inside, axis, value, not keep_below)
        if piece:
            outside.append(piece)
        inside = split(inside, axis, value, keep_below)
    return inside, outside


def area2(polygon):
    return abs(sum(polygon[i][0] * polygon[(i + 1) % len(polygon)][1]
                   - polygon[(i + 1) % len(polygon)][0] * polygon[i][1] for i in range(len(polygon))))


class Builder:
    """Appends interpolated or modified vertices to a mesh's vertex buffer."""

    def __init__(self, mesh):
        self.vb = mesh.vertices
        self.size = self.vb.item_size
        self.elements = self.vb.elements()
        self.uv = self.vb.offset_of(TEXCOORD, 0)[1]
        self.tan = self.vb.offset_of(TANGENT)[1]
        self.pos = self.vb.offset_of(POSITION)[1]
        self.cache = {}

    def position(self, i):
        return struct.unpack_from('<3f', self.vb.data, i * self.size + self.pos)

    def raw(self, vertex):
        """Raw bytes of a vertex: an index, or ('lerp', a, b, t)."""
        if isinstance(vertex, int):
            return bytes(self.vb.data[vertex * self.size:(vertex + 1) * self.size])
        _, a, b, t = vertex
        ra, rb = self.raw(a), self.raw(b)
        out = bytearray(ra)
        for decl, _, _, offset in self.elements:
            if decl in (1, 2, 3):           # FLOAT2 / FLOAT3 / FLOAT4
                n = {1: 2, 2: 3, 3: 4}[decl]
                fa = struct.unpack_from('<%df' % n, ra, offset)
                fb = struct.unpack_from('<%df' % n, rb, offset)
                struct.pack_into('<%df' % n, out, offset, *(x + (y - x) * t for x, y in zip(fa, fb)))
            elif decl == 4:                 # D3DCOLOR (normal, tangent, colour)
                for k in range(4):
                    out[offset + k] = round(ra[offset + k] + (rb[offset + k] - ra[offset + k]) * t)
            else:
                raise ValueError('vertex element type %d not handled' % decl)
        if NORMAL in [u for _, u, _, _ in self.elements]:
            no = self.vb.offset_of(NORMAL)[1]
            v = unit(unpack_vector(out[no:no + 4])[:3])
            out[no:no + 4] = pack_vector(v + [unpack_vector(out[no:no + 4])[3]])
        return bytes(out)

    def add(self, vertex, window=None):
        """Index of the vertex; window = (rect, frame): window UV and tangent."""
        key = (vertex, window and window[0])  # window[0]: index of the area
        if isinstance(vertex, int) and window is None:
            return vertex
        if key not in self.cache:
            raw = bytearray(self.raw(vertex))
            if window:
                area, rect, s = window
                u0, v0 = WINDOW_UV_ORIGINS[area]
                p = struct.unpack_from('<3f', raw, self.pos)
                slope = dot(p, s)       # signed: same handedness on the 4 flanks
                # u along the module (z), v along the slope, at the game's
                # scale for these windows; the game stores the tangent opposite to dP/du, in
                # (z, y, x, w) byte order.
                u = u0 + (p[2] - rect[0]) / FX_SCALE
                v = v0 + (slope - (rect[2] if slope > 0 else -rect[3])) / FX_SCALE
                struct.pack_into('<2f', raw, self.uv, u, v)
                w = unpack_vector(raw[self.tan:self.tan + 4])[3]
                raw[self.tan:self.tan + 4] = pack_vector((-1.0, 0.0, 0.0, w))
            self.cache[key] = self.vb.count
            self.vb.data += raw
        return self.cache[key]


def rewrite(path_in, path_out, plane_distance):
    mesh = Mesh(path_in)
    indices = mesh.indices()
    builder = Builder(mesh)
    rects = window_areas()
    first, count, _ = mesh.materials[0]
    hull, windows, panels = [], [], 0

    def emit(polygon, target, window=None):
        if area2(polygon) < EPSILON:
            return
        ids = [builder.add(p[2], window) for p in polygon]
        for k in range(1, len(ids) - 1):        # fan: keeps the winding
            target += [ids[0], ids[k], ids[k + 1]]

    for t in range(first, first + count, 3):
        tri = indices[t:t + 3]
        p = [builder.position(i) for i in tri]
        frame = panel_frame(unit(cross(sub(p[1], p[0]), sub(p[2], p[0]))))
        if not frame or not plane_distance[0] <= abs(dot(frame[0], p[0])) <= plane_distance[1]:
            hull += tri
            continue
        panels += 1
        s = frame[1]
        rest = [[(q[2], abs(dot(q, s)), i) for q, i in zip(p, tri)]]
        for area, rect in enumerate(rects):
            pieces = []
            for polygon in rest:
                inside, outside = cut(polygon, rect)
                if inside:
                    emit(inside, windows, (area, rect, tuple(s)))
                pieces += outside
            rest = pieces
        for polygon in rest:
            emit(polygon, hull)

    # Index buffer: hull, the other materials unchanged, then the windows.
    new_indices = hull[:]
    materials = [[0, len(hull), mesh.materials[0][2]]]
    for f, c, name in mesh.materials[1:]:
        materials.append([len(new_indices), c, name])
        new_indices += indices[f:f + c]
    materials.append([len(new_indices), len(windows), MATERIAL])
    new_indices += windows
    mesh.materials = materials
    mesh.set_indices(new_indices)
    mesh.save(path_out)
    return mesh, panels, len(windows) // 3


def top_view(mesh, path):
    """Top view (from +y) of the hull, window areas in green, for checking."""
    from PIL import Image, ImageDraw
    vb = mesh.vertices
    _, pos = vb.offset_of(POSITION)
    indices = mesh.indices()
    scale = 2
    img = Image.new('RGB', (420 * scale, 300 * scale), (32, 32, 32))
    draw = ImageDraw.Draw(img)
    tris = []
    for m, (first, count, _) in enumerate(mesh.materials):
        colour = (60, 200, 60) if m == len(mesh.materials) - 1 else (150, 150, 170)
        for t in range(first, first + count, 3):
            p = [struct.unpack_from('<3f', vb.data, i * vb.item_size + pos) for i in indices[t:t + 3]]
            tris.append((sum(q[1] for q in p) / 3, colour, p))
    for _, colour, p in sorted(tris, key=lambda x: x[0]):
        draw.polygon([((q[2] + 210) * scale, (q[0] + 150) * scale) for q in p], fill=colour, outline=(20, 20, 20))
    img.save(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--png', help='directory for the top views of each LOD')
    args = parser.parse_args()
    if os.path.isdir(TARGET):
        shutil.rmtree(TARGET)
    os.makedirs(TARGET)
    for name in sorted(os.listdir(SOURCE)):
        if name not in LODS:
            shutil.copyfile(os.path.join(SOURCE, name), os.path.join(TARGET, name))
    for lod, name in enumerate(LODS):
        mesh, panels, windows = rewrite(os.path.join(SOURCE, name), os.path.join(TARGET, name), PLANE_DISTANCE[lod])
        print('%s: %d panel triangles cut, %d window triangles, %d vertices, materials %s'
              % (name, panels, windows, mesh.vertices.count, [m[2] for m in mesh.materials]))
        if args.png:
            os.makedirs(args.png, exist_ok=True)
            top_view(Mesh(os.path.join(TARGET, name)), os.path.join(args.png, name.replace('.xmf', '.png')))


if __name__ == '__main__':
    main()
