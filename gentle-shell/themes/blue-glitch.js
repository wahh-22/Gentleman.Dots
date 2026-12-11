// Blue Glitch: Kali Blue's failing code on plain dark, no picture. Glyphs left
// behind that blink out, columns that start to fall and get stuck, and short
// bands that tear sideways and scramble for a moment. Every glyph has a soft
// neon halo, all in one blue. Glyphs
// are nu11signal's rain set: hex digits and half-width katakana.

const BLUE = '#347AFF';
const GLYPHS = [...'0123456789ABCDEF'];
for (let c = 0xFF66; c <= 0xFF9D; c++) GLYPHS.push(String.fromCharCode(c));
const N = GLYPHS.length;
const RESIDUE = 40, STUCK = 5, TEARS = 5;

// Neon: a soft halo of the same blue under the glyph, then the glyph itself.
// `a` fades the whole glyph, so things ease in and out instead of snapping.
const neon = (g, x, y, ch, cell, size, a) => {
  g.glow(x, y, cell * 1.3, BLUE, .05 * a);
  g.text(x, y, ch, BLUE, .85 * a, size);
};

SCENES['blue-glitch'] = {
  draw(g, t) {
    const W = g.width, H = g.height;
    const CELL = Math.max(19, W / 82), size = CELL * .8, half = CELL / 2;
    const cols = Math.ceil(W / CELL), rows = Math.ceil(H / CELL) + 1;

    // Residue: single glyphs left on the grid, each blinking out and coming back changed.
    for (let i = 0; i < RESIDUE; i++) {
      const p = t * (.05 + .1 * hash(i, 3)) + hash(i, 4) * 9, phase = Math.floor(p);
      if (hash(i, phase, 5) < .5) continue;
      const a = Math.sin((p - phase) * Math.PI);
      const c = Math.floor(hash(i, 1) * cols), r = Math.floor(hash(i, 2) * rows);
      neon(g, c * CELL + half, r * CELL + half, GLYPHS[Math.floor(hash(i, phase, 6) * N)], CELL, size, a);
    }

    // Stuck columns: a drop starts to fall, jams, stutters in place and cuts out.
    for (let s = 0; s < STUCK; s++) {
      const pos = t / (7 + 6 * hash(s, 11)) + hash(s, 12) * 7, n = Math.floor(pos), u = pos - n;
      if (u > .5) continue;
      const c = Math.floor(hash(s, n, 13) * cols), top = Math.floor(hash(s, n, 14) * rows * .75);
      const len = 5 + Math.floor(hash(s, n, 15) * 8);
      const shown = Math.max(1, Math.floor(len * Math.min(1, u / .12)));
      const env = smoothstep(0, .06, u) * smoothstep(.5, .34, u), jam = shown === len ? Math.floor(hash(s, Math.floor(t * 2.5), 17) * 2) : 0;
      for (let j = 0; j < shown; j++) {
        const r = top + j + (j === shown - 1 ? jam : 0), head = j === shown - 1;
        const ch = GLYPHS[Math.floor(hash(c, r, Math.floor(t * (head ? 3 : .6) + hash(c, j) * 5)) * N)];
        neon(g, c * CELL + half, r * CELL + half, ch, CELL, size, env * (.45 + .55 * (j + 1) / shown));
      }
    }

    // Tears: a band of code flashes in, each row knocked sideways, scrambling, with holes.
    for (let b = 0; b < TEARS; b++) {
      const pos = t / (5 + 5 * hash(b, 21)) + hash(b, 22) * 7, n = Math.floor(pos), u = pos - n;
      const f = Math.floor(t * 4);
      if (u > .3) continue;
      const env = Math.sin(u / .3 * Math.PI);
      const r0 = Math.floor(hash(b, n, 23) * rows), h = 1 + Math.floor(hash(b, n, 24) * 2);
      const c0 = Math.floor(hash(b, n, 25) * cols * .8), w = 6 + Math.floor(hash(b, n, 26) * 18);
      for (let rr = 0; rr < h; rr++) {
        const shift = (Math.floor(hash(b * 31 + rr, Math.floor(t * 3), 28) * 3) - 1) * half;
        const y = (r0 + rr) * CELL + half;
        for (let cc = 0; cc < w; cc++) {
          const k = hash(b * 97 + rr * 61 + cc, n, 29);
          if (k < .22) continue;
          const ch = GLYPHS[Math.floor(hash(c0 + cc, r0 + rr, f) * N)];
          neon(g, (c0 + cc) * CELL + half + shift, y, ch, CELL, size, env);
        }
      }
    }
  },
};
