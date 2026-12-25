"""Daftar tokoh dan susunan pakaiannya untuk tokoh.py. Baju, rambut, dan alat mengikuti gambar kiriman pemilik proyek; wajahnya karangan."""
import math
import numpy as np
from pahat import *

HITAM, PUTIH, KREM, NAVY, MARUN, ABU = (.13, .13, .15), (.90, .89, .93), (.72, .64, .54), (.15, .19, .33), (.60, .10, .13), (.50, .54, .61)
SAWO, KUNING, TERANG = (.74, .50, .36), (.82, .59, .45), (.88, .66, .53)
BIRU, BIRU_MUDA, HIJAU, HIJAU_TUA = (.10, .25, .62), (.45, .66, .90), (.16, .58, .50), (.08, .27, .25)
SMA = dict(lengan="pendek", atas=PUTIH, kerah="kemeja", buka=.02, masuk=1, sabuk=HITAM, saku=1)
TOKOH = {
    # 14 NPC dasar
    "ojol_pahat": dict(g=1, u=.42, t=.56, w=.44, rambut="quiff", kulit=KUNING, atas=(.20, .56, .20), jaket=1, lengan="panjang", kerah="tegak", warna_lengan=HITAM, bawahan=HITAM, kargo=1, sepatu_w=(.20, .20, .22), garis_jaket=1, tali_dada=HITAM, helm_tangan=1, benih=11),
    "leha": dict(g=0, u=.52, t=.42, w=.62, rambut=None, hijab=(.74, .50, .10), kulit=KUNING, atas=KREM, lengan="gulung", masuk=1, bawahan=(.29, .18, .17), lebar_celana=1.25, celemek=(.31, .19, .175), sepatu="sandal", sepatu_w=(.25, .20, .19), sol=(.25, .20, .19), pipi=1.08, benih=12),
    "kantor1": dict(g=1, u=.44, t=.58, w=.45, rambut="quiff", kulit=TERANG, atas=PUTIH, lengan="gulung", kerah="kemeja", masuk=1, sabuk=HITAM, bawahan=(.17, .17, .21), sepatu="pantofel", sepatu_w=(.09, .09, .10), sol=(.1, .1, .1), kacamata=(.13, .12, .13), kartu=1, tas_samping=HITAM, jam=HITAM, benih=13),
    "kantor2": dict(g=0, u=.40, t=.54, w=.44, rambut="gelombang", kulit=TERANG, atas=(.78, .70, .61), lengan="gulung", kerah="kemeja", masuk=1, bawahan=(.29, .42, .60), cutbray=1, sepatu_w=(.92, .90, .87), tas_samping=(.42, .24, .16), jam=(.35, .22, .16), benih=14),
    # Pegawai kantor dengan gaya berpakaian berbeda-beda
    "kantor3": dict(g=1, u=.56, t=.52, w=.52, rambut="cepak", warna_rambut=(.20, .19, .19), kulit=SAWO, atas=(.45, .20, .10), garis=(.56, .31, .16), kerah="kemeja", buka=.02, bawahan=(.12, .12, .14), sepatu="pantofel", sepatu_w=(.09, .09, .10), sol=(.1, .1, .1), kumis=(.10, .09, .09), kartu=1, jam=(.6, .5, .25), benih=61),
    "kantor4": dict(g=0, u=.42, t=.52, w=.48, rambut=None, hijab=(.62, .40, .44), kulit=TERANG, atas=(.24, .25, .31), jaket=1, lengan="panjang", kerah="jaket", buka=.15, dalam=(.93, .90, .88), bawahan=(.66, .59, .50), lebar_celana=1.25, sepatu="pantofel", sepatu_w=(.24, .16, .14), sol=(.1, .1, .1), kartu=1, tas_samping=(.52, .30, .22), senyum=1.3, benih=62),
    "kantor5": dict(g=1, u=.40, t=.60, w=.46, rambut="pendek", kulit=TERANG, atas=(.15, .18, .27), jaket=1, lengan="panjang", kerah="jaket", buka=.15, dalam=PUTIH, bawahan=(.15, .18, .27), sepatu="pantofel", sepatu_w=(.30, .18, .11), sol=(.1, .1, .1), jam=HITAM, benih=63),
    "kantor6": dict(g=0, u=.38, t=.54, w=.43, rambut="bob", warna_rambut=(.16, .09, .07), kulit=KUNING, atas=(.16, .44, .42), lengan="panjang", kerah="kemeja", masuk=1, bawah="rok", bawahan=(.13, .13, .15), sepatu="pantofel", sepatu_w=(.11, .10, .11), sol=(.1, .1, .1), kacamata=(.20, .10, .08), kartu=1, senyum=1.3, benih=64),
    "dirman": dict(g=1, u=.70, t=.47, w=.54, rambut="cepak", warna_rambut=(.27, .26, .26), kulit=SAWO, atas=(.56, .48, .39), lengan="gulung", kerah="kemeja", rompi=(.93, .36, .06), helm=(.95, .70, .05), kumis=(.24, .23, .22), bawahan=(.34, .28, .24), kargo=1, sepatu="lars", sepatu_w=(.42, .30, .20), sol=(.2, .16, .13), hidung=1.15, benih=15),
    "ratna": dict(g=0, u=.46, t=.56, w=.45, rambut="gelombang", warna_rambut=(.10, .07, .06), kulit=TERANG, atas=(.07, .07, .08), jaket=1, lengan="panjang", kerah="jaket", buka=.15, dalam=(.95, .94, .92), bawahan=(.07, .07, .08), sepatu="pantofel", sepatu_w=(.07, .07, .08), sol=HITAM, jam=(.75, .58, .25), benih=61),
    "pengawal1": dict(g=1, u=.46, t=.70, w=.55, m=.72, rambut="cepak", kulit=SAWO, atas=(.07, .07, .08), jaket=1, lengan="panjang", kerah="jaket", buka=.15, dalam=(.13, .13, .14), bawahan=(.07, .07, .08), sepatu="pantofel", sepatu_w=(.06, .06, .07), sol=HITAM, kacamata=(.03, .03, .035), kaca_gelap=1, benih=62),
    "pengawal2": dict(g=1, u=.44, t=.72, w=.58, m=.75, rambut="pendek", kulit=KUNING, atas=(.07, .07, .08), jaket=1, lengan="panjang", kerah="jaket", buka=.15, dalam=(.13, .13, .14), bawahan=(.07, .07, .08), sepatu="pantofel", sepatu_w=(.06, .06, .07), sol=HITAM, kacamata=(.03, .03, .035), kaca_gelap=1, benih=63),
    "satpam": dict(g=1, u=.42, t=.56, w=.50, m=.62, rambut="cepak", kulit=KUNING, atas=(.80, .72, .56), kerah="kemeja", buka=.02, masuk=1, sabuk=HITAM, saku=2, lencana=1, bawahan=(.27, .17, .11), kargo=1, sepatu="lars", sepatu_w=(.10, .10, .11), sol=(.08, .08, .09), topi=(.25, .15, .10), rahang=1.08, benih=16),
    # Seragam petugas halte, rancangan sendiri
    "pramusapa1": dict(g=0, u=.40, t=.50, w=.46, rambut=None, hijab=BIRU, kulit=TERANG, atas=BIRU_MUDA, lengan="panjang", kerah="kemeja", buka=.02, bawahan=NAVY, kartu=1, sepatu="pantofel", sepatu_w=HITAM, sol=HITAM, senyum=1.4, benih=41),
    "pramusapa2": dict(g=1, u=.40, t=.56, w=.46, rambut="pendek", kulit=KUNING, atas=BIRU_MUDA, warna_kerah=BIRU, kerah="kemeja", buka=.02, masuk=1, sabuk=HITAM, saku=1, bawahan=NAVY, kartu=1, sepatu="pantofel", sepatu_w=HITAM, sol=HITAM, senyum=1.4, benih=42),
    "loket1": dict(g=0, u=.40, t=.50, w=.45, rambut="gelombang", kulit=TERANG, atas=PUTIH, lengan="panjang", kerah="kemeja", buka=.02, masuk=1, sabuk=HITAM, dasi=BIRU, bawahan=NAVY, sepatu="pantofel", sepatu_w=HITAM, sol=HITAM, jam=HITAM, benih=43),
    "loket2": dict(g=1, u=.42, t=.54, w=.48, rambut="quiff", kulit=SAWO, atas=PUTIH, lengan="panjang", kerah="kemeja", buka=.02, masuk=1, sabuk=HITAM, dasi=BIRU, bawahan=NAVY, sepatu="pantofel", sepatu_w=HITAM, sol=HITAM, jam=HITAM, benih=44),
    "cleaning1": dict(g=0, u=.52, t=.44, w=.54, rambut=None, hijab=HIJAU_TUA, kulit=SAWO, atas=HIJAU, lengan="panjang", kerah="kemeja", buka=.02, saku=1, bawahan=HIJAU_TUA, sepatu="lars", sepatu_w=(.12, .12, .13), sol=HITAM, benih=45),
    "cleaning2": dict(g=1, u=.48, t=.52, w=.48, rambut="cepak", kulit=SAWO, atas=HIJAU, lengan="gulung", kerah="kemeja", buka=.02, saku=1, bawahan=HIJAU_TUA, kargo=1, topi=HIJAU_TUA, sepatu="lars", sepatu_w=(.12, .12, .13), sol=HITAM, benih=46),
    "preman": dict(g=1, u=.50, t=.60, w=.60, m=.70, rambut="ikal", kulit=SAWO, atas=(.10, .10, .11), jaket=1, lengan="gulung", kerah="jaket", buka=.18, dalam=(.55, .10, .10), kumis=(.06, .05, .05), bawahan=(.20, .24, .32), sepatu="lars", sepatu_w=(.12, .10, .09), sol=HITAM, jam=(.6, .5, .25), rahang=1.12, hidung=1.1, senyum=.3, benih=51),
    "bocah1": dict(g=1, u=.10, t=.5, w=.55, rambut="quiff", kulit=KUNING, atas=(.90, .87, .80), warna_lengan=(.17, .42, .20), bawah="pendek", bawahan=(.36, .34, .25), kargo=1, topi=(.92, .66, .12), topi_balik=1, ransel=(.16, .27, .48), kaus_kaki=1, sepatu_w=(.88, .68, .14), gambar_dada=1, senyum=1.5, benih=17),
    "bocah2": dict(g=0, u=.10, t=.48, w=.52, rambut="bob", warna_rambut=(.13, .08, .07), kulit=TERANG, atas=(.85, .45, .55), lengan="panjang", gaun=1, bawahan=(.74, .33, .43), kaus_kaki=1, sepatu_w=(.92, .55, .63), bunga=1, benih=18),
    "sd1": dict(SMA, g=1, u=.18, t=.5, w=.47, rambut="quiff", kulit=KUNING, bawah="pendek", bawahan=MARUN, dasi=MARUN, ransel=HITAM, kaus_kaki=1, sepatu_w=(.20, .20, .22), benih=19),
    "sd2": dict(SMA, g=0, u=.18, t=.48, w=.47, rambut=None, hijab=PUTIH, kulit=TERANG, lengan="panjang", bawah="rok", panjang_rok=.18, bawahan=MARUN, dasi=MARUN, ransel=(.78, .25, .38), kaus_kaki=1, sepatu_w=(.24, .23, .25), benih=20),
    "smp1": dict(SMA, g=1, u=.27, t=.55, w=.45, rambut="quiff", kulit=KUNING, bawahan=NAVY, dasi=NAVY, ransel=HITAM, sepatu_w=(.22, .22, .24), jam=HITAM, benih=21),
    "smp2": dict(SMA, g=0, u=.27, t=.52, w=.45, rambut=None, hijab=PUTIH, kulit=TERANG, lengan="panjang", bawah="rok", bawahan=NAVY, dasi=NAVY, ransel=(.43, .36, .55), sepatu_w=(.92, .90, .87), benih=22),
    "sma1": dict(SMA, g=1, u=.34, t=.64, w=.44, rambut="quiff", kulit=KUNING, bawahan=ABU, dasi=ABU, ransel=HITAM, sepatu_w=(.36, .35, .36), jam=HITAM, benih=23),
    "sma2": dict(SMA, g=0, u=.34, t=.62, w=.43, rambut="gelombang", kulit=TERANG, bawah="rok", bawahan=ABU, dasi=ABU, ransel=(.62, .54, .44), sepatu_w=(.92, .90, .87), jam=(.35, .22, .16), benih=24),
    # Tamu istimewa: baju, rambut, dan alat musik dari lembar tokoh; wajah karangan
    "tamu1": dict(g=1, u=.45, t=.55, w=.46, rambut="pendek", kulit=TERANG, atas=(.40, .10, .13), jaket=1, lengan="panjang", kerah="jaket", buka=.16, dalam=(.92, .91, .89), bawahan=(.16, .20, .31), sepatu_w=(.40, .26, .18), benih=31),
    "tamu2": dict(g=1, u=.46, t=.52, w=.52, rambut="ikal", kulit=SAWO, atas=(.33, .37, .22), lengan="gulung", kerah="jaket", buka=.18, dalam=(.27, .27, .29), bawahan=(.12, .12, .14), sepatu_w=(.40, .28, .20), jam=(.2, .15, .12), pipi=1.06, benih=32),
    "tamu3": dict(g=1, u=.46, t=.54, w=.47, rambut="pendek", kulit=TERANG, atas=(.13, .13, .14), garis=(.88, .87, .84), bawahan=(.17, .19, .25), lipat_bawah=1, sepatu_w=(.22, .22, .23), jam=(.35, .24, .17), stik=1, benih=33),
    "tamu4": dict(g=1, u=.46, t=.50, w=.60, rambut="pendek", kulit=KUNING, atas=(.15, .15, .16), jaket=1, lengan="panjang", kerah="jaket", buka=.17, dalam=(.32, .32, .33), bawahan=(.15, .17, .20), sepatu="lars", sepatu_w=(.16, .14, .13), sol=(.1, .1, .1), gitar="bas", pipi=1.08, benih=34),
    "tamu5": dict(g=1, u=.44, t=.51, w=.46, rambut="ikal", kulit=KUNING, atas=(.35, .41, .25), lengan="gulung", kerah="jaket", buka=.18, dalam=(.93, .92, .90), bawahan=(.18, .23, .33), lipat_bawah=1, sepatu_w=(.44, .31, .24), kacamata=(.28, .19, .14), gitar="akustik", jam=(.35, .22, .16), benih=35),
}


def bangun(p):
    t, S, T, K = p.t, p.s, p.T, p.K; p.kepala(); L = p.L
    if t.get("hijab"): p.hijab(t["hijab"])
    elif t["rambut"]: p.rambut(t["rambut"], tutup=.072 if t.get("helm") or t.get("topi") else 0)
    if t.get("dalam"):  # kaus di balik kemeja atau jaket terbuka
        k = Kisi((-.13 * S, p.tengah - .2 * S, T["Hips"][2]), (.13 * S, p.tengah + .05 * S, T["Neck"][2] + .02 * S), .0055 * S); b = p.jarak_badan(k, 2.); rr = norma(k.x, k.y - T["Neck"][1] - .008 * S); d = np.maximum(b - .0075 * S, np.maximum(np.abs(k.x) - .12 * S, k.y - p.tengah)); d = np.maximum(d, k.z - T["Neck"][2] + .012 * S - (k.y - T["Neck"][1]) * .4); p.pasang(jala(k, d, "dalam", t["dalam"], .85, segitiga=1500))
    p.atasan(t["atas"]); k = p.ka; n = T["Neck"]; bahu = T["LeftArm"]; zp = p.zp; yc = p.tengah; ax = np.abs(k.x); dep = k.y - yc
    p.bawahan(t["bawahan"]); p.sepatu(t.get("sepatu_w", HITAM), t.get("sol", (.93, .92, .89))); p.kulit_badan(); lk = t.get("warna_kerah", t["atas"]); zk = n[2] - .035 * S
    if t.get("jaket") or t.get("kerah") == "jaket":  # bukaan depan memanjang
        pass
    if t.get("kerah") == "kemeja":  # lajur kancing
        p.tempel_dada(.0022, np.maximum(np.maximum(ax - .0135 * S, dep), np.maximum(k.z - zk + t.get("buka", .045) * S, (zp if t["masuk"] else T["Hips"][2] - .03 * S) - k.z)), "atasan", t["atas"], segitiga=700)
        if not t.get("dasi"):
            z = zk - t.get("buka", .045) * S - .02 * S; c = []
            while z > zp + .02 * S: c.append(z); z -= .07 * S
            a = np.min([norma(k.x, k.z - q) for q in c], 0) - .0062 * S; p.tempel_dada(.0055, np.maximum(a, dep), "kancing", np.array(t["atas"]) * .72, .4, 300)
    for i in range(t.get("saku", 0)):
        x0 = (1 - 2 * i) * .072 * S; z0 = bahu[2] - .085 * S; ko = np.maximum(np.abs(k.x - x0) - .036 * S, np.abs(k.z - z0) - .040 * S); p.tempel_dada(.0028, np.maximum(ko, dep), "atasan", t["atas"], segitiga=600)
        if t.get("lencana"): p.tempel_dada(.0056, np.maximum(np.maximum(np.abs(k.x - x0) - .039 * S, np.abs(k.z - z0 - .034 * S) - .012 * S - .010 * S * np.clip(1 - np.abs(k.x - x0) / (.036 * S), 0, 1)), dep), "atasan", t["atas"], segitiga=400); p.tempel_dada(.0085, np.maximum(norma(k.x - x0, k.z - z0 - .022 * S) - .006 * S, dep), "logam", (.85, .70, .35), .3, 200, .9)
    if t.get("lencana"): p.tempel_dada(.006, np.maximum(np.abs(ax - bahu[0] * .78) - .034 * S, np.maximum(np.abs(k.y - bahu[1]) - .021 * S, bahu[2] - .02 * S - k.z)), "atasan", t["atas"], segitiga=600)
    if t.get("dasi"):
        ujung = zp + .015 * S; h = np.clip((zk - k.z) / (zk - ujung), 0, 1); lb = np.interp(h, [0, .06, .10, .80, 1.], np.array([.019, .015, .013, .027, .0]) * S); p.tempel_dada(.0075, np.maximum(np.maximum(ax - lb, dep), np.maximum(k.z - zk - .012 * S, ujung - k.z)), "dasi", t["dasi"], .6, 900); p.tempel_dada(.014, np.maximum(ax - .0165 * S + (zk - k.z) * .15, np.maximum(np.abs(k.z - zk + .001) - .017 * S, dep)), "dasi", t["dasi"], .6, 500)
    if t.get("warna_lengan"): p.tempel_dada(.0025, np.maximum(.012 * S - p.tl, np.maximum(p.rl - .10 * S, bahu[0] * .90 - ax + np.clip(bahu[2] - .05 * S - k.z, 0, 1) * .55)), "lengan", t["warna_lengan"], segitiga=5000)
    if t.get("garis"): p.tempel_dada(.0016, (np.abs((k.z / (.052 * S)) % 1 - .5) - .24) * .052 * S, "garis", t["garis"], segitiga=9000)
    if t.get("garis_jaket"):
        p.tempel_dada(.0055, np.maximum(np.abs(p.tl - p.l1 * .80) - .017 * S, np.maximum(p.rl - .10 * S, bahu[0] * 1.1 - ax)), "pantul", (.80, .82, .84), .35, 900); p.tempel_dada(.004, np.maximum(ax - .0045 * S, dep), "ritsleting", (.08, .08, .09), .4, 300)
        q = np.abs(ax - .135 * S + (k.z - bahu[2]) * -.35 + .05 * S) - .008 * S; p.tempel_dada(.0035, np.maximum(q, np.maximum(dep, np.maximum(bahu[2] - .09 * S - k.z, k.z - bahu[2] - .06 * S))), "pantul", (.80, .82, .84), .35, 600); p.tempel_dada(.0062, np.abs(k.z - T["Hips"][2] - .0 * S) - .021 * S, "karet", HITAM, .9, 1500)
    if t.get("rompi"):
        w = t["rompi"]; hem = T["Hips"][2] - .005 * S; v = np.clip((k.z - (bahu[2] - .12 * S)) / (.16 * S), 0, 1) * .052 * S + .003 * S; R = np.maximum(np.maximum(ax - bahu[0] * .80 - .012 * S - np.clip(bahu[2] - .13 * S - k.z, 0, 1) * 3, np.maximum(hem - k.z, ax - bahu[0] * 1.0)), np.maximum(np.where(dep < 0, v - ax, -1), np.where(k.z > bahu[2] - .02 * S, norma(k.x, k.y - n[1] - .01 * S) * -1 + .075 * S, -1))); p.tempel_dada(.0085, R, "rompi", w, .75, 3500)
        for z in (zp - .035 * S, zp + .085 * S): p.tempel_dada(.0112, np.maximum(R + .002, np.abs(k.z - z) - .019 * S), "pantul", (.80, .81, .82), .35, 1100)
        p.tempel_dada(.0112, np.maximum(R + .002, np.maximum(np.abs(ax - .092 * S) - .016 * S, zp + .1 * S - k.z)), "pantul", (.80, .81, .82), .35, 900)
    if t.get("celemek"): celemek(p, t["celemek"])
    if t.get("gaun"):  # tunik anak: rok pendek mengembang dengan rimpel
        q = p.kb; h = np.clip((zp + .05 * S - q.z) / (.27 * S), 0, 1); f = np.arctan2(q.x, -(q.y - yc)); r = norma(q.x / ((.118 + .085 * h) * S), (q.y - yc) / ((.098 + .080 * h) * S)); d = (r - 1) * .1 * S + (.004 + .006 * (h > .86)) * S * np.sin(f * (9 + 13 * (h > .86))) * halus(h, .1, .8) - .006 * S * (h > .86); d = np.maximum(d, np.maximum(q.z - zp - .015 * S, zp - .22 * S - q.z)); d = potong(d, np.maximum((r - 1) * .1 * S + .012 * S, q.z - zp + .18 * S), .003); o = jala(q, d, "atasan", t["atas"], .85, segitiga=4500); p.pasang(o, p.campur(titik_dari(o), "Hips", np.full(len(o.data.vertices), .75)))
    if t.get("gambar_dada"):  # dino buatan sendiri
        z0 = bahu[2] - .13 * S; B = lambda x, z, a, b: np.sqrt(((k.x - x * S) / a) ** 2 + ((k.z - z0 - z * S) / b) ** 2) * min(a, b) - min(a, b); d = np.min([B(0, -.01, .030 * S, .038 * S), B(-.016, .042, .026 * S, .019 * S), B(.030, -.035, .030 * S, .011 * S), B(-.012, -.05, .010 * S, .014 * S), B(.012, -.05, .010 * S, .014 * S)], 0); p.tempel_dada(.0016, np.maximum(d, dep), "gambar", (.35, .62, .22), segitiga=900); p.tempel_dada(.0026, np.maximum(B(-.006, -.014, .015 * S, .024 * S), dep), "gambar2", (.93, .85, .42), segitiga=400); p.tempel_dada(.0028, np.maximum(B(-.022, .049, .0045 * S, .0055 * S), dep), "gambar3", (.05, .05, .05), segitiga=200)
    if t.get("ransel"): ransel(p, t["ransel"])
    if t.get("tali_dada"): tali(p, t["tali_dada"], 1)
    if t.get("tas_samping"): tali(p, t["tas_samping"], -1 if t["g"] else 1, lurus=1); tas(p, t["tas_samping"])
    if t.get("kartu"): kartu(p)
    if t.get("kacamata"): kacamata(p, t["kacamata"], t["rambut"] == "ikal")
    if t.get("helm"): helm(p, t["helm"])
    if t.get("topi"): topi(p, t["topi"], t.get("topi_balik"))
    if t.get("jam"): jam(p, t["jam"])
    if t.get("bunga"):
        c = np.array([.088, -.055, .068]); q = Kisi(L(*(c - .03)), L(*(c + .03)), .0016); d = np.min([q.bola(L(c[0] + .003, c[1] + math.cos(a) * .011, c[2] + math.sin(a) * .011), np.array([.006, .0085, .0085]) * K) for a in np.arange(5) * 1.2566], 0); p.pasang(jala(q, d, "bunga", (.95, .52, .66), .7, segitiga=700), "Head"); p.pasang(jala(q, q.bola(L(c[0] + .008, c[1], c[2]), .0055 * K), "bunga2", (.95, .80, .25), .6, segitiga=200), "Head")
    if t.get("kargo") : kargo(p)
    if t.get("helm_tangan"):
        c = T["RightHand"] + np.array([-.02, -.055, -.13]) * S; q = Kisi(c - .17 * S, c + .17 * S, .005 * S); B = lambda o, r: q.bola(c + np.array(o) * S, np.array(r) * S); d = gabung(B((0, 0, .02), (.122, .138, .118)), B((0, -.045, -.05), (.090, .088, .058)), .05 * S); lubang = np.maximum(norma((q.y - c[1] + .13 * S) / 1.2, (q.z - c[2] - .012 * S)) - .056 * S, q.y - c[1] + .02 * S); d = potong(d, B((0, .01, -.10), (.082, .095, .075)), .01 * S); p.pasang(jala(q, potong(d, lubang, .006 * S), "helm_ojol", (.12, .12, .14), .25, segitiga=2600), "RightHand"); p.pasang(jala(q, np.maximum(d + .004 * S, lubang - .006 * S), "visor", (.10, .12, .16), .06, .2, 900), "RightHand")
    if t.get("stik"):
        a, b = T["RightHand"], T["RightFingerBase"]; g = a + (b - a) * 1.0 + np.array([0, -.012, -.022]) * S
        for s_ in (-.12, .12): u = np.array([s_ * .5, -1, s_]); u /= np.linalg.norm(u); p.jala_ruas([np.array([g - u * .12 * S, g + u * .27 * S])], .0068 * S, "stik", (.80, .64, .42), .5, "RightHand", .003, segitiga=400)
    if t.get("gitar"):
        n0 = len(p.benda); import bpy; lama = set(bpy.data.objects); sk = np.array(p.rig.data.bones["Spine1"].head_local); import manusia as M; M.gitar(p.h, p.rig, t["gitar"] == "bas"); [p.daftar_jadi(o) for o in bpy.data.objects if o not in lama and not o.name.startswith("tali")]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o not in lama and o.name.startswith("tali")]; tali(p, (.40, .20, .13), 1)


def tali(p, w, sisi, lurus=0):
    """Tali selempang: irisan bidang miring dengan permukaan baju."""
    S, k, b, zp = p.s, p.ka, p.T["LeftArm"], p.zp; ax = np.abs(k.x); a = np.array([sisi * b[0] * .62, b[2] + .03 * S]); c = np.array([-sisi * .155 * S if not lurus else sisi * .16 * S, zp - .02 * S]); u = c - a; l = np.linalg.norm(u); u /= l; q = np.abs((k.x - a[0]) * u[1] - (k.z - a[1]) * u[0]) - .0175 * S; p.tempel_dada(.0095 if not p.t.get("rompi") else .015, np.maximum(q, np.maximum((zp - .05 * S if lurus else p.t.get("hem", p.T["Hips"][2] - .02 * S)) - k.z, ax - b[0] * .98)), "tali", w, .7, 1300)


def tas(p, w):
    S, T = p.s, p.T; sisi = -1 if p.t["g"] else 1; c = np.array([sisi * .232 * S, p.tengah + .01, T["Hips"][2] - .01 * S]); u = np.array([.030, .125, .105] if p.t["g"] else [.036, .095, .085]) * S; k = Kisi(c - u - .02, c + u + (.02, .02, .12 * S), .0045 * S); d = k.balok(c, u, .022 * S); d = gabung(d, k.balok(c + (sisi * .010 * S, 0, .035 * S), u * (1, 1.02, .62), .02 * S), .004 * S)
    for y in (-1, 1): d = gabung(d, k.ruas(c + (0, y * u[1] * .8, u[2] * .9), c + (-sisi * .02 * S, y * .02 * S, u[2] + .10 * S), .007 * S), .006 * S)
    p.pasang(jala(k, d, "tas", w, .55, segitiga=1800), "Hips"); p.pasang(jala(k, k.balok(c + (sisi * u[0] * 1.28, 0, .0), np.array([.006, .012, .016]) * S, .003), "logam", (.8, .72, .5), .3, .85, 150), "Hips")


def ransel(p, w):
    S, T, k = p.s, p.T, p.ka; bahu = T["LeftArm"]; zt = bahu[2] + .01 * S; b = 1.12 if p.t["u"] < .25 else 1.; tinggi = .175 * S * b; punggung = max(p.co[sorted(p.badan)][np.abs(p.co[sorted(p.badan)][:, 2] - T["Spine1"][2]) < .05 * S][:, 1]); c = np.array([0, punggung + .085 * S, zt - tinggi])
    q = Kisi(c - np.array([.19, .13, .24]) * S * b, c + np.array([.19, .12, .24]) * S * b, .0058 * S); d = q.balok(c, np.array([.130 * b * S, .068 * S, tinggi]), .055 * S); d = gabung(d, q.balok(c + np.array([0, .062, -.055]) * S * b, np.array([.098 * b * S, .034 * S, .085 * S * b]), .028 * S), .008 * S); d = d + .0022 * S * np.exp(-((q.y - c[1] - .012 * S) / (.004 * S)) ** 2) - .003 * S * q.derau(.12 * S, 4)
    for x in (-1, 1): d = gabung(d, q.balok(c + np.array([x * .130 * b, 0, -.075]) * S, np.array([.018, .045, .07]) * S, .016 * S), .008 * S)
    p.pasang(jala(q, d, "ransel", w, .8, segitiga=4200), "Spine1"); rt = [c + np.array([math.cos(a) * .066 * b, .099, .028 + math.sin(a) * .012]) * S for a in np.linspace(0, math.pi, 7)]; p.jala_ruas([np.array(rt)], .003 * S, "ritsleting", np.array(w) * .45, .4, "Spine1", .0024)
    ax = np.abs(k.x); g = np.abs(ax - .083 * S * b - np.clip(bahu[2] - .06 * S - k.z, 0, 1) * .28) - .0165 * S; p.tempel_dada(.0115, np.maximum(g, np.maximum(bahu[2] - .245 * S * b - k.z, p.tl - .06 * S)), "ransel", w, .8, 2200)


def celemek(p, w):
    S, T, k, q = p.s, p.T, p.ka, p.kb; zp, yc, b = p.zp, p.tengah, T["LeftArm"]; dep = k.y - yc; ax = np.abs(k.x); dada = b[2] - .075 * S
    lb = .085 * S + np.clip(dada - k.z, 0, 1) * .30; p.tempel_dada(.008, np.maximum(np.maximum(ax - lb, k.y - yc - .02 * S), np.maximum(k.z - dada, zp - .01 * S - k.z)), "celemek", w, .85, 2200); p.tempel_dada(.007, np.maximum(np.abs(ax - .070 * S) - .010 * S, np.maximum(dada - .012 * S - k.z, p.tl - .0)), "celemek", w, .85, 900)
    h = np.clip((zp + .012 * S - q.z) / (.37 * S), 0, 1); f = np.arctan2(q.x, -(q.y - yc)); rx, ry = (.150 + .060 * h) * S * 1.06, (.128 + .062 * h) * S * 1.06; r = norma(q.x / rx, (q.y - yc) / ry); d = np.abs((r - 1) * ry + .0055 * S * np.sin(f * 6 + 2 * q.derau(.2, 5)) * h) - .0042 * S; d = np.maximum(d, np.maximum(np.maximum(q.z - zp - .012 * S, zp - .36 * S - q.z), (q.y - yc) - .065 * S)); o = jala(q, d, "celemek", w, .85, segitiga=4200); pt = titik_dari(o); hh = halus(T["LeftUpLeg"][2] - pt[:, 2], 0, .2 * S) * .7; ki = halus(pt[:, 0], -.1 * S, .1 * S); W = np.zeros((len(pt), len(p.tulang)))
    for n, v in (("Hips", 1 - hh), ("LeftUpLeg", hh * ki), ("RightUpLeg", hh * (1 - ki))): W[:, p.tulang.index(n)] = v
    p.pasang(o, W); sk = np.maximum(np.maximum(np.abs(q.x) - .095 * S, np.abs(q.z - zp + .155 * S) - .055 * S), np.maximum(np.abs((r - 1) * ry + .0055 * S * np.sin(f * 6 + 2 * q.derau(.2, 5)) * h - .004 * S) - .0045 * S, q.y - yc)); o = jala(q, sk, "celemek", np.array(w), .85, segitiga=700); pt = titik_dari(o); p.pasang(o, p.campur(pt, "Hips", np.full(len(pt), .8)))
    y0 = yc - .152 * S; ik = [np.array([(a * .0, y0, zp - .005 * S), (x * .03 * S, y0 - .014 * S, zp + .012 * S), (x * .052 * S, y0 - .006 * S, zp + .002 * S), (x * .03 * S, y0 - .012 * S, zp - .013 * S), (0, y0, zp - .005 * S)]) for a, x in ((1, 1), (1, -1))] + [np.array([(0, y0, zp - .005 * S), (x * .02 * S, y0 - .012 * S, zp - .05 * S), (x * .026 * S, y0 - .013 * S, zp - .085 * S)]) for x in (-1, 1)]; p.jala_ruas(ik, .0065 * S, "celemek", w, .85, "Hips", .003, segitiga=1500, k_=.004)
    o = jala(q, np.maximum(np.abs((r - 1) * ry - .003 * S) - .006 * S, np.maximum(np.abs(q.z - zp - .002 * S) - .011 * S, -9)), "celemek", np.array(w), .85, segitiga=1400); p.pasang(o, "Hips")


def kartu(p):
    S, k, n = p.s, p.ka, p.T["Neck"]; dep = k.y - p.tengah; ax = np.abs(k.x); z0 = p.T["LeftArm"][2] - .135 * S; t = np.clip((k.z - z0) / (n[2] - .02 * S - z0), 0, 1); p.tempel_dada(.0055, np.maximum(np.abs(ax - t * .055 * S) - .0055 * S, np.maximum(dep, np.maximum(z0 - k.z, k.z - n[2] - .02 * S))), "tali_kartu", (.12, .20, .45), .6, 900)
    p.tempel_dada(.0085, np.maximum(np.maximum(ax - .029 * S, np.abs(k.z - z0 + .036 * S) - .040 * S), dep), "kartu", (.55, .56, .60), .35, 400); p.tempel_dada(.0098, np.maximum(np.maximum(ax - .023 * S, np.abs(k.z - z0 + .038 * S) - .031 * S), dep), "kartu2", (.93, .94, .95), .4, 400)


def kacamata(p, w, besar=0):
    K, L = p.K, p.L; g = []; y = -.0585 - p.Rm - .0075
    for c in p.mata_p:
        s = np.sign(c[0]); f = np.linspace(0, 2 * math.pi, 29); a, b = (.0315, .0265) if not besar else (.0325, .0275); sx, sz = np.sign(np.cos(f)) * np.abs(np.cos(f)) ** .72 * a, np.sign(np.sin(f)) * np.abs(np.sin(f)) ** .72 * b - .002; g.append(np.array([L(c[0] + s * .0010 + x, y + .16 * max(abs(c[0] + x) - .04, 0), z + c[2] - (.003 * abs(x) / a if besar else 0)) for x, z in zip(sx, sz)])); g.append(np.array([L(s * .0685, y + .005, .004), L(s * .080, -.055, .006), L(s * .0965, .010, .008), L(s * .094, .030, -.008)]))
    g.append(np.array([L(x, y - .001, .004 + .003 * (1 - (x / .006) ** 2)) for x in (-.006, 0, .006)])); g += [np.array([L(-.012, y, .017), L(.012, y, .017)])] if besar else []; p.jala_ruas(g, .0023 * K, "bingkai", w, .25, "Head", .0016, segitiga=2600, k_=.001)
    if not p.t.get("kaca_gelap"): return
    for c in p.mata_p:  # lensa hitam mengisi bingkai
        s = np.sign(c[0]); xm = c[0] + s * .0010; k = Kisi(L(xm - .037, y - .006, c[2] - .034), L(xm + .037, y + .012, c[2] + .034), .0016); x, yl, z = [(v - o) / K for v, o in zip((k.x, k.y, k.z), p.O)]
        bentuk = ((np.abs(x - xm) / .0315) ** 2.8 + (np.abs(z - c[2] + .002) / .0265) ** 2.8) ** (1 / 2.8); d = np.maximum((bentuk - 1) * .026, np.abs(yl - y - .16 * np.maximum(np.abs(x) - .04, 0)) - .0016)
        p.pasang(jala(k, d * K, "lensa", w, .12, segitiga=500), "Head")


def helm(p, w):
    K, L = p.K, p.L; k = Kisi(L(-.15, -.19, .02), L(.15, .16, .20), .0032); B = lambda c, r: k.bola(L(*c), np.array(r) * K); z0 = L(0, 0, .068)[2]; miring = (k.y - p.O[1]) * .10; d = B((0, .012, .052), (.115, .130, .112)); d = gabung(d, np.maximum(np.maximum(np.abs(k.x) - .011 * K, B((0, .012, .052), (.123, .138, .120))), k.y - p.O[1] - .10 * K), .008 * K)
    for x in (-1, 1): d = gabung(d, np.maximum(np.abs(np.abs(k.x) - .042 * K) - .006 * K, B((0, .012, .052), (.1195, .134, .1165))), .006 * K)
    d = np.maximum(d, z0 - k.z + miring); r = norma((k.x) / 1.0, (k.y - p.O[1] + .006 * K) / 1.15); tepi = np.maximum(np.abs(k.z - z0 - miring + np.clip(-(k.y - p.O[1]) - .09 * K, 0, 1) * .25) - .0042 * K, r - (.1235 * K + np.where(k.y < p.O[1] - .05 * K, .028 * K * halus(-(k.y - p.O[1]) / K, .05, .14), 0))); d = gabung(d, tepi, .008 * K); d = potong(d, B((0, .012, .048), (.108, .122, .104)), .003); p.pasang(jala(k, d, "helm", w, .3, segitiga=4500), "Head")


def topi(p, w, balik=0):
    K, L = p.K, p.L; a = 1 if balik else -1; k = Kisi(L(-.14, -.21, .02), L(.14, .22, .18), .0031); B = lambda c, r: k.bola(L(*c), np.array(r) * K); z0 = L(0, 0, .068)[2]; d = B((0, .014, .050), (.1115, .125, .098)); f = np.arctan2(k.x, k.y - p.O[1] - .014 * K); d = d + .0016 * K * np.exp(-(((f / 1.0472 + .5) % 1 - .5) / .025) ** 2); d = np.maximum(d, z0 - k.z); d = potong(d, B((0, .014, .044), (.1065, .119, .092)), .003); d = gabung(d, np.maximum(np.maximum(B((0, .014, .050), (.1145, .128, .1)), -B((0, .014, .044), (.1065, .119, .092))), np.abs(k.z - z0 - .010 * K) - .010 * K), .002)
    q = np.abs(k.x) / (.080 * K); y = a * (k.y - p.O[1] - .014 * K); lidah = np.maximum(norma(k.x / (.084 * K), (y - .098 * K) / (.082 * K)) * .08 * K - .08 * K, -(y - .080 * K)); d = gabung(d, np.maximum(np.abs(k.z - z0 - .008 * K + .020 * K * q ** 2 + np.clip(y - .10 * K, 0, 1) * .28) - .0036 * K, lidah), .004 * K); d = gabung(d, B((0, .014, .148), (.008, .008, .005)), .003); p.pasang(jala(k, d, "topi", w, .85, segitiga=4200), "Head")


def jam(p, w):
    S, T = p.s, p.T; a, b = T["LeftForeArm"], T["LeftHand"]; u = (b - a) / np.linalg.norm(b - a); c = b - u * .022 * S; k = Kisi(c - .06 * S, c + .06 * S, .0024); bd = p.jarak_badan(k, 1.); s_ = (k.x - c[0]) * u[0] + (k.y - c[1]) * u[1] + (k.z - c[2]) * u[2]; p.pasang(jala(k, np.maximum(bd - .0042 * S, np.abs(s_) - .009 * S), "jam", w, .5, segitiga=600)); n = np.array([.75, .25, .6]); n -= u * (n @ u); n /= np.linalg.norm(n); i = min(range(40), key=lambda i: abs(k.baca(bd, c + n * i * .001)[0] - .003)); m = c + n * i * .001; q = (k.x - m[0]) * n[0] + (k.y - m[1]) * n[1] + (k.z - m[2]) * n[2]; r = norma(norma(k.x - m[0], k.y - m[1], k.z - m[2])); r = np.sqrt(np.maximum(r * r - q * q, 0)); p.pasang(jala(k, np.maximum(r - .0155 * S, np.abs(q) - .0055 * S), "logam", (.62, .60, .58), .3, .85, 300)); p.pasang(jala(k, np.maximum(r - .0125 * S, np.abs(q - .003 * S) - .0036 * S), "muka_jam", (.9, .9, .88), .2, segitiga=200))


def kargo(p):
    S, T, k = p.s, p.T, p.kb; U, L = T["LeftUpLeg"], T["LeftLeg"]; z0 = (L[2] + .12 * S) if p.t["bawah"] == "pendek" else (U[2] * .42 + L[2] * .58); c = np.abs(k.y - p.tengah + .005); lu = np.abs(k.x) - (U[0] + .035 * S)
    p.tempel_dada(.0085, np.maximum(np.maximum(c - .050 * S, np.abs(k.z - z0) - .062 * S), -lu), "bawahan", p.t["bawahan"], .85, 900, dasar=p.d_bawah); p.tempel_dada(.0125, np.maximum(np.maximum(c - .054 * S, np.abs(k.z - z0 - .052 * S) - .020 * S), -lu), "bawahan", p.t["bawahan"], .85, 600, dasar=p.d_bawah)
