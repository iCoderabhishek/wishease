"""Generates pen strokes for the handwritten "Make a wish" title.

Script fonts store filled outlines, not the line a pen would follow. This
script shapes the text with HarfBuzz (as Flutter does), rasterises it,
skeletonises the ink to find each letter's centre line, and orders that line
into pen strokes, left to right. The app reveals the filled outline along
those strokes, so the title looks written by hand.

Run from apps/mobile after changing the text or the font:

    python3 -m venv /tmp/pv
    /tmp/pv/bin/pip install fonttools uharfbuzz freetype-py scikit-image numpy
    /tmp/pv/bin/python tool/script_title/generate.py
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
import uharfbuzz as hb
from fontTools.pens.freetypePen import FreeTypePen
from fontTools.pens.recordingPen import DecomposingRecordingPen, RecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from scipy import ndimage
from skimage.morphology import skeletonize

TEXT = "Make a wish"
FONT = Path("assets/fonts/GreatVibes-Regular.ttf")
OUT = Path("lib/features/onboarding/widgets/script_title_paths.g.dart")

EM = 100.0  # Output units: 1 em = 100.
RASTER = 10.0  # Raster pixels per output unit.
PAD = 2.0  # Output units of padding around the ink.


def shape():
    blob = hb.Blob.from_file_path(str(FONT))
    font = hb.Font(hb.Face(blob))
    buf = hb.Buffer()
    buf.add_str(TEXT)
    buf.guess_segment_properties()
    hb.shape(font, buf)
    return buf.glyph_infos, buf.glyph_positions


def outline(tt: TTFont, pen_factory):
    """Draws the shaped text into pens. Returns the glyph set transform."""
    glyph_set = tt.getGlyphSet()
    order = tt.getGlyphOrder()
    infos, positions = shape()
    x = 0
    for info, pos in zip(infos, positions):
        name = order[info.codepoint]
        pen = pen_factory()
        glyph_set[name].draw(TransformPen(pen, (1, 0, 0, 1, x + pos.x_offset, pos.y_offset)))
        x += pos.x_advance


def record_outline(tt: TTFont) -> RecordingPen:
    # Decompose, so accented or composite glyphs become plain contours.
    rec = DecomposingRecordingPen(tt.getGlyphSet())
    outline(tt, lambda: rec)
    return rec


def bounds(rec: RecordingPen):
    xs, ys = [], []
    for _, pts in rec.value:
        for p in pts:
            xs.append(p[0])
            ys.append(p[1])
    return min(xs), min(ys), max(xs), max(ys)


def rasterise(tt: TTFont, rec: RecordingPen, box, scale):
    x0, y0, x1, y1 = box
    pen = FreeTypePen(tt.getGlyphSet())
    rec.replay(pen)
    pad = PAD / scale  # font units
    w = int(math.ceil((x1 - x0 + 2 * pad) * scale * RASTER))
    h = int(math.ceil((y1 - y0 + 2 * pad) * scale * RASTER))
    s = scale * RASTER
    # Font y points up; the array's y points down. FreeTypePen's array is
    # already top-down when given a transform with positive scale.
    arr = pen.array(
        width=w,
        height=h,
        transform=(s, 0, 0, s, (-x0 + pad) * s, (-y0 + pad) * s),
        evenOdd=False,
    )
    return arr > 0.5


NEIGHBOURS = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]


def skeleton_graph(skel):
    pixels = set(zip(*np.nonzero(skel)))

    def nbrs(p):
        return [(p[0] + dy, p[1] + dx) for dy, dx in NEIGHBOURS if (p[0] + dy, p[1] + dx) in pixels]

    nodes = {p for p in pixels if len(nbrs(p)) != 2}
    edges = []
    seen_steps = set()
    for n in nodes:
        for m in nbrs(n):
            if (n, m) in seen_steps:
                continue
            path = [n, m]
            prev, cur = n, m
            while cur not in nodes:
                nxt = [q for q in nbrs(cur) if q != prev]
                if not nxt:
                    break
                prev, cur = cur, nxt[0]
                path.append(cur)
            seen_steps.add((path[0], path[1]))
            seen_steps.add((path[-1], path[-2]))
            edges.append(path)
    # Closed loops with no junctions: start anywhere.
    covered = {p for e in edges for p in e} | nodes
    for p in pixels:
        if p in covered:
            continue
        loop = [p]
        prev, cur = None, p
        while True:
            nxt = [q for q in nbrs(cur) if q != prev and q not in loop[1:]]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
            loop.append(cur)
            if cur == p:
                break
        covered.update(loop)
        nodes.add(p)
        edges.append(loop)
    return nodes, edges


def merge_junctions(edges, max_len):
    """Skeletons split one crossing into a cluster of nearby junctions joined
    by tiny edges. Collapse each cluster into one node so the pen can carry on
    through it."""
    parent = {}

    def find(n):
        parent.setdefault(n, n)
        while parent[n] != n:
            parent[n] = parent[parent[n]]
            n = parent[n]
        return n

    keep = []
    for e in edges:
        if e[0] != e[-1] and edge_len(e) <= max_len:
            parent[find(e[0])] = find(e[-1])
        else:
            keep.append(e)
    out = []
    for e in keep:
        a, b = find(e[0]), find(e[-1])
        out.append([a] + e[1:-1] + [b])
    return out


def edge_len(e):
    return sum(math.dist(e[i], e[i + 1]) for i in range(len(e) - 1))


def prune(nodes, edges, min_len):
    """Drops short dead-end spurs that skeletonising leaves at corners."""
    for _ in range(3):
        deg = {}
        for e in edges:
            for end in (e[0], e[-1]):
                deg[end] = deg.get(end, 0) + 1
        keep = []
        for e in edges:
            leaf = deg.get(e[0], 0) == 1 or deg.get(e[-1], 0) == 1
            bridge = deg.get(e[0], 0) == 1 and deg.get(e[-1], 0) == 1
            if leaf and not bridge and edge_len(e) < min_len:
                continue
            keep.append(e)
        if len(keep) == len(edges):
            break
        edges = keep
    return edges


def direction(path, from_start=True, span=8):
    a = path[0] if from_start else path[-1]
    b = path[min(span, len(path) - 1)] if from_start else path[max(-span - 1, -len(path))]
    if not from_start:
        a, b = b, a
    v = (b[1] - a[1], b[0] - a[0])
    n = math.hypot(*v) or 1
    return v[0] / n, v[1] / n


def order_strokes(edges):
    """Walks the edges like a pen: left to right, carrying on as straight as
    possible at junctions, and lifting only at dead ends."""
    remaining = list(range(len(edges)))
    adjacency = {}
    for i, e in enumerate(edges):
        adjacency.setdefault(e[0], []).append(i)
        adjacency.setdefault(e[-1], []).append(i)

    degree = {k: len(v) for k, v in adjacency.items()}
    strokes = []
    used = set()
    pen = None
    while len(used) < len(edges):
        open_nodes = [n for n, ids in adjacency.items() if any(i not in used for i in ids)]
        if pen is None:
            # Leftmost dead end, or leftmost node.
            leaves = [n for n in open_nodes if degree[n] == 1]
            start = min(leaves or open_nodes, key=lambda n: n[1])
        else:
            # Lift the pen as little as possible, favouring the left.
            start = min(open_nodes, key=lambda n: math.dist(n, pen) + 0.3 * n[1])
        stroke = [start]
        node = start
        heading = None
        while True:
            options = [i for i in adjacency[node] if i not in used]
            if not options:
                break

            def oriented(i):
                e = edges[i]
                return e if e[0] == node else e[::-1]

            if heading is None:
                # Prefer going right first.
                pick = max(options, key=lambda i: direction(oriented(i))[0])
            else:
                pick = max(
                    options,
                    key=lambda i: heading[0] * direction(oriented(i))[0]
                    + heading[1] * direction(oriented(i))[1],
                )
            used.add(pick)
            path = oriented(pick)
            stroke.extend(path[1:])
            heading = direction(path, from_start=False)
            node = path[-1]
        pen = node
        strokes.append(stroke)
    return strokes


def simplify(points, eps):
    """Ramer–Douglas–Peucker on (y, x, r) points, keeping radius."""
    if len(points) < 3:
        return points
    a, b = np.array(points[0][:2]), np.array(points[-1][:2])
    ab = b - a
    norm = np.hypot(*ab)
    best, idx = 0.0, 0
    for i in range(1, len(points) - 1):
        p = np.array(points[i][:2])
        d = abs(ab[0] * (p - a)[1] - ab[1] * (p - a)[0]) / norm if norm else np.hypot(*(p - a))
        # Keep points where the stroke width changes a lot, too.
        d = max(d, abs(points[i][2] - (points[0][2] + points[-1][2]) / 2) * 0.5)
        if d > best:
            best, idx = d, i
    if best <= eps:
        return [points[0], points[-1]]
    return simplify(points[: idx + 1], eps)[:-1] + simplify(points[idx:], eps)


def fmt(v):
    return f"{v:.2f}".rstrip("0").rstrip(".")


def main():
    tt = TTFont(FONT)
    upm = tt["head"].unitsPerEm
    scale = EM / upm

    rec = record_outline(tt)
    box = bounds(rec)
    x0, y0, x1, y1 = box
    width = (x1 - x0) * scale + 2 * PAD
    height = (y1 - y0) * scale + 2 * PAD

    ink = rasterise(tt, rec, box, scale)
    dist = ndimage.distance_transform_edt(ink)
    skel = skeletonize(ink)
    max_r = float(dist[skel].max())

    nodes, edges = skeleton_graph(skel)
    edges = merge_junctions(edges, max_len=max_r * 1.2)
    edges = prune(nodes, edges, min_len=max_r * 1.4)
    strokes = order_strokes(edges)

    def to_units(p):
        y, x = p
        r = float(dist[y, x])
        return (x / RASTER, y / RASTER, r / RASTER)

    out_strokes = []
    for s in strokes:
        pts = [to_units(p) for p in s]
        pts = [(p[1], p[0], p[2]) for p in pts]  # (y, x, r) for simplify
        pts = simplify(pts, eps=0.25)
        out_strokes.append([(p[1], p[0], p[2]) for p in pts])

    # Dots (the i's tittle) skeletonise to almost nothing. Add each as a
    # single dab at the end, the way a pen dots an i after the word.
    labels, count = ndimage.label(ink)
    covered = {labels[int(y * RASTER), int(x * RASTER)] for st in out_strokes for x, y, _ in st}
    for k in range(1, count + 1):
        if k in covered:
            continue
        blob = np.where(labels == k, dist, 0)
        y, x = np.unravel_index(np.argmax(blob), blob.shape)
        out_strokes.append([(x / RASTER, y / RASTER, float(blob[y, x]) / RASTER)])

    # Outline in output units, y down.
    def tx(x):
        return (x - x0) * scale + PAD

    def ty(y):
        return (y1 - y) * scale + PAD

    ops = []
    for op, pts in rec.value:
        if op == "moveTo":
            ops.append(f"0, {fmt(tx(pts[0][0]))}, {fmt(ty(pts[0][1]))}")
        elif op == "lineTo":
            ops.append(f"1, {fmt(tx(pts[0][0]))}, {fmt(ty(pts[0][1]))}")
        elif op == "qCurveTo":
            # TrueType quadratic spline with implied on-curve points.
            *offs, end = pts
            if end is None:
                raise ValueError("Closed quadratic contours are not supported")
            for i, c in enumerate(offs):
                if i < len(offs) - 1:
                    n = offs[i + 1]
                    e = ((c[0] + n[0]) / 2, (c[1] + n[1]) / 2)
                else:
                    e = end
                ops.append(
                    f"2, {fmt(tx(c[0]))}, {fmt(ty(c[1]))}, {fmt(tx(e[0]))}, {fmt(ty(e[1]))}"
                )
        elif op == "curveTo":
            a, b, c = pts
            ops.append(
                "3, "
                + ", ".join(fmt(v) for v in (tx(a[0]), ty(a[1]), tx(b[0]), ty(b[1]), tx(c[0]), ty(c[1])))
            )
        elif op in ("closePath", "endPath"):
            ops.append("4")

    lines = [
        "// GENERATED by tool/script_title/generate.py. Do not edit by hand.",
        f"// Text: {TEXT!r}, font: {FONT.name}. Units: 1 em = {int(EM)}.",
        "",
        "/// The text these paths spell.",
        f"const scriptTitleText = '{TEXT}';",
        "",
        "/// Size of the title's ink box, in em/100 units.",
        f"const scriptTitleWidth = {fmt(width)};",
        f"const scriptTitleHeight = {fmt(height)};",
        "",
        "/// Glyph outlines as opcodes: 0 move(x, y), 1 line(x, y),",
        "/// 2 quad(cx, cy, x, y), 3 cubic(c1x, c1y, c2x, c2y, x, y), 4 close.",
        "const scriptTitleOutline = <double>[",
    ]
    lines += [f"  {o}," for o in ops]
    lines += [
        "];",
        "",
        "/// Pen strokes in writing order. Each is a flat list of x, y and the",
        "/// ink's half-width at that point.",
        "const scriptTitleStrokes = <List<double>>[",
    ]
    for s in out_strokes:
        flat = ", ".join(f"{fmt(x)}, {fmt(y)}, {fmt(r)}" for x, y, r in s)
        lines.append(f"  [{flat}],")
    lines.append("];")
    OUT.write_text("\n".join(lines) + "\n")
    total = sum(len(s) for s in out_strokes)
    print(f"{len(out_strokes)} strokes, {total} points, {len(ops)} outline ops, max half-width {max_r / RASTER:.2f}")

    # Debug preview of stroke order.
    try:
        from PIL import Image, ImageDraw

        img = Image.fromarray((~ink * 255).astype(np.uint8)).convert("RGB")
        d = ImageDraw.Draw(img)
        for k, s in enumerate(out_strokes):
            hue = int(255 * k / max(1, len(out_strokes) - 1))
            pts = [(x * RASTER, y * RASTER) for x, y, _ in s]
            if len(pts) > 1:
                d.line(pts, fill=(hue, 60, 255 - hue), width=3)
            d.ellipse([pts[0][0] - 6, pts[0][1] - 6, pts[0][0] + 6, pts[0][1] + 6], outline=(0, 160, 0), width=3)
            d.text((pts[0][0] + 8, pts[0][1] - 8), str(k), fill=(0, 120, 0))
        img.save("/tmp/script_title_debug.png")
    except ImportError:
        pass


if __name__ == "__main__":
    main()
