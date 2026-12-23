#!/usr/bin/env node
// Safari's engine: opens build/web in Playwright WebKit as an iPhone 15 and an iPad held sideways
// and as desktop Safari, checks the game boots with a clean console and that one quick tap
// (or key press) on the cat's side joins. No window on screen.
// Usage: NODE_PATH=<dir with playwright-core> node tools/webkit_smoke.cjs "$PWD/build/web" <out-dir>
// Needs Playwright's WebKit (node <playwright-core>/cli.js install webkit).
const http = require("http"), fs = require("fs"), path = require("path");
const { webkit, devices } = require("playwright-core");
const { MUTE } = require("./web_play.cjs");
const ROOT = process.argv[2], OUT = process.argv[3];
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png" };
let html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8").replace(/"args":\s*\[[^\]]*\]/, '"args":["--qa"]');
const srv = http.createServer((q, r) => { const f = q.url.split("?")[0] === "/" ? "index.html" : q.url.split("?")[0].slice(1);
  if (f === "index.html") { r.writeHead(200, { "Content-Type": "text/html" }); return r.end(html); }
  const full = path.join(ROOT, f); if (!fs.existsSync(full)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" }); fs.createReadStream(full).pipe(r); });
(async () => {
  await new Promise((r) => srv.listen(0, "127.0.0.1", r));
  const b = await webkit.launch();
  for (const [label, dev] of [["desktop-safari", { viewport: { width: 1280, height: 720 } }], ["iphone15-landscape", devices["iPhone 15 landscape"]], ["ipad-landscape", devices["iPad (gen 7) landscape"]]]) {
    const ctx = await b.newContext(dev); const p = await ctx.newPage(); await p.addInitScript(MUTE); const errs = [];
    p.on("console", (m) => { if (m.type() === "error") errs.push(m.text()); }); p.on("pageerror", (e) => errs.push(String(e)));
    const t0 = Date.now();
    await p.goto(`http://127.0.0.1:${srv.address().port}/`);
    try { await p.waitForFunction(() => window.__busycat, null, { timeout: 90000 }); } catch (e) { console.log(label, "NO GAME", errs.slice(0, 3)); await ctx.close(); continue; }
    const boot = ((Date.now() - t0) / 1000).toFixed(1);
    await p.waitForTimeout(800);
    const r = await p.evaluate(() => { const c = document.getElementById("canvas").getBoundingClientRect(); return { x: c.x, y: c.y, w: c.width, h: c.height, iw: innerWidth, ih: innerHeight }; });
    // An instant tap on a touch device (as quick as a real one); a 120 ms key press on the desktop.
    if (dev.hasTouch) { await p.touchscreen.tap(r.x + r.w * 0.8, r.y + r.h / 2); }
    else { await p.keyboard.down("m"); await p.waitForTimeout(120); await p.keyboard.up("m"); }
    await p.waitForTimeout(600);
    const st = await p.evaluate(() => window.__busycat);
    await p.screenshot({ path: `${OUT}/webkit-${label}.png` });
    console.log(label, `boot ${boot}s`, JSON.stringify(r), "screen", st.screen, "cat", st.human_cat, "errors", errs.length, errs.slice(0, 2).join(" | "));
    await ctx.close();
  }
  await b.close(); srv.close();
})().catch((e) => { console.error(e.message); process.exit(1); });
