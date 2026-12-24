// Menggambar semua aset game dari kode. Jalankan: node alat/gambar.mjs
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

// ---------- Dunia ----------
// Letak bangunan mengikuti peta OpenStreetMap di sekitar halte (lihat ASET.md). 1 m = 40 px.
const W = 4000, H = 1760;
let B = 372; // garis bawah deretan bangunan utara; ruko di seberang halte mundur sedikit karena punya lahan parkir
// Papan nama merek tidak digambar di sini: letaknya ditulis ke data/papan.json, tulisannya dari data/merek.json.
const PAPAN = [], PAPAN_HALTE = [];
const papanNama = (kunci, x, y, w, h, ukuran, warna) => { PAPAN.push({ kunci, x: Math.round(x), y: Math.round(y), w: Math.round(w), h: Math.round(h), ukuran, warna }); return ''; };
const noda = (x, y, w, h, k = .28, c = '#4a3a28') => kotak(x, y, w, h, c, 0, `filter="url(#noda)" opacity="${k}"`);
const pohon = (x, y, s = 1) => {
  let o = lonjong(x + 14 * s, y, 62 * s, 14 * s, '#000', 'opacity=".28"') + isi(`M${x - 7 * s} ${y}Q${x - 3 * s} ${y - 50 * s} ${x - 9 * s} ${y - 90 * s}H${x + 9 * s}Q${x + 5 * s} ${y - 45 * s} ${x + 9 * s} ${y}Z`, '#5a4230');
  for (const [w, k] of [['#27492c', 0], ['#35653a', 1], ['#4b8446', 2], ['#6ca456', 3]])
    o += ulang(15, () => { const a = acak(0, 6.28), r = acak(0, 46 - k * 9) * s; return bulat(x + Math.cos(a) * r * 1.15 - k * 5 * s, y - 112 * s + Math.sin(a) * r * .8 - k * 8 * s, acak(13, 23 - k * 4) * s, w); });
  return o;
};
const palem = (x, y) => lonjong(x + 8, y, 46, 9, '#000', 'opacity=".28"') + isi(`M${x - 9} ${y}Q${x - 4} ${y - 60} ${x - 6} ${y - 104}H${x + 6}Q${x + 5} ${y - 60} ${x + 10} ${y}Z`, '#6b5540') + ulang(9, i => garis(`M${x - 7} ${y - 8 - i * 11}q7 5 14 0`, '#46362a', 1.6)) + ulang(22, i => { const a = -Math.PI * (i / 21) * 1.3 + .47, L = acak(52, 74), ex = x + Math.cos(a) * L, ey = y - 106 + Math.sin(a) * L * .8 + 16; return garis(`M${x} ${y - 106}Q${x + Math.cos(a) * L * .55} ${y - 120 + Math.sin(a) * L} ${ex} ${ey}`, ['#4c7a35', '#6d9a45', '#3b6330'][i % 3], 5); });
const semak = (x, y, n) => ulang(n, i => bulat(x + i * 17, y + acak(-4, 4), acak(12, 19), ['#35653a', '#4b8446', '#2d5a34'][i % 3]));
const motor = (x, y, c, b = 1) => `<g transform="translate(${x} ${y}) scale(${b} 1)">${lonjong(0, 1, 38, 6, '#000', 'opacity=".3"')}
${ulang(2, i => bulat(-23 + i * 46, -9, 10, '#1b1b1d') + bulat(-23 + i * 46, -9, 5, '#8f959a') + bulat(-23 + i * 46, -9, 2, '#333'))}
${garis('M23 -9L14 -36M9 -39L19 -37', '#2b2d30', 3)}${isi('M-31 -23Q-22 -31 -3 -28L4 -17Q12 -18 13 -34L19 -32Q22 -20 14 -10H-14Q-17 -19 -31 -20Z', c)}${isi('M-28 -28Q-15 -33 -1 -29L-3 -25H-26Z', '#222')}${isi('M-24 -22Q-15 -27 -6 -24L-9 -20Z', '#fff', 'opacity=".3"')}${bulat(17, -33, 3, '#fff3c4')}${kotak(-35, -23, 5, 4, '#d8362a', 1)}</g>`;
const jendelaMalam = [];
const WARNA = ['#d9482b', '#e6b533', '#3d8fb8', '#f0ece1', '#5ba363', '#8c4fa0', '#e87f34'];
const jendela = (x, y, w, h, bingkai = '#efe9dc') => { if (acak() > .4) jendelaMalam.push([x, y, w, h]); return kotak(x - 3, y - 3, w + 6, h + 6, bingkai, 1) + kotak(x, y, w, h, 'url(#kaca)') + garis(`M${x + w / 2} ${y}v${h}`, bingkai, 2.5) + isi(`M${x + 4} ${y + h * .4}l${h * .3} -${h * .3}h6l-${h * .4} ${h * .4}z`, '#fff', 'opacity=".25"'); };
// Ruko: t = { lantai, cat, papan, teks | kunci, warnaTeks, isi }
function ruko(x, w, t) {
  const lantai = t.lantai || 2, atas = B - 138 - (lantai - 1) * 76;
  let o = kotak(x, atas, w, B - atas, t.cat) + kotak(x, atas, w, B - atas, 'url(#terang)') + kotak(x - 2, atas - 8, w + 4, 12, '#d8d1c3') + kotak(x - 2, atas + 4, w + 4, 3, '#000', 0, 'opacity=".28"');
  for (let l = 0; l < lantai - 1; l++) {
    const y = atas + 16 + l * 76, n = Math.floor(w / 70);
    if (t.kacaPenuh) { o += kotak(x + 12, y - 4, w - 24, 62, '#1d2126') + ulang(n + 1, i => jendela(x + 17 + i * (w - 30) / (n + 1), y, (w - 30) / (n + 1) - 7, 54, '#34383d')); }
    else o += ulang(n, i => jendela(x + (w / n) * (i + .5) - 20, y, 40, 46) + kotak(x + (w / n) * (i + .5) - 26, y + 51, 52, 4, '#c5bba9') + kotak(x + (w / n) * (i + .5) - 14, y + 55, 4, 20, '#4b4032', 0, 'opacity=".14"'));
    if (l === 0 && w > 190 && !t.kacaPenuh) o += kotak(x + w - 40, y + 26, 34, 22, '#dcdedd', 3) + bulat(x + w - 28, y + 37, 8, '#8f9698');
  }
  const yp = B - 134;
  o += kotak(x + 5, yp + 4, w - 10, 36, '#000', 2, 'opacity=".28"') + kotak(x + 5, yp, w - 10, 36, t.papan, 2) + (t.pita ? t.pita.map((c, i) => kotak(x + 5, yp + 27 + i * 3, w - 10, 3, c)).join('') : '') + kotak(x + 5, yp, w - 10, 36, 'url(#terang)', 2);
  const uk = Math.min(24, (w - 26) / (t.panjang || t.teks.length) * 1.62);
  o += t.kunci ? papanNama(t.kunci, x + 5, yp, w - 10, t.pita ? 28 : 36, Math.round(uk), t.warnaTeks) : teks(x + w / 2, yp + 26, uk, t.teks, t.warnaTeks);
  const yb = B - 94, hb = 94;
  o += kotak(x + 7, yb, w - 14, hb, '#2a2623');
  if (t.isi === 'tutup') o += kotak(x + 9, yb, w - 18, hb, 'url(#rolling)') + kotak(x + 9, yb, w - 18, hb, 'url(#terang)') + (acak() > .3 ? `<g opacity=".75">${garis(`M${x + 30} ${yb + 60}q10 -30 20 -4t18 -8t16 12t20 -16`, WARNA[Math.floor(acak(0, 6))], 6)}</g>` : '') + kotak(x + w / 2 - 9, B - 13, 18, 4, '#3f4649');
  else {
    jendelaMalam.push([x + 12, yb + 6, w - 24, hb - 12]);
    if (t.isi === 'rak') o += ulang(3, r => kotak(x + 16, yb + 29 + r * 26, w - 32, 4, '#93765a') + ulang(Math.floor((w - 40) / 13), i => { const h = acak(9, 19); return kotak(x + 20 + i * 13, yb + 29 + r * 26 - h, 10, h, WARNA[Math.floor(acak(0, 7))], 1); }));
    if (t.isi === 'warteg') o += kotak(x + 12, yb + 4, w - 24, 44, '#e9dcbc') + kotak(x + 14, yb + 34, w - 28, 32, '#b9dbe0', 2) + ulang(Math.floor((w - 46) / 26), i => lonjong(x + 32 + i * 26, yb + 56, 11, 5, WARNA[i % 7]) + lonjong(x + 32 + i * 26, yb + 43, 9, 4, WARNA[(i + 3) % 7])) + kotak(x + 12, yb + 64, w - 24, 30, '#c4452f');
    if (t.isi === 'laundry') o += kotak(x + 12, yb + 4, w - 24, hb - 4, '#d7e6ea') + ulang(3, i => kotak(x + 20 + i * 50, yb + 36, 42, 56, '#f7f8f8', 3) + bulat(x + 41 + i * 50, yb + 67, 14, '#6e8790') + bulat(x + 41 + i * 50, yb + 67, 10, '#2f4a56')) + ulang(7, i => kotak(x + 18 + i * 23, yb + 7, 15, 22, WARNA[(i * 3) % 7], 2));
    if (t.isi === 'kaca' || t.isi === 'kantor') {
      o += kotak(x + 12, yb + 4, w - 24, hb - 4, t.isi === 'kantor' ? '#4b4036' : '#efe7d6') + ulang(4, i => kotak(x + 24 + i * (w - 48) / 4, yb + 22, (w - 48) / 4 - 14, 26, WARNA[(i + (w % 5)) % 7], 2, 'opacity=".85"')) + kotak(x + 20, yb + 62, w * .4, 30, t.aksen || '#c9a46b', 2) + ulang(3, i => bulat(x + 34 + i * (w - 60) / 3, yb + 12, 3, '#fff1c0'));
      if (t.isi === 'kantor') o += ulang(3, i => `<g transform="translate(${x + w * .58 + i * 26} ${yb + 78}) rotate(${-6 + i * 6})">${lonjong(0, 0, 9, 10, ['#c4632a', '#1d1a1a', '#a8281f'][i])}${lonjong(0, -11, 6.5, 7, ['#c4632a', '#1d1a1a', '#a8281f'][i])}${bulat(0, -5, 3, '#2a1a10')}${kotak(-1.4, -46, 2.8, 36, '#5a3a22')}${kotak(-3, -52, 6, 8, '#2a1a10', 1)}</g>`);
      o += ulang(Math.floor(w / 62), i => garis(`M${x + 12 + i * 62} ${yb}V${B}`, '#c9cdd0', 3)) + isi(`M${x + 20} ${B - 8}l54 -80h20l-54 80z`, '#fff', 'opacity=".13"') + kotak(x + 7, yb, w - 14, 4, '#c9cdd0');
    }
  }
  return o + kotak(x, B - 4, w, 4, '#6d665c') + noda(x, atas, w, B - atas, t.kacaPenuh ? .12 : .3) + garis(`M${x} ${atas}V${B}`, '#3a3128', 2, 'opacity=".5"');
}
function kampus() { // Gerbang kampus dan gedung 4 lantai di belakangnya
  let o = '';
  for (const [x, w, y] of [[20, 290, 40], [330, 320, 62]]) {
    o += kotak(x, y, w, 330 - y, '#e9e4d6') + kotak(x, y, w, 330 - y, 'url(#terang)') + kotak(x - 4, y - 10, w + 8, 14, '#7c3b2a') + kotak(x + w / 2 - 26, y, 52, 330 - y, '#b7503a');
    o += ulang(4, l => ulang(Math.floor(w / 46), i => { const xx = x + 14 + i * 46; return Math.abs(xx + 14 - x - w / 2) < 34 ? '' : jendela(xx, y + 18 + l * 62, 30, 34, '#cfc8b6'); }) + kotak(x, y + 62 + l * 62, w, 5, '#cbbf9f')) + noda(x, y, w, 330 - y, .2);
  }
  papanNama('kampus', 356, 74, 268, 26, 20, '#1d3f7a');
  o += kotak(0, 318, 660, 54, '#77835a') + pohon(60, 352, .85) + pohon(600, 354, .8) + pohon(200, 350, .7);
  o += ulang(33, i => i > 11 && i < 21 ? '' : garis(`M${i * 20 + 8} ${B}V${B - 42}`, '#2f3a33', 3)) + garis(`M0 ${B - 38}H232M428 ${B - 38}H660M0 ${B - 10}H232M428 ${B - 10}H660`, '#2f3a33', 3);
  o += kotak(228, B - 96, 26, 96, '#b7503a') + kotak(406, B - 96, 26, 96, '#b7503a') + kotak(218, B - 122, 224, 34, '#1d3f7a', 3) + kotak(254, B - 4, 152, 6, '#6d665c') + kotak(254, B - 30, 110, 7, '#e8e4d8', 2) + ulang(6, i => kotak(256 + i * 19, B - 30, 9, 7, '#d23a26')) + kotak(436, B - 58, 40, 58, '#f0ead9') + kotak(432, B - 64, 48, 9, '#1d3f7a') + kotak(442, B - 48, 28, 20, 'url(#kaca)');
  papanNama('kampus', 222, B - 122, 216, 34, 18, '#ffffff');
  return o;
}
function gang(x) {
  const d = x - 590; let o = `<g transform="translate(${d} 38)">` + kotak(590, 20, 160, 316, '#8b857b') + ulang(12, i => garis(`M612 ${60 + i * 24}H728`, '#6f6a61', 1)) + isi('M590 20H616V336H590ZM724 20H750V336H724Z', '#b9a78b') + kotak(616, 20, 18, 316, '#000', 0, 'opacity=".25"') + isi('M602 118H738L722 72H618Z', '#a5523a') + ulang(8, i => garis(`M${620 + i * 14.5} 73L${604 + i * 19} 117`, '#7c3a28', 1.5)) + kotak(616, 117, 108, 42, '#d9c69a') + kotak(655, 122, 26, 37, '#6b4329', 1) + kotak(626, 127, 20, 18, 'url(#kaca)') + kotak(690, 127, 20, 18, 'url(#kaca)') + garis('M616 176Q670 190 724 174', '#333', 1.5) + ulang(5, i => kotak(626 + i * 19, 181, 13, 19, ['#c94f3a', '#4a86ad', '#eee6d2', '#e2ac38', '#5d9466'][i], 1)) + '</g>';
  jendelaMalam.push([627 + d, 166, 18, 16], [691 + d, 166, 18, 16]); return o;
}
// Deretan di seberang halte timur, urut barat ke timur seperti di Street View (Sep 2026).
function deretKantor() {
  B = 344;
  let o = kotak(2500, 60, 1500, 300, 'url(#langit)');
  const kisi = (x, y, w, h, nx, ny) => { jendelaMalam.push([x, y, w, h]); return kotak(x - 3, y - 3, w + 6, h + 6, '#e4e6e6') + kotak(x, y, w, h, 'url(#kaca)') + ulang(nx - 1, i => garis(`M${x + (i + 1) * w / nx} ${y}v${h}`, '#e4e6e6', 3)) + ulang(ny - 1, i => garis(`M${x} ${y + (i + 1) * h / ny}h${w}`, '#e4e6e6', 3)); };
  const badan = (x, w, atas, c) => kotak(x, atas, w, B - atas, c) + kotak(x, atas, w, B - atas, 'url(#terang)') + ulang(Math.floor((B - atas) / 34), i => garis(`M${x} ${atas + 34 + i * 34}h${w}`, '#000', 1, 'opacity=".22"')) + kotak(x, atas, w, 5, '#000', 0, 'opacity=".35"');
  const toko = (x, w, c, aksen) => { jendelaMalam.push([x + 10, B - 80, w - 20, 72]); return kotak(x + 6, B - 86, w - 12, 86, '#1d1a19') + kotak(x + 11, B - 80, w - 22, 76, c) + ulang(3, i => kotak(x + 20 + i * (w - 40) / 3, B - 66, (w - 40) / 3 - 10, 24, WARNA[(i * 2 + w) % 7], 2)) + kotak(x + 20, B - 30, w * .45, 26, aksen, 2) + ulang(3, i => garis(`M${x + 11 + (i + 1) * (w - 22) / 4} ${B - 80}V${B - 2}`, '#c9cdd0', 2.5)); };
  // gedung putih lis merah muda
  o += badan(2500, 200, 78, '#e9e6e1') + ulang(5, i => kotak(2500 + i * 48.5, 78, 6, 178, '#dd8f98')) + ulang(2, l => kotak(2500, 140 + l * 62, 200, 6, '#dd8f98') + ulang(4, i => jendela(2513 + i * 48.5, 96 + l * 62, 28, 28, '#cfd2d2')));
  o += kotak(2494, 262, 212, 10, '#3b3f42') + kotak(2502, 272, 196, 72, '#2a2d2f') + ulang(12, i => garis(`M${2508 + i * 17} 272V344`, '#4d5255', 2)) + kotak(2560, 300, 130, 44, '#e6e6e0') + kotak(2560, 300, 130, 7, '#2f9a66') + kotak(2560, 307, 130, 4, '#2f86c9');
  // minimarket C: abu-abu
  o += badan(2700, 160, 74, '#5b6164') + kisi(2724, 92, 92, 62, 3, 2) + kisi(2724, 166, 92, 54, 3, 2) + kotak(2716, 156, 108, 9, '#6fa39a') + toko(2700, 160, '#eef1ec', '#2f86c9') + kotak(2704, 230, 152, 26, '#ffffff') + kotak(2704, 230, 152, 6, '#2f9a66') + kotak(2704, 250, 152, 6, '#2f86c9');
  papanNama('minimarket_c', 2704, 235, 152, 16, 15, '#1f5fa8');
  // es krim: panel biru, papan merah
  o += badan(2860, 170, 66, '#23468f') + kisi(2892, 84, 106, 122, 4, 4) + toko(2860, 170, '#f3e4da', '#d8232a') + kotak(2864, 216, 162, 42, '#d8232a', 2) + kotak(2874, 262, 142, 16, '#dfeaf5');
  papanNama('es_krim', 2864, 216, 162, 42, 28, '#ffffff');
  // kopi: hitam bersirip
  o += badan(3030, 170, 70, '#232427') + kotak(3062, 88, 118, 70, '#14161a') + ulang(5, i => garis(`M${3062 + i * 29.5} 88v70`, '#33363b', 3)) + ulang(28, i => garis(`M${3034 + i * 6} 166V254`, '#3b3d41', 2.4)) + toko(3030, 170, '#3a322c', '#6b4a35') + kotak(3040, 262, 120, 24, '#c9313a', 1) + teks(3100, 279, 14, 'DISKON 15%', '#fff');
  papanNama('kopi', 3032, 186, 166, 40, 27, '#ff9a92');
  // kantor band dan studio jadi satu: ruko biru 3 lantai, kisi putih, kafe kaca
  o += badan(3200, 180, 74, '#1f3f86') + kisi(3246, 90, 104, 66, 4, 3) + kotak(3354, 74, 26, 270, '#a7a59f') + noda(3354, 74, 26, 270, .5);
  o += kotak(3240, 160, 136, 76, '#152c5e') + ulang(20, i => kotak(3240 + i * 7, 158, 3, 78, '#eceeed')) + kotak(3238, 156, 142, 5, '#ffffff') + kotak(3238, 233, 142, 5, '#dfe2e2');
  o += kotak(3204, 240, 172, 104, '#cfc4ab') + kotak(3204, 240, 172, 5, '#efe8d6') + kotak(3210, 266, 160, 78, '#4d4033') + kotak(3210, 266, 160, 78, '#e5edee', 0, 'opacity=".28"') + ulang(5, i => garis(`M${3210 + i * 40} 266V344`, '#f1ede2', 4)) + garis('M3210 308H3370', '#f1ede2', 4) + kotak(3216, 270, 32, 74, '#2b221b');
  o += ulang(3, i => `<g transform="translate(${3266 + i * 26} 336) scale(.8)">${lonjong(0, 0, 9, 10, ['#c4632a', '#1d1a1a', '#a8281f'][i])}${lonjong(0, -11, 6.5, 7, ['#c4632a', '#1d1a1a', '#a8281f'][i])}${bulat(0, -5, 3, '#2a1a10')}${kotak(-1.4, -46, 2.8, 36, '#5a3a22')}</g>`) + semak(3336, 342, 3) + garis('M3207 344V262', '#8d8f8f', 3) + isi('M3207 262q14 -5 22 4v10q-10 -7 -22 -2z', '#d8232a') + isi('M3207 274q12 -5 22 2v10q-10 -7 -22 -2z', '#f4f4f2');
  jendelaMalam.push([3210, 266, 160, 78]);
  o += kotak(3206, 164, 172, 30, '#0f1013', 3); papanNama('kantor', 3206, 164, 172, 30, 18, '#ffffff');
  o += kotak(3222, 242, 140, 22, '#ffffff', 3); papanNama('studio', 3222, 242, 140, 22, 15, '#1f3f86');
  // tembok pembatas, lalu es buah merah yang menjorok ke depan
  o += kotak(3380, 262, 46, 98, '#c9c0a8') + noda(3380, 262, 46, 98, .5);
  B = 360;
  o += badan(3426, 224, 48, '#cf1f33') + kotak(3448, 128, 182, 86, '#f2c21a', 26) + kotak(3456, 135, 166, 72, 'url(#kaca)', 20) + ulang(4, i => bulat(3484 + i * 36, 184, 15, ['#f6e3cf', '#e79a4f', '#f6e3cf', '#e79a4f'][i]) + bulat(3479 + i * 36, 181, 2, '#3a2418') + bulat(3489 + i * 36, 181, 2, '#3a2418') + lonjong(3484 + i * 36, 189, 4, 2.4, '#3a2418')) + kotak(3440, 232, 196, 38, '#f2c21a', 16) + kotak(3444, 236, 188, 30, '#7c1420', 12) + toko(3436, 204, '#f7dfe2', '#f07f9a') + kotak(3402, 292, 92, 40, '#f3efe6', 1) + kotak(3402, 308, 92, 24, '#d5281e') + teks(3448, 304, 10, 'PARKIR KHUSUS', '#1b3b7a') + teks(3448, 322, 10, 'PELANGGAN RUKO', '#fff');
  papanNama('es_buah', 3440, 66, 196, 46, 38, '#ffffff'); papanNama('es_buah', 3444, 236, 188, 30, 20, '#ffffff');
  // gedung kaca dan tembok mural
  B = 344;
  o += badan(3650, 140, 96, '#8d9896') + kisi(3660, 110, 120, 130, 5, 4) + kotak(3650, 250, 140, 94, '#b9b3a5') + kotak(3668, 268, 104, 76, 'url(#rolling)') + noda(3650, 96, 140, 248, .25);
  o += pohon(3830, 300, .9) + kotak(3790, 262, 210, 84, '#c8bfae') + noda(3790, 262, 210, 84, .4) + `<g transform="translate(3802 332)">${ulang(6, i => isi(`M${i * 32} 0l4 -50h22l6 50h-10l-2 -16h-8l-2 16z`, ['#e8862a', '#1c1c1e', '#e8862a', '#2f86c9', '#e8862a', '#1c1c1e'][i], 'stroke="#111" stroke-width="3"') + isi(`M${i * 32 + 4} -2q6 -18 10 -8t8 6z`, '#d8232a'))}</g>`;
  B = 372;
  return o;
}
// Apartemen 19 lantai: krem, kolom balkon tegak, garis salem dari bawah ke atas, puncak bertingkat
function apartemen(x, w, y0, y1) {
  const lt = 19, h = (y1 - y0) / lt, n = Math.floor(w / 50);
  let o = kotak(x + 18, y0 + 26, w, y1 - y0, '#000', 0, 'opacity=".2"') + kotak(x, y0, w, y1 - y0, '#ece4d4');
  for (const [a, b, t] of [[0, 260, 34], [w * .42, 300, 46], [w - 330, 330, 30]]) o += kotak(x + a, y0 - t, b, t + 4, '#dccbb6') + kotak(x + a - 3, y0 - t - 5, b + 6, 7, '#b9a68e') + ulang(5, i => kotak(x + a + 20 + i * 50, y0 - t + 12, 14, 12, '#50707d'));
  o += kotak(x - 4, y0 - 6, w + 8, 9, '#c4b49c') + ulang(Math.ceil(w / 300), i => kotak(x + i * 300 + 250, y0, 50, y1 - y0, '#d89f86') + ulang(3, k => kotak(x + i * 300 + 256 + k * 16, y0, 5, y1 - y0, '#c07f66')));
  for (let l = 0; l < lt - 1; l++) { o += garis(`M${x} ${y0 + l * h}h${w}`, '#b9ac96', 1, 'opacity=".5"');
    for (let i = 0; i < n; i++) {
      const a = x + 12 + i * 50, b = y0 + 6 + l * h, k = i % 6;
      if (k === 5) continue;
      if (acak() > .55) jendelaMalam.push([a, b + 2, 16, h * .46]);
      o += kotak(a - 1, b + 1, 18, h * .46 + 2, '#fbf8f0') + kotak(a, b + 2, 16, h * .46, acak() > .85 ? '#8fa6ad' : '#4c6771') + garis(`M${a + 8} ${b + 2}v${h * .46}`, '#fbf8f0', 1.4);
      if (k === 1 || k === 3) o += kotak(a + 21, b + 1, 17, h * .7, '#33454c') + kotak(a + 18, b + h * .66, 23, 3, '#8f8674') + garis(`M${a + 19} ${b + h * .36}h21` + ulang(6, q => `M${a + 20 + q * 3.8} ${b + h * .36}v${h * .32}`), '#23272a', 1.3) + (acak() > .55 ? kotak(a + 22 + acak(0, 8), b + h * .34, 6, 9, WARNA[Math.floor(acak(0, 7))]) : '');
      else if (acak() > .5) o += kotak(a + 21, b + h * .3, 12, 8, '#d3d6d6', 1) + bulat(a + 26, b + h * .3 + 4, 2.8, '#8f9698');
    } }
  o += kotak(x, y1 - h, w, h, '#4a3a30') + ulang(Math.ceil(w / 60), i => kotak(x + i * 60, y1 - h, 14, h, '#d9692e')) + kotak(x, y0, w, y1 - y0, 'url(#samping)', 0, 'opacity=".4"') + noda(x, y0, w, y1 - y0, .22, '#6b5a48');
  return o;
}
const pylon = (kunci, x, y, w, h, warna, warnaTeks, uk, pita, t = 130) => { const o = kotak(x - 5, y - t, 10, t, '#7d8386') + lonjong(x, y, 16, 5, '#000', 'opacity=".3"') + kotak(x - w / 2 - 3, y - t - 3 - h, w + 6, h + 6, '#3b3f42', 3) + kotak(x - w / 2, y - t - h, w, h, warna, 2) + (pita || []).map((c, i) => kotak(x - w / 2, y - t - 9 + i * 3, w, 3, c)).join('') + kotak(x - w / 2, y - t - h, w, h, 'url(#terang)', 2); papanNama(kunci, x - w / 2, y - t - h, w, h - (pita ? 9 : 0), uk, warnaTeks); jendelaMalam.push([x - w / 2, y - t - h, w, h]); return o; };
const mobilAtas = (x, y, c) => kotak(x - 3, y + 4, 44, 88, '#000', 12, 'opacity=".25"') + kotak(x, y, 40, 86, c, 11) + kotak(x + 5, y + 22, 30, 15, '#2b3a42', 4) + kotak(x + 5, y + 66, 30, 10, '#2b3a42', 4) + kotak(x + 6, y + 38, 28, 27, '#fff', 3, 'opacity=".14"');
function dunia() {
  let o = kotak(0, 0, W, H, '#6d7a5c') + `<rect width="${W}" height="372" fill="url(#langit)"/>`;
  o += ulang(60, i => { const h = acak(40, 150); return kotak(i * 68, 372 - 130 - h, 72, h + 130, ['#a89a8c', '#9b8f86', '#b1a596', '#8f8d8c'][i % 4], 0, 'opacity=".75"') + ulang(3, k => kotak(i * 68 + 12 + k * 18, 372 - 118 - h, 9, 12, '#6d7174', 0, 'opacity=".6"')); });
  for (const [x, t] of [[1420, 20], [3560, 6]]) o += garis(`M${x - 13} 260L${x - 4} ${t}H${x + 4}L${x + 13} 260` + ulang(9, i => `M${x - 5 - i} ${t + 20 + i * 25}L${x + 6 + i} ${t + 42 + i * 25}M${x + 5 + i} ${t + 20 + i * 25}L${x - 6 - i} ${t + 42 + i * 25}`), '#b9564a', 2) + garis(`M${x} ${t}v-14`, '#777', 2);
  o += kampus() + gang(1490);
  for (const [x, w, t] of [
    [660, 190, { cat: '#c9b48e', papan: '#1f6fa8', teks: 'FOTOKOPI &amp; ATK', warnaTeks: '#fff', isi: 'rak' }], [850, 200, { lantai: 3, cat: '#a9b7a4', papan: '#f0ead9', teks: 'KOST PUTRI', warnaTeks: '#a3322a', isi: 'tutup' }],
    [1050, 260, { cat: '#dfe3e6', papan: '#ffffff', kunci: 'minimarket_a', panjang: 11, warnaTeks: '#1f4fa0', pita: ['#1f4fa0', '#f2c21a', '#d5281e'], isi: 'rak' }], [1310, 180, { cat: '#d3a184', papan: '#e8bd22', teks: 'PULSA TOKEN', warnaTeks: '#8b1f1a', isi: 'rak' }],
    [1640, 230, { cat: '#bcc3c4', papan: '#b5281f', teks: 'WARTEG', warnaTeks: '#ffe9a6', isi: 'warteg' }], [1870, 190, { lantai: 3, cat: '#e0cfa4', papan: '#24a0a8', teks: 'LAUNDRY KILOAN', warnaTeks: '#fff', isi: 'laundry' }],
    [2060, 200, { cat: '#ad8f7c', papan: '#24262b', teks: 'KERAMIK &amp; GRANIT', panjang: 16, warnaTeks: '#ff8c2e', isi: 'rak' }], [2260, 240, { cat: '#ece8e2', papan: '#ffffff', kunci: 'minimarket_b', panjang: 11, warnaTeks: '#c8231c', pita: ['#d5281e', '#f2c21a', '#1f4fa0'], isi: 'rak' }]]) o += ruko(x, w, t);
  o += deretKantor();
  // trotoar: paving rusak, tanah, dan debu di tepi
  const trotoar = (y, h, atas) => kotak(0, y, W, h, 'url(#paving)') + noda(0, y, W, h, .55) + ulang(26, () => { const x = acak(0, W), yy = y + acak(12, h - 8); return isi(`M${x} ${yy}q${acak(14, 30)} -${acak(8, 16)} ${acak(50, 90)} -2q10 ${acak(8, 14)} -${acak(20, 40)} 13q-40 4 -${acak(30, 50)} -11z`, '#9a7f5f', 'opacity=".8"'); }) + ulang(Math.ceil(W / 40), i => kotak(i * 40, atas ? y + h : y - 10, 40, 10, i % 2 ? '#d8d2c4' : '#33322f')) + noda(0, atas ? y + h : y - 10, W, 10, .7);
  o += trotoar(B, 68, true) + kotak(2500, 344, 1500, 96, '#a39a8b') + kotak(3426, 344, 224, 16, '#7c1420') + noda(2500, 344, 1500, 96, .55, '#6b5334') + ulang(34, () => lonjong(acak(2510, 3980), acak(364, 436), acak(18, 60), acak(4, 9), '#8a7050', 'opacity=".45"')) + ulang(9, i => garis(`M${2520 + i * 165} ${acak(372, 420)}l22 6l18 -9l26 7l14 -5`, '#5a5147', 2)) + ulang(5, i => kotak(2590 + i * 290, 404, 26, 14, '#3a3835') + ulang(5, k => garis(`M${2594 + i * 290 + k * 5} 405v12`, '#77726a', 1.4))) + kotak(0, B, 2500, 20, 'url(#bayangAtas)', 0, 'opacity=".6"') + kotak(2500, 344, 1500, 18, 'url(#bayangAtas)', 0, 'opacity=".6"') + trotoar(965, 70, false);
  const aspal = (y, h, bus) => { let a = kotak(0, y, W, h, '#57575a') + kotak(0, y, W, h, '#111', 0, 'filter="url(#kasar)" opacity=".42"') + noda(0, y, W, h, .4, '#1b1a1a');
    a += ulang(26, () => { const w = acak(60, 190), hh = acak(16, 34); return kotak(acak(0, W), y + acak(6, h - hh - 6), w, hh, acak() > .5 ? '#434447' : '#4b4a49', 3) ; });
    a += ulang(3, i => kotak(0, y + 22 + i * 46, W, 13, '#2c2c2e', 0, 'opacity=".22"'));
    a += ulang(Math.ceil(W / 90), i => kotak(i * 90 + 10, y + h / 2 - 2 + (bus ? 12 : -12), 48, 4, '#dfdbce', 0, `opacity="${acak(.35, .85)}"`)) + garis(`M0 ${y + 5}H${W}M0 ${y + h - 5}H${W}`, '#d8d4c8', 3, 'opacity=".45"');
    a += ulang(44, () => { const x = acak(0, W), yy = y + acak(14, h - 14); return garis(`M${x} ${yy}l${acak(10, 30)} ${acak(-8, 8)}l${acak(8, 24)} ${acak(-7, 7)}l${acak(6, 16)} ${acak(-6, 8)}`, '#2a2b2d', 1.4); });
    a += ulang(9, () => { const x = acak(0, W), yy = y + acak(20, h - 20), r = acak(12, 24); return lonjong(x, yy, r, r * .42, '#2b2a2a') + lonjong(x + 2, yy + 2, r * .8, r * .3, '#3a3530'); });
    a += ulang(5, () => { const x = acak(0, W), yy = y + acak(20, h - 16); return lonjong(x, yy, acak(30, 58), acak(7, 12), '#7f98a8', 'opacity=".5"') + lonjong(x - 8, yy - 2, 18, 3, '#d5e4ec', 'opacity=".5"'); });
    return a + ulang(60, () => lonjong(acak(0, W), acak() > .5 ? y + acak(2, 9) : y + h - acak(2, 9), acak(20, 60), acak(2, 5), '#a08a6a', 'opacity=".4"')); };
  o += aspal(450, 155, true) + aspal(800, 155, false);
  const zebra = (y, h) => kotak(2006, y, 118, h, '#4c4d50') + ulang(Math.floor(h / 24), i => kotak(2010, y + 6 + i * 24, 110, 13, '#e6e2d5', 0, `opacity="${acak(.72, .95)}"`)) + noda(2006, y, 118, h, .6, '#222');
  o += zebra(452, 151) + zebra(803, 150);
  // median
  o += kotak(0, 605, W, 195, '#77835a') + noda(0, 605, W, 195, .6, '#3d4a2c') + ulang(500, () => { const x = acak(0, W), y = acak(622, 786); return garis(`M${x} ${y}l-2 -6M${x} ${y}l1 -7M${x} ${y}l4 -5`, acak() > .5 ? '#93a563' : '#56683c', 1.2); });
  o += kotak(340, 612, 1300, 182, '#a19b91') + noda(340, 612, 1300, 182, .4);
  o += kotak(1640, 612, 1920, 182, '#a88d68') + noda(1640, 612, 1920, 182, .7, '#5f4a33') + kotak(1640, 612, 1920, 182, '#3a2c1c', 0, 'filter="url(#kasar)" opacity=".2"') + ulang(210, () => lonjong(acak(1650, 3550), acak(620, 786), acak(1.5, 4), acak(1, 2.6), acak() > .5 ? '#8a7252' : '#c6af88'));
  // bekas pondasi halte lama di lahan timur
  o += ulang(7, i => kotak(2380 + i * 180, 672, 22, 14, '#8d877d', 1) + kotak(2380 + i * 180, 748, 22, 14, '#8d877d', 1) + bulat(2386 + i * 180, 679, 2, '#4a4540') + bulat(2396 + i * 180, 755, 2, '#4a4540'));
  o += kotak(1996, 612, 138, 182, 'url(#paving)') + noda(1996, 612, 138, 182, .45) + kotak(2059, 612, 12, 182, 'url(#pemandu)');
  o += ulang(Math.ceil(W / 40), i => (i * 40 >= 2000 && i * 40 < 2120 ? '' : kotak(i * 40, 602, 40, 10, i % 2 ? '#d8d2c4' : '#33322f') + kotak(i * 40, 792, 40, 10, i % 2 ? '#33322f' : '#d8d2c4'))) + kotak(0, 800, W, 8, '#000', 0, 'opacity=".28"');
  for (const x of [70, 3680, 3860]) o += pohon(x, 735 + acak(-22, 22), acak(.8, .95));
  // sisi selatan: hotel, dealer, apartemen
  o += kotak(0, 1035, W, H - 1035, '#8f8a80') + noda(0, 1035, W, H - 1035, .45, '#4a4438') + ulang(28, i => kotak(1560 + i * 88, 1092, 3, 96, '#e6e2d5', 0, 'opacity=".55"'));
  o += kotak(0, 1160, 330, 560, '#ece5d4') + ulang(7, l => ulang(6, i => jendela(20 + i * 52, 1180 + l * 74, 32, 42, '#c9b98f'))) + kotak(-4, 1148, 338, 14, '#8a5a2b') + noda(0, 1160, 330, 560, .2);
  o += kotak(400, 1130, 1080, 90, '#c9cdce') + ulang(18, i => kotak(400 + i * 60, 1130, 2, 90, '#aeb3b5')) + kotak(400, 1220, 1080, 96, '#eceeed') + kotak(394, 1214, 1092, 10, '#8f9698') + kotak(400, 1312, 1080, 8, '#d8322a') + kotak(400, 1320, 1080, 120, '#23292d') + ulang(18, i => kotak(406 + i * 60, 1326, 50, 108, 'url(#kaca)') + (i % 3 ? '' : `<g transform="translate(${400 + i * 60} 1372) scale(.75)">${mobil('mpv', ['#d9dcde', '#8f1d1a', '#f2f1ec'][i / 3 % 3])}</g>`)) + noda(400, 1130, 1080, 310, .16) + kotak(400, 1440, 1080, 8, '#6d665c');
  o += ulang(9, i => garis(`M${440 + i * 125} 1216V1140`, '#d9dcdc', 3) + isi(`M${442 + i * 125} 1142q14 -6 30 2v20q-16 -8 -30 -2z`, ['#d8322a', '#2f6fb5', '#2f9a66', '#f2c21a'][i % 4]) + isi(`M${442 + i * 125} 1149q14 -6 30 2v6q-16 -8 -30 -2z`, '#fff'));
  papanNama('dealer', 760, 1226, 360, 80, 62, '#d8232a');
  o += apartemen(2050, 1480, 1176, 1746);
  o += kotak(3600, 1130, 400, 430, '#d8cbb4') + ulang(4, l => ulang(6, i => jendela(3624 + i * 62, 1156 + l * 92, 42, 50))) + kotak(3594, 1118, 412, 14, '#8d8577') + noda(3600, 1130, 400, 430, .3);
  o += ulang(15, i => mobilAtas(1586 + i * 176 + acak(0, 30), 1096, ['#d9dcde', '#26282b', '#f2f1ec', '#8f1d1a', '#56606a'][i % 5]));
  // atap minimarket selatan
  o += kotak(2620, 1066, 260, 96, '#000', 0, 'opacity=".22"') + kotak(2610, 1052, 260, 100, '#b9b4a9') + ulang(13, i => kotak(2610 + i * 20, 1052, 3, 100, '#a49f94')) + kotak(2610, 1046, 260, 9, '#1f4fa0');
  o += ulang(Math.ceil(W / 22), i => (i * 22 > 2200 && i * 22 < 2400) || (i * 22 > 860 && i * 22 < 1040) ? '' : garis(`M${i * 22} 1040V1070`, '#23272a', 3)) + garis('M0 1044H860M1040 1044H2200M2400 1044H4000M0 1064H860M1040 1064H2200M2400 1064H4000', '#23272a', 3);
  for (const x of [2150, 2560, 3130]) o += palem(x, 1112);
  for (const x of [380, 560, 740, 1180, 1340, 1520, 1760, 1950, 3020, 3260, 3560, 3900]) o += pohon(x, 1100 + acak(-6, 8), acak(.75, 1)) + semak(x - 50, 1076, 6);
  o += pylon('dealer', 1080, 1150, 150, 46, '#ffffff', '#c8102e', 28, undefined, 50) + pylon('apartemen', 2470, 1150, 200, 50, '#7a2f1d', '#fff3dc', 22, undefined, 50) + pylon('minimarket_a', 2900, 1150, 150, 50, '#ffffff', '#1f4fa0', 25, ['#1f4fa0', '#f2c21a', '#d5281e'], 50) + pylon('hotel', 180, 1150, 180, 46, '#2a2320', '#f0c96b', 25, undefined, 50);
  for (const [x, c, t] of [[960, '#d8322a', 'BUBUR AYAM'], [1290, '#e8b21c', 'ES TEH'], [1410, '#2f6fb5', 'GORENGAN']]) o += lonjong(x, 408, 52, 8, '#000', 'opacity=".3"') + kotak(x - 34, 358, 68, 40, '#b8332a', 2) + kotak(x - 34, 358, 68, 14, '#f0ead9') + teks(x, 369, 10, t, '#a3261e') + kotak(x - 30, 338, 60, 20, '#cfe0e2', 1, 'opacity=".7"') + roda(x - 20, 400, 8) + roda(x + 20, 400, 8) + garis(`M${x} 340V292`, '#ddd', 3) + isi(`M${x - 56} 312Q${x} 264 ${x + 56} 312Q${x + 42} 304 ${x + 28} 312Q${x + 14} 304 ${x} 312Q${x - 14} 304 ${x - 28} 312Q${x - 42} 304 ${x - 56} 312Z`, c) + isi(`M${x - 28} 312Q${x - 18} 284 ${x} 281Q${x + 18} 284 ${x + 28} 312Q${x + 14} 304 ${x} 312Q${x - 14} 304 ${x - 28} 312Z`, '#fff', 'opacity=".35"');
  // tiang listrik, kabel semrawut, lampu
  const tiang = [140, 655, 1060, 1480, 1868, 2258, 2700, 3030, 3390, 3800, 3990];
  for (const [a, b] of tiang.slice(1).map((t, i) => [tiang[i], t])) o += ulang(12, i => garis(`M${a} ${120 + i * 5}Q${(a + b) / 2} ${152 + i * 8 + acak(-10, 16)} ${b} ${120 + i * 5}`, '#17181a', acak(1, 2.4)));
  for (const t of tiang) o += kotak(t - 5, 96, 10, 290, '#8f8b84', 2) + kotak(t - 5, 96, 10, 290, 'url(#samping)', 2) + kotak(t - 26, 118, 52, 5, '#55524d') + kotak(t - 20, 134, 40, 4, '#55524d') + garis(`M${t} 162c26 6 20 32 -2 26s-18 -26 6 -24s16 26 -4 22`, '#17181a', 2) + kotak(t - 9, 310, 18, 24, '#e9e2cc', 1) + teks(t, 321, 6, 'SEDOT WC', '#b3261e') + teks(t, 330, 6, '24 JAM', '#1b3b7a');
  for (const x of [300, 1940, 3600]) o += kotak(x - 3, 470, 6, 148, '#5c6468') + garis(`M${x - 44} 474Q${x} 456 ${x + 44} 474`, '#5c6468', 5) + kotak(x - 58, 471, 24, 6, '#e8e4cf', 3) + kotak(x + 34, 471, 24, 6, '#e8e4cf', 3) + lonjong(x, 619, 11, 4, '#444');
  o += motor(720, 396, '#b3261e') + motor(790, 398, '#2b6c9b', -1) + motor(1110, 396, '#26282c') + motor(1180, 398, '#8a8f94', -1) + motor(1250, 396, '#b3261e') + motor(2110, 396, '#26282c') + motor(2180, 398, '#d9882a', -1) + motor(2320, 396, '#e6e2d8') + motor(2390, 398, '#3f8c57', -1) + ulang(4, i => motor(2590 + i * 44, 372, ['#26282c', '#b3261e', '#8a8f94', '#26282c'][i])) + motor(2930, 370, '#b3261e') + motor(3150, 370, '#3a3d42', -1) + motor(3330, 372, '#26282c') + motor(3385, 376, '#8a8f94', -1) + motor(3700, 374, '#e6e2d8') + pylon('minimarket_c', 2520, 432, 96, 74, '#ffffff', '#1f5fa8', 16, ['#2f9a66', '#2f9a66', '#2f86c9']) + pylon('es_krim', 3690, 432, 92, 66, '#d8232a', '#ffffff', 22) + pohon(3900, 432, .95);
  return o;
}
function cahaya() {
  let o = jendelaMalam.map(([x, y, w, h]) => kotak(x, y, w, h, '#ffbe63', 0, `opacity="${acak(.35, .62)}"`) + (w > 100 && y < 400 ? lonjong(x + w / 2, y + h + 26, w * .7, 36, 'url(#lampu)', 'opacity=".45"') : '')).join('');
  for (const x of [300, 1940, 3600]) o += ulang(2, i => bulat(x - 46 + i * 92, 474, 26, 'url(#lampu)') + lonjong(x - 46 + i * 92, 600, 250, 130, 'url(#lampu)', 'opacity=".7"'));
  o += lonjong(1735, 402, 150, 95, 'url(#lampu)') + bulat(1735, 334, 22, 'url(#lampuPutih)');
  o += lonjong(1812, 690, 170, 95, 'url(#lampu)', 'opacity=".9"') + lonjong(330, 330, 230, 70, 'url(#lampuPutih)', 'opacity=".6"') + lonjong(2920, 700, 620, 110, 'url(#lampuPutih)', 'opacity=".25"');
  return o + PAPAN.map(p => lonjong(p.x + p.w / 2, p.y + p.h / 2, p.w * .7, p.h * 1.3, 'url(#lampuPutih)', 'opacity=".28"')).join('');
}
// Halte: bentuk dari Street View (Sep 2026): lis atap merah bata, huruf putih di atap, jalusi, kaca kotak-kotak, panel biru, ramp beratap.
const HW = 1450, HH = 300, HX = 150;
const orangMini = (x, y, baju, kulit, celana, jilbab) => kotak(x - 7, y - 42, 6, 42, celana, 2) + kotak(x + 1, y - 42, 6, 42, celana, 2) + kotak(x - 9, y - 74, 18, 36, baju, 6) + kotak(x - 12, y - 71, 5, 28, baju, 2) + kotak(x + 7, y - 71, 5, 28, baju, 2) + bulat(x, y - 82, 8, kulit) + (jilbab ? isi(`M${x - 10} ${y - 66}Q${x - 11} ${y - 92} ${x} ${y - 92}Q${x + 11} ${y - 92} ${x + 10} ${y - 66}Z`, jilbab) + lonjong(x, y - 81, 5, 6, kulit) : isi(`M${x - 8} ${y - 82}a8 8 0 0 1 16 0q-8 -5 -16 0z`, '#1d1715'));
// Lorong beratap dari ramp ke zebra cross
const LW = 372, LH = 158;
function lorong() {
  let o = lonjong(186, 152, 184, 5, '#000', 'opacity=".22"') + isi('M0 22L12 6H360L372 22V32H0Z', '#8a8272') + isi('M0 22L12 6H360L372 22Z', '#c9c2ae') + ulang(24, i => garis(`M${14 + i * 15} 7L${4 + i * 15.8} 22`, '#a49c88', 1.6)) + kotak(0, 30, 372, 4, '#4c4e55') + noda(0, 6, 372, 26, .5);
  o += ulang(5, i => kotak(12 + i * 85, 32, 7, 118, '#4c4e55') + kotak(12 + i * 85, 32, 2.4, 118, '#85878d') + kotak(8 + i * 85, 142, 15, 11, '#8f8c85', 1));
  return o + kotak(196, 38, 78, 34, '#1d2430', 2) + teks(235, 48, 7, 'RUTE TUJUAN', '#cfd6df') + teks(244, 58, 6.4, 'TEGAL MAMPANG', '#fff') + teks(244, 67, 6.4, 'PANCORAN', '#fff') + garis('M210 60h-8l3 -3M202 60l3 3', '#fff', 1.6);
}
function halte() {
  const g = '#6f7178', gt = '#4c4e55', putih = '#d9dcdc', x0 = 14, x1 = 1000, ya = 84, yw = 118, yl = 262;
  let o = `<g transform="translate(${HX} 0)">` + lonjong(600, 292, 690, 10, '#000', 'opacity=".28"') + kotak(x0, yl, x1 - x0, 30, '#5d5f64') + kotak(x0, yl, x1 - x0, 7, '#86888d') + noda(x0, yl, x1 - x0, 30, .5);
  o += kotak(x0 + 4, yw, x1 - x0 - 8, yl - yw, '#c9cbc3') + kotak(x0 + 4, yl - 26, x1 - x0 - 8, 26, '#a9a08c') + kotak(x0 + 4, yl - 17, x1 - x0 - 8, 5, '#d9a92c');
  const n = 9, lb = (x1 - x0 - 12) / n;
  for (let i = 0; i < n; i++) {
    const x = x0 + 12 + i * lb, w = lb - 12, ya2 = yw + 30; let panel = '';
    if (i === 2 || i === 6) { // pintu peron terbuka, papan pijakan
      o += kotak(x, ya2, w, yl - ya2, '#8f9a9c') + kotak(x, yl - 20, w, 20, '#c9b58c') + kotak(x + 6, ya2 + 3, 58, 12, '#4a4fa8', 1) + kotak(x, ya2, 7, yl - ya2, putih) + kotak(x + w - 7, ya2, 7, yl - ya2, putih);
      o += kotak(x - 8, yl - 1, w + 16, 14, '#9a9da0', 1) + kotak(x + 6, yl + 2, w - 12, 8, '#e3b52c', 1) + teks(x + w / 2, yl + 8.6, 6.5, 'HATI-HATI MELANGKAH', '#2a2418') + kotak(x + 2, yl + 13, 5, 16, gt) + kotak(x + w - 7, yl + 13, 5, 16, gt);
      o += orangMini(x + 34, yl - 3, '#6f8fb0', '#8a5a3c', '#2b2d33') + orangMini(x + 58, yl - 6, ['#1f2024', '#e9e6de'][i / 4 | 0], '#a06a45', '#b89a6a') + (i === 2 ? orangMini(x + 82, yl - 4, '#d8d2c6', '#8a5a3c', '#3b4a63', '#c77f9a') : '');
    } else if (i === 0) { // dinding ujung tertutup panel
      o += kotak(x, ya2, w, yl - ya2, '#c3c4bf') + noda(x, ya2, w, yl - ya2, .5) + garis(`M${x + w / 2} ${ya2}V${yl}M${x} ${ya2 + 58}h${w}`, '#6f7178', 4);
    } else if (i === 4 || i === 7) o += kotak(x, ya2, w, yl - ya2, '#55585c') + ulang(16, k => kotak(x, ya2 + 2 + k * 7, w, 3.6, putih));
    else {
      o += kotak(x, ya2, w, yl - ya2, 'url(#kaca)', 0, 'opacity=".42"') + kotak(x, ya2 + 46, w, 5, '#e9ede8', 0, 'opacity=".4"') + isi(`M${x + 12} ${yl - 4}l46 -106h15l-46 106z`, '#fff', 'opacity=".22"') + kotak(x + 16, yl - 34, w - 32, 5, '#8d9194') + kotak(x + 22, yl - 29, 3, 20, '#8d9194') + kotak(x + w - 26, yl - 29, 3, 20, '#8d9194');
      if (i === 3 || i === 5) panel = kotak(x, ya2 + 26, w, 36, '#1f78d1') + (i === 3 ? kotak(x + 8, ya2 + 32, 20, 24, '#fff', 2) + kotak(x + 11, ya2 + 35, 14, 10, '#1f78d1', 1) + teks(x + 18, ya2 + 53, 6.5, 'BRT', '#1f78d1') + bulat(x + 46, ya2 + 44, 12, '#7a72d8', 'stroke="#fff" stroke-width="1.4"') + teks(x + 46, ya2 + 43, 9, '13', '#fff') + teks(x + 46, ya2 + 52, 9, '12', '#fff') : '') + kotak(x + w - 24, ya2 + 26, 24, 36, '#eef3f7') + ulang(3, k => garis(`M${x + w - 32 + k * 6} ${ya2 + 28}l10 16l-10 16`, k ? '#1f78d1' : '#fff', 2.4));
      if (i === 5) PAPAN_HALTE.push({ kunci: 'halte', x: x + 1, y: ya2 + 26, w: w - 32, h: 36, ukuran: 13, warna: '#ffffff', dua: true });
      o += ulang(4, k => garis(`M${x + k * w / 3} ${ya2}V${yl}`, putih, 3)) + ulang(5, k => garis(`M${x} ${ya2 + k * (yl - ya2) / 4}h${w}`, putih, 3)) + panel;
    }
    o += kotak(x, yw + 4, w, 26, '#3f4146') + ulang(4, k => kotak(x, yw + 7 + k * 6, w, 2.8, putih)) + garis(`M${x + w / 2} ${yw + 4}v26`, putih, 3);
  }
  o += ulang(n + 1, i => { const x = x0 + 1 + i * lb; return kotak(x, yw, 11, yl - yw + 5, g) + kotak(x, yw, 3.5, yl - yw + 5, '#a2a4aa') + kotak(x + 9, yw, 2, yl - yw + 5, gt); });
  // ramp beratap dengan pagar krem
  o += kotak(x1 - 4, 98, 236, 15, gt, 2) + kotak(x1 - 4, 98, 236, 5, '#85878d', 2) + isi(`M${x1} ${yl}H1150L1290 288V292H${x1}Z`, '#77797d') + garis(`M${x1} ${yl}H1150L1290 288`, '#c9b58c', 6);
  o += ulang(3, i => { const x = x1 + 12 + i * 104, y = i === 2 ? yl + 12 : yl; return kotak(x, 112, 13, y - 112, g) + kotak(x, 112, 4, y - 112, '#a2a4aa'); });
  o += isi(`M${x1 + 6} 118l26 0l-24 144h-12z`, gt) + kotak(1050, 134, 58, 66, '#26282d', 2) + kotak(1054, 138, 50, 58, '#dfe3e0') + ulang(4, i => garis(`M1058 ${150 + i * 12}q14 -12 24 0t18 -4`, ['#c33', '#36a', '#383', '#e90'][i], 2));
  o += garis(`M${x1 + 8} 214H1150L1288 244M${x1 + 8} 222H1150L1288 252`, '#e6dfc6', 5) + ulang(17, i => { const x = x1 + 14 + i * 17, d = Math.max(0, x - 1150) * .19; return garis(`M${x} ${218 + d}V${yl + d}`, '#e6dfc6', 3.5); }) + garis(`M${x1 + 8} 206H1150L1288 234`, '#c3c9cc', 4);
  // lis atap merah bata yang miring keluar
  o += isi(`M2 ${ya + 38}L16 ${ya}H1000L1012 ${ya + 38}Z`, '#b9452f') + isi(`M2 ${ya + 38}L16 ${ya}H1000L1012 ${ya + 38}Z`, 'url(#terang)') + ulang(13, i => garis(`M${30 + i * 76} ${ya}l-3 38`, '#7c2a1c', 1.6, 'opacity=".6"')) + kotak(14, ya - 5, 988, 7, '#d9694d', 2) + isi(`M2 ${ya + 38}H1012L1008 ${ya + 44}H6Z`, '#5b2116') + noda(2, ya, 1008, 40, .4);
  // huruf di atas atap berdiri di rangka
  o += garis(`M150 ${ya - 12}H870`, '#3a3c40', 4) + ulang(10, i => garis(`M${160 + i * 78} ${ya - 12}V${ya - 2}`, '#3a3c40', 4)) + kotak(160, 24, 40, 48, '#fff', 5) + kotak(167, 31, 26, 20, '#3a3c40', 3) + bulat(171, 58, 3, '#3a3c40') + bulat(189, 58, 3, '#3a3c40') + bulat(232, 48, 24, '#6b5fc7', 'stroke="#fff" stroke-width="3"') + teks(232, 45, 17, '13', '#fff') + teks(232, 63, 17, '12', '#fff');
  PAPAN_HALTE.push({ kunci: 'halte', x: 268, y: 14, w: 610, h: 64, ukuran: 58, warna: '#ffffff', huruf: true });
  // tenda kecil oranye di atas pintu dan dinding ujung yang miring
  for (const i of [2, 6]) o += isi(`M${x0 + 6 + i * lb} ${yw + 30}h${lb}l5 9h-${lb + 10}z`, '#d0573a');
  o += isi(`M${x1 - 100} ${yl}L${x1 - 64} ${yw + 2}h12L${x1 - 86} ${yl}Z`, gt);
  // ujung barat: papan nama gelap, toren air di menara besi, pot bunga
  o += kotak(-52, 66, 128, 40, '#2b2d31', 2) + kotak(-52, 66, 128, 4, '#4b4e54') + bulat(-38, 88, 8, '#7a72d8', 'stroke="#fff" stroke-width="1"') + teks(-38, 91, 7, '13', '#fff');
  PAPAN_HALTE.push({ kunci: 'halte', x: -28, y: 68, w: 102, h: 38, ukuran: 12, warna: '#ffffff' });
  o += garis('M-74 288L-64 196M-14 288L-24 196M-72 262H-16M-68 228H-20M-72 262L-22 228M-16 262L-66 228', '#26282b', 5) + kotak(-80, 190, 72, 7, '#26282b') + kotak(-73, 128, 58, 62, '#1f3fa6', 8) + kotak(-73, 128, 16, 62, '#4a6bd0', 8) + ulang(3, i => garis(`M-73 ${146 + i * 13}h58`, '#152c78', 2)) + lonjong(-44, 129, 24, 7, '#3354b8') + kotak(-52, 118, 16, 9, '#1a358c', 2);
  o += isi('M-134 262H-90L-96 292H-128Z', '#a39d92') + kotak(-138, 256, 52, 9, '#bdb7ab', 2) + semak(-132, 248, 3) + bulat(-122, 238, 3, '#e0457b') + bulat(-104, 236, 3, '#e0457b') + bulat(-96, 246, 3, '#e0457b');
  PAPAN_HALTE.forEach(p => { p.x += HX; });
  return o + '</g>';
}
// ---------- Kendaraan (menghadap kanan) ----------
const roda = (x, y, r) => bulat(x, y, r, '#17181a') + bulat(x, y, r * .58, '#a9afb3') + bulat(x, y, r * .2, '#4a4f53') + ulang(5, i => garis(`M${x} ${y}L${x + Math.cos(i * 1.256) * r * .52} ${y + Math.sin(i * 1.256) * r * .52}`, '#5d6367', 1.4));
function bus(j) { // 12 m: 480 x 136. Corak disederhanakan dari foto armada.
  const c = { biru: ['#f4f5f3', '#1f4f97'], listrik_merah: ['#f6f4f0', '#d8232a'], listrik_biru: ['#f4f7f9', '#1c5fb0'], lama: ['#e9e6df', '#7c1f2b'] }[j];
  const badan = 'M6 118V26Q6 12 20 11H452Q468 12 472 28L478 74V112Q478 118 470 118Z';
  let o = lonjong(240, 128, 240, 7, '#000', 'opacity=".35"') + `<clipPath id="b"><path d="${badan}"/></clipPath>` + isi(badan, c[0]) + '<g clip-path="url(#b)">';
  if (j === 'biru') o += isi('M372 0H480V136H330Q372 96 372 0Z', c[1]) + isi('M0 0H480V20H0Z', c[1]) + isi('M356 136Q396 90 390 70H372Q372 104 330 136Z', '#f28a1e');
  if (j === 'listrik_merah') o += kotak(0, 0, 480, 30, c[1]) + isi('M392 0H480V136H300Z', c[1]) + isi('M0 0H40L96 136H0Z', c[1]);
  if (j === 'listrik_biru') o += kotak(0, 0, 480, 24, c[1]) + isi('M402 0H480V136H376Z', c[1]) + isi('M0 0H52L0 90Z', c[1]) + `<g opacity=".95">${garis('M60 130L128 20M96 130L164 20M128 130L60 20', c[1], 9)}</g>` + kotak(0, 106, 480, 14, c[1]);
  if (j === 'lama') o += kotak(0, 0, 480, 32, c[1]) + kotak(0, 88, 480, 6, c[1]) + kotak(0, 98, 480, 3, '#e8a13a');
  o += '</g>' + kotak(16, 32, 436, 46, '#171b20', 5) + ulang(9, i => kotak(20 + i * 47, 35, 43, 40, 'url(#kacaBus)', 2)) + isi('M446 30H466Q470 32 472 46L476 76H446Z', '#1b2126') + isi('M450 34H463L470 72H450Z', '#6f8b98');
  for (const x of [128, 330]) o += kotak(x, 34, 52, 82, '#20262b', 2) + ulang(2, k => kotak(x + 3 + k * 24, 38, 21, 72, '#5b7380', 1)) + garis(`M${x + 26} 36V114`, '#111', 1.5);
  o += roda(84, 114, 17) + roda(406, 114, 17) + kotak(470, 88, 8, 11, '#fff6cf', 2) + kotak(4, 84, 5, 16, '#d8362a', 1) + kotak(396, 14, 62, 13, '#0d0f11', 2) + kotak(130, 3, 200, 10, '#c9ced1', 4) + isi(badan, 'url(#terang)', 'opacity=".7"');
    return o;
}
function mobil(j, c) { // 176 x 76
  const b = { mpv: ['M5 58V32L14 11Q17 6 26 6H112Q122 6 128 12L144 30L164 35Q172 38 172 48V58Q172 62 166 62H9Q5 62 5 58Z', 'M20 13H42V31H14ZM47 13H80V31H47ZM85 13H112Q118 13 122 17L134 31H85Z'], angkot: ['M5 60V12Q6 4 16 4H132Q142 4 148 14L160 34L168 38Q172 42 172 50V60Q172 63 166 63H9Q5 63 5 60Z', 'M14 12H46V32H14ZM51 12H86V32H51ZM91 12H122V32H91ZM127 12H132Q138 13 142 19L150 32H127Z'], suv: ['M4 60V26L11 7Q14 3 24 3H110Q119 3 124 9L138 26L164 32Q172 34 172 44V60Q172 63 166 63H8Q4 63 4 60Z', 'M19 10H40V27H13ZM45 10H76V27H45ZM81 10H108Q114 10 118 14L128 27H81Z'], kecil: ['M14 58V40Q16 33 26 31L46 13Q50 9 58 9H100Q110 9 116 15L132 32L156 37Q164 40 164 48V58Q164 62 158 62H18Q14 62 14 58Z', 'M54 16H82V32H38ZM87 16H100Q106 16 110 20L122 32H87Z'], boks: ['M4 60V6Q4 2 8 2H112Q116 2 116 6V16H140Q148 16 152 24L162 40L170 44Q173 46 173 52V60Q173 63 168 63H8Q4 63 4 60Z', 'M122 22H138Q143 22 146 27L152 40H122Z'] }[j];
  let o = lonjong(88, 71, 84, 5, '#000', 'opacity=".35"') + isi(b[0], c) + isi(b[0], 'url(#terang)') + isi(b[1], '#1c2429') + isi(b[1], 'url(#kaca)', 'opacity=".5"');
  if (j === 'angkot') o += (c === '#f1f1ec' ? kotak(6, 38, 165, 6, '#2f9a56') + kotak(6, 44, 165, 6, '#d8322a') : kotak(6, 38, 165, 8, '#f3f3ee')) + kotak(34, 0, 84, 4, '#8b9094', 1);
  if (j === 'boks') o += kotak(8, 6, 104, 50, '#e9e6dd', 1) + ulang(10, i => kotak(12 + i * 10, 6, 1.5, 50, '#c9c5b9')) + noda(8, 6, 104, 50, .35);
  else o += garis('M20 44H164', '#000', 1, 'opacity=".3"') + garis('M84 33V60M130 34V58', '#000', 1, 'opacity=".35"') + kotak(92, 40, 9, 2.6, '#111', 1, 'opacity=".6"') + kotak(62, 40, 9, 2.6, '#111', 1, 'opacity=".6"');
  return o + kotak(6, 58, 164, 6, '#1e2022', 2) + roda(42, 60, 12.5) + roda(136, 60, 12.5) + kotak(163, 42, 9, 7, '#fff4c8', 2) + kotak(j === 'kecil' ? 14 : 4, 38, 5, 10, '#d8362a', 1);
}
function pemotor(c, jaket, helm, celana, barang) { // 84 x 86
  return `<svg x="0" y="0" width="84" height="88" viewBox="-42 -80 84 88">${motor(0, 0, c)}${barang ? kotak(-37, -52, 20, 21, '#2f8f4e', 2) + kotak(-37, -52, 20, 5, '#256f3d', 2) : ''}${garis('M-9 -31L8 -28L6 -10', celana, 8)}${kotak(1, -12, 13, 5, '#2a2320', 2)}${isi('M-18 -30Q-18 -54 -5 -58Q5 -57 6 -46L3 -28Z', jaket)}${isi('M-18 -30Q-18 -54 -11 -56L-12 -29Z', '#000', 'opacity=".22"')}${garis('M-2 -50Q8 -44 15 -38', jaket, 6.5)}${bulat(16, -38, 3, '#8d5f40')}${bulat(1, -66, 9.5, helm)}${isi('M3 -70Q11 -70 10.5 -62L4 -61Z', '#1f262b')}${isi('M-7 -70Q-4 -76 2 -75', 'none', 'stroke="#fff" stroke-width="1.6" opacity=".6"')}</svg>`;
}

// ---------- Orang ----------
// Sel 96x128, kaki di y=120. arah: depan | samping | belakang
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
const lembar = p => ['depan', 'samping', 'belakang'].map((a, r) => ulang(7, i => `<svg x="${i * 96}" y="${r * 128}" width="96" height="128" viewBox="0 0 96 128">${orang(p, a, i ? (i - 1) / 6 : -1)}</svg>`)).join('');

// ---------- Benda ----------
const papanRambu = (jenis) => {
  const kaki = lonjong(40, 106, 24, 5, '#000', 'opacity=".3"') + garis('M32 60L24 105M48 60L56 105', '#8b9296', 4) + garis('M28 88H52', '#8b9296', 3);
  if (jenis === 'lambat') return kaki + isi('M40 4L76 40L40 76L4 40Z', '#1c1c1c') + isi('M40 8L72 40L40 72L8 40Z', '#ffc21c') + teks(40, 38, 11, 'KURANGI', '#1c1c1c') + teks(40, 48, 8.2, 'KECEPATAN', '#1c1c1c');
  if (jenis === 'seberang') return kaki + kotak(6, 6, 68, 64, '#fff', 5) + kotak(9, 9, 62, 58, '#1a62b0', 4) + isi('M40 15L63 55H17Z', '#fff') + bulat(41, 29, 3.2, '#111') + garis('M41 33L39 42L34 50M39 42L45 50M35 37L41 35L46 40', '#111', 3) + teks(40, 64, 8, 'LEWAT SINI', '#fff');
  return kaki + kotak(4, 8, 72, 60, '#fff', 4) + kotak(4, 8, 72, 20, '#d5281e', 4) + teks(40, 23, 13, 'AWAS', '#fff') + teks(40, 43, 12, 'AREA', '#1c1c1c') + teks(40, 57, 12, 'PROYEK', '#1c1c1c');
};
const seng = (w, h) => { let o = kotak(0, 4, w, h - 4, '#2f7f9e') + ulang(Math.floor(w / 8), i => kotak(i * 8, 4, 3, h - 4, '#54a5c1') + kotak(i * 8 + 5, 4, 2, h - 4, '#1d5a73'));
  return o + kotak(0, 24, w, 13, '#f3efe3') + ulang(Math.ceil(w / 22), i => isi(`M${i * 22} 24h11l-8 13h-11z`, '#e2521f')) + kotak(0, 4, w, h - 4, '#3a2a18', 0, 'filter="url(#noda)" opacity=".4"') + kotak(0, 2, w, 5, '#8c6239', 1) + kotak(0, h - 5, w, 5, '#1b3b49', 0, 'opacity=".6"') + kotak(-1, 0, 7, h, '#8c6239', 1) + kotak(w - 6, 0, 7, h, '#6f4b2a', 1); };
const warung = () => lonjong(105, 172, 104, 12, '#000', 'opacity=".32"') + kotak(12, 40, 6, 130, '#6f4b2a') + kotak(192, 40, 6, 130, '#6f4b2a') + kotak(18, 46, 174, 84, '#3c2b21') + ulang(3, r => kotak(22, 70 + r * 22, 166, 4, '#a47a4e')) + ulang(3, r => ulang(12, i => kotak(26 + i * 13.5, 70 + r * 22 - 14, 9, 14, ['#c93a2c', '#f0c33c', '#2f8f5b', '#efe7d4', '#3a7fb0'][(i * 2 + r) % 5], 1.5))) + ulang(9, i => garis(`M${30 + i * 19} 46v9`, '#ccc', 1) + kotak(25 + i * 19, 54, 10, 17, ['#7a3c1e', '#d8a13a', '#b3261e'][i % 3], 1)) + kotak(4, 118, 202, 8, '#c99a61', 2) + kotak(8, 126, 194, 44, '#e2562a') + kotak(8, 126, 194, 44, 'url(#terang)') + teks(105, 145, 17, 'WARUNG MPOK LEHA', '#fff6dc') + teks(105, 161, 11, 'KOPI • GORENGAN • MIE REBUS', '#ffd98a') + kotak(20, 92, 52, 27, '#bfe0e4', 2, 'opacity=".85"') + ulang(7, i => lonjong(27 + i * 6.4, 113 - (i % 2) * 5, 6, 4, i % 3 ? '#c9822e' : '#a85f1e')) + isi('M160 118V104q0 -5 8 -5h8q8 0 8 5v14z', '#aab2b5') + garis('M184 106q8 2 5 9', '#aab2b5', 3) + ulang(3, i => kotak(118 + i * 12, 109, 8, 10, '#f3ead8', 1) + kotak(119 + i * 12, 111, 6, 7, '#5a3118', 1))
  + isi('M-2 48L14 12H196L212 48Z', '#d43d2a') + ulang(6, i => isi(`M${12 + i * 33.6} 48L${26 + i * 29} 12h14.5L${29 + i * 33.6} 48Z`, '#f6eedc')) + ulang(12, i => isi(`M${-2 + i * 17.8} 48h17.8q-1 11 -8.9 11t-8.9 -11z`, i % 2 ? '#e9dfc8' : '#b52f1f')) + kotak(-2, 46, 214, 3, '#000', 0, 'opacity=".2"');
const tenda = () => lonjong(95, 128, 92, 12, '#000', 'opacity=".22"') + ulang(2, i => kotak(12 + i * 162, 40, 5, 90, '#b7bec1', 1)) + isi('M2 46L24 8H166L188 46Q95 60 2 46Z', '#2b6cb3') + isi('M2 46L24 8H70L60 52Q30 50 2 46Z', '#3f86cf') + isi('M120 8H166L188 46Q160 51 128 52Z', '#1f548f') + garis('M2 46Q95 60 188 46', '#173e6b', 2);
const bahan = () => lonjong(60, 72, 60, 9, '#000', 'opacity=".3"') + ulang(5, i => kotak(4 + i * 2, 62 - i * 5, 74, 5, i % 2 ? '#b98a55' : '#d1a56c', 1) + kotak(76 + i * 2, 62 - i * 5, 4, 5, '#8a6236', 1)) + `<g transform="translate(12 6) skewX(-14)">${kotak(8, 0, 62, 33, '#2f7f9e') + ulang(8, i => kotak(8 + i * 8, 0, 3, 33, '#54a5c1'))}</g>` + kotak(84, 44, 32, 25, '#d23a26', 3) + kotak(84, 44, 32, 7, '#a42a1a', 3) + garis('M92 44v-6h16v6', '#2a2a2a', 3) + kotak(97, 54, 7, 5, '#e8d9a0', 1);
const patok = () => isi('M4 6L10 0L16 6V58L10 70L4 58Z', '#c79257') + isi('M10 0L16 6V58L10 70Z', '#8d6032') + kotak(4, 9, 12, 9, '#e0401f') + garis('M7 24V52', '#a87443', 1.2);
const palu = () => garis('M8 60L30 16', '#a87443', 6) + `<g transform="rotate(26 32 13)">${kotak(16, 4, 34, 16, '#5d666b', 3)}${kotak(16, 4, 34, 5, '#9aa3a8', 3)}</g>`;
const meteran = () => kotak(2, 4, 32, 30, '#f5bd1f', 7) + bulat(17, 19, 9, '#2a2a2a') + bulat(17, 19, 4, '#f5bd1f') + kotak(32, 27, 11, 5, '#f7f3df') + kotak(42, 25, 3, 9, '#888');
const potret = (p, vb) => `<svg width="240" height="240" viewBox="${vb}">${orang(p, 'depan', -1, false)}</svg>`;

const HASIL = [
  ['dunia', W, H, 1.5, dunia()], ['cahaya', W, H, .5, cahaya()], ['halte', HW, HH, 1.5, halte()], ['lorong', LW, LH, 1.5, lorong()],
  ...['biru', 'listrik_merah', 'listrik_biru', 'lama'].map(j => [`bus_${j}`, 480, 136, 1.5, bus(j)]),
  ...[['mpv', '#5fb4d6'], ['mpv', '#1f2124'], ['mpv', '#eeeeea'], ['suv', '#1f2124'], ['suv', '#f1f0ec'], ['suv', '#7b1f1d'], ['kecil', '#c33a26'], ['mpv', '#b9bec2'], ['kecil', '#e2b52c'], ['boks', '#2f5f93'], ['angkot', '#2a78c4'], ['angkot', '#f1f1ec']].map(([j, c], i) => [`mobil_${i}`, 176, 76, 1.5, mobil(j, c)]),
  ...[['#b3261e', '#2c3035', '#e8e6e0', '#3b4a63'], ['#26282c', '#2f8f4e', '#2f8f4e', '#26282c', 1], ['#e6e2d8', '#56606a', '#1f2124', '#3b4a63'], ['#2b6c9b', '#8a2f2a', '#c9ccce', '#3a3430'], ['#26282c', '#b98a3a', '#7b1f1d', '#3b4a63'], ['#8a8f94', '#2f8f4e', '#1f2124', '#2c3035', 1]].map((a, i) => [`motor_${i}`, 84, 88, 1.5, pemotor(...a)]),
  ['raka', 672, 384, 2, lembar(RAKA)], ['leha', 96, 128, 2, orang(LEHA, 'depan', -1)], ['ratna', 96, 128, 2, orang(RATNA, 'depan', -1)], ['dirman', 96, 128, 2, orang(DIRMAN, 'depan', -1)],
  ['potret_raka', 240, 240, 1.5, potret(RAKA, '24 14 48 48')], ['potret_leha', 240, 240, 1.5, potret(LEHA, '24 18 48 48')], ['potret_ratna', 240, 240, 1.5, potret(RATNA, '24 14 48 48')], ['potret_dirman', 240, 240, 1.5, potret(DIRMAN, '24 14 48 48')],
  ['rambu_lambat', 80, 112, 2, papanRambu('lambat')], ['rambu_seberang', 80, 112, 2, papanRambu('seberang')], ['rambu_proyek', 80, 112, 2, papanRambu('proyek')],
  ['seng', 300, 66, 2, seng(300, 66)], ['warung', 212, 186, 2, warung()], ['tenda', 190, 142, 2, tenda()], ['bahan', 120, 82, 2, bahan()], ['patok', 20, 70, 2, patok()], ['palu', 56, 64, 2, palu()], ['meteran', 46, 38, 2, meteran()],
  ['ikon', 256, 256, 1, kotak(0, 0, 256, 256, '#e2562a', 52) + kotak(0, 176, 256, 80, '#4a4b4e', 0) + ulang(4, i => kotak(18 + i * 62, 208, 38, 12, '#ece8db')) + `<svg x="20" y="8" width="216" height="216" viewBox="22 12 52 52">${orang(RAKA, 'depan', -1, false)}</svg>`],
];
const huruf = ['ExtraBold'].map(w => `@font-face{font-family:B;font-weight:800;src:url(data:font/ttf;base64,${readFileSync(join(AKAR, `aset/font/Barlow-${w}.ttf`)).toString('base64')})}`).join('');
const br = await chromium.launch();
for (const [nama, w, h, skala, svg] of HASIL) {
  const pg = await br.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: skala });
  await pg.setContent(`<style>${huruf}body{margin:0;background:transparent}svg{display:block;font-family:B}</style><svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg">${DEFS}${svg}</svg>`);
  await pg.evaluate(() => document.fonts.load('800 20px B')); await pg.waitForTimeout(80);
  // Dunia dipotong tiga supaya tiap tekstur muat di batas 4096 px HP.
  if (nama === 'dunia') for (let i = 0; i < 3; i++) writeFileSync(join(AKAR, `aset/gambar/dunia_${i}.png`), await pg.screenshot({ clip: { x: i * 1334, y: 0, width: Math.min(1334, w - i * 1334), height: h } }));
  else writeFileSync(join(AKAR, `aset/gambar/${nama}.png`), await pg.screenshot({ omitBackground: true }));
  await pg.close();
}
await br.close();
writeFileSync(join(AKAR, 'data/papan.json'), JSON.stringify({ papan: PAPAN, halte: PAPAN_HALTE }, null, 1) + '\n');
