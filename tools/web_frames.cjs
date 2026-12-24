#!/usr/bin/env node
// Opens build/web in headless Chromium (no window on screen), takes screenshots and
// reports console errors. Needs playwright-core somewhere on NODE_PATH and a cached
// Playwright Chromium (or CHROME_BIN).
//
// Usage: node tools/web_frames.cjs <out-dir> [--args "--demo --seed=3"] [--times 1,2,3] [--query sim]
//   --args   command-line arguments passed to the game (GODOT_CONFIG.args)
//   --times  seconds after the game shows at which to take a screenshot (default 1)
//   --query  query string for the page, e.g. "sim" for the loading screen alone
//   --record also films the whole page from load to the last --times to <out-dir>/take.webm
//   --size   viewport as WxH (default 1280x720); --touch emulates a phone (touch, DPR 3)
// Prints one line per screenshot and "console errors: N"; exits 1 on any console error.
const http = require("http");
const fs = require("fs");
const path = require("path");
const os = require("os");
const { chromium } = require("playwright-core");

const ROOT = path.resolve(__dirname, "..", "build", "web");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png" };

function arg(name, fallback) {
	const i = process.argv.indexOf(name);
	return i > 0 ? process.argv[i + 1] : fallback;
}

function findChrome() {
	if (process.env.CHROME_BIN) return process.env.CHROME_BIN;
	const cache = path.join(os.homedir(), "Library", "Caches", "ms-playwright");
	const dirs = fs.readdirSync(cache).filter((d) => d.startsWith("chromium_headless_shell-")).sort().reverse();
	for (const d of dirs) {
		for (const sub of ["chrome-headless-shell-mac-arm64", "chrome-mac-arm64", "chrome-headless-shell-mac-x64"]) {
			const bin = path.join(cache, d, sub, "chrome-headless-shell");
			if (fs.existsSync(bin)) return bin;
		}
	}
	throw new Error("no headless Chromium found; set CHROME_BIN");
}

async function main() {
	const out = process.argv[2];
	if (!out) { console.error("usage: node tools/web_frames.cjs <out-dir> [--args ...] [--times ...]"); process.exit(2); }
	fs.mkdirSync(out, { recursive: true });
	const gameArgs = (arg("--args", "") || "").split(" ").filter(Boolean);
	const times = (arg("--times", "1") || "1").split(",").map(Number);
	const query = arg("--query", "");

	// Inject the game's arguments into the page's GODOT_CONFIG.
	let html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8");
	html = html.replace(/"args":\s*\[[^\]]*\]/, '"args":' + JSON.stringify(gameArgs));
	const server = http.createServer((req, res) => {
		const url = decodeURIComponent(req.url.split("?")[0]);
		const file = url === "/" ? "index.html" : url.slice(1);
		if (file === "index.html") { res.writeHead(200, { "Content-Type": "text/html" }); res.end(html); return; }
		const full = path.join(ROOT, file);
		if (!full.startsWith(ROOT + path.sep) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" });
		fs.createReadStream(full).pipe(res);
	});
	await new Promise((r) => server.listen(0, "127.0.0.1", r));
	const port = server.address().port;

	const browser = await chromium.launch({ executablePath: findChrome(), args: ["--mute-audio", "--use-angle=metal", "--autoplay-policy=no-user-gesture-required"] });
	const [vw, vh] = arg("--size", "1280x720").split("x").map(Number);
	const touch = process.argv.includes("--touch");
	const record = process.argv.includes("--record");
	const context = await browser.newContext({ viewport: { width: vw, height: vh }, hasTouch: touch, isMobile: touch, deviceScaleFactor: touch ? 3 : 1,
		...(record ? { recordVideo: { dir: out, size: { width: vw, height: vh } } } : {}) });
	const page = await context.newPage();
	const errors = [];
	page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
	page.on("pageerror", (e) => errors.push(String(e)));
	await page.goto(`http://127.0.0.1:${port}/${query ? "?" + query : ""}`);
	if (!query.includes("sim")) await page.waitForSelector("#boot.gone", { timeout: 60000, state: "attached" });
	const t0 = Date.now();
	for (const t of times) {
		const wait = t * 1000 - (Date.now() - t0);
		if (wait > 0) await page.waitForTimeout(wait);
		const file = path.join(out, `frame_${String(t).replace(".", "_")}.png`);
		await page.screenshot({ path: file });
		console.log("shot " + file);
	}
	const video = record ? page.video() : null;
	await context.close();
	if (video) { fs.renameSync(await video.path(), path.join(out, "take.webm")); console.log("video " + path.join(out, "take.webm")); }
	await browser.close();
	server.close();
	for (const e of errors) console.log("console error: " + e);
	console.log("console errors: " + errors.length);
	process.exit(errors.length ? 1 : 0);
}

main().catch((e) => { console.error(e); process.exit(1); });
