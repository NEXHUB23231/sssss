// A small, dependency-free Lua obfuscator for the loader.
// What it does: strips comments, encrypts every string literal into a table that
// is decoded at runtime, and minifies the result. Identifiers are kept, so the
// output still runs in every executor. The source stays readable in loader.lua.
// Placeholders listed in KEEP are left as plain strings so the Edge Function can
// still swap them in at request time.
const KEEP = new Set(["__API__", "__SLUG__", "__TIER__", "__REST__", "__ANON__"]);

// ------------------------------------------------------------------ lexer
const WORD = /[A-Za-z0-9_]/, NAME0 = /[A-Za-z_]/, DIGIT = /[0-9]/;
const KEYWORDS = new Set("and break do else elseif end false for function goto if in local nil not or repeat return then true until while".split(" "));

function decodeShort(raw) { // raw includes surrounding quotes
  const body = raw.slice(1, -1), out = [];
  for (let i = 0; i < body.length; i++) {
    const c = body[i];
    if (c !== "\\") { out.push(body.charCodeAt(i)); continue; }
    const n = body[++i];
    const simple = { a: 7, b: 8, f: 12, n: 10, r: 13, t: 9, v: 11, "\\": 92, '"': 34, "'": 39, "\n": 10 };
    if (n in simple) out.push(simple[n]);
    else if (n === "x") { out.push(parseInt(body.substr(i + 1, 2), 16)); i += 2; }
    else if (n === "z") { while (i + 1 < body.length && /\s/.test(body[i + 1])) i++; }
    else if (n === "u") { const j = body.indexOf("}", i); const cp = parseInt(body.slice(i + 2, j), 16); for (const b of Buffer.from(String.fromCodePoint(cp), "utf8")) out.push(b); i = j; }
    else if (DIGIT.test(n)) { let d = n; while (d.length < 3 && DIGIT.test(body[i + 1] || "")) d += body[++i]; out.push(parseInt(d, 10)); }
    else out.push(n.charCodeAt(0));
  }
  return out;
}
const decodeLong = (raw) => { const m = raw.match(/^\[(=*)\[/)[1]; let b = raw.slice(m.length + 2, -(m.length + 2)); if (b[0] === "\n") b = b.slice(1); return [...Buffer.from(b, "utf8")]; };

function lex(src) {
  const toks = []; let i = 0; const n = src.length;
  const long = (from) => { const m = src.slice(from).match(/^\[(=*)\[/); if (!m) return -1; const close = "]" + m[1] + "]"; const e = src.indexOf(close, from + m[0].length); return e < 0 ? n : e + close.length; };
  while (i < n) {
    const c = src[i];
    if (/\s/.test(c)) { i++; continue; }
    if (c === "-" && src[i + 1] === "-") { // comment
      if (src[i + 2] === "[") { const e = long(i + 2); if (e > 0) { i = e; continue; } }
      i += 2; while (i < n && src[i] !== "\n") i++; continue;
    }
    if (c === "[" && (src[i + 1] === "[" || src[i + 1] === "=")) { const e = long(i); if (e > 0) { toks.push({ t: "str", v: src.slice(i, e), long: true }); i = e; continue; } }
    if (c === '"' || c === "'") { let j = i + 1; while (j < n) { if (src[j] === "\\") { j += 2; continue; } if (src[j] === c) break; j++; } toks.push({ t: "str", v: src.slice(i, j + 1) }); i = j + 1; continue; }
    if (DIGIT.test(c) || (c === "." && DIGIT.test(src[i + 1]))) { let j = i; if (c === "0" && /[xX]/.test(src[j + 1])) { j += 2; while (/[0-9a-fA-F.]/.test(src[j] || "")) j++; } else { while (/[0-9.]/.test(src[j] || "")) j++; if (/[eE]/.test(src[j] || "")) { j++; if (/[+-]/.test(src[j] || "")) j++; while (DIGIT.test(src[j] || "")) j++; } } toks.push({ t: "num", v: src.slice(i, j) }); i = j; continue; }
    if (NAME0.test(c)) { let j = i; while (WORD.test(src[j] || "")) j++; toks.push({ t: "name", v: src.slice(i, j) }); i = j; continue; }
    for (const op of ["...", "..", "==", "~=", "<=", ">=", "::", "//"]) { if (src.startsWith(op, i)) { toks.push({ t: "op", v: op }); i += op.length; var hit = 1; break; } }
    if (hit) { hit = 0; continue; }
    toks.push({ t: "op", v: c }); i++;
  }
  return toks;
}

// ------------------------------------------------------------------ obfuscate
export function obfuscate(src) {
  const toks = lex(src);
  const key = Array.from({ length: 16 }, () => 1 + Math.floor(Math.random() * 254));
  const strings = []; // decoded byte arrays, encrypted on output
  for (const tk of toks) {
    if (tk.t !== "str") continue;
    const bytes = tk.long ? decodeLong(tk.v) : decodeShort(tk.v);
    const text = Buffer.from(bytes).toString("latin1");
    if (!tk.long && KEEP.has(text)) continue; // leave placeholders alone
    tk.idx = strings.push(bytes) - 1;
  }
  const esc = (bytes, j0) => '"' + bytes.map((b, j) => "\\" + (b ^ key[(j0 + j) % key.length])).join("") + '"';
  // each encrypted string carries its own byte offset so the key lines up
  let off = 0; const enc = strings.map((b) => { const s = esc(b, off); off += b.length; return s; });
  const K = "_k" + rnd(), E = "_e" + rnd(), S = "_s" + rnd(), D = "_d" + rnd();
  const prelude = [
    `local ${K}={${key.join(",")}}`,
    `local ${E}={${enc.join(",")}}`,
    `local ${D}=function(s,o)local t={}for i=1,#s do t[i]=string.char(bit32.bxor(string.byte(s,i),${K}[(o+i-1)%16+1]))end return table.concat(t)end`,
    `local ${S}={}local _o=0 for i=1,#${E} do ${S}[i]=${D}(${E}[i],_o)_o=_o+#${E}[i]end`,
  ].join(" ") + " ";

  // reassemble body, replacing encrypted strings with table lookups
  let out = ""; const isW = (ch) => /[A-Za-z0-9_]/.test(ch), isS = (ch) => "-=~<>.:/".includes(ch);
  for (const tk of toks) {
    const piece = tk.t === "str" && tk.idx !== undefined ? `${S}[${tk.idx + 1}]` : tk.v;
    if (out) { const a = out[out.length - 1], b = piece[0]; if ((isW(a) && isW(b)) || (isS(a) && isS(b)) || (/[0-9]/.test(a) && b === ".")) out += " "; }
    out += piece;
  }
  return prelude + out;
}
function rnd() { return Math.random().toString(36).slice(2, 7); }
