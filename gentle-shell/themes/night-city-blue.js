// Night City Blue: minimalist cyberpunk in the Gentleman Blue palette. A
// horizon line, the rim of something large rising at the right edge, and one
// cyan signal at the left. Nearly everything is empty. A pixel scene: draw(g, t).

const DEEP = '#070B1A', LINE = '#1C2C54', BLUE = '#347AFF', CYAN = '#5CE1FF', VIOLET = '#7C5CFF';
const SEGS = 48, B = rgb(BLUE), V = rgb(VIOLET);

SCENES['night-city-blue'] = {
  draw(g, t) {
    const W = g.width, H = g.height, hz = H * .817, k = Math.max(1, H / 800);

    // Field below the horizon, and the horizon itself.
    g.rect(0, hz, W, H - hz, DEEP, .9);
    g.rect(0, hz - k * .75, W, k * 1.5, LINE, 1);

    // Rim: a quarter arc from the horizon to the right edge, blue at the foot,
    // violet at the crest; the blend point eases along it over a minute.
    const r = H * .3, cx = W, mid = .5 + .05 * Math.sin(t * TAU / 60);
    g.glow(W, hz - r * .5, r * 1.3, VIOLET, .07 + .02 * Math.sin(t * TAU / 40));
    let px = cx - r, py = hz;
    for (let i = 1; i <= SEGS; i++) {
      const u = i / SEGS, a = Math.PI - u * Math.PI / 2;
      const x = cx + r * Math.cos(a), y = hz - r * Math.sin(a);
      g.line(px, py, x, y, hex(mix(B, V, smoothstep(mid - .35, mid + .35, u))), 1, 2.2 * k);
      px = x; py = y;
    }
    g.glow(cx - r, hz, 26 * k, BLUE, .22);

    // Signal: a short cyan slit on the horizon with a slow breathing halo.
    const sx = W * .102, sw = W * .034, breath = .5 + .5 * Math.sin(t * TAU / 20);
    g.ellipse(sx, hz, sw * .75, 10 * k, BLUE, .08 + .08 * breath);
    g.glow(sx, hz, sw * 1.2, CYAN, .08 + .08 * breath);
    g.rect(sx - sw / 2, hz - k * 1.25, sw, k * 2.5, CYAN, 1, k);

    // One faint pulse travelling the horizon from the signal to the rim.
    const p = (t % 24) / 24, x = lerp(sx + sw / 2, cx - r, smoothstep(0, 1, p)), fade = Math.sin(p * Math.PI);
    g.gradient(x - 60 * k, hz - k, 60 * k, 2 * k, 90, CYAN + '00', CYAN, .55 * fade);
    g.glow(x, hz, 10 * k, CYAN, .2 * fade);
  },
};
