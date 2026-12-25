// Menggambar corak bus, rambu, seng, dan ikon dari kode. Jalankan: node alat/gambar.mjs
import { createRequire } from 'module';
import { readFileSync, writeFileSync } from 'fs';
import { dirname, join } from 'path';
import { fileURLToPath } from 'url';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const AKAR = join(dirname(fileURLToPath(import.meta.url)), '..');
let benih = 7;
const acak = (a = 0, b = 1) => { benih = (benih * 16807) % 2147483647; return a + (b - a) * (benih / 2147483647); };
const ulang = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('');
const kotak = (x, y, w, h, c, r = 0, t = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${c}" ${t}/>`;
const garis = (d, c, w = 1, t = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${t}/>`;
const isi = (d, c, t = '') => `<path d="${d}" fill="${c}" ${t}/>`;
const bulat = (x, y, r, c, t = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${t}/>`;
const lonjong = (x, y, a, b, c, t = '') => `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${c}" ${t}/>`;
const teks = (x, y, s, isi, c, t = '') => `<text x="${x}" y="${y}" font-size="${s}" fill="${c}" text-anchor="middle" font-weight="800" ${t}>${isi}</text>`;

const DEFS = `<defs>
<linearGradient id="bayangAtas" x2="0" y2="1"><stop stop-color="#000" stop-opacity=".45"/><stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>
<linearGradient id="terang" x2="0" y2="1"><stop stop-color="#fff" stop-opacity=".18"/><stop offset="1" stop-color="#000" stop-opacity=".16"/></linearGradient>
<linearGradient id="samping"><stop stop-color="#fff" stop-opacity=".22"/><stop offset=".55" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".28"/></linearGradient>
<linearGradient id="kaca" x1="0" x2="1" y2="1"><stop stop-color="#9fc3cf"/><stop offset=".5" stop-color="#5d8796"/><stop offset="1" stop-color="#35525f"/></linearGradient>
<radialGradient id="lampu"><stop stop-color="#ffd58a" stop-opacity=".95"/><stop offset=".35" stop-color="#ffb14d" stop-opacity=".42"/><stop offset="1" stop-color="#ff8a1f" stop-opacity="0"/></radialGradient>
<radialGradient id="lampuPutih"><stop stop-color="#e9f4ff" stop-opacity=".8"/><stop offset="1" stop-color="#9cc8ff" stop-opacity="0"/></radialGradient>
<linearGradient id="langit" x2="0" y2="1"><stop stop-color="#a9c6d4"/><stop offset="1" stop-color="#dcd8c8"/></linearGradient>
<linearGradient id="kacaBus" x2=".4" y2="1"><stop stop-color="#5f7a87"/><stop offset=".5" stop-color="#32424b"/><stop offset="1" stop-color="#222c32"/></linearGradient>
<filter id="kasar" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".75" numOctaves="3" seed="3"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -1.6 1.05"/><feComposite in2="SourceGraphic" operator="in"/></filter>
<filter id="noda" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="4" seed="9"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -1.1 .62"/><feComposite in2="SourceGraphic" operator="in"/></filter>
<filter id="lembut"><feGaussianBlur stdDeviation="5"/></filter>
<pattern id="paving" width="28" height="14" patternUnits="userSpaceOnUse"><rect width="28" height="14" fill="#a49d93"/><path d="M0 0H28M0 7H28M0 0V7M14 7V14" stroke="#7f786f" stroke-width="1"/><path d="M1 1.4H27M1 8.4H27" stroke="#bdb6aa" stroke-width=".6"/></pattern>
<pattern id="pemandu" width="12" height="12" patternUnits="userSpaceOnUse"><rect width="12" height="12" fill="#d9a62e"/><path d="M0 3H12M0 9H12" stroke="#f3cb62" stroke-width="2"/><path d="M0 0V12" stroke="#a67c1c" stroke-width=".8"/></pattern>
<pattern id="rolling" width="10" height="7" patternUnits="userSpaceOnUse"><rect width="10" height="7" fill="#8c979c"/><rect width="10" height="2" fill="#b1babd"/><rect y="6" width="10" height="1" fill="#5d676b"/></pattern>
</defs>`;

// ---------- Bus 12 m ----------
// Satu lembar per bus: sisi kanan, sisi kiri, depan, belakang. 1 m = 40 px. Corak dan letak pintu dari foto armada.
const BUS = {
  sag_biru: { c: '#1f5fe0', c2: '#5cc0f4', badan: '#f6f8fa', listrik: 1, tinggi: 1, kode: 'BMP-240300', muka: 'warna' },
  byd: { c: '#e4391d', c2: '#f7a13c', badan: '#f8f7f5', listrik: 1, kode: 'MYS-22300', muka: 'hitam' },
  sag_merah: { c: '#e02a26', c2: '#f58a3c', badan: '#f8f7f5', listrik: 1, kode: 'BMP-230300', muka: 'warna' },
  diesel: { c: '#1d5a9c', c2: '#1d5a9c', badan: '#ece6d8', listrik: 0, tinggi: 1, kode: 'MYS-17300', muka: 'warna' } };
function busLembar(j) {
  const t = BUS[j], H = 112, B0 = 63;
  // Bus lantai tinggi: pintu sisi halte berhenti di lantai bus, 1 m di atas aspal.
  const kacaPintu = (x, w, h = 100) => `<svg x="0" y="0" width="480" height="${8 + h}">` + kotak(x - 2, 8, w + 4, 100, '#101316', 2) + ulang(2, k => kotak(x + 2 + k * w / 2, 13, w / 2 - 4, 90, '#33444c', 1) + garis(`M${x + 5 + k * w / 2} 92l${w / 2 - 10} -26`, '#e6c21c', 2.4)) + garis(`M${x + w / 2} 10V106`, '#050607', 2) + kotak(x - 2, 5 + h, w + 4, 3, '#101316') + '</svg>';
  const sisi = kanan => { // digambar menghadap kanan, dicerminkan untuk sisi kiri
    const X = v => kanan ? v : 480 - v;
    let o = kotak(0, 0, 480, H, t.badan) + kotak(0, 0, 480, 7, t.listrik ? '#f7f8f8' : t.c);
    o += kotak(0, 7, 480, B0 - 7, '#12161a') + ulang(8, i => kotak(6 + i * 59, 11, 55, B0 - 17, 'url(#kacaBus)', 3)) + ulang(8, i => garis(`M${8 + i * 59} 24h51`, '#0b0d0f', 1.6)) + ulang(14, i => kotak(14 + i * 33, 40, 13, 16, '#27333a', 3, 'opacity=".8"'));
    if (t.listrik) {
      o += isi(`M0 0H26L0 0Z`, t.c) + kotak(0, 0, 60, 7, t.c) + kotak(0, 7, 5, 60, t.c) + isi(`M0 ${B0}H112L136 87L112 ${H}H0Z`, t.c) + ulang(2, k => garis(`M${124 + k * 13} ${B0}l24 24l-24 26`, k ? t.c : t.c2, 6));
      o += [0, 1, 2].map(k => garis(`M${88 + k * 11} 0L${148 + k * 2} ${B0 - 4}L${212 - k * 11} 0`, k === 1 ? t.c : t.c2, 4.6)).join('');
      // tanda tap di buritan
      o += bulat(28, 88, 13, 'none', 'stroke="#fff" stroke-width="6"') + garis('M26 76Q28 58 20 46', '#fff', 8) + garis('M38 78L48 68', '#fff', 6);
      o += isi(`M394 ${B0}H480V${H}H440Z`, t.c) + kotak(418, 0, 62, 7, t.c) + isi(`M470 7H480V${B0}H470Z`, t.c);
    } else o += isi(`M388 0H480V${H}H452L398 ${B0}Z`, t.c) + kotak(400, 9, 68, B0 - 12, '#12161a', 3) + kotak(404, 12, 60, B0 - 20, 'url(#kacaBus)', 3) + kotak(0, 0, 480, 7, t.c) + isi(`M0 ${B0}H40L14 ${H}H0Z`, t.c) + kotak(60, H - 13, 330, 3, '#c9c2b2');
    const hp = t.tinggi ? 76 : 100; o += kacaPintu(50, 32, hp) + kacaPintu(214, 50, hp) + (kanan ? '' : kacaPintu(434, 34));
    o += garis(`M150 ${B0}V${H - 4}M205 ${B0}V${H - 4}M300 ${B0}V${H - 4}M378 ${B0}V${H - 4}`, '#b9bdc0', 1) + kotak(160, 84, 24, 14, 'none', 1, 'stroke="#c4c8ca" stroke-width="1"') + ulang(6, i => kotak(130 + i * 60, 104, 5, 3, '#e8861c'));
    for (const x of [98, 346]) o += isi(`M${x - 23} ${H}A23 23 0 0 1 ${x + 23} ${H}Z`, '#0c0d0e');
    o = `<g transform="${kanan ? '' : 'translate(480 0) scale(-1 1)'}">${o}</g>`;
    if (t.listrik) { const bx = X(330); o += `<g transform="translate(${bx} 0)">` + kotak(-20, 14, 38, 15, 'none', 2, 'stroke="#fff" stroke-width="2"') + kotak(18, 18, 4, 7, '#fff') + ulang(4, i => kotak(-17 + i * 9, 17, 6, 9, '#fff')) + isi('M2 12L-5 23H1L-3 32L7 20H1L6 12Z', '#fff', 'stroke="#12161a" stroke-width="1"') + '</g>' + teks(bx, 52, 17, 'ELECTRIC BUS', '#fff'); }
    return o;
  };
  const depan = () => {
    let o = kotak(0, 0, 100, H, t.c) + kotak(3, 6, 94, 70, '#0e1114', 6) + kotak(6, 25, 88, 46, 'url(#kacaBus)', 5) + kotak(18, 9, 64, 12, '#050505', 1) + teks(50, 18.4, 9, '13 TGL MAMPANG', '#ff8a1c') + bulat(9, 13, 2, '#ff9d2e') + bulat(91, 13, 2, '#ff9d2e');
    if (t.listrik) o += teks(50, 34, 10, 'Bus Listrik', '#fff');
    if (t.muka === 'hitam') o += isi('M3 70H97V80L84 96H16L3 80Z', '#0e1114') + garis('M26 84H74', '#c9ced1', 2) + teks(50, 80, 6.5, t.kode, '#fff') + ulang(2, k => `<g transform="translate(${k ? 100 : 0} 0) scale(${k ? -1 : 1} 1)">` + isi('M4 84L16 98H4Z', '#dfe6ea') + bulat(8, 92, 3, '#fff') + '</g>');
    else o += teks(24, 84, 6.5, t.kode, '#fff') + garis('M4 86Q50 94 96 86', '#000', 1.4, 'opacity=".25"') + kotak(28, 91, 44, 3, '#dfe3e5', 1) + ulang(2, k => ulang(2, i => bulat((k ? 90 : 10) + (k ? -1 : 1) * i * 8, 93, 3.2, '#f4f7f8', 'stroke="#8c979c" stroke-width="1"')) + bulat(k ? 93 : 7, 103, 2.4, '#f4f7f8')) + isi('M0 96L24 102H76L100 96V112H0Z', '#000', 'opacity=".12"');
    return o + kotak(37, 101, 26, 8, '#f0b81c', 1) + teks(50, 107.4, 6, 'B 7000 MH', '#1a1a1a');
  };
  const belakang = () => kotak(0, 0, 100, H, t.listrik ? t.c : t.badan) + kotak(8, 8, 84, 40, '#12161a', 4) + kotak(11, 11, 78, 34, 'url(#kacaBus)', 3) + kotak(30, 12, 40, 9, '#050505') + teks(50, 19, 7, '13', '#ff8a1c') + kotak(16, 58, 68, 26, '#000', 2, 'opacity=".16"') + ulang(6, i => garis(`M20 ${62 + i * 4}H80`, '#000', 1.2, 'opacity=".3"')) + ulang(2, k => kotak(k ? 91 : 3, 54, 6, 26, '#d8261c', 2) + kotak(k ? 91 : 3, 82, 6, 8, '#f0a01c', 1)) + teks(50, 55, 6.5, t.kode, t.listrik ? '#fff' : '#333') + kotak(37, 92, 26, 8, '#f0b81c', 1) + teks(50, 98.4, 6, 'B 7000 MH', '#1a1a1a') + kotak(0, 104, 100, 8, '#1b1d1f');
  const potong = (x, y, w, isi) => `<svg x="${x}" y="${y}" width="${w}" height="${H}" viewBox="0 0 ${w} ${H}">${isi}</svg>`;
  return potong(0, 0, 480, sisi(true)) + potong(0, 114, 480, sisi(false)) + potong(0, 228, 100, depan()) + potong(110, 228, 100, belakang()) + kotak(220, 228, 60, 112, t.listrik ? '#f4f6f7' : t.badan) + kotak(290, 228, 60, 112, t.c);
}
// Bus kecil lantai rendah 7,4 m, susunan lembar sama. Sisi digambar dalam ukuran foto acuan (moncong di kiri), lalu dipaskan ke lembar.
function busKecilLembar() {
  const M = '#ee4023', O = '#f79a1e', G = '#12161a', H = 112;
  const pintu = x => kotak(x - 4, 62, 98, 258, '#0b0d0f', 5) + kotak(x + 6, 76, 78, 232, '#2b363c', 3) + kotak(x + 16, 88, 58, 204, 'url(#kacaBus)', 3) + garis(`M${x + 20} 240L${x + 70} 130M${x + 20} 200L${x + 70} 250`, '#e0b12a', 4, 'opacity=".75"') + kotak(x - 2, 312, 92, 8, '#c9cdcf');
  const sisi = kanan => {
    let o = kotak(80, -20, 860, 360, M) + kotak(200, 150, 366, 180, '#f4f4f2') + isi('M566 150H700L640 222L700 296H630L566 226Z', '#f4f4f2') + isi('M350 -20H600V12H350Z', '#f4f4f2');
    o += kotak(108, 22, 808, 130, G) + ulang(5, i => kotak([196, 412, 566, 656, 834][i], 34, [208, 146, 84, 74, 72][i], 104, 'url(#kacaBus)', 6));
    o += `<g fill="none" stroke-width="13" stroke-linejoin="round"><path d="M392 -12L560 170Q577 186 594 170L760 -12" stroke="${O}"/><path d="M424 -12L564 128Q577 140 590 128L722 -12" stroke="${O}"/><path d="M792 -12L574 224L634 290M826 -12L608 224L668 290" stroke="${M}" stroke-width="17"/></g>`;
    o += garis('M206 240H566M328 236V318M420 230V318M566 226V318', '#c3c6c8', 2.5) + garis('M690 214H915', '#b52a14', 2.5) + pintu(112) + pintu(740);
    for (const x of [262, 672]) o += isi(`M${x - 56} 330A56 60 0 0 1 ${x + 56} 330Z`, '#0c0d0e');
    o += kotak(288, 244, 16, 9, '#f08a1c', 2) + kotak(710, 222, 16, 9, '#f08a1c', 2);
    const cermin = kanan ? 'matrix(-.5783 0 0 .3893 534.9 -6.1)' : 'matrix(.5783 0 0 .3893 -54.9 -6.1)', X = x => kanan ? 534.9 - x * .5783 : x * .5783 - 54.9;
    return `<g transform="${cermin}">${o}</g>` + kotak(X(362) - 27, 41, 54, 9, '#050505') + teks(X(362), 48.4, 7.5, '13 CILEDUG', '#ff5a2a') + kotak(X(868) - 10, 26, 20, 9, 'none', 1, 'stroke="#fff" stroke-width=".8"') + teks(X(868), 33, 6.5, 'BK-05', '#fff');
  };
  const depan = kotak(0, 0, 100, H, M) + kotak(4, 5, 92, 62, G, 7) + kotak(7, 22, 86, 42, 'url(#kacaBus)', 5) + kotak(18, 8, 64, 12, '#050505', 1) + teks(50, 17.4, 9, '13 CILEDUG', '#ff8a1c') + isi('M0 72H100L84 82H16Z', '#f4f4f2') + ulang(2, k => ulang(2, i => bulat((k ? 89 : 11) + (k ? -1 : 1) * i * 10, 90, 4, '#f4f7f8', 'stroke="#8c979c" stroke-width="1"'))) + kotak(32, 87, 36, 7, G, 2) + kotak(0, 102, 100, 10, '#23272a') + kotak(36, 97, 28, 9, '#f0b81c', 1) + teks(50, 104, 6.4, 'B 7000 MH', '#1a1a1a');
  const belakang = kotak(0, 0, 100, H, M) + kotak(10, 8, 80, 42, G, 5) + kotak(13, 11, 74, 36, 'url(#kacaBus)', 4) + kotak(20, 60, 60, 26, '#000', 2, 'opacity=".16"') + ulang(2, k => kotak(k ? 88 : 5, 60, 7, 26, '#8c1410', 2)) + kotak(36, 92, 28, 9, '#f0b81c', 1) + teks(50, 99, 6.4, 'B 7000 MH', '#1a1a1a') + kotak(0, 104, 100, 8, '#23272a');
  const potong = (x, y, w, i) => `<svg x="${x}" y="${y}" width="${w}" height="${H}" viewBox="0 0 ${w} ${H}">${i}</svg>`;
  return potong(0, 0, 480, sisi(true)) + potong(0, 114, 480, sisi(false)) + potong(0, 228, 100, depan) + potong(110, 228, 100, belakang) + kotak(220, 228, 60, 112, M);
}
// ---------- Orang ----------
// Hanya untuk ikon. Tokoh di dunia dan potret dialog memakai model 3D.
const RAKA = { kulit: '#b97f56', baju: '#26272b', lengan: '#26272b', rompi: '#f26a1b', celana: '#3e5878', sepatu: '#ece8df', helm: '#f5bd1f', rambut: '#1d1715', alis: 2 };
const DIRMAN = { kulit: '#a56e48', baju: '#5d7f96', lengan: '#5d7f96', kotakkotak: 1, celana: '#6a5d4b', sepatu: '#3a2a20', helm: '#f0eee6', rambut: '#a9a59d', kumis: '#a9a59d', tua: 1, duduk: 1 };
const LEHA = { kulit: '#c08a60', baju: '#a8325a', lengan: '#a8325a', kerudung: '#e9a03a', celemek: '#f1e8d2', celana: '#7d2445', rok: '#8b2a4d', sepatu: '#c9a04a', bibir: '#b13a3f', gemuk: 1.12 };
const RATNA = { kulit: '#cf9c74', baju: '#e8e6df', lengan: '#e8e6df', rompi: '#b9d532', celana: '#2d3440', sepatu: '#1e1e20', helm: '#f4f4f1', rambut: '#2a1b15', sanggul: 1, kacamata: 1, bibir: '#a8453f', papan: 1 };
const gelap = c => `<g opacity=".22">${c}</g>`;
function orang(p, arah, fase, bayangan = true) {
  const j = fase < 0 ? 0 : Math.sin(fase * Math.PI * 2), naik = fase < 0 ? 0 : Math.abs(Math.cos(fase * Math.PI * 2)) * 2.4;
  const g = p.gemuk || 1, s = arah === 'samping', b = arah === 'belakang';
  let o = bayangan ? lonjong(48, 120, 19, 5, '#000', 'opacity=".3"') : '';
  const anggota = (x1, y1, x2, y2, x3, y3, c, w) => garis(`M${x1} ${y1}Q${x2} ${y2} ${x3} ${y3}`, c, w);
  const tubuhY = 84 - naik;
  const kaki = (sisi, ay) => {
    if (p.duduk) return anggota(48 + sisi * 6, 88, 48 + sisi * 14, 90, 48 + sisi * 11, 113, p.celana, 9.5) + isi(`M${43 + sisi * 11} 113h10q3 6 0 7h-11q-3 -3 1 -7z`, p.sepatu);
    const lx = s ? 48 + sisi : 48 + sisi * 6 * g, kx = s ? lx + ay * 13 : lx + sisi, ky = s ? 115 - Math.max(0, -ay) * 5 : 115 - Math.max(0, ay) * 6;
    return anggota(lx, tubuhY - 2, s ? lx + ay * 6 + 3 : lx, 100, kx, ky, p.celana, 10) + (s ? isi(`M${kx - 5} ${ky - 2}h8q9 1 8 7h-16z`, p.sepatu) : isi(`M${kx - 5} ${ky - 2}h10q2 7 0 7.5h-10q-2 -2 0 -7.5z`, p.sepatu)) + (s ? garis(`M${kx - 5} ${ky + 5}h16`, '#4a3f38', 1.4) : '');
  };
  const lengan = (sisi, ay, gelapkan) => {
    const lx = s ? 48 : 48 + sisi * 13.5 * g, ly = 60 - naik;
    let tx = s ? lx + ay * 13 : lx + sisi * 3.5, ty = s ? ly + 25 - Math.abs(ay) * 3 : ly + 25 - ay * 3, mx = s ? lx + ay * 4 - 3 : lx + sisi * 4.5, my = ly + 13;
    if (p.papan && sisi > 0 && !b) { tx = 53; ty = 73; mx = lx + 6; my = 74; }
    if (p.duduk && sisi > 0) { tx = 47; ty = 73; mx = lx + 7; my = 76; }
    if (p.duduk && sisi < 0) { tx = 37; ty = 86; }
    const c = anggota(lx, ly, mx, my, tx, ty, p.kulit, 6.4) + garis(`M${lx} ${ly}Q${lx + (mx - lx) * .7} ${ly + 7} ${lx + (mx - lx) * .9 + (tx - lx) * .18} ${ly + 13}`, p.lengan, 9) + bulat(tx, ty + 1, 3.7, p.kulit);
    return c + (gelapkan ? gelap(anggota(lx, ly, mx, my, tx, ty, '#000', 8)) : '');
  };
  if (p.duduk) o += isi('M27 62Q48 56 69 62L66 92H30Z', '#c93a2c') + isi('M27 62Q48 56 69 62L66 92H30Z', 'url(#terang)') + ulang(4, i => garis(`M${36 + i * 8} 65V86`, '#7e1d15', 2)) + garis('M31 90L27 119M65 90L69 119', '#a92a1f', 5) + kotak(28, 89, 40, 6, '#e14a38', 3);
  if (s) o += lengan(-1, -j, true);
  if (s) o += kaki(-1, -j) + gelap(kaki(-1, -j).replace(/#[0-9a-f]{6}/g, '#000000')) + kaki(1, j); else o += kaki(-1, j) + kaki(1, -j);
  if (p.rok) o += isi(`M${48 - 13 * g} ${tubuhY - 8}H${48 + 13 * g}L${48 + 16 * g} 113Q48 118 ${48 - 16 * g} 113Z`, p.rok) + isi(`M${48 + 3} ${tubuhY - 8}H${48 + 13 * g}L${48 + 16 * g} 113Q56 116 52 115Z`, '#000', 'opacity=".18"');
  if (b && !s) o += lengan(-1, -j) + lengan(1, j);
  // badan
  const t = 53 - naik, bw = (s ? 10.5 : 15) * g, pw = (s ? 9 : 12) * g, yb = tubuhY + 2;
  const badan = `M${48 - bw} ${t + 6}Q${48 - bw + 2} ${t} ${48 - 5} ${t - 1}H${48 + 5}Q${48 + bw - 2} ${t} ${48 + bw} ${t + 6}L${48 + pw} ${yb}Q48 ${yb + 3} ${48 - pw} ${yb}Z`;
  o += isi(badan, p.baju);
  if (p.kotakkotak) o += `<g opacity=".35">${ulang(5, i => garis(`M${38 + i * 5} ${t + 3}V${yb}`, i % 2 ? '#fff' : '#1d3444', 1.3))}${ulang(6, i => garis(`M${36} ${t + 5 + i * 5}H60`, i % 2 ? '#fff' : '#1d3444', 1.3))}</g>`;
  if (p.rompi) o += isi(badan, p.rompi) + (s || b ? '' : isi(`M43 ${t - 1}H53L49.5 ${yb + 2}H46.5Z`, p.baju)) + `<g fill="#f4f1df">${kotak(48 - pw - 1, t + 18, pw * 2 + 2, 4, '#f4f1df')}${s ? kotak(46, t, 4, 19, '#f4f1df') : kotak(48 - bw + 4, t, 3.6, 19, '#f4f1df') + kotak(48 + bw - 7.6, t, 3.6, 19, '#f4f1df')}</g>` + (s || b ? '' : isi(`M44.5 ${t - 1}H51.5L49 ${yb + 2}H47Z`, p.baju));
  if (p.celemek && !b) o += isi(`M40 ${t + 9}H56L60 ${yb + 18}Q48 ${yb + 22} 36 ${yb + 18}Z`, p.celemek) + garis(`M40 ${t + 9}L43 ${t}M56 ${t + 9}L53 ${t}`, p.celemek, 2) + kotak(42, t + 24, 12, 9, '#d8caa8', 1);
  o += isi(badan, 'url(#samping)');
  if (p.duduk) o += isi(`M38 ${t + 14}L63 ${t + 10}L60 ${t + 24}L40 ${t + 26}Z`, '#eceadf') + garis(`M41 ${t + 15}L52 ${t}M61 ${t + 11}L53 ${t}`, '#dcd9cb', 2.6);
  if (s) o += lengan(1, j); else if (!b) o += lengan(-1, -j) + lengan(1, j);
  if (p.papan && !b) o += `<g transform="rotate(-9 47 72)">${kotak(39, 62, 17, 21, '#7a5230', 1.5)}${kotak(40.5, 65, 14, 16.5, '#fbfaf4')}${ulang(4, i => garis(`M43 ${69 + i * 3}H52`, '#8b98a3', .9))}${kotak(44, 61, 7, 3.4, '#9aa3a8', 1)}</g>` + bulat(54, 74, 3.4, p.kulit);
  // kepala
  const y = 38 - naik * 1.1, kx = s ? 50 : 48;
  o += kotak(44.5, y + 9, 7, 9, p.kulit, 2) + kotak(44.5, y + 11, 7, 4, '#000', 2, 'opacity=".2"');
  if (p.kerudung) o += isi(`M${kx - 13.5} ${y}Q${kx - 13} ${y - 16} ${kx} ${y - 16}Q${kx + 13} ${y - 16} ${kx + 13.5} ${y}Q${kx + 14} ${y + 14} ${kx + 18} ${y + 23}Q${kx} ${y + 32} ${kx - 18} ${y + 23}Q${kx - 14} ${y + 14} ${kx - 13.5} ${y}Z`, p.kerudung);
  if (p.sanggul) o += s ? bulat(kx - 13, y + 3, 5.5, p.rambut) : b ? bulat(kx, y + 6, 6, p.rambut) : bulat(kx + 11, y + 6, 4.5, p.rambut);
  if (b && !p.kerudung) o += isi(`M${kx - 11} ${y - 4}Q${kx - 12} ${y + 13} ${kx} ${y + 13}Q${kx + 12} ${y + 13} ${kx + 11} ${y - 4}Z`, p.rambut);
  else if (!b) {
    if (!p.kerudung) o += isi(`M${kx - 11.5} ${y - 5}V${y + 4}Q${kx} ${y + 9} ${kx + (s ? 3 : 11.5)} ${y + 4}V${y - 5}Z`, p.rambut) + (s ? bulat(kx - 4, y + 2, 2.6, p.kulit) : bulat(kx - 11, y + 2, 2.5, p.kulit) + bulat(kx + 11, y + 2, 2.5, p.kulit));
    o += isi(s ? `M${kx - 6} ${y - 7}H${kx + 9}Q${kx + 11} ${y - 1} ${kx + 13} ${y + 3}Q${kx + 11} ${y + 5} ${kx + 10} ${y + 8}Q${kx + 7} ${y + 13} ${kx} ${y + 12}Q${kx - 6} ${y + 8} ${kx - 6} ${y - 7}Z` : `M${kx - 10} ${y - 7}Q${kx - 11} ${y + 7} ${kx - 5} ${y + 11.5}Q${kx} ${y + 14.5} ${kx + 5} ${y + 11.5}Q${kx + 11} ${y + 7} ${kx + 10} ${y - 7}Q${kx} ${y - 14} ${kx - 10} ${y - 7}Z`, p.kulit);
    if (!s) o += isi(`M${kx + 3} ${y - 9}Q${kx + 10} ${y - 8} ${kx + 10} ${y - 5}Q${kx + 11} ${y + 7} ${kx + 5} ${y + 11.5}Q${kx + 2} ${y + 13} ${kx} ${y + 13}Q${kx + 8} ${y + 5} ${kx + 3} ${y - 9}Z`, '#5a2a14', 'opacity=".16"');
    const mata = s ? [kx + 6.5] : [kx - 4.3, kx + 4.3];
    for (const m of mata) o += lonjong(m, y + 1, 2, 1.6, '#fff') + bulat(m + (s ? .7 : 0), y + 1.1, 1.25, '#20120c') + bulat(m + .5, y + .6, .4, '#fff') + garis(`M${m - 2.2} ${y - .4}Q${m} ${y - 1.6} ${m + 2.2} ${y - .4}`, '#2a1710', .7) + garis(`M${m - 2.6} ${y - 2.7}Q${m} ${y - 4} ${m + 2.5} ${y - 2.8}`, p.kerudung || p.sanggul ? '#4a2c1c' : p.rambut, p.alis || p.tua ? 1.3 : .9);
    o += s ? '' : garis(`M${kx - .3} ${y + 2}Q${kx - 1.7} ${y + 5} ${kx + .9} ${y + 5.2}`, '#6b3a20', .8, 'opacity=".7"');
    const mx = s ? kx + 8 : kx;
    if (p.kumis) o += isi(`M${mx - 4.6} ${y + 8}Q${mx - 2} ${y + 5.4} ${mx} ${y + 6.4}Q${mx + 2} ${y + 5.4} ${mx + 4.6} ${y + 8}Q${mx} ${y + 7.6} ${mx - 4.6} ${y + 8}Z`, p.kumis);
    o += garis(`M${mx - 2.6} ${y + 8.6}Q${mx} ${y + (p.tua ? 8.8 : 10.4)} ${mx + 2.6} ${y + 8.4}`, p.bibir || '#7a3a2a', p.bibir ? 1.5 : 1.1);
    if (p.tua) o += garis(`M${kx - 7.5} ${y + 3.4}l2.4 1M${kx + 7.5} ${y + 3.4}l-2.4 1M${kx - 6} ${y + 6}l-.8 2.6M${kx + 6} ${y + 6}l.8 2.6`, '#5e3218', .7, 'opacity=".6"');
    if (p.kacamata) o += mata.map(m => `<rect x="${m - 3.3}" y="${y - 1.4}" width="6.6" height="5" rx="1.8" fill="#fff" fill-opacity=".18" stroke="#26262a" stroke-width=".8"/>`).join('') + garis(`M${kx - 1} ${y + .6}h2`, '#26262a', .8);
    if (p.kerudung) o += garis(`M${kx - 9.6} ${y - 6}Q${kx} ${y - 14.5} ${kx + 9.6} ${y - 6}`, '#c17d20', 1.4) + garis(`M${kx - 9} ${y + 18}Q${kx} ${y + 24} ${kx + 11} ${y + 17}`, '#b87418', 1.2);
  }
  if (p.helm) o += isi(`M${kx - 12.5} ${y - 6}Q${kx - 12} ${y - 19.5} ${kx} ${y - 19.5}Q${kx + 12} ${y - 19.5} ${kx + 12.5} ${y - 6}Z`, p.helm) + isi(`M${kx - 12.5} ${y - 6}Q${kx - 12} ${y - 19.5} ${kx} ${y - 19.5}Q${kx + 12} ${y - 19.5} ${kx + 12.5} ${y - 6}Z`, 'url(#samping)') + kotak(kx - 1.8, y - 20.6, 3.6, 13, p.helm, 1.6) + kotak(kx - 1.8, y - 20.6, 1.2, 13, '#fff', .6, 'opacity=".45"') + isi(s ? `M${kx - 13} ${y - 7}H${kx + 13}Q${kx + 19} ${y - 6} ${kx + 18} ${y - 3.6}H${kx - 13}Z` : `M${kx - 14} ${y - 7}Q${kx} ${y - 9} ${kx + 14} ${y - 7}V${y - 4.6}Q${kx} ${b ? y - 5 : y - 3} ${kx - 14} ${y - 4.6}Z`, p.helm) + garis(s ? `M${kx - 12} ${y - 3.4}H${kx + 17}` : `M${kx - 13.5} ${y - 4.4}Q${kx} ${y - 3} ${kx + 13.5} ${y - 4.4}`, '#000', 1, 'opacity=".28"');
  return o;
}

// ---------- Benda ----------
const papanRambu = (jenis) => {
  const kaki = lonjong(40, 106, 24, 5, '#000', 'opacity=".3"') + garis('M32 60L24 105M48 60L56 105', '#8b9296', 4) + garis('M28 88H52', '#8b9296', 3);
  if (jenis === 'lambat') return kaki + isi('M40 4L76 40L40 76L4 40Z', '#1c1c1c') + isi('M40 8L72 40L40 72L8 40Z', '#ffc21c') + teks(40, 38, 11, 'KURANGI', '#1c1c1c') + teks(40, 48, 8.2, 'KECEPATAN', '#1c1c1c');
  if (jenis === 'seberang') return kaki + kotak(6, 6, 68, 64, '#fff', 5) + kotak(9, 9, 62, 58, '#1a62b0', 4) + isi('M40 15L63 55H17Z', '#fff') + bulat(41, 29, 3.2, '#111') + garis('M41 33L39 42L34 50M39 42L45 50M35 37L41 35L46 40', '#111', 3) + teks(40, 64, 8, 'LEWAT SINI', '#fff');
  return kaki + kotak(4, 8, 72, 60, '#fff', 4) + kotak(4, 8, 72, 20, '#d5281e', 4) + teks(40, 23, 13, 'AWAS', '#fff') + teks(40, 43, 12, 'AREA', '#1c1c1c') + teks(40, 57, 12, 'PROYEK', '#1c1c1c');
};
const seng = (w, h) => { let o = kotak(0, 4, w, h - 4, '#2f7f9e') + ulang(Math.floor(w / 8), i => kotak(i * 8, 4, 3, h - 4, '#54a5c1') + kotak(i * 8 + 5, 4, 2, h - 4, '#1d5a73'));
  return o + kotak(0, 24, w, 13, '#f3efe3') + ulang(Math.ceil(w / 22), i => isi(`M${i * 22} 24h11l-8 13h-11z`, '#e2521f')) + kotak(0, 4, w, h - 4, '#3a2a18', 0, 'filter="url(#noda)" opacity=".4"') + kotak(0, 2, w, 5, '#8c6239', 1) + kotak(0, h - 5, w, 5, '#1b3b49', 0, 'opacity=".6"') + kotak(-1, 0, 7, h, '#8c6239', 1) + kotak(w - 6, 0, 7, h, '#6f4b2a', 1); };
const muka = (warna, mulut, alis = '') => bulat(48, 48, 43, warna, 'stroke="#1b1b1d" stroke-width="6"') + lonjong(33, 41, 6, 8, '#1b1b1d') + lonjong(63, 41, 6, 8, '#1b1b1d') + garis(mulut, '#1b1b1d', 7) + alis;
// Gambar makanan, 64 x 64. Nama berkas = nama menu di data/makanan.json.
const piring = (o) => lonjong(32, 46, 29, 11, '#b9c4c8') + lonjong(32, 44, 29, 11, '#f7f7f2') + lonjong(32, 43.5, 22, 7.5, '#e2e6e4') + o;
const gelas = (warna, sedotan, x = 0) => isi(`M${15 - x} ${10 - x}H${49 + x}L${45 + x * .6} 59H${19 - x * .6}Z`, '#dff1f5', 'opacity=".55"') + isi(`M${17 - x} 19H${47 + x}L${44 + x * .6} 57H${20 - x * .6}Z`, warna) + ulang(3, i => `<g transform="rotate(${i * 25 - 20} ${24 + i * 8} ${25 + i % 2 * 5})">${kotak(20 + i * 8, 21 + i % 2 * 5, 8, 8, '#fff', 2, 'opacity=".55"')}</g>`) + garis('M41 60L46 3', sedotan, 3.5) + garis('M22 24L24 50', '#fff', 2.5, 'opacity=".6"');
const cangkir = (warna) => lonjong(30, 55, 25, 6, '#d7dcda') + garis('M46 29Q61 28 57 39Q54 46 44 45', '#f3f1ea', 5) + isi('M10 24H50Q50 52 36 54H24Q10 52 10 24Z', '#f3f1ea') + lonjong(30, 25, 20, 6.5, '#dcd8cc') + lonjong(30, 26, 17, 5, warna) + garis('M23 15Q19 10 23 4M34 15Q30 10 34 4', '#fff', 2.5, 'opacity=".7"');
const telor = (x, y) => lonjong(x, y, 11, 7, '#fff') + bulat(x, y - 1, 4.2, '#ffb41f');
const timun = ulang(3, i => bulat(49 - i * 3, 45 - i * 4, 4.2, '#4f9a3c') + bulat(49 - i * 3, 45 - i * 4, 3, '#cfe8a8'));
const nasi = (warna, bintik) => isi('M12 44Q14 19 32 18Q50 19 52 44Q32 52 12 44Z', warna) + ulang(16, i => kotak(18 + (i * 11) % 28, 25 + (i * 7) % 18, 3.4, 1.8, bintik[i % bintik.length], .9));
const MENU = {
  kopi_hitam: cangkir('#2b1710'), kopi_susu: cangkir('#b07a4d'), teh_tawar: cangkir('#d9983f'),
  es_teh_manis: gelas('#b9601c', '#e2392f'), es_teh_jumbo: gelas('#b9601c', '#2f9d4c', 6), es_jeruk: gelas('#ff9d1c', '#2f9d4c') + bulat(17, 14, 10, '#f98a12') + bulat(17, 14, 7.6, '#ffc65a') + garis('M17 7V21M10 14H24M12 9L22 19M22 9L12 19', '#f98a12', 1.4),
  gorengan: piring(isi('M8 42L20 24L31 41Z', '#d08a2c') + isi('M30 44L43 23L56 42Z', '#c57a1f') + lonjong(31, 41, 13, 7, '#e5a842') + garis('M22 40L27 38M34 43L39 40M40 34L46 34', '#8f5312', 2)) + garis('M50 50L58 45', '#d62a1f', 4) + garis('M58 45L61 42', '#3d8a35', 3),
  bakwan: piring(lonjong(22, 38, 15, 9, '#d8932f') + lonjong(41, 40, 15, 9, '#e3a63f') + ulang(10, i => garis(`M${12 + i * 4} ${34 + (i * 5) % 9}l5 2`, i % 2 ? '#5f9c3a' : '#f2782a', 2))),
  tempe_mendoan: piring(`<g transform="rotate(-9 32 36)">${kotak(8, 27, 32, 18, '#dba047', 5)}${kotak(24, 31, 31, 17, '#ecc06a', 5)}${ulang(8, i => bulat(29 + (i % 4) * 7, 36 + (i >> 2) * 7, 2, '#c98f3a'))}${ulang(4, i => garis(`M${31 + i * 6} 40l3 -2`, '#4c9437', 1.8))}</g>`),
  pisang_goreng: piring(ulang(3, i => garis(`M${12 + i * 5} ${41 - i * 6}Q${30 + i * 4} ${50 - i * 6} ${46 + i * 4} ${33 - i * 6}`, '#b56f18', 11) + garis(`M${12 + i * 5} ${40 - i * 6}Q${30 + i * 4} ${48 - i * 6} ${46 + i * 4} ${32 - i * 6}`, '#e9aa3b', 7))),
  roti_bakar: piring(isi('M8 40L15 21Q32 12 49 21L56 40Q32 48 8 40Z', '#a8651f') + isi('M12 38L18 23Q32 16 46 23L52 38Q32 44 12 38Z', '#f0c987') + garis('M19 26L45 36M27 21L50 30M14 33L34 41', '#5a2c12', 3) + kotak(27, 26, 10, 7, '#ffe36b', 2)),
  mi_goreng_telor: piring(isi('M10 44Q14 24 32 24Q50 24 54 44Q32 52 10 44Z', '#d18a2a') + ulang(6, i => garis(`M${12 + i * 3} ${44 - i * 3}Q${26 + i} ${32 + i * 3} ${38 + i * 2} ${43 - i * 2}T${52 - i} ${41 - i}`, i % 2 ? '#f0bd55' : '#a9651a', 2.2)) + telor(33, 27) + garis('M15 40l6 -3M46 42l5 -4', '#3f9238', 3)),
  nasi_goreng: piring(nasi('#c9742a', ['#f0b46a', '#4c9437', '#d6382a']) + telor(32, 23) + timun),
  nasi_uduk: piring(nasi('#fbf8ea', ['#e2dcc4']) + isi('M15 33Q32 20 49 33Q32 27 15 33Z', '#f3bf3d') + ulang(5, i => garis(`M${22 + i * 5} 24l3 -3`, '#a4561c', 2.4)) + timun),
  bubur_ayam: isi('M4 32H60Q58 57 40 59H24Q6 57 4 32Z', '#d8402f') + isi('M4 32H60L59 38H5Z', '#fff', 'opacity=".3"') + lonjong(32, 32, 28, 9, '#f3f1ea') + lonjong(32, 32, 24, 7, '#fbf3d6') + ulang(6, i => garis(`M${18 + i * 4} ${32 + i % 2 * 3}l6 -2`, '#d39a4e', 2.6)) + ulang(6, i => bulat(16 + i * 6, 30 + (i * 5) % 7, 1.6, '#4c9437')) + garis('M41 29L57 14', '#c9ced0', 3.4),
};
// Ikon menu HP: kotak berwarna dengan gambar putih.
const ikonHp = (a, b, isinya) => `<defs><linearGradient id="hp" x2="0" y2="1"><stop stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient></defs>` + kotak(2, 2, 60, 60, 'url(#hp)', 15) + kotak(2, 2, 60, 30, '#fff', 15, 'opacity=".12"') + isinya;
const P = '#fff';
const HP = {
  chat: ikonHp('#43c463', '#1f8f4a', isi('M32 14C20 14 11 21 11 30.5C11 36 14 40.5 19 43.5L17 51L26 46.3Q29 47 32 47C44 47 53 40 53 30.5C53 21 44 14 32 14Z', P) + bulat(23, 31, 3, '#1f8f4a') + bulat(32, 31, 3, '#1f8f4a') + bulat(41, 31, 3, '#1f8f4a')),
  keuangan: ikonHp('#35b86b', '#1b8a4b', kotak(13, 20, 38, 26, P, 5) + kotak(13, 25, 38, 5, '#1b8a4b') + bulat(43, 38, 4, '#ffc21c')),
  bangunan: ikonHp('#f58a3c', '#d9601a', isi('M10 26L32 14L54 26V30H10Z', P) + kotak(14, 32, 5, 14, P) + kotak(29, 32, 5, 14, P) + kotak(45, 32, 5, 14, P) + kotak(10, 47, 44, 5, P, 1)),
  fasilitas: ikonHp('#4aa3f0', '#1f6fc4', kotak(13, 30, 38, 6, P, 2) + kotak(13, 19, 38, 7, P, 2) + garis('M18 37V48M46 37V48M18 20V31M46 20V31', P, 4)),
  armada: ikonHp('#3f6fd8', '#23479e', kotak(14, 13, 36, 34, P, 6) + kotak(18, 18, 28, 14, '#23479e', 2) + bulat(21, 39, 3, '#ffc21c') + bulat(43, 39, 3, '#ffc21c') + kotak(17, 46, 7, 6, P, 2) + kotak(40, 46, 7, 6, P, 2)),
  pekerja: ikonHp('#9a6be0', '#6a3fb5', bulat(24, 25, 7, P) + isi('M11 48Q11 34 24 34Q37 34 37 48Z', P) + bulat(43, 28, 5.5, P, 'opacity=".75"') + isi('M40 36Q53 34 53 48H41Q41 40 38 37Z', P, 'opacity=".75"')),
  statistik: ikonHp('#e8536a', '#b52b45', kotak(14, 34, 8, 15, P, 2) + kotak(28, 25, 8, 24, P, 2) + kotak(42, 15, 8, 34, P, 2)),
  igram: ikonHp('#ff9a3d', '#c6348f', `<rect x="15" y="15" width="34" height="34" rx="10" fill="none" stroke="#fff" stroke-width="4.5"/><circle cx="32" cy="32" r="8" fill="none" stroke="#fff" stroke-width="4.5"/>` + bulat(42, 22, 2.6, P)),
  setting: ikonHp('#8b929a', '#565c63', ulang(8, i => `<rect x="28.5" y="11" width="7" height="10" rx="2" fill="#fff" transform="rotate(${i * 45} 32 32)"/>`) + `<circle cx="32" cy="32" r="11" fill="none" stroke="#fff" stroke-width="7"/>`),
};
const HASIL = [
  ...Object.entries(HP).map(([n, svg]) => [`hp_${n}`, 64, 64, 2, svg]),
  ['bintang', 32, 32, 2, isi('M16 2.5L20.2 11.4L30 12.7L22.8 19.4L24.7 29.1L16 24.3L7.3 29.1L9.2 19.4L2 12.7L11.8 11.4Z', '#ffc21c')],
  ...Object.entries(MENU).map(([n, svg]) => [`menu_${n}`, 64, 64, 2, svg]),
  ['muka_senang', 96, 96, 1, muka('#4fd16b', 'M28 59Q48 80 68 59')], ['muka_biasa', 96, 96, 1, muka('#ffcb3d', 'M32 66H64')], ['muka_marah', 96, 96, 1, muka('#f2503b', 'M30 72Q48 54 66 72', garis('M22 25L41 33M74 25L55 33', '#1b1b1d', 6))],
  ...Object.keys(BUS).map(j => [`bus_${j}`, 480, 340, 3, busLembar(j)]),
  ['bus_kecil', 480, 340, 3, busKecilLembar()],
  ['rambu_lambat', 80, 112, 2, papanRambu('lambat')], ['rambu_seberang', 80, 112, 2, papanRambu('seberang')], ['rambu_proyek', 80, 112, 2, papanRambu('proyek')],
  ['seng', 300, 66, 2, seng(300, 66)],
  ['ikon', 256, 256, 1, kotak(0, 0, 256, 256, '#e2562a', 52) + kotak(0, 176, 256, 80, '#4a4b4e', 0) + ulang(4, i => kotak(18 + i * 62, 208, 38, 12, '#ece8db')) + `<svg x="20" y="8" width="216" height="216" viewBox="22 12 52 52">${orang(RAKA, 'depan', -1, false)}</svg>`],
];
const huruf = ['ExtraBold'].map(w => `@font-face{font-family:B;font-weight:800;src:url(data:font/ttf;base64,${readFileSync(join(AKAR, `aset/font/Barlow-${w}.ttf`)).toString('base64')})}`).join('');
const br = await chromium.launch();
for (const [nama, w, h, skala, svg] of HASIL) {
  const pg = await br.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: skala });
  await pg.setContent(`<style>${huruf}body{margin:0;background:transparent}svg{display:block;font-family:B}</style><svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg">${DEFS}${svg}</svg>`);
  await pg.evaluate(() => document.fonts.load('800 20px B')); await pg.waitForTimeout(80);
  writeFileSync(join(AKAR, `aset/gambar/${nama}.png`), await pg.screenshot({ omitBackground: true }));
  await pg.close();
}
await br.close();
