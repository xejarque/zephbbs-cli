// Atardecer en caracteres. Un mensaje va de la casa al repetidor y este lo repite.
(() => {
  const el = document.getElementById('escena'), W = 170, H = 46;
  const ruido = (x, y) => { const n = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return n - Math.floor(n); };
  const monte = (x, base, picos) => {
    let h = base + Math.sin(x * .31) * .5 + Math.sin(x * .13 + 1) * .8;
    for (const [c, w, a] of picos) h -= Math.max(0, 1 - Math.abs(x - c) / w) ** 1.25 * a;
    return Math.round(h);
  };
  const lejos = [], cerca = [];
  for (let x = 0; x < W; x++) {
    lejos.push(monte(x, 32, [[20, 26, 3], [58, 22, 2], [152, 30, 11]]));
    cerca.push(monte(x, 34, [[104, 34, 15], [168, 18, 5]]));
  }
  const TX = 104, TY = cerca[TX], SX = 132, SY = 21, SR = 13, AGUA = 35;
  const fijo = [];
  const pon = (x, y, c, k) => { if (x >= 0 && x < W && y >= 0 && y < H) fijo[y * W + x] = [c, k]; };
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const r = ruido(x, y), d = Math.hypot((x - SX) * .6, y - SY);
    let c = ' ', k = '';
    if (x > 78 && r > .988) { c = r > .995 ? '+' : '.'; k = 'dim'; }
    if (d < SR + 9 && d >= SR) { const g = 1 - (d - SR) / 9; if (r < g * .55) { c = g > .6 ? ':' : '.'; k = 'brd'; } }
    if (d < SR && !(y > SY + 1 && (y - SY) % 3 === 0)) { c = y < SY - 6 ? '@' : y < SY ? '%' : y < SY + 5 ? '#' : '*'; k = y < SY - 2 ? 'hot' : y < SY + 5 ? 'fg' : 'key'; }
    if (y >= lejos[x]) { c = y === lejos[x] ? '^' : r > .55 ? ':' : '.'; k = y === lejos[x] ? 'brd' : 'fnt'; }
    if (y >= cerca[x]) { const luz = x > TX; c = y === cerca[x] ? (luz ? '\\' : '/') : r > (luz ? .35 : .75) ? (luz ? '%' : ':') : luz ? '=' : '.'; k = y === cerca[x] ? 'hot' : luz ? 'brd' : 'fnt'; }
    if (y >= AGUA) { c = ' '; k = ''; }
    fijo.push([c, k]);
  }
  const dib = (x, y, t, k) => [...t].forEach((c, i) => pon(x + i, y, c, k));
  for (let i = 1; i < 11; i++) pon(TX, TY - i, i > 8 ? '|' : 'H', 'val');
  dib(TX - 3, TY - 1, '/_', 'val'); dib(TX + 2, TY - 1, '_\\', 'val');
  dib(TX - 7, TY - 6, '/////=', 'key'); dib(TX - 8, TY - 5, '/////', 'key'); dib(TX + 1, TY - 4, '[o]', 'hot');
  const CX = 62, CY = AGUA - 6;
  ['      |', '  ____|__', ' /_______\\', ' | [#] _ |', ' |____|_||', '~~~~~~~~~~~~'].forEach((l, i) => [...l].forEach((c, j) => pon(CX + j, CY + i, c, c === '#' ? 'hot' : i === 5 ? 'brd' : 'val')));
  const AX = CX + 6, AY = CY - 1, PX = TX - 1, PY = TY - 11;
  const punto = (u) => [Math.round(AX + (PX - AX) * u), Math.round(AY + (PY - AY) * u - Math.sin(u * Math.PI) * 5)];
  function cuadro(t) {
    const g = fijo.slice(), f = t % 9;
    for (let y = AGUA; y < H; y++) for (let x = 0; x < W; x++) {
      const q = Math.sin(x * .42 + y * 2.1 + t * .9) + Math.sin(x * .17 - t * .6 + y), a = Math.abs(x - SX) / (7 + (y - AGUA) * 1.5);
      if (a < 1 && q > a * 1.3 - .7) g[y * W + x] = [q > .9 ? '=' : '-', a < .5 ? 'hot' : 'fg'];
      else if (q > 1.25) g[y * W + x] = ['~', 'brd'];
      else if (q > .5) g[y * W + x] = ['-', 'fnt'];
    }
    for (let i = 1; i < 26; i += 2) { const [x, y] = punto(i / 26); g[y * W + x] = ['.', 'dim']; }
    if (f < 3) for (let i = 4; i >= 0; i--) { const u = f / 3 - i * .022; if (u > 0) { const [x, y] = punto(u); g[y * W + x] = [i ? 'o' : '@', i ? 'key' : 'val']; } }
    else for (const s of [0, 1.1, 2.2]) {
      const r = (f - 3 - s) * 5; if (r < 1 || r > 17) continue;
      for (let y = 0; y < TY - 6; y++) for (let x = 78; x < W; x++) {
        const dx = (x - TX) * .6, dy = y - PY; if (Math.abs(Math.hypot(dx, dy) - r) > .42 || dy > Math.abs(dx) * .5) continue;
        g[y * W + x] = [dy < -Math.abs(dx) * 1.4 ? '-' : dx < 0 ? '(' : ')', r > 12 ? 'dim' : 'key'];
      }
    }
    let o = '', k = '';
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) { const [c, n] = g[y * W + x]; if (n !== k) { o += (k ? '</s>' : '') + (n ? '<s class="c-' + n + '">' : ''); k = n; } o += c; }
      o += '\n';
    }
    el.innerHTML = o + (k ? '</s>' : '');
  }
  cuadro(5.6);
  if (matchMedia('(prefers-reduced-motion:reduce)').matches) return;
  let t = 0, vista = true;
  new IntersectionObserver(([e]) => { vista = e.isIntersecting; }).observe(el);
  setInterval(() => { if (vista && !document.hidden) cuadro(t += .125); }, 125);
})();
