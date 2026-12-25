// Peta jaringan dan slide televisi halte. Jalankan: node alat/papan_tv.mjs  (peta.json dibuat alat/peta.py)
import { createRequire } from 'module';
import { readFileSync, writeFileSync } from 'fs';
import { dirname, join } from 'path';
import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const AKAR = join(dirname(fileURLToPath(import.meta.url)), '..');
const baca = f => JSON.parse(readFileSync(join(AKAR, f)));
const M = baca('data/merek.json').profil.asli, PETA = baca('alat/peta.json').koridor, TOKO = baca('data/toko.json');
const data = f => `data:image/${f.endsWith('svg') ? 'svg+xml' : f.endsWith('jpg') ? 'jpeg' : 'png'};base64,${readFileSync(join(AKAR, f)).toString('base64')}`;
const W = 1600, H = 1000, KINI = M.halte;
const aman = s => s.replace(/&/g, '&amp;');
const T = (x, y, s, isi, c, t = '') => `<text x="${x}" y="${y}" font-size="${s}" fill="${c}" ${t}>${aman(isi)}</text>`;
const petaSvg = () => {
  const kx = Math.cos(6.21 * Math.PI / 180), s = 4420, X = x => 40 + (x - 106.7035) * kx * s, Y = y => 90 + (-6.113 - y) * s;
  let o = `<rect width="${W}" height="${H}" fill="#f6f4ee"/><rect width="${W}" height="62" fill="#173f8a"/>` + T(30, 43, 32, 'PETA JARINGAN BUS JAKARTA', '#fff') + T(W - 30, 42, 22, `${M.operator}  |  14 koridor`, '#cfe0ff', 'text-anchor="end"');
  const isi = [], tempat = [];
  // Koridor 13 paling akhir supaya paling atas dan paling tebal.
  for (const k of [...PETA].sort((a, b) => (a.kode === '13') - (b.kode === '13'))) {
    const d = 'M' + k.garis.map(p => X(p[0]).toFixed(1) + ' ' + Y(p[1]).toFixed(1)).join('L'), w = k.kode === '13' ? 11 : 6;
    o += `<path d="${d}" fill="none" stroke="#f6f4ee" stroke-width="${w + 4}" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${k.warna}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
  }
  const semua = new Map();
  for (const k of PETA) for (const h of k.halte) semua.has(h[0]) ? semua.get(h[0]).k.add(k.kode) : semua.set(h[0], { x: X(h[1]), y: Y(h[2]), k: new Set([k.kode]) });
  for (const h of semua.values()) o += `<circle cx="${h.x}" cy="${h.y}" r="${h.k.has('13') ? 6 : h.k.size > 2 ? 5 : 3}" fill="#fff" stroke="#222" stroke-width="${h.k.has('13') ? 2.4 : 1.4}"/>`;
  const penting = [KINI, ...PETA[12].halte.map(h => h[0]), ...PETA.flatMap(k => k.nama.replace(' via Veteran', '').split(' - ')), 'Lebak Bulus', 'Pancoran', 'Cawang Sentral', 'Grogol Reformasi', 'Bundaran HI Astra', 'Harmoni', 'Juanda', 'Semanggi', 'Matraman Baru', 'Kuningan', 'Penjaringan', 'Tanjung Priok', 'Manggarai', 'Kemayoran', 'Cempaka Mas', 'Pulo Mas'];
  const bentrok = (a, b) => a[0] < b[2] && a[2] > b[0] && a[1] < b[3] && a[3] > b[1];
  for (const n of new Set(penting)) {
    const h = semua.get(n); if (!h) continue;
    const kini = n === KINI, u = kini ? 21 : h.k.has('13') ? 15 : 14, w = n.length * u * .53;
    const calon = [[10, 5, 0], [-10 - w, 5, 0], [-w / 2, -11, 0], [-w / 2, u + 11, 0], [10, -9, 0], [10, u + 6, 0], [-10 - w, -9, 0], [-10 - w, u + 6, 0], [-w / 2, -27, 0], [-w / 2, u + 27, 0], [-w / 2, -44, 0], [-w / 2, u + 44, 0]];
    if (kini) calon.unshift([-w / 2, -58, 0]);
    const p = calon.find(([a, b]) => { const r = [h.x + a - 2, h.y + b - u, h.x + a + w + 2, h.y + b + 4]; return r[0] > 8 && r[2] < 1190 && !tempat.some(t => bentrok(r, t)); });
    if (!p) continue;
    tempat.push([h.x + p[0] - 2, h.y + p[1] - u, h.x + p[0] + w + 2, h.y + p[1] + 4]);
    if (Math.abs(p[1]) > 20) isi.push(`<path d="M${h.x} ${h.y}V${h.y + p[1] - (p[1] > 0 ? u - 4 : -4)}" stroke="#444" stroke-width="1.2"/>`);
    if (kini) isi.push(`<rect x="${h.x + p[0] - 8}" y="${h.y + p[1] - u - 2}" width="${w + 16}" height="${u + 11}" rx="6" fill="#c8261c"/>`);
    isi.push(T(h.x + p[0], h.y + p[1], u, n, kini ? '#fff' : '#1c2230', kini ? '' : 'stroke="#f6f4ee" stroke-width="4" paint-order="stroke"'));
  }
  const s0 = semua.get(KINI);
  o += isi.join('') + `<circle cx="${s0.x}" cy="${s0.y}" r="11" fill="#c8261c" stroke="#fff" stroke-width="4"/>`;
  o += `<rect x="1215" y="84" width="365" height="${H - 124}" rx="12" fill="#fff" stroke="#d9d4c6" stroke-width="2"/>`;
  PETA.forEach((k, i) => { const y = 122 + i * 55; o += `<circle cx="1246" cy="${y}" r="19" fill="${k.warna}"/>` + T(1246, y + 7, 19, k.kode, ['3', '14', '12'].includes(k.kode) ? '#111' : '#fff', 'text-anchor="middle"') + (([a, b]) => T(1276, y - 2, 17, a, '#1c2230') + T(1276, y + 17, 17, b, '#5b6270'))(k.nama.split(' - ')); });
  return o + `<circle cx="1246" cy="905" r="10" fill="#c8261c"/>` + T(1276, 912, 20, 'Kamu di sini', '#c8261c') + T(40, H - 18, 15, 'Letak halte dan jalur: data GTFS terbuka Transjakarta', '#8a8574');
};
const garis13 = () => {
  const h = PETA[12].halte.map(x => x[0]).slice(0, 14), n = h.length, X = i => 90 + i * (W - 320) / (n - 1), y = 640;
  return `<rect width="${W}" height="${H}" fill="#10151f"/><circle cx="130" cy="130" r="66" fill="${PETA[12].warna}"/>` + T(130, 157, 72, '13', '#fff', 'text-anchor="middle"') + T(225, 122, 58, 'Ciledug - Tegal Mampang', '#fff') + T(225, 178, 34, 'Sebagian besar jalurnya layang, khusus bus', '#9fb0c8')
    + `<path d="M${X(0)} ${y}H${X(n - 1)}" stroke="${PETA[12].warna}" stroke-width="22" stroke-linecap="round"/>`
    + h.map((s, i) => `<circle cx="${X(i)}" cy="${y}" r="${s === KINI ? 24 : 15}" fill="${s === KINI ? '#ffc21c' : '#fff'}" stroke="#10151f" stroke-width="5"/>` + `<g transform="translate(${X(i) - 4} ${y - 36}) rotate(-52)">${T(0, 0, s === KINI ? 38 : 30, s, s === KINI ? '#ffc21c' : '#fff')}</g>`).join('') + T(X(2), y + 78, 32, 'Kamu di sini', '#ffc21c', 'text-anchor="middle"')
    + T(90, 860, 34, '13B ke Pancoran   |   13E ke Flyover Kuningan', '#cfd8e6') + T(90, 915, 28, 'Pindah ke MRT di halte CSW.', '#9fb0c8');
};
const gbr = (f, x, y, w, h) => `<image href="${data(f)}" x="${x}" y="${y}" width="${w}" height="${h}" preserveAspectRatio="xMidYMid meet"/>`;
const kaus = (n, warna, x) => `<g transform="translate(${x} 330)"><path d="M95 0L20 38L-18 140L48 166L62 128V440H298V128L312 166L378 140L340 38L265 0Q180 60 95 0Z" fill="${warna}" stroke="#0003" stroke-width="3"/>${gbr(M['kaus_' + n].replace('res://', ''), 85, 110, 190, 190)}</g>`;
const merch = () => `<rect width="${W}" height="${H}" fill="#d9c7a3"/><rect width="${W}" height="230" fill="#17181a"/>` + T(80, 118, 78, `${M.band} Merchandise`, '#fff') + T(80, 186, 38, 'Toko di seberang halte. Buka sampai malam.', '#ffc21c') + kaus(1, '#17181a', 110) + kaus(2, '#f7f5ef', 620) + kaus(3, '#17181a', 1130) + T(W / 2, 910, 60, 'Mulai Rp' + Math.min(...TOKO.merch.barang.map(b => b.harga)).toLocaleString('id-ID'), '#17181a', 'text-anchor="middle"');
const warkop = () => `<rect width="${W}" height="${H}" fill="#7a1d16"/><circle cx="1180" cy="520" r="350" fill="#93291f"/>` + T(90, 190, 110, M.warkop, '#ffe9b0') + T(90, 262, 44, 'Laper habis turun bus? Mampir dulu.', '#fff') + ['mi_goreng_telor', 'kopi_hitam', 'gorengan'].map((m, i) => gbr(`aset/gambar/menu_${m}.png`, [930, 860, 1210][i], [240, 560, 560][i], 330, 330)).join('') + [['Mi goreng telor', '15.000'], ['Kopi hitam', '5.000'], ['Gorengan', '2.000']].map(([a, b], i) => T(90, 470 + i * 120, 58, a, '#fff') + T(760, 470 + i * 120, 58, b, '#ffc21c', 'text-anchor="end"')).join('');
const etiket = () => `<rect width="${W}" height="${H}" fill="#0f5f8f"/><rect width="${W}" height="210" fill="#0b4569"/>` + T(80, 138, 82, 'Naik bus jadi enak', '#fff') + [['1', 'Dahulukan yang turun', 'Baru naik setelah pintu lega.'], ['2', 'Kasih kursi prioritas', 'Lansia, ibu hamil, difabel, dan yang bawa balita.'], ['3', 'Tas ditaruh di depan', 'Barang aman, orang lain nggak kesenggol.']].map(([n, a, b], i) => `<circle cx="150" cy="${350 + i * 210}" r="62" fill="#ffc21c"/>` + T(150, 376 + i * 210, 74, n, '#0b4569', 'text-anchor="middle"') + T(250, 342 + i * 210, 60, a, '#fff') + T(250, 400 + i * 210, 38, b, '#cfe7f5')).join('');
const igram = () => `<defs><linearGradient id="g" x2="1" y2="1"><stop stop-color="#6a35c9"/><stop offset="1" stop-color="#ef5a3c"/></linearGradient></defs><rect width="${W}" height="${H}" fill="url(#g)"/><g transform="rotate(6 1220 480)"><rect x="990" y="210" width="460" height="560" rx="18" fill="#fff"/><rect x="1020" y="240" width="400" height="400" fill="#8fc7e8"/><path d="M1020 640V520H1420V640Z" fill="#7b8087"/><path d="M1050 420H1390L1420 460V470H1020V460Z" fill="#c8452f"/><path d="M1050 470H1390V530H1050Z" fill="#dfe6ea"/><path d="M1090 725c-34-22-34-56-10-56 12 0 18 10 20 16 2-6 8-16 20-16 24 0 24 34-10 56l-10 8z" fill="#e2352b"/></g>` + T(90, 330, 120, 'IGRAM', '#fff') + T(90, 430, 52, 'Foto haltemu,', '#fff') + T(90, 496, 52, 'biar satu kota tahu.', '#fff') + T(90, 640, 40, 'Makin banyak yang suka, makin ramai haltenya.', '#ffe3d6');
const font = `@font-face{font-family:B;src:url(data:font/ttf;base64,${readFileSync(join(AKAR, 'aset/font/Barlow-ExtraBold.ttf')).toString('base64')})}`;
const br = await chromium.launch();
await Promise.all([['peta', 1.28, petaSvg()], ['garis', .8, garis13()], ['merch', .64, merch()], ['warkop', .64, warkop()], ['etiket', .64, etiket()], ['igram', .64, igram()]].map(async ([n, skala, svg]) => {
  const pg = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: skala });
  await pg.setContent(`<style>${font}body{margin:0}svg{display:block;font-family:B}</style><svg width="${W}" height="${H}" xmlns="http://www.w3.org/2000/svg">${svg}</svg>`);
  await pg.evaluate(() => document.fonts.load('20px B')); await pg.waitForTimeout(150);
  writeFileSync(join(AKAR, `aset/gambar/tv_${n}.jpg`), await pg.screenshot({ type: 'jpeg', quality: 86 }));
}));
await br.close();
