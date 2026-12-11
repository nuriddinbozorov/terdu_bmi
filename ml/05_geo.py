"""Xarita uchun hudud chegaralarini tayyorlash.

Manba: geoBoundaries (UZB ADM1), OpenStreetMap asosida, ODbL 1.0 litsenziyasi.
Douglas–Peucker algoritmi bilan soddalashtiriladi va ../assets/geo/uz_regions.json ga yoziladi.
Ishga tushirish: python 05_geo.py <geoBoundaries-UZB-ADM1_simplified.geojson>
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).parent
OUT = ROOT.parent / "assets" / "geo" / "uz_regions.json"
TOL = 0.012  # gradus (~1 km)

NAMES = {
    "Andijan Region": "andijon", "Namangan Region": "namangan", "Fergana Region": "fargona",
    "Republic of Karakalpakstan": "qoraqalpogiston", "Xorazm Region": "xorazm",
    "Navoiy Region": "navoiy", "Surxondaryo Region": "surxondaryo",
    "Samarqand Region": "samarqand", "Tashkent Region": "toshkent_v",
    "Sirdaryo Region": "sirdaryo", "Jizzakh Region": "jizzax", "Bukhara Region": "buxoro",
    "Qashqadaryo Region": "qashqadaryo", "Tashkent": "toshkent_sh",
}


def dp(points, tol):
    """Douglas–Peucker: chiziqni shakli saqlangan holda soddalashtirish."""
    if len(points) < 3:
        return points
    (x1, y1), (x2, y2) = points[0], points[-1]
    dx, dy = x2 - x1, y2 - y1
    norm = (dx * dx + dy * dy) ** 0.5 or 1e-12
    dmax, idx = 0.0, 0
    for i in range(1, len(points) - 1):
        x, y = points[i]
        d = abs(dy * x - dx * y + x2 * y1 - y2 * x1) / norm
        if d > dmax:
            dmax, idx = d, i
    if dmax > tol:
        return dp(points[: idx + 1], tol)[:-1] + dp(points[idx:], tol)
    return [points[0], points[-1]]


def simplify_ring(ring, tol):
    """Yopiq halqa: boshlanish nuqtasidan eng uzoq nuqtada ikkiga bo'linadi."""
    x0, y0 = ring[0]
    far = max(range(len(ring)), key=lambda i: (ring[i][0] - x0) ** 2 + (ring[i][1] - y0) ** 2)
    return dp(ring[: far + 1], tol)[:-1] + dp(ring[far:], tol)


def main(src):
    gj = json.loads(Path(src).read_text(encoding="utf-8"))
    out, total = {}, 0
    for f in gj["features"]:
        rid = NAMES[f["properties"]["shapeName"]]
        g = f["geometry"]
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        rings = []
        for poly in polys:
            for ring in poly:
                s = simplify_ring([tuple(p[:2]) for p in ring], TOL)
                if len(s) >= 4:
                    rings.append([[round(x, 3), round(y, 3)] for x, y in s])
        total += sum(len(r) for r in rings)
        out[rid] = rings
    assert len(out) == 14, out.keys()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        "source": "geoBoundaries (UZB ADM1) © OpenStreetMap contributors, ODbL 1.0",
        "regions": out,
    }, separators=(",", ":")), encoding="utf-8")
    print(f"Saqlandi: {OUT} ({OUT.stat().st_size / 1024:.0f} KB, {total} nuqta)")


if __name__ == "__main__":
    main(sys.argv[1])
