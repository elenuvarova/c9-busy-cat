#!/usr/bin/env node
// Plays build/web in headless Chromium (no window on screen) through scripted scenarios:
// keys, mouse, multi-touch and the page margins, on desktop and phone sizes. The game runs
// with --qa, so each step can read window.__busycat (Main.qa_state) and check the booth.
// Needs playwright-core on NODE_PATH and a cached Playwright Chromium (or CHROME_BIN).
//
// Usage: node tools/web_play.cjs <out-dir> [scenario ...]   (no names = all)
// Writes <out-dir>/<scenario>/NN-<label>.png and prints PASS/FAIL per check;
// exits 1 if any check fails or the console shows an error.
const http = require("http");
const fs = require("fs");
const path = require("path");
const os = require("os");
const { chromium } = require("playwright-core");

const ROOT = path.resolve(__dirname, "..", "build", "web");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png" };

function findChrome() {
	if (process.env.CHROME_BIN) return process.env.CHROME_BIN;
	const cache = path.join(os.homedir(), "Library", "Caches", "ms-playwright");
	const dirs = fs.readdirSync(cache).filter((d) => d.startsWith("chromium_headless_shell-")).sort().reverse();
	for (const d of dirs) {
		for (const sub of ["chrome-headless-shell-mac-arm64", "chrome-headless-shell-mac-x64"]) {
			const bin = path.join(cache, d, sub, "chrome-headless-shell");
			if (fs.existsSync(bin)) return bin;
		}
	}
	throw new Error("no headless Chromium found; set CHROME_BIN");
}

function serve(args) {
	let html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8");
	html = html.replace(/"args":\s*\[[^\]]*\]/, '"args":' + JSON.stringify(args));
	const server = http.createServer((req, res) => {
		const url = decodeURIComponent(req.url.split("?")[0]);
		const file = url === "/" ? "index.html" : url.slice(1);
		if (file === "index.html") { res.writeHead(200, { "Content-Type": "text/html" }); res.end(html); return; }
		const full = path.join(ROOT, file);
		if (!full.startsWith(ROOT) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" });
		fs.createReadStream(full).pipe(res);
	});
	return new Promise((r) => server.listen(0, "127.0.0.1", () => r(server)));
}

let failures = 0;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// One browser page with the game, plus the helpers every scenario uses.
async function session(browser, out, name, opts = {}) {
	const dir = path.join(out, name);
	fs.mkdirSync(dir, { recursive: true });
	const server = await serve(["--qa", ...(opts.args || [])]);
	const [w, h] = (opts.size || "1280x720").split("x").map(Number);
	const touch = !!opts.touch;
	const context = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch, isMobile: touch,
		deviceScaleFactor: opts.dpr || (touch ? 3 : 1) });
	const page = await context.newPage();
	const errors = [];
	page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
	page.on("pageerror", (e) => errors.push(String(e)));
	const url = `http://127.0.0.1:${server.address().port}/`;
	await page.goto(url);
	await page.waitForSelector("#boot.gone", { timeout: 90000, state: "attached" });
	await page.waitForFunction(() => window.__busycat, null, { timeout: 30000 });
	const cdp = touch ? await context.newCDPSession(page) : null;
	let shotN = 0;
	const s = {
		page, dir, errors,
		state: () => page.evaluate(() => window.__busycat),
		async shot(label) {
			shotN += 1;
			await page.screenshot({ path: path.join(dir, `${String(shotN).padStart(2, "0")}-${label}.png`) });
		},
		check(ok, what, detail) {
			console.log(`${ok ? "PASS" : "FAIL"} ${name}: ${what}${detail === undefined ? "" : "  (" + JSON.stringify(detail) + ")"}`);
			if (!ok) failures += 1;
			return ok;
		},
		async until(pred, seconds, what) {
			const t0 = Date.now();
			let st;
			while (Date.now() - t0 < seconds * 1000) {
				st = await s.state();
				if (st && pred(st)) return st;
				await sleep(50);
			}
			s.check(false, "timed out waiting: " + what, st);
			return st;
		},
		down: (k) => page.keyboard.down(k),
		up: (k) => page.keyboard.up(k),
		async press(k, ms = 120) { await page.keyboard.down(k); await sleep(ms); await page.keyboard.up(k); },
		// Field rectangle of the canvas in CSS pixels.
		field: () => page.evaluate(() => { const r = document.getElementById("canvas").getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; }),
		// Multi-touch through CDP: points is the full list of fingers now down, [{x, y, id}].
		async touches(type, points) {
			await cdp.send("Input.dispatchTouchEvent", { type, touchPoints: points.map((p) => ({ x: p.x, y: p.y, id: p.id, radiusX: 4, radiusY: 4, force: 1 })) });
		},
		async reload() {
			await page.reload();
			await page.waitForSelector("#boot.gone", { timeout: 90000, state: "attached" });
			await page.waitForFunction(() => window.__busycat, null, { timeout: 30000 });
		},
		async close() {
			await context.close();
			server.close();
			for (const e of errors) console.log(`console error (${name}): ${e}`);
			s.check(errors.length === 0, "clean console", errors.length);
		},
	};
	return s;
}

// A cat who plays fair: taps while the boss is away, stops at the first sign of him.
async function playCatFair(s, seconds, { greedy = false } = {}) {
	const t0 = Date.now();
	let st = await s.state();
	while (Date.now() - t0 < seconds * 1000 && st.screen === "play" && !st.over) {
		const danger = !greedy && ["hint", "turn", "look"].includes(st.boss);
		if (!danger) await s.press("m", 50);
		await sleep(danger ? 120 : 70);
		st = await s.state();
	}
	return st;
}

// Signs the board: three short holds on the winner's key, each letter left as it lands.
async function signName(s, key) {
	for (let i = 0; i < 3; i++) {
		await sleep(700);
		await s.press(key, 200);
	}
}

const SCENARIOS = {
	// Title → join → cat against the bot boss, a whole day, timesheet, maybe a name, the board, attract.
	async cat_alone(b, out) {
		const s = await session(b, out, "cat_alone");
		await sleep(1000);
		await s.shot("title");
		let st = await s.state();
		s.check(st.screen === "attract" && st.attract === "title", "starts on the title", st.screen);
		await s.press("m");
		st = await s.until((x) => x.screen === "join", 2, "join");
		await sleep(300);
		await s.shot("join");
		st = await s.until((x) => x.screen === "play", 5, "the bot takes the boss");
		s.check(st.mode === "cat_vs_bot", "a lone cat plays the bot boss", st.mode);
		await sleep(1500);
		await s.shot("play-start");
		st = await playCatFair(s, 20);
		await s.shot("play-mid");
		st = await playCatFair(s, 80);
		st = await s.until((x) => x.screen === "result", 10, "timesheet");
		s.check(["clocked_out", "under_quota", "fired"].includes(st.cause), "the day ends with a cause", st.cause);
		await sleep(800);
		await s.shot("timesheet-" + st.cause);
		st = await s.until((x) => x.screen === "name" || x.screen === "board", 9, "after the timesheet");
		if (st.screen === "name") {
			s.check(st.cause === "clocked_out" && st.name_side === "cat", "only a clocked-out cat signs", st);
			await s.shot("name");
			await signName(s, "m");
			st = await s.until((x) => x.screen === "board", 20, "board after the name");
			s.check(st.cats === 1, "the cat's name is on today's board", st.cats);
		}
		await sleep(500);
		await s.shot("board");
		st = await s.until((x) => x.screen === "attract", 9, "back to attract");
		s.check(!st.human_cat && !st.human_boss, "attract forgets the players", st);
		await s.close();
	},

	// The boss against the bot cat: fakes, a called-off turn, looks until the cups run out.
	async boss_alone(b, out) {
		const s = await session(b, out, "boss_alone");
		await sleep(800);
		await s.press("z");
		let st = await s.until((x) => x.screen === "play", 5, "the bot takes the cat");
		s.check(st.mode === "boss_vs_bot", "a lone boss plays the bot cat", st.mode);
		await sleep(2000);
		await s.press("z", 100); // short: a fake
		st = await s.until((x) => x.fakes >= 1, 2, "fake");
		s.check(st.cups === 6, "a fake costs no cup", st.cups);
		await sleep(2200);
		await s.down("z"); await sleep(450); await s.shot("boss-turning"); await s.up("z"); // let go during the turn: called off
		await sleep(2000);
		st = await s.state();
		s.check(st.cups === 5 && st.looks === 0, "a turn called off spends a cup but is not a look", st);
		let caught = 0;
		for (let i = 0; i < 14 && st.screen === "play" && st.cups > 0; i++) {
			await sleep(1600);
			await s.down("z");
			await sleep(1600);
			st = await s.state();
			if (st.boss === "look" && i === 1) await s.shot("boss-looking");
			await s.up("z");
			st = await s.state();
			caught = st.strikes;
		}
		s.check(st.cups === 0 || st.screen !== "play", "the cups run out", st.cups);
		await sleep(4000); // the last look plays out
		await s.down("z"); await sleep(1000); st = await s.state(); await s.up("z");
		if (st.screen === "play") s.check(!["turn", "look"].includes(st.boss), "no cups: holding does not turn", st.boss);
		await s.shot("no-cups");
		st = await s.until((x) => x.screen === "result", 70, "timesheet");
		await sleep(800);
		await s.shot("timesheet-" + st.cause);
		console.log(`info boss_alone: strikes ${caught}, cause ${st.cause}`);
		await s.close();
	},

	// Both buttons together: a duel at once. A greedy cat gets fired; the boss signs his board; it survives a reload.
	async duel_fired(b, out) {
		const s = await session(b, out, "duel_fired");
		await sleep(800);
		await s.down("z"); await s.down("m"); await sleep(150); await s.up("z"); await s.up("m");
		let st = await s.until((x) => x.screen === "play", 2, "duel starts at once");
		s.check(st.mode === "duel", "both buttons start a duel without the wait", st.mode);
		await sleep(600);
		for (let i = 0; i < 3 && st.screen === "play" && !st.over; i++) {
			await s.down("z");
			st = await s.until((x) => x.boss === "look", 3, "boss looks");
			await sleep(150);
			await s.press("m", 60); // a tap under his eyes
			st = await s.until((x) => x.strikes === i + 1, 2, `catch ${i + 1}`);
			if (i === 0) await s.shot("caught");
			await s.up("z");
			await sleep(4200); // freeze, lecture, cool-down
			st = await s.state();
		}
		s.check(st.cause === "fired", "three catches fire the cat", st);
		await sleep(600);
		await s.shot("walking-out");
		st = await s.until((x) => x.screen === "result", 5, "timesheet after the walk");
		await sleep(600);
		await s.shot("timesheet-fired");
		st = await s.until((x) => x.screen === "name", 9, "the boss signs");
		s.check(st.name_side === "boss", "the boss who fired the cat signs", st.name_side);
		await s.shot("name-boss");
		await signName(s, "z");
		st = await s.until((x) => x.screen === "board", 20, "board");
		await sleep(400);
		await s.shot("board-boss");
		s.check(st.bosses === 1, "the boss is on today's board", st.bosses);
		await s.reload();
		st = await s.state();
		s.check(st.bosses === 1, "the board survives a reload", st.bosses);
		await s.close();
	},

	// A lone cat; the second person takes the bot's side mid-day with one press.
	async takeover(b, out) {
		const s = await session(b, out, "takeover");
		await sleep(800);
		await s.press("ArrowRight");
		let st = await s.until((x) => x.screen === "play", 5, "play");
		s.check(st.human_cat && !st.human_boss, "arrow right is the cat", st);
		await sleep(3000);
		await s.shot("bot-tag");
		await s.press("a");
		st = await s.until((x) => x.human_boss, 2, "takeover");
		s.check(st.mode === "duel", "a press on the bot's side makes it a duel", st.mode);
		await s.shot("after-takeover");
		await s.close();
	},

	// Both players of a duel walk away mid-day: back to attract, no timesheet, nothing on the board.
	// (Alone against a bot, the bot keeps pressing and the day plays out instead.)
	async idle(b, out) {
		const s = await session(b, out, "idle");
		await sleep(800);
		await s.down("Enter"); await s.down("z"); await sleep(150); await s.up("Enter"); await s.up("z");
		let st = await s.until((x) => x.screen === "play", 5, "play");
		const t0 = Date.now();
		st = await s.until((x) => x.screen !== "play", 30, "idle end");
		s.check(st.screen === "attract", "an idle day goes straight to attract", st.screen);
		console.log(`info idle: ended after ${((Date.now() - t0) / 1000).toFixed(1)} s`);
		await s.close();
	},

	// The operator menu on the web: Esc held 2 s, workday changed, closing does not start a day.
	async operator(b, out) {
		const s = await session(b, out, "operator");
		await sleep(800);
		await s.down("Escape"); await sleep(2300);
		let st = await s.state();
		s.check(st.menu, "holding Esc opens the menu", st.menu);
		await s.up("Escape");
		await sleep(200);
		await s.shot("menu");
		await s.press("ArrowDown"); await sleep(150);
		await s.press("ArrowRight"); await sleep(150);
		await s.shot("menu-workday");
		st = await s.state();
		const len = st.day_length;
		await s.press("Escape");
		await sleep(400);
		st = await s.state();
		s.check(!st.menu && st.screen === "attract", "Esc closes and stays on attract", st);
		s.check(len !== 60, "the workday changed in the menu", len);
		await s.reload();
		st = await s.state();
		s.check(st.day_length === len, "the workday survives a reload", st.day_length);
		await s.close();
	},

	// A held key when the page loses focus (another tab, a notification): the boss must not stay stuck.
	async focus_loss(b, out) {
		const s = await session(b, out, "focus_loss");
		await sleep(800);
		await s.press("z");
		let st = await s.until((x) => x.screen === "play", 5, "play");
		await sleep(2500);
		await s.down("z");
		await sleep(300);
		// The key comes up while the page is not listening: blur, then the keyup goes elsewhere.
		await s.page.evaluate(() => { window.dispatchEvent(new Event("blur")); document.dispatchEvent(new Event("visibilitychange")); });
		await s.page.evaluate(() => { const i = document.createElement("input"); i.id = "qa-sink"; document.body.appendChild(i); i.focus(); });
		await s.up("z");
		await s.page.evaluate(() => { document.getElementById("qa-sink").remove(); document.getElementById("canvas").focus(); window.dispatchEvent(new Event("focus")); });
		await sleep(600);
		st = await s.state();
		s.check(!st.boss_held, "after a lost keyup the boss's button is not held", st.boss_held);
		await s.close();
	},

	// Phone held sideways: right half is the cat, left half the boss, two thumbs at once, and the margins.
	async phone_touch(b, out) {
		const s = await session(b, out, "phone_touch", { size: "844x390", touch: true });
		await sleep(800);
		const f = await s.field();
		console.log(`info phone_touch: field ${JSON.stringify(f)}`);
		await s.shot("title");
		const cat = { x: f.x + f.w * 0.8, y: f.y + f.h * 0.6, id: 1 };
		const boss = { x: f.x + f.w * 0.2, y: f.y + f.h * 0.6, id: 2 };
		await s.touches("touchStart", [cat]); await sleep(100); await s.touches("touchEnd", []);
		let st = await s.until((x) => x.screen === "join", 2, "join by touch");
		s.check(st.human_cat && !st.human_boss, "the right half is the cat", st);
		await sleep(600);
		await s.touches("touchStart", [boss]); await sleep(100); await s.touches("touchEnd", []);
		st = await s.until((x) => x.screen === "play", 2, "duel by touch");
		s.check(st.mode === "duel", "the left half joins the boss", st.mode);
		await sleep(1500);
		// Both thumbs at once: the boss holds while the cat taps.
		await s.touches("touchStart", [boss]);
		for (let i = 0; i < 6; i++) {
			await s.touches("touchStart", [boss, cat]); await sleep(60);
			await s.touches("touchMove", [boss]); await sleep(90); // the cat's thumb lifts
		}
		st = await s.state();
		s.check(st.boss_held, "the boss's thumb stays held while the cat taps", st);
		await s.shot("two-thumbs");
		await s.touches("touchEnd", []);
		await sleep(300);
		st = await s.state();
		s.check(!st.boss_held && !st.cat_held, "both thumbs up: nothing held", st);
		// The margins (outside the 320×180 field), if there are any at this size.
		if (f.x > 20) {
			await sleep(3000);
			const left = { x: f.x / 2, y: f.y + f.h / 2, id: 3 };
			await s.touches("touchStart", [left]); await sleep(200);
			st = await s.state();
			s.check(st.boss_held && !st.cat_held, "the left margin is the boss's button", st);
			await s.touches("touchEnd", []);
			const right = { x: f.x + f.w + f.x / 2, y: f.y + f.h / 2, id: 4 };
			await sleep(300);
			await s.touches("touchStart", [right]); await sleep(200);
			st = await s.state();
			s.check(st.cat_held && !st.boss_held, "the right margin is the cat's button", st);
			await s.touches("touchEnd", []);
		}
		await s.close();
	},

	// Quick taps (down and up within one frame), the way a cat player drums on a phone.
	async phone_quick_taps(b, out) {
		const s = await session(b, out, "phone_quick_taps", { size: "844x390", touch: true });
		await sleep(800);
		const f = await s.field();
		const x = f.x + f.w * 0.8, y = f.y + f.h * 0.6;
		await s.page.touchscreen.tap(x, y);
		let st = await s.until((x) => x.screen === "join", 2, "a quick tap joins");
		st = await s.until((x) => x.screen === "play", 5, "play");
		await sleep(1500);
		for (let i = 0; i < 12; i++) { await s.page.touchscreen.tap(x, y); await sleep(140); }
		st = await s.state();
		s.check(st.score + st.pot > 0, "quick taps fill the pot", { score: st.score, pot: st.pot, mult: st.mult });
		await s.shot("after-quick-taps");
		await s.close();
	},

	// A phone held upright: the turn-sideways line shows.
	async phone_portrait(b, out) {
		const s = await session(b, out, "phone_portrait", { size: "390x844", touch: true });
		await sleep(800);
		await s.shot("portrait");
		const shown = await s.page.evaluate(() => getComputedStyle(document.getElementById("rotate")).display !== "none");
		s.check(shown, "portrait shows the turn-sideways line", shown);
		await s.close();
	},

	// Mouse on a laptop: left half boss, right half cat; a drag off the page must not leave a press stuck.
	async mouse(b, out) {
		const s = await session(b, out, "mouse");
		await sleep(800);
		const f = await s.field();
		await s.page.mouse.move(f.x + f.w * 0.8, f.y + f.h / 2);
		await s.page.mouse.down(); await sleep(100); await s.page.mouse.up();
		let st = await s.until((x) => x.screen === "join", 2, "join by mouse");
		s.check(st.human_cat, "a click on the right is the cat", st);
		st = await s.until((x) => x.screen === "play", 5, "play");
		await sleep(1000);
		await s.page.mouse.move(f.x + f.w * 0.2, f.y + f.h / 2);
		await s.page.mouse.down(); await sleep(200);
		st = await s.state();
		s.check(st.human_boss && st.boss_held, "a click on the left takes the boss", st);
		await s.page.mouse.up();
		await sleep(200);
		st = await s.state();
		s.check(!st.boss_held, "mouse up lets go", st.boss_held);
		await s.close();
	},
};

async function main() {
	const out = process.argv[2];
	if (!out) { console.error("usage: node tools/web_play.cjs <out-dir> [scenario ...]"); process.exit(2); }
	const names = process.argv.slice(3).length ? process.argv.slice(3) : Object.keys(SCENARIOS);
	const browser = await chromium.launch({ executablePath: findChrome(), args: ["--use-angle=metal", "--autoplay-policy=no-user-gesture-required"] });
	for (const n of names) {
		if (!SCENARIOS[n]) { console.log(`FAIL unknown scenario ${n}`); failures += 1; continue; }
		const t0 = Date.now();
		try { await SCENARIOS[n](browser, out); } catch (e) { console.log(`FAIL ${n}: ${e.message}`); failures += 1; }
		console.log(`---- ${n} ${((Date.now() - t0) / 1000).toFixed(0)} s`);
	}
	await browser.close();
	console.log(failures ? `${failures} check(s) failed` : "all checks passed");
	process.exit(failures ? 1 : 0);
}

main().catch((e) => { console.error(e); process.exit(1); });
