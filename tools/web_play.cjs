#!/usr/bin/env node
// Plays build/web in headless browsers (no window on screen) through scripted scenarios: keys,
// mouse, multi-touch and the page margins, on desktop and phone sizes. The game runs with --qa, so
// each step reads window.__busycat (Main.qa_state) and checks the booth.
// Needs playwright-core on NODE_PATH (1.66 matches the cached browsers) and its browsers.
//
// Usage: node tools/web_play.cjs <out-dir> [scenario ...]        (no names = all but the long ones)
//   BROWSER=chromium|webkit|firefox   JOBS=N scenarios at once (default 4)
//   WEB_ROOT=<folder> plays another export than build/web
// Writes <out-dir>/<scenario>/NN-<label>.png, prints PASS/FAIL per check, exits 1 on any failure.
// The scenarios here are the main modes and the hard cases of the controls. A visitor's paths through
// the screens are in tools/web_flows.cjs, whole duels under a referee in tools/web_duels.cjs, visits at a
// person's pace and days of bot against bot in tools/web_humans.cjs; all run from here.
const http = require("http");
const fs = require("fs");
const path = require("path");
const playwright = require("playwright-core");

const BUILD = process.env.WEB_ROOT ? path.resolve(process.env.WEB_ROOT) : path.resolve(__dirname, "..", "build", "web");
const BROWSER = process.env.BROWSER || "chromium";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png", ".txt": "text/plain" };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;

function serve(ROOT = BUILD) {
	const html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8").replace(/"args":\s*\[[^\]]*\]/, '"args":["--qa"]');
	const server = http.createServer((req, res) => {
		const url = decodeURIComponent(req.url.split("?")[0]);
		if (url === "/" || url === "/index.html") {
			// ?args=--demo --seed=3: more arguments for the game, next to --qa.
			const more = (new URL(req.url, "http://x").searchParams.get("args") || "").split(" ").filter(Boolean);
			res.writeHead(200, { "Content-Type": "text/html" }); res.end(html.replace('"args":["--qa"]', () => '"args":' + JSON.stringify(["--qa", ...more]))); return;
		}
		const full = path.join(ROOT, url.slice(1));
		if (!full.startsWith(ROOT + path.sep) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" });
		fs.createReadStream(full).pipe(res);
	});
	return new Promise((r) => server.listen(0, "127.0.0.1", () => r(server)));
}

// The game's user:// folder in the browser: an IndexedDB the engine reads at start. `putFiles` sets
// it up before the game loads ({"cats.json": text}), `readFiles` tells what the game has saved.
const USER_DIR = "/userfs/godot/app_userdata/Busy Cat";
const putFiles = new Function("files", `return new Promise((done, fail) => {
	const r = indexedDB.open("/userfs", 21);
	r.onupgradeneeded = () => r.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp", { unique: false });
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const tx = r.result.transaction("FILE_DATA", "readwrite"), store = tx.objectStore("FILE_DATA"), dir = "${USER_DIR}";
		for (let i = dir.indexOf("/", 9); ; i = dir.indexOf("/", i + 1)) {
			store.put({ timestamp: new Date(), mode: 16877 }, i < 0 ? dir : dir.slice(0, i));
			if (i < 0) break;
		}
		for (const [name, text] of Object.entries(files)) store.put({ timestamp: new Date(), mode: 33188, contents: new TextEncoder().encode(text) }, dir + "/" + name);
		tx.oncomplete = () => { r.result.close(); done(); };
	};
});`);
const readFiles = new Function(`return new Promise((done, fail) => {
	const r = indexedDB.open("/userfs"), out = {};
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const c = r.result.transaction("FILE_DATA").objectStore("FILE_DATA").openCursor();
		c.onsuccess = () => {
			if (!c.result) { r.result.close(); return done(out); }
			if (c.result.value.contents) out[c.result.key] = new TextDecoder().decode(c.result.value.contents);
			c.result.continue();
		};
	};
});`);

// Checks run on someone's computer: whatever would reach the speakers goes through a closed tap.
// In every browser, because only Chromium has a flag for it.
const MUTE = () => {
	const real = AudioNode.prototype.connect;
	AudioNode.prototype.connect = function (to, ...a) {
		if (!(to instanceof AudioDestinationNode)) return real.call(this, to, ...a);
		const tap = this.context.createGain(); tap.gain.value = 0;
		real.call(tap, to); real.call(this, tap);
		return to;
	};
};

// One page with the game, plus the helpers every scenario uses.
async function session(browser, port, out, name, opts = {}) {
	const dir = path.join(out, name);
	fs.mkdirSync(dir, { recursive: true });
	const [w, h] = (opts.size || "1280x720").split("x").map(Number);
	const touch = !!opts.touch;
	// opts.tabOf: a second tab of that session's browser, with the same storage.
	const context = opts.tabOf ? opts.tabOf.context : await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch,
		...(BROWSER === "firefox" ? {} : { isMobile: touch }), deviceScaleFactor: opts.dpr || (touch ? 3 : 1),
		...(opts.video ? { recordVideo: { dir, size: { width: w, height: h } } } : {}), ...(opts.context || {}) });
	const page = await context.newPage();
	await page.addInitScript(MUTE);
	// Lets a scenario ask what every AudioContext is doing.
	await page.addInitScript(() => {
		const all = [], Real = window.AudioContext;
		window.AudioContext = class extends Real { constructor(o) { super(o); all.push(this); } };
		window.__audio = () => all.map((c) => c.state);
	});
	// Every state the game reports, not only the one a scenario happens to ask for: the game sets
	// window.__busycat once a frame, and the duel's referee (tools/web_duels.cjs) wants them all.
	await page.addInitScript(() => {
		let last, on = false, kept = [];
		Object.defineProperty(window, "__busycat", { configurable: true, get: () => last,
			set: (v) => { last = v; if (on) { kept.push(v); if (kept.length > 9000) kept.shift(); } } });
		window.__rec = (yes) => { on = yes; kept = []; };
		window.__frames = () => { const out = kept; kept = []; return out; };
	});
	// The game's clocks, so a 60-second timer need not take a minute to check (at most 8 times faster:
	// the engine takes no more than 8 steps a frame), and so midnight can come when a check wants it.
	await page.addInitScript(() => {
		const tick = performance.now.bind(performance), date = Date.now.bind(Date);
		let k = 1, from = 0, at = 0, shift = 0;
		performance.now = () => at + (tick() - from) * k;
		window.__speed = (next) => { const t = performance.now(); from = tick(); at = t; k = next; };
		Date.now = () => date() + shift;
		window.__shift = (ms) => { shift = ms; };
	});
	for (const [fn, arg] of opts.init || []) await page.addInitScript(fn, arg);
	const errors = [];
	page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
	page.on("pageerror", (e) => errors.push(String(e)));
	const ready = async () => {
		// A page that says it could not start (no WebGL 2, a file missing) fails at once, with its own words.
		await page.waitForSelector("#boot.gone, #boot.failed", { timeout: 180000, state: "attached" });
		const why = await page.evaluate(() => (document.querySelector("#boot.failed") ? document.getElementById("sub").textContent : ""));
		if (why) throw new Error("the game did not start. " + why);
		await page.waitForFunction(() => window.__busycat, null, { timeout: 10000 });
	};
	page.setDefaultNavigationTimeout(120000); // a computer busy with other graphics opens a page in half a minute
	if (opts.files) { await page.goto(`http://127.0.0.1:${port}/NOTICES.txt`); await page.evaluate(putFiles, opts.files); }
	if (opts.before) await opts.before(page, context);
	await page.goto(`http://127.0.0.1:${port}/${opts.query || ""}`);
	if (!opts.unready) await ready();
	const cdp = touch && BROWSER === "chromium" ? await context.newCDPSession(page) : null;
	let shots = 0;
	const s = {
		page, context, dir, cdp, errors, ready, name, port, browser: BROWSER,
		state: () => page.evaluate(() => window.__busycat),
		speed: (k) => page.evaluate((x) => window.__speed(x), k),
		files: () => page.evaluate(readFiles),
		put: (files) => page.evaluate(putFiles, files),
		// The browser writes a file down a moment after the game saves it, seconds after on a slow
		// machine: to be waited for before a reload.
		async stored(file, pattern, seconds = 10) {
			for (const t0 = Date.now(); Date.now() - t0 < seconds * 1000; await sleep(100)) if (Object.entries(await page.evaluate(readFiles)).some(([path, text]) => path.endsWith("/" + file) && pattern.test(text))) return true;
			return false;
		},
		record: (yes) => page.evaluate((y) => window.__rec(y), yes),
		frames: () => page.evaluate(() => window.__frames()),
		async shot(label) { shots += 1; await page.screenshot({ path: path.join(dir, `${String(shots).padStart(2, "0")}-${label}.png`) }); },
		check(ok, what, detail) {
			console.log(`${ok ? "PASS" : "FAIL"} ${name}: ${what}${detail === undefined ? "" : "  " + JSON.stringify(detail)}`);
			if (!ok) failures += 1;
		},
		async until(pred, seconds, what) {
			const end = Date.now() + seconds * 1000;
			let st = await s.state();
			while (!pred(st)) {
				if (Date.now() > end) { s.check(false, "timed out waiting: " + what, st); throw new Error("stopped"); }
				await sleep(40);
				st = await s.state();
			}
			return st;
		},
		down: (k) => page.keyboard.down(k),
		up: (k) => page.keyboard.up(k),
		async press(k, ms = 120) { await page.keyboard.down(k); await sleep(ms); await page.keyboard.up(k); },
		// Field rectangle of the canvas in CSS pixels.
		field: () => page.evaluate(() => { const r = document.getElementById("canvas").getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; }),
		touches: (type, points) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: points.map((p) => ({ ...p, radiusX: 4, radiusY: 4, force: 1 })) }),
		async reload() { await page.reload(); await ready(); },
		async close() {
			await context.close();
			// Firefox says this when a reload interrupts the decoding of a sound; the page is gone by then.
			const real = errors.filter((e) => !(BROWSER === "firefox" && String(e).includes("InvalidStateError: Navigated away from page")));
			s.check(real.length === 0, "clean console", real.length ? real.slice(0, 3) : undefined);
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
	async cat_alone(open) {
		const s = await open();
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
	async boss_alone(open) {
		const s = await open();
		await sleep(800);
		await s.press("z");
		let st = await s.until((x) => x.screen === "play", 5, "the bot takes the cat");
		s.check(st.mode === "boss_vs_bot", "a lone boss plays the bot cat", st.mode);
		await sleep(2000);
		await s.press("z", 100); // short: a fake
		st = await s.until((x) => x.fakes >= 1, 2, "fake");
		s.check(st.cups === 6, "a fake costs no cup", st.cups);
		await sleep(2200);
		await s.down("z"); await s.until((x) => x.boss === "turn", 3, "he turns"); await s.up("z"); await s.shot("boss-turning"); // let go during the turn: called off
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
	async duel_fired(open) {
		const s = await open();
		await sleep(800);
		await s.down("z"); await s.down("m"); await sleep(150); await s.up("z"); await s.up("m");
		let st = await s.until((x) => x.screen === "play", 2, "duel starts at once");
		s.check(st.mode === "duel", "both buttons start a duel without the wait", st.mode);
		await sleep(300); st = await s.state();
		s.check(st.boss === "away" && st.fakes === 0 && st.cups === 6 && st.taps === 0, "the joining press is no move", [st.boss, st.fakes, st.cups, st.taps]);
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
		await s.stored("bosses.json", /"name"/);
		await s.reload();
		st = await s.state();
		s.check(st.bosses === 1, "the board survives a reload", st.bosses);
		await s.close();
	},

	// A lone cat; the second person takes the bot's side mid-day with one press.
	async takeover(open) {
		const s = await open();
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
	async idle(open) {
		const s = await open();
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
	async operator(open) {
		const s = await open();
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
		await s.stored("booth.cfg", new RegExp(`day_length=${len}\\b`));
		await s.reload();
		st = await s.state();
		s.check(st.day_length === len, "the workday survives a reload", st.day_length);
		await s.close();
	},

	// A held key when the page loses focus (another tab, a notification): the boss must not stay stuck.
	async focus_loss(open) {
		const s = await open();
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
	async phone_touch(open) {
		const s = await open({ size: "844x390", touch: true });
		if (!s.cdp) return s.close(); // two fingers at once need Chromium's DevTools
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
	async phone_quick_taps(open) {
		const s = await open({ size: "844x390", touch: true });
		await sleep(800);
		const f = await s.field();
		const x = f.x + f.w * 0.8, y = f.y + f.h * 0.6;
		await s.page.touchscreen.tap(x, y);
		let st = await s.until((x) => x.screen === "join", 2, "a quick tap joins");
		st = await s.until((x) => x.screen === "play", 5, "play");
		await sleep(1500);
		let most = 0; // the bot may turn round and catch these blind taps, which empties the pot
		for (let i = 0; i < 12; i++) { await s.page.touchscreen.tap(x, y); await sleep(140); st = await s.state(); most = Math.max(most, st.score + st.pot); }
		s.check(most > 4, "quick taps fill the pot", { most, strikes: st.strikes });
		await s.shot("after-quick-taps");
		await s.close();
	},

	// A phone held upright: the turn-sideways line shows.
	async phone_portrait(open) {
		const s = await open({ size: "390x844", touch: true });
		await sleep(800);
		await s.shot("portrait");
		const shown = await s.page.evaluate(() => getComputedStyle(document.getElementById("rotate")).display !== "none");
		s.check(shown, "portrait shows the turn-sideways line", shown);
		await s.close();
	},

	// Mouse on a laptop: left half boss, right half cat; a drag off the page must not leave a press stuck.
	async mouse(open) {
		const s = await open();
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
const LONG = [];
module.exports = { MUTE, session, serve, sleep, ROOT: BUILD, BROWSER };
for (const file of ["./web_flows.cjs", "./web_duels.cjs", "./web_humans.cjs", "./web_slow.cjs"]) {
	if (!fs.existsSync(path.join(__dirname, file))) continue;
	const more = require(file);
	Object.assign(SCENARIOS, more.SCENARIOS);
	LONG.push(...(more.LONG || []));
}

async function main() {
	const out = process.argv[2];
	if (!out) { console.error("usage: node tools/web_play.cjs <out-dir> [scenario ...]"); process.exit(2); }
	const names = process.argv.length > 3 ? process.argv.slice(3) : Object.keys(SCENARIOS).filter((n) => !LONG.includes(n));
	const server = await serve();
	const args = BROWSER === "chromium" ? ["--mute-audio", "--use-angle=metal", "--autoplay-policy=no-user-gesture-required"] : [];
	const browser = await playwright[BROWSER].launch({ args });
	const queue = [...names];
	const worker = async () => {
		for (let n = queue.shift(); n; n = queue.shift()) {
			const t0 = Date.now();
			let s = null;
			try {
				if (!SCENARIOS[n]) throw new Error("unknown scenario");
				// A page that dies answers nothing, and Playwright would wait for it for ever.
				let died, timer;
				const dead = new Promise((_, no) => { died = no; });
				if (!LONG.includes(n)) timer = setTimeout(() => died(new Error("no end after 20 minutes")), 1200000);
				const run = SCENARIOS[n](async (opts) => {
					s = await session(browser, server.address().port, out, n, opts);
					s.page.on("crash", () => died(new Error("the page crashed")));
					return s;
				});
				run.catch(() => {});
				await Promise.race([run, dead]).finally(() => clearTimeout(timer));
			} catch (e) {
				console.log(`FAIL ${n}: ${e.message.split("\n")[0]}`); failures += 1;
				if (s) await Promise.race([s.context.close().catch(() => {}), sleep(10000)]);
			}
			console.log(`---- ${n} ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		}
	};
	await Promise.all(Array.from({ length: Number(process.env.JOBS || 4) }, worker));
	await browser.close();
	server.close();
	console.log(failures ? `${failures} check(s) failed in ${BROWSER}` : `all checks passed in ${BROWSER}`);
	process.exit(failures ? 1 : 0);
}

if (require.main === module) main().catch((e) => { console.error(e); process.exit(1); });
