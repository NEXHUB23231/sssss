// The puzzle behind "I am not a robot": a picture with a hole and the piece that belongs in it.
// Both are drawn here as plain pixels, so the position of the hole is not written anywhere in the answer.
const W = 320, H = 170, S = 52;
const rnd = (from: number, to: number) => from + Math.floor(Math.random() * (to - from + 1));

const CRC = Uint32Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
function chunk(type: string, data: Uint8Array) {
  const out = new Uint8Array(12 + data.length), view = new DataView(out.buffer);
  view.setUint32(0, data.length);
  out.set(new TextEncoder().encode(type), 4);
  out.set(data, 8);
  let c = 0xffffffff;
  for (let i = 4; i < 8 + data.length; i++) c = CRC[(c ^ out[i]) & 255] ^ (c >>> 8);
  view.setUint32(8 + data.length, (c ^ 0xffffffff) >>> 0);
  return out;
}
/** RGBA pixels as a PNG data address. */
async function png(w: number, h: number, px: Uint8Array) {
  const rows = new Uint8Array((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) rows.set(px.subarray(y * w * 4, (y + 1) * w * 4), y * (w * 4 + 1) + 1);
  const packed = new Uint8Array(await new Response(new Blob([rows]).stream().pipeThrough(new CompressionStream("deflate"))).arrayBuffer());
  const head = new Uint8Array(13), view = new DataView(head.buffer);
  view.setUint32(0, w); view.setUint32(4, h); head.set([8, 6, 0, 0, 0], 8);
  let text = "";
  for (const part of [Uint8Array.of(137, 80, 78, 71, 13, 10, 26, 10), chunk("IHDR", head), chunk("IDAT", packed), chunk("IEND", new Uint8Array())]) {
    for (let i = 0; i < part.length; i += 8192) text += String.fromCharCode(...part.subarray(i, i + 8192));
  }
  return `data:image/png;base64,${btoa(text)}`;
}

/** How deep a point lies inside a shape: above 0 inside, near 0 on its edge. */
const SHAPES = [
  (x: number, y: number) => 1 - Math.hypot(x, y),
  (x: number, y: number) => 1 - Math.abs(x) - Math.abs(y),
  (x: number, y: number) => 0.86 - Math.max(Math.abs(x), Math.abs(y)),
  (x: number, y: number) => 0.62 + 0.3 * Math.cos(5 * Math.atan2(y, x)) - Math.hypot(x, y),
];

export async function puzzle() {
  const x = rnd(90, W - S - 8), y = rnd(8, H - S - 8), shape = rnd(0, 3);
  // a hole of another shape on another height, to mislead programs
  const other = { x: rnd(70, W - S - 8), y: y > H / 2 - S / 2 ? rnd(2, Math.max(2, y - S)) : rnd(Math.min(H - S - 2, y + S), H - S - 2), shape: (shape + rnd(1, 3)) % 4 };
  const base = rnd(195, 225) / 360, blobs = Array.from({ length: 16 }, () => ({ x: rnd(0, W), y: rnd(0, H), r: rnd(14, 60), c: [rnd(20, 250), rnd(60, 250), rnd(120, 255)], a: rnd(25, 65) / 100 }));
  const back = new Uint8Array(W * H * 4), piece = new Uint8Array(S * S * 4);
  const inside = (px: number, py: number, o: { x: number; y: number }, kind: number) =>
    px < o.x || py < o.y || px >= o.x + S || py >= o.y + S ? -1 : SHAPES[kind]((px - o.x - S / 2) / (S / 2 - 2), (py - o.y - S / 2) / (S / 2 - 2));
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const k = (i + j * 0.8) / (W + H);
    let c = [20 + 70 * k, 50 + 90 * k + 40 * base, 110 + 110 * k];
    for (const b of blobs) if (Math.hypot(i - b.x, j - b.y) < b.r) c = c.map((v, n) => v + (b.c[n] - v) * b.a);
    const grain = rnd(-7, 7), at = (j * W + i) * 4, d = inside(i, j, { x, y }, shape), e = inside(i, j, other, other.shape);
    c = c.map((v) => v + grain);
    if (d > 0) piece.set([...(d < 0.12 ? [255, 255, 255] : c), 255], ((j - y) * S + i - x) * 4);
    const shade = d > 0 ? (d < 0.09 ? 1.35 : 0.3) : e > 0 ? (e < 0.09 ? 1.2 : 0.42) : 1;
    back.set([...c.map((v) => Math.max(0, Math.min(255, v * shade))), 255], at);
  }
  return { x, view: { width: W, height: H, size: S, y, back: await png(W, H, back), piece: await png(S, S, piece) } };
}
