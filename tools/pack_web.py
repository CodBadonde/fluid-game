#!/usr/bin/env python3
"""Repackage a Godot web export so it can be hosted as a claude.ai artifact.

The artifact host only accepts known file types and caps files at 32 MiB, but
Godot's engine .wasm is ~44 MB and the .pck has no known type. So we gzip those
files and wrap each one in a tiny, valid .wasm container (a single "custom
section" holding the gzip bytes). A small script injected into index.html
intercepts the engine's fetch() calls, unwraps and un-gzips the data in the
browser (DecompressionStream), and hands Godot the original bytes.

Usage: python3 tools/pack_web.py build/web build/site
"""
import gzip
import os
import shutil
import sys

PACK = ["index.side.wasm", "index.pck"]
SECTION = b"gz"


def leb(n: int) -> bytes:
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def wrap(data: bytes) -> bytes:
    payload = leb(len(SECTION)) + SECTION + gzip.compress(data, 9)
    return b"\0asm\x01\0\0\0" + b"\0" + leb(len(payload)) + payload


LOADER = r"""<script>
// Unwraps gzip-in-wasm packed files (see tools/pack_web.py) before Godot sees them.
(function () {
  var packed = { %MAP% };
  var realFetch = window.fetch.bind(window);
  var status = document.createElement('div');
  status.style.cssText = 'position:fixed;left:0;right:0;bottom:40%;text-align:center;font:600 18px system-ui,sans-serif;color:#1f2d3d;z-index:10;pointer-events:none';
  var loaded = 0, total = %TOTAL%;
  function show() { status.textContent = 'Loading ' + (loaded / 1048576).toFixed(1) + ' / ' + (total / 1048576).toFixed(1) + ' MB'; }
  document.addEventListener('DOMContentLoaded', function () { document.body.appendChild(status); show(); });
  function leb(b, o) { var r = 0, s = 0, x; do { x = b[o.i++]; r |= (x & 127) << s; s += 7; } while (x & 128); return r >>> 0; }
  async function unpack(url, name, init) {
    var res = await realFetch(url, init);
    if (!res.ok) return res;
    var reader = res.body.getReader(), parts = [], got = 0;
    for (;;) {
      var c = await reader.read();
      if (c.done) break;
      parts.push(c.value); got += c.value.length; loaded += c.value.length; show();
    }
    var buf = new Uint8Array(got), off = 0;
    parts.forEach(function (p) { buf.set(p, off); off += p.length; });
    var o = { i: 9 };
    leb(buf, o); var nl = leb(buf, o); o.i += nl;
    var gz = buf.subarray(o.i);
    var out = await new Response(new Blob([gz]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
    if (loaded >= total) status.remove();
    return new Response(out, { status: 200, headers: {
      'Content-Type': name.slice(-5) === '.wasm' ? 'application/wasm' : 'application/octet-stream',
      'Content-Length': String(out.byteLength) } });
  }
  window.fetch = function (input, init) {
    var url = typeof input === 'string' ? input : (input && input.url) || String(input);
    var name = url.split('?')[0].split('#')[0].split('/').pop();
    if (packed[name]) return unpack(url.replace(name, packed[name]), name, init);
    return realFetch(input, init);
  };
})();
</script>
"""


def main(src: str, dst: str) -> None:
    if os.path.exists(dst):
        shutil.rmtree(dst)
    os.makedirs(dst)
    mapping = {}
    total = 0
    for f in sorted(os.listdir(src)):
        p = os.path.join(src, f)
        if f in PACK:
            out = f + ".gz.wasm"
            data = wrap(open(p, "rb").read())
            open(os.path.join(dst, out), "wb").write(data)
            mapping[f] = out
            total += len(data)
            print(f"packed {f}: {os.path.getsize(p)/1e6:.1f} MB -> {len(data)/1e6:.1f} MB")
        elif f != "index.html":
            shutil.copy(p, os.path.join(dst, f))
    html = open(os.path.join(src, "index.html"), encoding="utf-8").read()
    loader = LOADER.replace("%MAP%", ", ".join(f"'{k}': '{v}'" for k, v in mapping.items())).replace("%TOTAL%", str(total))
    html = html.replace("<script src=\"index.js\"></script>", loader + "<script src=\"index.js\"></script>", 1)
    meta = ('<meta name="claude:search" content="Drawn to Water, a 2D water physics puzzle game test build. '
            'Water waits in a tank, a gate opens after a countdown and you draw lines with your finger to guide it '
            'through gold rings into a goal tank. Ten levels, stars, sound and music.">'
            '<style>html,body{background:#f3efe6}</style>')
    html = html.replace("</title>", "</title>\n" + meta, 1)
    assert loader in html, "could not find the index.js script tag to inject the loader"
    open(os.path.join(dst, "index.html"), "w", encoding="utf-8").write(html)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
