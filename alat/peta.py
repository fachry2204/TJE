"""Menyarikan 14 koridor BRT dari GTFS terbuka Transjakarta menjadi alat/peta.json, bahan alat/papan_tv.mjs.
Jalankan: python3 alat/peta.py file_gtfs.zip   (unduh dari https://gtfs.transjakarta.co.id/files/file_gtfs.zip)"""
import collections, csv, io, json, math, os, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
baca = lambda n: csv.DictReader(io.TextIOWrapper(z.open(n), "utf-8-sig"))
KOR = [str(i) for i in range(1, 15)]
rute = {r["route_id"]: r for r in baca("routes.txt") if r["route_id"] in KOR}
trip = [t for t in baca("trips.txt") if t["route_id"] in KOR]
halte = {s["stop_id"]: s for s in baca("stops.txt")}
henti = collections.defaultdict(list); bentuk = collections.defaultdict(list)
for x in baca("stop_times.txt"): henti[x["trip_id"]].append((int(x["stop_sequence"]), x["stop_id"]))
perlu = {t["shape_id"] for t in trip}
for x in baca("shapes.txt"):
    if x["shape_id"] in perlu: bentuk[x["shape_id"]].append((int(x["shape_pt_sequence"]), float(x["shape_pt_lon"]), float(x["shape_pt_lat"])))
def sederhana(p, e):  # Douglas-Peucker, satuan derajat
    if len(p) < 3: return p
    (ax, ay), (bx, by) = p[0], p[-1]; L = math.hypot(bx - ax, by - ay)
    d = [abs((bx - ax) * (ay - y) - (ax - x) * (by - ay)) / L if L else math.hypot(x - ax, y - ay) for x, y in p[1:-1]]
    i = max(range(len(d)), key=d.__getitem__)
    return [p[0], p[-1]] if d[i] < e else sederhana(p[:i + 2], e)[:-1] + sederhana(p[i + 1:], e)
hasil = []
for k in KOR:
    t = max((t for t in trip if t["route_id"] == k and t["direction_id"] == "0"), key=lambda t: len(henti[t["trip_id"]]))
    s = [halte[i] for _, i in sorted(henti[t["trip_id"]])]
    hasil.append({"kode": k, "nama": rute[k]["route_long_name"], "warna": "#" + rute[k]["route_color"].lower(),
                  "garis": [[round(x, 5), round(y, 5)] for x, y in sederhana([(x, y) for _, x, y in sorted(bentuk[t["shape_id"]])], .0003)],
                  "halte": [[h["stop_name"], round(float(h["stop_lon"]), 5), round(float(h["stop_lat"]), 5)] for h in s]})
json.dump({"sumber": "GTFS Transjakarta", "koridor": hasil}, open(os.path.join(os.path.dirname(__file__), "peta.json"), "w"), ensure_ascii=False, separators=(",", ":"))
for h in hasil: print(h["kode"], h["nama"], len(h["garis"]), [x[0] for x in h["halte"]][:3], "...", h["halte"][-1][0])
