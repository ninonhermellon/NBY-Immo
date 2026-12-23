// Code QR en octets, correction moyenne, versions 1 à 10. Fait sur l'appareil, sans service extérieur.
window.codeQR = texte => {
  const D = [...new TextEncoder().encode(texte)], EC = [10, 16, 26, 18, 24, 16, 18, 22, 22, 26], BL = [1, 1, 1, 2, 2, 4, 4, 4, 5, 5], TOT = [26, 44, 70, 100, 134, 172, 196, 242, 292, 346];
  let v = 1; while (v <= 10 && D.length + (v > 9 ? 3 : 2) > TOT[v - 1] - EC[v - 1] * BL[v - 1]) v++;
  if (v > 10) throw new Error('Texte trop long pour le code');
  const cap = TOT[v - 1] - EC[v - 1] * BL[v - 1], bits = [], met = (x, n) => { for (let i = n - 1; i >= 0; i--) bits.push(x >>> i & 1) };
  met(4, 4); met(D.length, v > 9 ? 16 : 8); D.forEach(b => met(b, 8)); met(0, Math.min(4, cap * 8 - bits.length)); while (bits.length % 8) bits.push(0);
  const o = []; for (let i = 0; i < bits.length; i += 8) o.push(bits.slice(i, i + 8).reduce((a, b) => a << 1 | b, 0)); for (let p = 0xEC; o.length < cap; p ^= 0xEC ^ 0x11) o.push(p);
  // Correction de Reed-Solomon
  const mul = (x, y) => { let z = 0; for (let i = 7; i >= 0; i--) { z = z << 1 ^ (z >>> 7) * 0x11D; z ^= (y >>> i & 1) * x } return z }, n = EC[v - 1], g = Array(n).fill(0); g[n - 1] = 1; let r = 1;
  for (let i = 0; i < n; i++) { for (let j = 0; j < n; j++) { g[j] = mul(g[j], r); if (j + 1 < n) g[j] ^= g[j + 1] } r = mul(r, 2) }
  const reste = d => { const q = Array(n).fill(0); for (const b of d) { const f = b ^ q.shift(); q.push(0); g.forEach((c, i) => q[i] ^= mul(c, f)) } return q };
  const nb = BL[v - 1], court = Math.floor(cap / nb), longs = cap % nb, blocs = []; for (let i = 0, k = 0; i < nb; i++) { const l = court + (i >= nb - longs ? 1 : 0), d = o.slice(k, k += l); blocs.push([d, reste(d)]) }
  const flux = []; for (let i = 0; i <= court; i++) for (const [d] of blocs) if (i < d.length) flux.push(d[i]); for (let i = 0; i < n; i++) for (const [, e] of blocs) flux.push(e[i]);
  // Dessin
  const T = 17 + 4 * v, M = [...Array(T)].map(() => Array(T).fill(false)), F = [...Array(T)].map(() => Array(T).fill(false)), pose = (x, y, c) => { if (x >= 0 && y >= 0 && x < T && y < T) { M[y][x] = !!c; F[y][x] = true } };
  for (let i = 0; i < T; i++) { pose(6, i, i % 2 === 0); pose(i, 6, i % 2 === 0) }
  for (const [cx, cy] of [[3, 3], [T - 4, 3], [3, T - 4]]) for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) { const d = Math.max(Math.abs(x), Math.abs(y)); pose(cx + x, cy + y, d !== 2 && d !== 4) }
  const AL = [[], [6, 18], [6, 22], [6, 26], [6, 30], [6, 34], [6, 22, 38], [6, 24, 42], [6, 26, 46], [6, 28, 50]][v - 1];
  AL.forEach((a, i) => AL.forEach((b, j) => { if (i === 0 && j === 0 || i === 0 && j === AL.length - 1 || i === AL.length - 1 && j === 0) return; for (let y = -2; y <= 2; y++) for (let x = -2; x <= 2; x++) pose(a + x, b + y, Math.max(Math.abs(x), Math.abs(y)) !== 1) }));
  const format = m => { const d = 0 << 3 | m; let q = d; for (let i = 0; i < 10; i++) q = q << 1 ^ (q >>> 9) * 0x537; const b = (d << 10 | q) ^ 0x5412, t = i => b >>> i & 1; for (let i = 0; i <= 5; i++) pose(8, i, t(i)); pose(8, 7, t(6)); pose(8, 8, t(7)); pose(7, 8, t(8)); for (let i = 9; i < 15; i++) pose(14 - i, 8, t(i)); for (let i = 0; i < 8; i++) pose(T - 1 - i, 8, t(i)); for (let i = 8; i < 15; i++) pose(8, T - 15 + i, t(i)); pose(8, T - 8, 1) };
  format(0);
  if (v >= 7) { let q = v; for (let i = 0; i < 12; i++) q = q << 1 ^ (q >>> 11) * 0x1F25; const b = v << 12 | q; for (let i = 0; i < 18; i++) { const a = T - 11 + i % 3, c = Math.floor(i / 3); pose(a, c, b >>> i & 1); pose(c, a, b >>> i & 1) } }
  let k = 0; for (let d = T - 1; d >= 1; d -= 2) { if (d === 6) d = 5; for (let i = 0; i < T; i++) for (let j = 0; j < 2; j++) { const x = d - j, y = (d + 1 & 2) === 0 ? T - 1 - i : i; if (!F[y][x] && k < flux.length * 8) { M[y][x] = !!(flux[k >>> 3] >>> 7 - (k & 7) & 1); k++ } } }
  const MA = [(x, y) => (x + y) % 2, (x, y) => y % 2, x => x % 3, (x, y) => (x + y) % 3, (x, y) => (Math.floor(x / 3) + Math.floor(y / 2)) % 2, (x, y) => x * y % 2 + x * y % 3, (x, y) => (x * y % 2 + x * y % 3) % 2, (x, y) => ((x + y) % 2 + x * y % 3) % 2];
  const masque = m => { for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) if (!F[y][x] && !MA[m](x, y)) M[y][x] = !M[y][x] };
  // Le masque le plus lisible : peu de longues lignes et de blocs unis, noir et blanc équilibrés
  const note = () => { let p = 0, noir = 0; for (const l of [M, M[0].map((_, i) => M.map(r => r[i]))]) for (const r of l) { let c = 1; for (let i = 1; i <= T; i++) if (i < T && r[i] === r[i - 1]) c++; else { if (c > 4) p += c - 2; c = 1 } const s = r.map(Number).join(''); for (const m of ['10111010000', '00001011101']) for (let i = s.indexOf(m); i >= 0; i = s.indexOf(m, i + 1)) p += 40 } for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) { noir += M[y][x]; if (x && y && M[y][x] === M[y - 1][x] && M[y][x] === M[y][x - 1] && M[y][x] === M[y - 1][x - 1]) p += 3 } return p + Math.floor(Math.abs(noir / T / T * 20 - 10)) * 10 };
  let best = 0, min = Infinity; for (let m = 0; m < 8; m++) { masque(m); format(m); const p = note(); if (p < min) { min = p; best = m } masque(m) } masque(best); format(best); return M;
};
