// Kali Blue: the neon dragon picture, left still, with a dim blue haze behind
// it. Over the dark, the code is failing: glyphs left behind that blink out,
// columns that start to fall and get stuck, and short bands that tear
// sideways and scramble for a moment. Glyphs are nu11signal's rain set: hex
// digits and half-width katakana.

const BLUE = '#347AFF', CYAN = '#5CE1FF', ICE = '#DBE9FF';
const GLYPHS = [...'0123456789ABCDEF'];
for (let c = 0xFF66; c <= 0xFF9D; c++) GLYPHS.push(String.fromCharCode(c));
const N = GLYPHS.length;
const RESIDUE = 150, STUCK = 9, TEARS = 7;

SCENES['kali-blue'] = {
  draw(g, t) {
    const W = g.width, H = g.height;
    // The dragon's own soft light, still.
    const im = g.image, iw = im ? im.w : W;
    const at = (u, v) => (im ? g.fromImage(u, v) : [W * u, H * v]);
    const wing = at(.386, .36), body = at(.629, .52);
    g.glow(wing[0], wing[1], iw * .3, BLUE, .05);
    g.glow(body[0], body[1], iw * .36, BLUE, .06);

    const CELL = Math.max(19, W / 82), size = CELL * .8, half = CELL / 2;
    const cols = Math.ceil(W / CELL), rows = Math.ceil(H / CELL) + 1;

    // Residue: single glyphs left on the grid, each blinking out and coming back changed.
    for (let i = 0; i < RESIDUE; i++) {
      const phase = Math.floor(t * (.12 + .3 * hash(i, 3)) + hash(i, 4) * 9);
      if (hash(i, phase, 5) < .5) continue;
      const c = Math.floor(hash(i, 1) * cols), r = Math.floor(hash(i, 2) * rows);
      g.text(c * CELL + half, r * CELL + half, GLYPHS[Math.floor(hash(i, phase, 6) * N)], BLUE, .05 + .07 * hash(i, 7), size);
    }

    // Stuck columns: a drop starts to fall, jams, stutters in place and cuts out.
    for (let s = 0; s < STUCK; s++) {
      const pos = t / (5 + 6 * hash(s, 11)) + hash(s, 12) * 7, n = Math.floor(pos), u = pos - n;
      if (u > .5 || hash(s, Math.floor(t * 10), 16) < .18) continue;       // off, or a dropped frame
      const c = Math.floor(hash(s, n, 13) * cols), top = Math.floor(hash(s, n, 14) * rows * .75);
      const len = 6 + Math.floor(hash(s, n, 15) * 14);
      const shown = Math.max(1, Math.floor(len * Math.min(1, u / .12)));
      const env = u > .4 ? (.5 - u) / .1 : 1, jam = shown === len ? Math.floor(hash(s, Math.floor(t * 7), 17) * 2) : 0;
      for (let j = 0; j < shown; j++) {
        const r = top + j + (j === shown - 1 ? jam : 0), head = j === shown - 1;
        const ch = GLYPHS[Math.floor(hash(c, r, Math.floor(t * (head ? 9 : 1.5) + hash(c, j) * 5)) * N)];
        g.text(c * CELL + half, r * CELL + half, ch, head ? CYAN : BLUE, env * (head ? .3 : .06 + .1 * (j / shown)), size);
      }
    }

    // Tears: a band of code flashes in, each row knocked sideways, scrambling, with holes.
    for (let b = 0; b < TEARS; b++) {
      const pos = t / (2.5 + 4 * hash(b, 21)) + hash(b, 22) * 7, n = Math.floor(pos), u = pos - n;
      const f = Math.floor(t * 12);
      if (u > .28 || hash(b, f, 27) < .25) continue;
      const r0 = Math.floor(hash(b, n, 23) * rows), h = 1 + Math.floor(hash(b, n, 24) * 3);
      const c0 = Math.floor(hash(b, n, 25) * cols * .8), w = 6 + Math.floor(hash(b, n, 26) * 26);
      for (let rr = 0; rr < h; rr++) {
        const shift = (Math.floor(hash(b * 31 + rr, Math.floor(t * 8), 28) * 5) - 2) * half;
        const y = (r0 + rr) * CELL + half;
        for (let cc = 0; cc < w; cc++) {
          const k = hash(b * 97 + rr * 61 + cc, n, 29);
          if (k < .22) continue;
          const ch = GLYPHS[Math.floor(hash(c0 + cc, r0 + rr, f) * N)];
          g.text((c0 + cc) * CELL + half + shift, y, ch, k > .9 ? ICE : k > .7 ? CYAN : BLUE, .1 + .16 * k, size);
        }
      }
    }
  },
};
