"""Regression for the branded loading screen: keep Godot's real loader controls."""
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
import unittest
from package_godot_web import LOADER, MAX_BYTES, inject_brand, inject_loader, package

SHELL = """<!DOCTYPE html><html><head><title>Borrowed Seconds 3D</title></head>
<body><canvas id="canvas"></canvas><div id="status">
<img id="status-splash" src="index.png"><progress id="status-progress"></progress>
<div id="status-notice"></div></div><script src="index.js"></script></body></html>"""


class LoadingScreenTests(unittest.TestCase):
    def test_brand_retains_engine_controls(self):
        out = inject_brand(inject_loader(SHELL), 239)
        for name in ("canvas", "status", "status-splash", "status-progress", "status-notice", "bs-ledger-style"):
            self.assertEqual(out.count(f'id="{name}"'), 1)
        self.assertIn('aria-label="Loading game data"', out)
        self.assertIn("Clock Tower / Civil Time Network", out)
        self.assertIn("border-radius: 30px", out)
        self.assertIn("SpaceGrotesk-500.ttf", out)
        self.assertIn("Oxanium-600.ttf", out)
        self.assertLess(out.index('chunk-loader.js'), out.index('src="index.js"'))
        self.assertIn("First download is about 239 MiB.", out)
        self.assertNotIn('__DOWNLOAD_MIB__', out)

    def test_landscape_card_and_portrait_fallback(self):
        out = inject_brand(SHELL)
        self.assertIn("grid-template-columns: minmax(120px, .36fr) minmax(0, 1fr)", out)
        self.assertIn("@media (orientation: landscape) and (max-height: 420px)", out)
        self.assertIn("@media (orientation: portrait)", out)
        self.assertIn('class="bs-emblem"', out)
        self.assertIn('class="bs-copy"', out)
        self.assertIn("Rotate your device to landscape", out)

    def test_packaged_size_and_chunks(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            raw, dist = root / "raw", root / "dist"
            raw.mkdir()
            (raw / "index.html").write_text(SHELL)
            (raw / "index.js").write_text("/* test engine */")
            (raw / "index.wasm").write_bytes(b"wasm")
            with (raw / "index.pck").open("wb") as file:
                file.truncate(MAX_BYTES + 7)
            package(raw, dist)
            manifest = json.loads((dist / "chunk-manifest.json").read_text())
            self.assertEqual(manifest["files"]["index.pck"]["size"], MAX_BYTES + 7)
            self.assertEqual([p["size"] for p in manifest["files"]["index.pck"]["parts"]], [MAX_BYTES, 7])
            self.assertIn("First download is about 21 MiB.", (dist / "index.html").read_text())

    def test_rejects_unknown_or_already_branded_template(self):
        with self.assertRaises(ValueError):
            inject_brand("<html></html>")
        with self.assertRaises(ValueError):
            inject_brand(inject_brand(SHELL))


@unittest.skipUnless(shutil.which("node"), "Node.js required for streaming regression")
class ChunkStreamingTests(unittest.TestCase):
    def test_loader_streaming_retry_lookahead_and_failure(self):
        manifest = {"files": {"index.pck": {"size": 6, "mime": "application/octet-stream", "parts": [
            {"path": "part-a", "size": 3}, {"path": "part-b", "size": 3}
        ]}}}
        setup = r'''
const assert = require("node:assert/strict");
const calls = [];
let scenario = "normal";
const counts = {};
let finishA;
global.document = {
  baseURI: "https://example.invalid/",
  getElementById: () => null,
};
global.window = {fetch: async (url, options) => {
  const name = new URL(url).pathname;
  calls.push(name);
  counts[name] = (counts[name] || 0) + 1;
  if (scenario === "retry" && name === "/part-b" && counts[name] === 1)
    return new Response("temp", {status: 503});
  if (scenario === "missing" && name === "/part-a") return new Response("missing", {status: 404});
  if (scenario === "short" && name === "/part-b") return new Response(new Uint8Array([4, 5]));
  if (scenario === "truncated" && name === "/part-b" && counts[name] === 1)
    return new Response(new Uint8Array([4, 5]));
  if (scenario === "disconnect" && name === "/part-a" && counts[name] === 1) {
    let delivered = false;
    return new Response(new ReadableStream({pull(c) {
      if (delivered) c.error(new Error("connection lost mid-response"));
      else { c.enqueue(Uint8Array.from([1, 2])); delivered = true; }
    }}));
  }
  if (scenario === "disconnect" && name === "/part-a" && counts[name] === 2)
    assert.equal(options.cache, "reload");
  if (scenario === "normal" && name === "/part-a") {
    return new Response(new ReadableStream({ start(c) {
      c.enqueue(Uint8Array.from([1]));
      finishA = () => { c.enqueue(Uint8Array.from([2, 3])); c.close(); };
    }}));
  }
  const value = name === "/part-a" ? [1, 2, 3] : [4, 5, 6];
  return new Response(new Uint8Array(value));
}};
const reset = () => { calls.length = 0; for (const k of Object.keys(counts)) delete counts[k]; };
'''
        checks = r'''
(async () => {
  const head = await window.fetch("/index.pck", {method:"HEAD"});
  assert.equal(head.headers.get("Content-Length"), "6");
  assert.deepEqual(calls, []);
  const res = await window.fetch("/index.pck");
  const reader = res.body.getReader();
  const first = await reader.read();
  assert.deepEqual([...first.value], [1]);
  // B's request starts while A is still open; a serial loader fails this.
  assert.deepEqual(calls, ["/part-a", "/part-b"]);
  finishA();
  const bytes = [...first.value];
  while (true) {
    const item = await reader.read();
    if (item.done) break;
    bytes.push(...item.value);
  }
  assert.deepEqual(bytes, [1, 2, 3, 4, 5, 6]);
  scenario = "retry"; reset();
  const retried = await (await window.fetch("/index.pck")).arrayBuffer();
  assert.deepEqual([...new Uint8Array(retried)], bytes);
  assert.equal(counts["/part-b"], 2);
  scenario = "missing"; reset();
  await assert.rejects(async () => await (await window.fetch("/index.pck")).arrayBuffer(), /404/);
  assert.equal(counts["/part-a"], 1);
  scenario = "short"; reset();
  await assert.rejects(async () => await (await window.fetch("/index.pck")).arrayBuffer(), /wrong size/);
  assert.equal(counts["/part-b"], 2); // exactly one body recovery, then fail closed
  scenario = "truncated"; reset();
  assert.deepEqual([...new Uint8Array(await (await window.fetch("/index.pck")).arrayBuffer())], bytes);
  assert.equal(counts["/part-b"], 2);
  assert.equal(counts["/part-a"], 1);
  scenario = "disconnect"; reset();
  assert.deepEqual([...new Uint8Array(await (await window.fetch("/index.pck")).arrayBuffer())], bytes);
  assert.equal(counts["/part-a"], 2);
  assert.equal(counts["/part-b"], 1);
  console.log("STREAM TEST PASS");
})().catch(e => {console.error(e);process.exitCode=1;});
'''
        script = setup + LOADER.replace("__MANIFEST__", json.dumps(manifest)) + checks
        result = subprocess.run(["node", "-"], input=script, text=True, capture_output=True, timeout=15)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("STREAM TEST PASS", result.stdout)


if __name__ == "__main__":
    unittest.main()
