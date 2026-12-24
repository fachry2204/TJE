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
const W = 4000;
let B = 372; // garis bawah deretan bangunan utara; ruko di seberang halte mundur sedikit karena punya lahan parkir
// Papan nama merek tidak digambar di sini: letaknya ditulis ke data/papan.json, tulisannya dari data/merek.json.
// Sisi depan tiap gedung digambar di sini, badan 3D-nya dibangun scripts/dunia/kota.gd dari daftar GEDUNG dan TONJOL (bagian yang menonjol keluar).
const PAPAN = [], GEDUNG = [], TONJOL = [];
const gedung = (x, w, atas, muka, d = 320) => { GEDUNG.push({ x, w, atas, bawah: B, muka, d }); return ''; };
const tonjol = (x, y, w, h, d) => { TONJOL.push({ x, y, w, h, d }); return ''; };
const papanNama = (kunci, x, y, w, h, ukuran, warna) => { tonjol(x, y, w, h, 10); PAPAN.push({ kunci, x: Math.round(x), y: Math.round(y), w: Math.round(w), h: Math.round(h), ukuran, warna }); return ''; };
const noda = (x, y, w, h, k = .28, c = '#4a3a28') => kotak(x, y, w, h, c, 0, `filter="url(#noda)" opacity="${k}"`);
const semak = (x, y, n) => ulang(n, i => bulat(x + i * 17, y + acak(-4, 4), acak(12, 19), ['#35653a', '#4b8446', '#2d5a34'][i % 3]));
const jendelaMalam = [];
const WARNA = ['#d9482b', '#e6b533', '#3d8fb8', '#f0ece1', '#5ba363', '#8c4fa0', '#e87f34'];
const jendela = (x, y, w, h, bingkai = '#efe9dc') => { if (acak() > .4) jendelaMalam.push([x, y, w, h]); return kotak(x - 3, y - 3, w + 6, h + 6, bingkai, 1) + kotak(x, y, w, h, 'url(#kaca)') + garis(`M${x + w / 2} ${y}v${h}`, bingkai, 2.5) + isi(`M${x + 4} ${y + h * .4}l${h * .3} -${h * .3}h6l-${h * .4} ${h * .4}z`, '#fff', 'opacity=".25"'); };
// Ruko: t = { lantai, cat, papan, teks | kunci, warnaTeks, isi }
function ruko(x, w, t) {
  const lantai = t.lantai || 2, atas = B - 138 - (lantai - 1) * 76;
  gedung(x, w, atas - 8, 320); if (!t.kunci) tonjol(x + 5, B - 134, w - 10, 36, 10);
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
  B = 330; gedung(20, 290, 30, -200, 480); gedung(330, 320, 52, -200, 480); B = 372;
  for (const [x, w, y] of [[20, 290, 40], [330, 320, 62]]) {
    o += kotak(x, y, w, 330 - y, '#e9e4d6') + kotak(x, y, w, 330 - y, 'url(#terang)') + kotak(x - 4, y - 10, w + 8, 14, '#7c3b2a') + kotak(x + w / 2 - 26, y, 52, 330 - y, '#b7503a');
    o += ulang(4, l => ulang(Math.floor(w / 46), i => { const xx = x + 14 + i * 46; return Math.abs(xx + 14 - x - w / 2) < 34 ? '' : jendela(xx, y + 18 + l * 62, 30, 34, '#cfc8b6'); }) + kotak(x, y + 62 + l * 62, w, 5, '#cbbf9f')) + noda(x, y, w, 330 - y, .2);
  }
  papanNama('kampus', 356, 74, 268, 26, 20, '#1d3f7a');
  return o;
}
function deretKantor() {
  B = 344;
  let o = gedung(2500, 200, 78, 220) + gedung(2700, 160, 74, 220) + gedung(2860, 170, 66, 220) + gedung(3030, 170, 70, 220) + gedung(3200, 180, 74, 220) + tonjol(3240, 158, 136, 78, 26) + tonjol(3204, 240, 172, 104, 50);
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
  o += kotak(3252, 312, 116, 32, '#c4452f') + kotak(3250, 308, 120, 5, '#efe8d6') + ulang(7, i => kotak(3256 + i * 16, 294, 10, 14, ['#e7d3a1', '#8a4b2a', '#f0f0ec', '#d9882a'][i % 4], 2) + kotak(3256 + i * 16, 291, 10, 3, '#b3261e')) + ulang(14, i => kotak(3252 + i * 8.4, 270, 7, 12, ['#d8232a', '#f2c21a', '#2f9a66'][i % 3], 1)) + garis('M3207 344V262', '#8d8f8f', 3) + isi('M3207 262q14 -5 22 4v10q-10 -7 -22 -2z', '#d8232a') + isi('M3207 274q12 -5 22 2v10q-10 -7 -22 -2z', '#f4f4f2');
  jendelaMalam.push([3210, 266, 160, 78]);
  // lantai dasar warkop: papan kuning, meja saji, stoples, mi instan gantung. Logo lantai 2 dan 3 dipasang di kota.gd sebagai neon box.
  o += kotak(3204, 240, 172, 28, '#f2c21a') + kotak(3204, 265, 172, 3, '#b3261e'); papanNama('warkop', 3204, 240, 172, 26, 22, '#b3261e'); TONJOL.at(-1).d = 58;
  // tembok pembatas, lalu es buah merah yang menjorok ke depan
  B = 360; o += gedung(3426, 224, 48, 262);
  o += badan(3426, 224, 48, '#cf1f33') + kotak(3448, 128, 182, 86, '#f2c21a', 26) + kotak(3456, 135, 166, 72, 'url(#kaca)', 20) + ulang(4, i => bulat(3484 + i * 36, 184, 15, ['#f6e3cf', '#e79a4f', '#f6e3cf', '#e79a4f'][i]) + bulat(3479 + i * 36, 181, 2, '#3a2418') + bulat(3489 + i * 36, 181, 2, '#3a2418') + lonjong(3484 + i * 36, 189, 4, 2.4, '#3a2418')) + kotak(3440, 232, 196, 38, '#f2c21a', 16) + kotak(3444, 236, 188, 30, '#7c1420', 12) + toko(3436, 204, '#f7dfe2', '#f07f9a') ;
  papanNama('es_buah', 3440, 66, 196, 46, 38, '#ffffff'); papanNama('es_buah', 3444, 236, 188, 30, 20, '#ffffff');
  // gedung kaca dan tembok mural
  B = 344;
  o += gedung(3650, 140, 96, 220) + gedung(3790, 210, 262, 262, 12) + badan(3650, 140, 96, '#8d9896') + kisi(3660, 110, 120, 130, 5, 4) + kotak(3650, 250, 140, 94, '#b9b3a5') + kotak(3668, 268, 104, 76, 'url(#rolling)') + noda(3650, 96, 140, 248, .25);
  o += kotak(3790, 262, 210, 84, '#c8bfae') + noda(3790, 262, 210, 84, .4) + `<g transform="translate(3802 332)">${ulang(6, i => isi(`M${i * 32} 0l4 -50h22l6 50h-10l-2 -16h-8l-2 16z`, ['#e8862a', '#1c1c1e', '#e8862a', '#2f86c9', '#e8862a', '#1c1c1e'][i], 'stroke="#111" stroke-width="3"') + isi(`M${i * 32 + 4} -2q6 -18 10 -8t8 6z`, '#d8232a'))}</g>`;
  B = 372;
  return o;
}
// Apartemen 19 lantai: krem, kolom balkon tegak, garis salem dari bawah ke atas, puncak bertingkat
function apartemen(x, w, y0, y1) { // sisi menghadap jalan
  const lt = 19, h = (y1 - y0) / lt, n = Math.floor(w / 50);
  let o = kotak(x, y0, w, y1 - y0, '#ece4d4');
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
function fasad() {
  let o = kampus();
  for (const [x, w, t] of [
    [660, 190, { cat: '#c9b48e', papan: '#1f6fa8', teks: 'FOTOKOPI &amp; ATK', warnaTeks: '#fff', isi: 'rak' }], [850, 200, { lantai: 3, cat: '#a9b7a4', papan: '#f0ead9', teks: 'KOST PUTRI', warnaTeks: '#a3322a', isi: 'tutup' }],
    [1050, 260, { cat: '#dfe3e6', papan: '#ffffff', kunci: 'minimarket_a', panjang: 11, warnaTeks: '#1f4fa0', pita: ['#1f4fa0', '#f2c21a', '#d5281e'], isi: 'rak' }], [1310, 180, { cat: '#d3a184', papan: '#e8bd22', teks: 'PULSA TOKEN', warnaTeks: '#8b1f1a', isi: 'rak' }],
    [1650, 220, { cat: '#bcc3c4', papan: '#b5281f', teks: 'WARTEG', warnaTeks: '#ffe9a6', isi: 'warteg' }], [1870, 190, { lantai: 3, cat: '#e0cfa4', papan: '#24a0a8', teks: 'LAUNDRY KILOAN', warnaTeks: '#fff', isi: 'laundry' }],
    [2060, 200, { cat: '#ad8f7c', papan: '#24262b', teks: 'KERAMIK &amp; GRANIT', panjang: 16, warnaTeks: '#ff8c2e', isi: 'rak' }], [2260, 240, { cat: '#ece8e2', papan: '#ffffff', kunci: 'minimarket_b', panjang: 11, warnaTeks: '#c8231c', pita: ['#d5281e', '#f2c21a', '#1f4fa0'], isi: 'rak' }]]) o += ruko(x, w, t);
  return o + deretKantor();
}
const showroom = () => kotak(0, 0, 1080, 330, '#c9cdce') + ulang(18, i => kotak(i * 60, 0, 2, 90, '#aeb3b5')) + kotak(0, 90, 1080, 96, '#eceeed') + kotak(0, 84, 1080, 8, '#8f9698') + kotak(0, 182, 1080, 8, '#d8322a') + kotak(0, 190, 1080, 140, '#23292d') + ulang(18, i => kotak(6 + i * 60, 196, 50, 128, 'url(#kaca)')) + noda(0, 0, 1080, 330, .16);
const hotel = () => kotak(0, 0, 330, 574, '#ece5d4') + ulang(7, l => ulang(6, i => jendela(20 + i * 52, 20 + l * 74, 32, 42, '#c9b98f'))) + kotak(0, 0, 330, 12, '#8a5a2b') + noda(0, 0, 330, 574, .2);
// Tanah: jalan utara y 450-730, median 730-925, jalan selatan 925-1205 (7 m per arah)
const TINGGI_TANAH = 2080;
function tanah() {
  let o = kotak(0, 0, W, TINGGI_TANAH, '#8f8a80') + noda(0, 0, W, 460, .3) + kotak(0, 0, 660, 330, '#77835a') + noda(0, 0, 660, 330, .5, '#3d4a2c') + kotak(150, 0, 220, 340, '#9a958b');
  const tepi = (y) => ulang(Math.ceil(W / 40), i => kotak(i * 40, y, 40, 10, i % 2 ? '#d8d2c4' : '#33322f'));
  o += kotak(0, 320, W, 120, 'url(#paving)') + noda(0, 320, W, 120, .55) + kotak(2500, 200, 1500, 240, '#a39a8b') + noda(2500, 200, 1500, 240, .6, '#6b5334');
  o += ulang(40, () => lonjong(acak(2510, 3980), acak(300, 436), acak(18, 70), acak(6, 16), '#8a7050', 'opacity=".45"')) + ulang(16, i => garis(`M${2520 + i * 92} ${acak(260, 420)}l22 9l18 -13l26 10l14 -8`, '#5a5147', 2)) + ulang(5, i => kotak(2590 + i * 290, 396, 30, 20, '#3a3835') + ulang(5, k => garis(`M${2594 + i * 290 + k * 5.6} 398v16`, '#77726a', 1.6)));
  o += ulang(26, () => { const x = acak(0, 2450), y = acak(350, 425); return isi(`M${x} ${y}q${acak(14, 30)} -${acak(8, 16)} ${acak(50, 90)} -2q10 ${acak(8, 14)} -${acak(20, 40)} 13q-40 4 -${acak(30, 50)} -11z`, '#9a7f5f', 'opacity=".8"'); }) + tepi(440);
  const aspal = y => { const h = 280; let a = kotak(0, y, W, h, '#626265') + kotak(0, y, W, h, '#111', 0, 'filter="url(#kasar)" opacity=".34"') + noda(0, y, W, h, .34, '#1b1a1a');
    a += ulang(26, () => { const w = acak(80, 260), hh = acak(26, 70); return kotak(acak(0, W), y + acak(6, h - hh - 6), w, hh, acak() > .5 ? '#4b4c4f' : '#535150', 3); }) + ulang(4, i => kotak(0, y + 34 + i * 62, W, 20, '#2c2c2e', 0, 'opacity=".2"'));
    a += ulang(Math.ceil(W / 160), i => kotak(i * 160 + 10, y + h / 2 - 3, 90, 6, '#e4e0d4', 0, `opacity="${acak(.45, .9)}"`)) + garis(`M0 ${y + 8}H${W}M0 ${y + h - 8}H${W}`, '#dcd8cc', 5, 'opacity=".55"');
    a += ulang(50, () => { const x = acak(0, W), yy = y + acak(14, h - 14); return garis(`M${x} ${yy}l${acak(10, 40)} ${acak(-14, 14)}l${acak(8, 34)} ${acak(-12, 12)}l${acak(6, 26)} ${acak(-10, 14)}`, '#2a2b2d', 1.6); });
    a += ulang(9, () => { const x = acak(0, W), yy = y + acak(20, h - 20), q = acak(12, 24); return lonjong(x, yy, q, q * .7, '#2b2a2a') + lonjong(x + 2, yy + 2, q * .8, q * .5, '#3a3530'); }) + ulang(5, () => lonjong(acak(0, W), y + acak(20, h - 20), acak(30, 64), acak(12, 24), '#8fa8b6', 'opacity=".5"'));
    return a + ulang(60, () => lonjong(acak(0, W), acak() > .5 ? y + acak(2, 14) : y + h - acak(2, 14), acak(20, 60), acak(3, 9), '#a08a6a', 'opacity=".4"')); };
  o += aspal(450) + aspal(925);
  const zebra = y => ulang(11, i => kotak(2008, y + 10 + i * 24.6, 114, 14, '#ebe7da', 0, `opacity="${acak(.75, .96)}"`));
  o += zebra(450) + zebra(925) + kotak(1978, 456, 8, 268, '#e4e0d4', 0, 'opacity=".85"') + kotak(2144, 931, 8, 268, '#e4e0d4', 0, 'opacity=".85"');
  o += kotak(0, 730, W, 195, '#77835a') + noda(0, 730, W, 195, .6, '#3d4a2c') + kotak(200, 730, 1450, 195, '#8d8980') + noda(200, 730, 1450, 195, .4);
  o += kotak(1650, 730, 1910, 195, '#a88d68') + noda(1650, 730, 1910, 195, .7, '#5f4a33') + kotak(1650, 730, 1910, 195, '#3a2c1c', 0, 'filter="url(#kasar)" opacity=".2"') + ulang(260, () => lonjong(acak(1660, 3550), acak(745, 912), acak(1.5, 4), acak(1.5, 3.4), acak() > .5 ? '#8a7252' : '#c6af88')) + ulang(7, i => kotak(2380 + i * 180, 790, 22, 22, '#8d877d', 1) + kotak(2380 + i * 180, 862, 22, 22, '#8d877d', 1));
  o += kotak(1996, 730, 138, 195, '#7f8286') + noda(1996, 730, 138, 195, .4) + kotak(2059, 730, 14, 195, 'url(#pemandu)') + kotak(1650, 798, 350, 14, 'url(#pemandu)') + tepi(724) + tepi(922);
  o += kotak(0, 1205, W, 85, 'url(#paving)') + noda(0, 1205, W, 85, .55) + tepi(1203) + kotak(0, 1300, W, 60, '#6d7a4c') + noda(0, 1300, W, 60, .5, '#3d4a2c') + kotak(2190, 1290, 220, 80, '#8f8a80') + kotak(860, 1290, 200, 80, '#8f8a80');
  o += noda(0, 1360, W, 720, .4, '#4a4438') + ulang(28, i => kotak(1560 + i * 88, 1420, 4, 190, '#e6e2d5', 0, 'opacity=".6"'));
  return o;
}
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
  const kacaPintu = (x, w, h = 100) => `<svg x="0" y="0" width="480" height="${8 + h}">` + kotak(x - 2, 8, w + 4, 100, '#101316', 2) + ulang(2, k => kotak(x + 2 + k * w / 2, 13, w / 2 - 4, 90, '#33444c', 1) + isi(`M${x + 4 + k * w / 2} 60l${w / 2 - 8} -34v14l-${w / 2 - 8} 34z`, '#8fa8b2', 'opacity=".25"') + garis(`M${x + 5 + k * w / 2} 92l${w / 2 - 10} -26`, '#e6c21c', 2.4)) + garis(`M${x + w / 2} 10V106`, '#050607', 2) + kotak(x - 2, 5 + h, w + 4, 3, '#101316') + '</svg>';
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
    let o = kotak(0, 0, 100, H, t.c) + kotak(3, 6, 94, 70, '#0e1114', 6) + kotak(6, 25, 88, 46, 'url(#kacaBus)', 5) + isi('M14 69L42 28H58L30 69Z', '#fff', 'opacity=".12"') + kotak(18, 9, 64, 12, '#050505', 1) + teks(50, 18.4, 9, '13 TGL MAMPANG', '#ff8a1c') + bulat(9, 13, 2, '#ff9d2e') + bulat(91, 13, 2, '#ff9d2e');
    if (t.listrik) o += teks(50, 34, 10, 'Bus Listrik', '#fff');
    o += garis('M10 76L30 46M90 76L72 46', '#08090a', 1.8);
    if (t.muka === 'hitam') o += isi('M3 70H97V80L84 96H16L3 80Z', '#0e1114') + garis('M26 84H74', '#c9ced1', 2) + teks(50, 80, 6.5, t.kode, '#fff') + ulang(2, k => `<g transform="translate(${k ? 100 : 0} 0) scale(${k ? -1 : 1} 1)">` + isi('M4 84L16 98H4Z', '#dfe6ea') + bulat(8, 92, 3, '#fff') + '</g>');
    else o += teks(24, 84, 6.5, t.kode, '#fff') + garis('M4 86Q50 94 96 86', '#000', 1.4, 'opacity=".25"') + kotak(28, 91, 44, 3, '#dfe3e5', 1) + ulang(2, k => ulang(2, i => bulat((k ? 90 : 10) + (k ? -1 : 1) * i * 8, 93, 3.2, '#f4f7f8', 'stroke="#8c979c" stroke-width="1"')) + bulat(k ? 93 : 7, 103, 2.4, '#f4f7f8')) + isi('M0 96L24 102H76L100 96V112H0Z', '#000', 'opacity=".12"');
    return o + kotak(37, 101, 26, 8, '#f0b81c', 1) + teks(50, 107.4, 6, 'B 7000 MH', '#1a1a1a');
  };
  const belakang = () => kotak(0, 0, 100, H, t.listrik ? t.c : t.badan) + kotak(8, 8, 84, 40, '#12161a', 4) + kotak(11, 11, 78, 34, 'url(#kacaBus)', 3) + kotak(30, 12, 40, 9, '#050505') + teks(50, 19, 7, '13', '#ff8a1c') + kotak(16, 58, 68, 26, '#000', 2, 'opacity=".16"') + ulang(6, i => garis(`M20 ${62 + i * 4}H80`, '#000', 1.2, 'opacity=".3"')) + ulang(2, k => kotak(k ? 91 : 3, 54, 6, 26, '#d8261c', 2) + kotak(k ? 91 : 3, 82, 6, 8, '#f0a01c', 1)) + teks(50, 55, 6.5, t.kode, t.listrik ? '#fff' : '#333') + kotak(37, 92, 26, 8, '#f0b81c', 1) + teks(50, 98.4, 6, 'B 7000 MH', '#1a1a1a') + kotak(0, 104, 100, 8, '#1b1d1f');
  const potong = (x, y, w, isi) => `<svg x="${x}" y="${y}" width="${w}" height="${H}" viewBox="0 0 ${w} ${H}">${isi}</svg>`;
  return potong(0, 0, 480, sisi(true)) + potong(0, 114, 480, sisi(false)) + potong(0, 228, 100, depan()) + potong(110, 228, 100, belakang()) + kotak(220, 228, 60, 112, t.listrik ? '#f4f6f7' : t.badan) + kotak(290, 228, 60, 112, t.c);
}
// ---------- Orang ----------
// Hanya untuk potret dialog dan ikon; tokoh di dunia dibuat scripts/dunia/orang.gd.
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
const potret = (p, vb) => `<svg width="240" height="240" viewBox="${vb}">${orang(p, 'depan', -1, false)}</svg>`;

// Jendela menyala malam hari: digambar sesudah gambar siangnya, lalu daftarnya dikosongkan.
const siangMalam = (nama, w, h, skala, svg) => [[nama, w, h, skala, svg], [nama + '_malam', w, h, .5, kotak(0, 0, w, h, '#000') + jendelaMalam.splice(0).map(([x, y, a, b]) => kotak(x, y, a, b, '#ffbe63', 0, `opacity="${acak(.5, .95)}"`)).join('')]];
const HASIL = [
  ...siangMalam('fasad', W, 372, 2, fasad()), ...siangMalam('apartemen', 1480, 620, 1.5, apartemen(0, 1480, 50, 620)), ...siangMalam('hotel', 330, 574, 1.5, hotel()),
  ['showroom', 1080, 330, 1.5, showroom()], ['tanah', W, TINGGI_TANAH, 1.5, tanah()],
  ...Object.keys(BUS).map(j => [`bus_${j}`, 480, 340, 3, busLembar(j)]),
  ['potret_raka', 240, 240, 1.5, potret(RAKA, '24 14 48 48')], ['potret_leha', 240, 240, 1.5, potret(LEHA, '24 18 48 48')], ['potret_ratna', 240, 240, 1.5, potret(RATNA, '24 14 48 48')], ['potret_dirman', 240, 240, 1.5, potret(DIRMAN, '24 14 48 48')],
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
  // Dipotong dua supaya tiap tekstur muat di batas 4096 px HP.
  if (w === W) for (let i = 0; i < 2; i++) writeFileSync(join(AKAR, `aset/gambar/${nama}_${i}.png`), await pg.screenshot({ omitBackground: true, clip: { x: i * W / 2, y: 0, width: W / 2, height: h } }));
  else writeFileSync(join(AKAR, `aset/gambar/${nama}.png`), await pg.screenshot({ omitBackground: true }));
  await pg.close();
}
await br.close();
writeFileSync(join(AKAR, 'data/papan.json'), JSON.stringify({ papan: PAPAN, gedung: GEDUNG, tonjol: TONJOL }, null, 1) + '\n');
