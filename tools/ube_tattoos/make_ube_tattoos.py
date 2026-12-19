"""UBE copies of BF's SlaveTats tattoos.

BF's tattoo packs (dist/SlaveTats: the Womb State Tattoo, BabyTracker, Menstruation) are painted
for the CBBE / vanilla body UV layout. The UBE body has its own layout, so on a UBE actor they
land in the wrong place. This repaints each texture for the UBE layout: each UBE texel -> its 3D
point on the UBE body -> the matching point on the CBBE 3BA body -> that point's CBBE UV -> the
stock texel.

The match is not a plain closest point: where the two bodies curve differently (the lower belly,
the hip creases) the closest points of neighbouring vertices jump and a line drawing kinks from
one triangle to the next. So the offset from each UBE vertex to its closest CBBE point is
smoothed over the UBE mesh first (seams welded, so both sides of a UV seam move together), each
vertex is matched from its point plus that smooth offset, and texels interpolate the vertices.

The copies go to dist/SlaveTatsUBE/textures/actors/Character/Slavetats/UBE/<texture>,
the path the community UBE conversion packs and the UBE build of SlaveTatsNG use.
FWController.AddBFTattoo picks them for an actor of a UBE_AllRace.esp race.

    python make_ube_tattoos.py [--only substring] [--preview dir] [--compare dir]

--compare: a folder holding other UBE conversions at the same sub-paths (for example a
"SlaveTats UBE Conversions" install's ...\\slavetats\\UBE); each output is scored against the file
there by blurred-alpha correlation.

Needs numpy, scipy, Pillow, texconv and three scripts outside this repo (paths below): the UBE
overlay mapper, its face remap helper and nifkit; and the CBBE 3BA and UBE 2.0 BodySlide shape
data under check_ube_overlays.MODS.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

sys.path.insert(0, r"C:\Playground\Skyrim\tools\ube_overlay_check")
sys.path.insert(0, r"C:\Playground\Skyrim\mods\Apropos2 SE\tools")
sys.path.insert(0, r"C:\Playground\Skyrim\mods\Ovibody UBE")
import check_ube_overlays as C  # noqa: E402
import ube_face_remap as F  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SLAVETATS = os.path.join(ROOT, r"dist\SlaveTats\textures\actors\Character\Slavetats")
OUT = os.path.join(ROOT, r"dist\SlaveTatsUBE\textures\actors\Character\Slavetats\UBE")
PACKS = ("BF Womb tattoo.json", "BabyTracker.json", "BF Menstruation.json")
CORE_TEX = os.path.join(ROOT, r"dist\Core\textures\beeingFemale")
# A UBE copy that carries more than its stock tattoo: the menstrual blood effect (a membrane
# shader on VaginalBloodLow/High) is painted for the CBBE body and cannot show on a UBE body,
# where the tattoo is the only blood. So that copy also gets the heavy effect's trickles down
# the inner thighs, under the vulva splatter. On CBBE the effect draws them itself, so the
# stock tattoo stays without. (texture -> (underlay, alpha gain))
UNDERLAYS = {
    "BF Menstruation\\Menstruation.dds": (os.path.join(CORE_TEX, "VaginalBloodHigh.dds"), 2.0),
}
SMOOTH_ITERS = 30          # Laplacian passes over the offset field
UV_PASSES = int(os.environ.get("UV_PASSES", "30"))   # Taubin pass pairs over the matched UVs
FADE = (3.0, 5.0)          # body units: full alpha below, none past (as check_ube_overlays)


class Closest:
    """Closest facing point on a mesh, candidates from a KD-tree over triangle centroids."""

    def __init__(self, P, T, UV, k=24):
        self.P, self.T, self.UV, self.k = P, T, UV, min(k, len(T))
        self.fn = C.face_normals(P, T)
        self.tree = cKDTree(P[T].mean(1))

    def __call__(self, q, qn, chunk=65536):
        uv = np.zeros((len(q), 2)); pt = np.zeros((len(q), 3)); dist = np.full(len(q), np.inf)
        for s in range(0, len(q), chunk):
            qq = q[s:s + chunk]
            _, near = self.tree.query(qq, self.k)
            tri = self.T[near]
            a, b, c = self.P[tri[..., 0]], self.P[tri[..., 1]], self.P[tri[..., 2]]
            u, v, w, d = F.closest_on_triangles(qq[:, None, :], a, b, c)
            facing = (self.fn[near] * qn[s:s + chunk][:, None, :]).sum(-1) > 0.3
            d = np.where(facing, d, np.inf)
            best = d.argmin(1); r = np.arange(len(qq))
            bt = tri[r, best]; bu, bv, bw = u[r, best][:, None], v[r, best][:, None], w[r, best][:, None]
            uv[s:s + chunk] = self.UV[bt[:, 0]] * bu + self.UV[bt[:, 1]] * bv + self.UV[bt[:, 2]] * bw
            pt[s:s + chunk] = self.P[bt[:, 0]] * bu + self.P[bt[:, 1]] * bv + self.P[bt[:, 2]] * bw
            dist[s:s + chunk] = d[r, best]
        return uv, pt, dist


class SmoothMapping:
    """UBE layout texel -> CBBE layout UV, at one size (body only)."""

    def __init__(self, size, log=print):
        (srel, sname), (drel, dname) = C.MESH["Body"]
        self.SP, self.ST, self.SUV = C.load_shape(srel, sname)
        self.DP, self.DT, self.DUV = C.load_shape(drel, dname)
        near = Closest(self.SP, self.ST, self.SUV)

        # weld the UBE vertices split at UV seams, so the offset field is one field across them
        _, inv = np.unique(np.round(self.DP * 1e4).astype(np.int64), axis=0, return_inverse=True)
        inv = inv.ravel()
        nw = inv.max() + 1
        WP = np.zeros((nw, 3)); WP[inv] = self.DP
        WT = inv[self.DT]
        wn = C.vertex_normals(WP, WT)
        _, cp, d = near(WP, wn)
        known = np.isfinite(d)
        off = np.where(known[:, None], cp - WP, 0.0)
        log(f"  UBE vertex -> CBBE surface: median {np.median(d[known]):.2f}, 90% {np.percentile(d[known], 90):.2f}; "
            f"{(~known).sum()} of {nw} welded vertices face no CBBE skin")

        # Laplacian smoothing; vertices with no match are filled from their neighbours
        e = np.concatenate([WT[:, [0, 1]], WT[:, [1, 2]], WT[:, [2, 0]]])
        e = np.unique(np.sort(e, 1), axis=0)
        have = known.astype(np.float64)
        for _ in range(SMOOTH_ITERS):
            acc = np.zeros_like(off); cnt = np.zeros(nw)
            np.add.at(acc, e[:, 0], off[e[:, 1]] * have[e[:, 1], None]); np.add.at(cnt, e[:, 0], have[e[:, 1]])
            np.add.at(acc, e[:, 1], off[e[:, 0]] * have[e[:, 0], None]); np.add.at(cnt, e[:, 1], have[e[:, 0]])
            mean = np.where(cnt[:, None] > 0, acc / np.maximum(cnt, 1)[:, None], off)
            off = np.where(have[:, None] > 0, 0.5 * off + 0.5 * mean, mean)
            have = np.maximum(have, (cnt > 0).astype(np.float64))

        # each welded vertex: its point plus the smooth offset -> CBBE uv; texels interpolate those
        # inside a UBE triangle. Projecting every texel instead is noisy: a point near one faceted
        # surface jumps between the facets of the other.
        wuv, wcp, wd = near(WP + off, wn)
        wok = np.isfinite(wd)
        wdist = np.where(wok, np.linalg.norm(wcp - WP, axis=1), 99.0)

        # A crease the UBE body has and the CBBE body lacks (the hip lines) still folds that match:
        # both sides of the crease land on one smooth CBBE patch. So the matched UVs are smoothed
        # too, Taubin style (a shrink-free pass pair), over edges that stay inside one CBBE island.
        ea = e[wok[e[:, 0]] & wok[e[:, 1]] & (np.linalg.norm(wuv[e[:, 0]] - wuv[e[:, 1]], axis=1) < 0.02)]
        for _ in range(UV_PASSES):
            for lam in (0.5, -0.53):
                acc = np.zeros_like(wuv); cnt = np.zeros(nw)
                np.add.at(acc, ea[:, 0], wuv[ea[:, 1]]); np.add.at(cnt, ea[:, 0], 1.0)
                np.add.at(acc, ea[:, 1], wuv[ea[:, 0]]); np.add.at(cnt, ea[:, 1], 1.0)
                has = cnt > 0
                wuv[has] += lam * (acc[has] / cnt[has, None] - wuv[has])
        vuv, vdist, vok = wuv[inv], wdist[inv], wok[inv]

        tri_of, bary = F.rasterize(self.DUV, self.DT, size, size)
        self.covered = tri_of >= 0
        yy, xx = np.nonzero(self.covered)
        t = tri_of[yy, xx]; b = bary[yy, xx]
        tv = self.DT[t]
        tuv = vuv[tv]
        uv = (tuv * b[..., None]).sum(1)
        dist = (vdist[tv] * b).sum(1)
        # texels of triangles that straddle a CBBE UV seam (or touch an unmatched vertex): per texel
        spread = np.max(np.linalg.norm(tuv[:, :, None, :] - tuv[:, None, :, :], axis=-1), axis=(1, 2))
        si = np.nonzero((spread > 0.03) | ~vok[tv].all(1))[0]
        if len(si):
            p3 = (self.DP[tv[si]] * b[si, :, None]).sum(1)
            o3 = (off[inv[tv[si]]] * b[si, :, None]).sum(1)
            u2, c2, d2 = near(p3 + o3, C.face_normals(self.DP, tv[si]))
            uv[si] = u2
            dist[si] = np.where(np.isfinite(d2), np.linalg.norm(c2 - p3, axis=1), 99.0)
        log(f"  {len(yy)} texels at {size}, {len(si)} resolved per texel (seams)")
        self.yy, self.xx, self.uv, self.dist = yy, xx, uv, dist

    def project(self, src):
        sh, sw = src.shape[:2]
        smp = F.bilinear(src, self.uv[:, 0] * sw - 0.5, self.uv[:, 1] * sh - 0.5)
        a, b = FADE
        smp[:, 3] *= np.clip((b - self.dist) / (b - a), 0.0, 1.0)
        out = np.zeros(self.covered.shape + (4,))
        out[self.yy, self.xx] = smp
        return out


def with_underlay(src, underlay_path, gain):
    """src over the underlay, the underlay's alpha times gain and its colour moved to src's
    mean blood colour (per-texel shading kept), so the two read as one."""
    h, w = src.shape[:2]
    und = F.dds_to_rgba(underlay_path, max(h, w)).astype(np.float64)[:h, :w]
    ua = np.clip(und[..., 3] * gain, 0, 255) / 255.0
    sa = src[..., 3] / 255.0
    sm, um = sa > 20 / 255.0, ua > 20 / 255.0
    if sm.any() and um.any():
        und[..., :3] *= src[sm, :3].mean(0) / np.maximum(und[um, :3].mean(0), 1.0)
    a = sa + ua * (1 - sa)
    rgb = (src[..., :3] * sa[..., None] + und[..., :3] * (ua * (1 - sa))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return np.concatenate([np.clip(rgb, 0, 255), (a * 255.0)[..., None]], -1)


def dds_size(path):
    with open(path, "rb") as f:
        head = f.read(20)
    return int.from_bytes(head[16:20], "little"), int.from_bytes(head[12:16], "little")   # width, height


def to_bc7(img, out_path):
    """BF's tattoo textures are BC7 with a full mip chain; the copies match."""
    tmp = tempfile.mkdtemp(prefix="bfube_")
    png = os.path.join(tmp, os.path.splitext(os.path.basename(out_path))[0] + ".png")
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGBA").save(png)
    r = subprocess.run([F.TEXCONV, "-f", "BC7_UNORM", "-m", "0", "-y", "-o", tmp, png], capture_output=True, text=True)
    dds = png[:-4] + ".dds"
    if not os.path.isfile(dds):
        raise SystemExit("texconv could not encode %s:\n%s" % (out_path, (r.stdout or "") + (r.stderr or "")))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    shutil.move(dds, out_path)
    shutil.rmtree(tmp, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--preview", default="")
    ap.add_argument("--compare", default="")
    args = ap.parse_args()

    jobs = []
    for pack in PACKS:
        for e in json.load(open(os.path.join(SLAVETATS, pack), encoding="utf-8")):
            if args.only.lower() in e["texture"].lower():
                jobs.append(e["texture"])

    maps, wires, rows = {}, {}, []
    for tex in jobs:
        src_path = os.path.join(SLAVETATS, tex)
        size = max(dds_size(src_path))      # the copy is square; UV spans any source aspect
        if size not in maps:
            print("mapping at %d" % size)
            maps[size] = SmoothMapping(size)
        m = maps[size]
        src = F.dds_to_rgba(src_path)
        if tex in UNDERLAYS:
            src = with_underlay(src.astype(np.float64), *UNDERLAYS[tex])
        out = m.project(src)
        out = F.dilate(out, out[..., 3] > 0, max(8, size // 128))
        to_bc7(out, os.path.join(OUT, tex))

        note = ""
        if args.compare:
            other = os.path.join(args.compare, tex)
            if os.path.isfile(other):
                theirs = F.dds_to_rgba(other, size)[..., 3] / 255.0
                sig = size / 256.0
                c = C.corr(C.blur(theirs, sig), C.blur(out[..., 3] / 255.0, sig), m.covered)
                note = "vs compare %.2f" % c
        kept = (out[..., 3].sum() / 255.0) / max(src[..., 3].sum() / 255.0 * (size * size) / (src.shape[0] * src.shape[1]), 1e-9)
        rows.append((tex, "%dx%d" % (src.shape[1], src.shape[0]), "paint area %.2fx" % kept, note))
        print("  ", *rows[-1])

        if args.preview:
            S = 768
            if size not in wires:
                wires[size] = (C.wire(m.SUV, m.ST, S, (120, 120, 120, 110), 2), C.wire(m.DUV, m.DT, S, (120, 120, 120, 110), 2))
            wc, wu = wires[size]
            a_src = np.asarray(Image.fromarray(np.clip(src[..., 3], 0, 255).astype(np.uint8)).resize((S, S), Image.BILINEAR), np.float64) / 255.0
            a_out = np.asarray(Image.fromarray(np.clip(out[..., 3], 0, 255).astype(np.uint8)).resize((S, S), Image.BILINEAR), np.float64) / 255.0
            sheet = np.concatenate([C.panel(a_src, wc, S),      # stock on the CBBE layout
                                    C.panel(a_src, wu, S),      # stock on the UBE layout: the defect
                                    C.panel(a_out, wu, S)], 1)  # copy on the UBE layout
            os.makedirs(args.preview, exist_ok=True)
            name = tex.replace("\\", "_").replace(" ", "_").replace("(", "").replace(")", "")[:-4] + ".png"
            Image.fromarray(sheet.astype(np.uint8)).save(os.path.join(args.preview, name))

    print()
    for r in rows:
        print("%-42s %-10s %-20s %s" % r)


if __name__ == "__main__":
    main()
