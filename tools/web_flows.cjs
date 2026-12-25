// A visitor's paths through the booth's screens, for tools/web_play.cjs (which runs them): loading
// and its failures, the title's three parts, joining, walking away, the timesheet, the name, the
// board, the day turning over, the operator menu from every screen, gamepads, phone, a hidden tab.
// Each scenario gets `open(opts)`, which loads the game in a fresh browser profile.
const http = require("http");
const { sleep } = require("./web_play.cjs");

const DAY = 24 * 3600;
// A board file with [name, score, seconds ago] records, and booth.cfg with the settings given.
const boardFile = (rows) => JSON.stringify({ version: 1, entries: rows.map(([name, score, ago]) => ({ name, score, time: Math.floor(Date.now() / 1000) - (ago || 0) })) });
const boothFile = (o) => "[booth]\n\n" + Object.entries(o).map(([k, v]) => `${k}=${typeof v === "number" && Number.isInteger(v) ? v + ".0" : v}`).join("\n") + "\n";
const SHORT = { "booth.cfg": boothFile({ day_length: 45 }) }; // the shortest day, for scenarios about what comes after it
const SAVED = "/userfs/godot/app_userdata/Busy Cat/";
const FIVE = [["ANN", 99990], ["BOB", 99980], ["DAN", 99970], ["EVE", 99960], ["FAY", 99950]];
// A day takes at most 0.05 s a frame, so three times faster is as fast as it goes; timers take more.
const FAST = 3, TIMERS = 6;
// What the browser has stored of a board. It writes a moment after the game saves (WebKit takes
// longest), so an empty answer is asked again for up to three seconds.
const entries = async (s, file) => { let rows = []; for (let i = 0; i < 15 && !rows.length; i++) { if (i) await sleep(200); rows = JSON.parse((await s.files())[SAVED + file] || '{"entries":[]}').entries; } return rows; };

// Plays inside the page, frame by frame, so a day can be played fast. Sides: cat "win" (stops for
// the turn), "mash" (never stops), "lazy" (a tap now and then); boss "hold" (looks whenever he can).
const AUTO = () => {
	const KEYS = { cat: ["m", "KeyM", 77], boss: ["z", "KeyZ", 90] }, down = {};
	let plan = null, n = 0;
	const send = (side, on) => {
		if (!!down[side] === on) return;
		down[side] = on;
		const [key, code, keyCode] = KEYS[side];
		document.getElementById("canvas").dispatchEvent(new KeyboardEvent(on ? "keydown" : "keyup", { key, code, keyCode, which: keyCode, bubbles: true, cancelable: true }));
	};
	window.__auto = (p) => { plan = p; if (!p) { send("cat", false); send("boss", false); } };
	(function step() {
		requestAnimationFrame(step);
		const s = window.__busycat;
		if (!plan || !s) return;
		n += 1;
		const on = s.screen === "play" && !s.over;
		const danger = s.boss === "turn" || s.boss === "look";
		if (plan.cat) send("cat", on && n % (plan.cat === "lazy" ? 40 : 3) === 0 && !(plan.cat !== "mash" && danger));
		if (plan.boss) send("boss", on && ["away", "hint", "turn", "look"].includes(s.boss) && !(s.boss === "away" && n % 2));
	})();
};
// Holds the cat's button and lets go on the very frame the wanted letter shows: it is there for
// 0.14 s, and a busy browser answers a script outside the page later than that.
const spinTo = (s, slot, letter) => s.page.evaluate(([at, want]) => new Promise((done, fail) => {
	const send = (type) => document.getElementById("canvas").dispatchEvent(new KeyboardEvent(type, { key: "m", code: "KeyM", keyCode: 77, which: 77, bubbles: true, cancelable: true }));
	const since = performance.now();
	send("keydown");
	(function look() {
		const s = window.__busycat, there = s.name[at] === want;
		if (!there && s.screen === "name" && performance.now() - since < 15000) return requestAnimationFrame(look);
		send("keyup");
		return there ? done() : fail(new Error(`letter ${at + 1} never reached ${want}: ${s.name}`));
	})();
}), [slot, letter]);
const BOTH = { cat: "mash", boss: "hold" }; // the quickest firing there is

// One whole day at speed, from the title; stops on the first frame after it.
async function quickDay(s, plan) {
	await sleep(600);
	if (plan.cat) await s.down("m");
	if (plan.boss) await s.down("z");
	await sleep(120);
	if (plan.cat) await s.up("m");
	if (plan.boss) await s.up("z");
	await s.speed(FAST);
	await s.until((x) => x.screen === "play", 4, "the day starts");
	await s.page.evaluate((p) => window.__auto(p), plan);
	const st = await s.until((x) => x.screen !== "play", 45, "the day ends");
	await s.page.evaluate(() => window.__auto(null));
	await s.speed(1);
	return st;
}
// Press the winner's button once the timesheet takes it.
async function next(s, want, key = "m") {
	const from = (await s.state()).screen;
	await sleep(from === "result" ? 1500 : 700);
	await s.press(key);
	return s.until((x) => (want ? x.screen === want : x.screen !== from), 3, `${from} gives way${want ? " to " + want : ""}`);
}
async function toName(s) { await quickDay(s, { cat: "win" }); return next(s, "name"); }
// Three quick presses, each letter left to set itself: AAA.
async function saveName(s, key = "m") {
	await sleep(400);
	for (let i = 0; i < 3; i++) { await s.press(key, 60); await sleep(1450); }
	return s.until((x) => x.screen === "board", 3, "the board");
}
async function toTitle(s) { await s.speed(TIMERS); await s.until((x) => x.screen === "attract", 25, "back to the title"); await s.speed(1); }
async function openMenu(s) { await s.down("Escape"); await s.until((x) => x.menu, 4, "the menu opens"); await s.up("Escape"); await sleep(150); }
const auto = { init: [[AUTO]] };

// ---------------------------------------------------------------- flashes, after WCAG 2.3.1
// frames: [[seconds, rgba of a 32×18 picture], ...]. A flash is a pair of opposing changes of
// luminance of at least 0.1 whose darker side is below 0.8. Returns how many of the 66 cells of the
// worst 10-degree field (a third of the screen each way) flash more than 3 times within a second;
// a quarter of them (16) is the limit.
const GRID = { w: 32, h: 18, fw: 11, fh: 6, limit: 16 };
function flashes(frames) {
	const lin = [...Array(256)].map((_, c) => (c <= 10 ? c / 255 / 12.92 : ((c / 255 + 0.055) / 1.055) ** 2.4)), fast = new Map();
	let peak = 0;
	for (let cell = 0; cell < GRID.w * GRID.h; cell++) {
		const events = []; let lo = null, hi = null, dir = 0;
		for (const [t, d] of frames) {
			const v = 0.2126 * lin[d[cell * 4]] + 0.7152 * lin[d[cell * 4 + 1]] + 0.0722 * lin[d[cell * 4 + 2]];
			if (lo === null) lo = hi = v;
			if (dir >= 0 && v <= hi - 0.1 && v < 0.8) { events.push(t); dir = -1; lo = v; } else if (dir <= 0 && v >= lo + 0.1 && lo < 0.8) { events.push(t); dir = 1; hi = v; }
			if (dir >= 0) hi = Math.max(hi, v); if (dir <= 0) lo = Math.min(lo, v);
		}
		events.forEach((t, i) => {
			const n = events.slice(i).filter((u) => u < t + 1).length / 2; peak = Math.max(peak, n);
			if (n > 3) for (const k of [Math.round(t * 10), Math.round(t * 10) + 1]) fast.set(k, (fast.get(k) || new Set()).add(cell));
		});
	}
	let worst = 0, at = 0;
	for (const [k, cells] of fast) for (let y = 0; y <= GRID.h - GRID.fh; y++) for (let x = 0; x <= GRID.w - GRID.fw; x++) {
		const n = [...cells].filter((c) => c % GRID.w >= x && c % GRID.w < x + GRID.fw && Math.floor(c / GRID.w) >= y && Math.floor(c / GRID.w) < y + GRID.fh).length;
		if (n > worst) { worst = n; at = k / 10; }
	}
	return { worst, at, peak };
}
const SIZES = [[1920, 1080, 1], [3840, 2160, 1], [2560, 1440, 1], [1366, 768, 1], [1280, 800, 1], [1024, 768, 1], [1512, 945, 2], [2560, 1080, 1],
	[844, 390, 3, "touch"], [667, 375, 2, "touch"], [932, 430, 3, "touch"], [390, 844, 3, "touch"], [1180, 820, 2, "touch"]];

// Gamepads the page believes in: two, or more by plugging a higher slot. A slot is the number the
// browser gives a pad; `opts` says what is in it ({id, mapping, buttons, axes}), for another make, a
// pad without the standard mapping, or one that was there before the page opened.
const PADS = (there) => {
	const make = (index, opts = {}) => ({ id: opts.id || "Stand-in pad (STANDARD GAMEPAD)", index, connected: false, mapping: opts.mapping === undefined ? "standard" : opts.mapping, timestamp: 0,
		axes: opts.axes || [0, 0, 0, 0], buttons: Array.from({ length: opts.buttons || 17 }, () => ({ pressed: false, touched: false, value: 0 })), vibrationActuator: null });
	const list = [make(0), make(1), null, null];
	navigator.getGamepads = () => list.map((p) => (p && p.connected ? p : null));
	window.__pad = {
		plug(i, yes, opts) {
			if (opts) list[i] = make(i, opts);
			if (!list[i]) list[i] = make(i);
			if (!yes && !list[i].connected) return; // a browser says nothing about a pad that never was
			list[i].connected = yes;
			const e = new Event(yes ? "gamepadconnected" : "gamepaddisconnected"); e.gamepad = list[i]; window.dispatchEvent(e);
		},
		set(i, buttons) {
			list[i].timestamp = performance.now();
			list[i].buttons = list[i].buttons.map((_, b) => { const on = buttons.includes(b); return { pressed: on, touched: on, value: on ? 1 : 0 }; });
		},
	};
	for (const [i, opts] of (Array.isArray(there) ? there : []).entries()) { list[i] = make(i, opts); list[i].connected = true; }
};
const XBOX = { id: "Xbox 360 Controller (STANDARD GAMEPAD Vendor: 045e Product: 028e)" };
const SONY = { id: "DualSense Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 0ce6)" };
async function pads(open, opts = {}, there) {
	const s = await open({ ...opts, init: [[PADS, there], ...(opts.init || [])] });
	s.plug = (i, yes, o) => s.page.evaluate(([a, b, c]) => window.__pad.plug(a, b, c), [i, yes, o]);
	s.set = (i, b) => s.page.evaluate(([a, x]) => window.__pad.set(a, x), [i, b]);
	// Which sides the game sees held while pad i holds button b.
	s.sides = async (i, b) => {
		await s.set(i, [b]); await sleep(150); const st = await s.state(); await s.set(i, []); await sleep(100);
		return [st.boss_held && "boss", st.cat_held && "cat"].filter(Boolean).join("+") || "nobody";
	};
	return s;
}

// ---------------------------------------------------------------- closed before the browser wrote it
// The game's page, not the one files are put from: nothing the game saves reaches IndexedDB, as on a
// computer too slow to write it before the page is closed.
const UNWRITTEN = () => { if (location.pathname === "/") for (const m of ["put", "delete"]) IDBObjectStore.prototype[m] = function () { return this.count(); }; };
// Site data turned off, and a full localStorage.
const NO_STORAGE = () => { Object.defineProperty(window, "localStorage", { configurable: true, get: () => { throw new DOMException("blocked", "SecurityError"); } }); };
const FULL_STORAGE = () => { Storage.prototype.setItem = () => { throw new DOMException("full", "QuotaExceededError"); }; };
const named = async (s) => { await toName(s); return saveName(s); };
async function reloaded(s) { await s.reload(); return s.state(); }
async function resetBoards(s) {
	await openMenu(s);
	for (let i = 0; i < 5; i++) { await s.press("ArrowDown", 60); await sleep(80); }
	for (let i = 0; i < 2; i++) { await s.press("Enter", 60); await sleep(80); }
	const st = await s.state(); await s.press("Escape", 60); await sleep(250);
	return st;
}

async function failures(open, labels) {
	const noWebgl = () => { const real = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (kind, ...a) { return kind === "webgl2" ? null : real.call(this, kind, ...a); }; };
	// The connection drops after the first megabyte.
	const breakOff = (ending) => { const real = window.fetch; window.fetch = async (url, ...a) => {
		const r = await real(url, ...a); if (!String(url).endsWith(ending)) return r;
		const from = r.body.getReader(); let sent = 0;
		return new Response(new ReadableStream({ async pull(c) { const { value, done } = await from.read(); if (done || sent > 1e6) return c.error(new TypeError("network error")); sent += value.length; c.enqueue(value); } }), { status: 200, headers: r.headers });
	}; };
	const cases = [
		["script missing", { before: (p) => p.route("**/index.js", (r) => r.fulfill({ status: 404, body: "" })) }],
		["wasm missing", { before: (p) => p.route("**/*.wasm", (r) => r.fulfill({ status: 404, body: "" })) }],
		["pck missing", { before: (p) => p.route("**/*.pck", (r) => r.fulfill({ status: 404, body: "" })) }],
		["network cut", { before: (p) => p.route("**/*.wasm", (r) => r.abort("connectionreset")) }],
		["wasm breaks off", { init: [[breakOff, ".wasm"]] }],
		["pck breaks off", { init: [[breakOff, ".pck"]] }],
		["no WebGL 2", { init: [[noWebgl]] }],
	];
	for (const [label, opts] of cases.filter(([l]) => labels.includes(l))) {
		const s = await open({ ...opts, unready: true });
		const failed = await s.page.waitForSelector("#boot.failed", { timeout: 15000 }).then(() => true, () => false);
		const text = await s.page.evaluate(() => document.getElementById("sub").textContent);
		s.check(failed, `${label}: the page says it failed`, text);
		s.check(text.includes(label === "no WebGL 2" ? "acceleration in your browser's settings" : "Reload the page"), `${label}: and what to do about it`);
		await s.shot(label.replace(/ /g, "-"));
		await s.context.close(); // its console is meant to be red
	}
}

const SCENARIOS = {
	// ---------------------------------------------------------------- loading
	// A file that does not arrive, a browser without WebGL 2: the page must say so and offer a way out.
	async loading_fail(open) { await failures(open, ["script missing", "wasm missing", "pck missing", "network cut", "no WebGL 2"]); },
	async loading_breaks_off(open) { await failures(open, ["wasm breaks off", "pck breaks off"]); },

	// The line stays open and sends nothing: no error ever comes, so the page speaks up by itself.
	async loading_stalls(open) {
		const hang = () => { const real = window.fetch; window.fetch = (url, ...a) => (String(url).endsWith(".pck") ? new Promise(() => {}) : real(url, ...a)); };
		const s = await open({ init: [[hang]], unready: true });
		await sleep(10000); const early = await s.page.evaluate(() => document.getElementById("sub").textContent);
		// The twenty seconds count from the last byte of the other files, which a busy computer takes its time over.
		let text = early; for (let i = 0; i < 50 && !text.includes("slow"); i++) { await sleep(1000); text = await s.page.evaluate(() => document.getElementById("sub").textContent); }
		s.check(!early.includes("slow") && text.includes("The connection is slow"), "after 20 s without a byte the page says so", [early, text]);
		await s.shot("stalled"); await s.close();
	},

	// A slow line: the office clock follows the real download and never goes back.
	async loading_slow(open) {
		const s = await open({ unready: true, before: async (page, context) => {
			if (context.browser().browserType().name() !== "chromium") return;
			const cdp = await context.newCDPSession(page);
			await cdp.send("Network.enable");
			await cdp.send("Network.emulateNetworkConditions", { offline: false, latency: 60, downloadThroughput: 5e6, uploadThroughput: 1e6 });
		} });
		const seen = []; const t0 = Date.now(); let shot = false;
		while (Date.now() - t0 < 60000) {
			const pct = await s.page.evaluate(() => { const b = document.getElementById("boot"); return b.classList.contains("gone") ? null : Number(document.getElementById("bar").getAttribute("aria-valuenow")); });
			if (pct === null) break;
			seen.push(pct);
			if (!shot && pct >= 45) { shot = true; await s.shot("half-way"); }
			await sleep(150);
		}
		s.check(seen.every((x, i) => i === 0 || x >= seen[i - 1]), "progress never goes back", [seen[0], seen[seen.length - 1]]);
		if (s.browser === "chromium") s.check(new Set(seen).size > 8, "progress moves in small steps", new Set(seen).size);
		await s.ready();
		s.check((await s.state()).screen === "attract", `the title comes after ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		await s.close();
	},

	// Drumming on the loading screen starts nothing behind it; the first press after it does.
	async loading_press(open) {
		const drum = () => {
			window.__drummed = 0;
			const each = setInterval(() => {
				const boot = document.getElementById("boot");
				if (!boot) return;
				if (boot.classList.contains("gone")) return clearInterval(each);
				const at = document.activeElement || document.body;
				for (const type of ["keydown", "keyup"]) for (const [key, code, keyCode] of [["m", "KeyM", 77], ["z", "KeyZ", 90]]) at.dispatchEvent(new KeyboardEvent(type, { key, code, keyCode, which: keyCode, bubbles: true, cancelable: true }));
				window.__drummed += 1;
			}, 20);
		};
		const s = await open({ init: [[drum]] });
		const drummed = await s.page.evaluate(() => window.__drummed);
		await sleep(300); const st = await s.state();
		s.check(drummed > 5 && st.screen === "attract", "presses on the loading screen start nothing", [drummed, st.screen, st.human_boss, st.human_cat]);
		await s.press("m"); const after = await s.until((x) => x.screen === "join", 3, "a press on the title");
		s.check(after.human_cat && !after.human_boss, "the first press on the title counts", [after.human_boss, after.human_cat]);
		await s.close();
	},

	// ---------------------------------------------------------------- closed at once
	// A name, a setting and a reset are there on the next load, though IndexedDB never got them.
	async closed_at_once(open) {
		const s = await open({ init: [[AUTO], [UNWRITTEN]], files: { ...SHORT, "cats.json": boardFile([["ELE", 50]]), "bosses.json": boardFile([["REX", 380]]) } });
		let st = await named(s); s.check(st.cats === 2, "a name is signed", st.cats);
		st = await reloaded(s); s.check(st.cats === 2 && st.bosses === 1, "closed at once, the name is still on the board", [st.cats, st.bosses]);
		const stored = JSON.parse((await s.files())[SAVED + "cats.json"]).entries.map((e) => e.name);
		s.check(stored.join() === "ELE", "though IndexedDB never got it", stored);
		await openMenu(s); await s.press("ArrowDown", 60); await sleep(80); await s.press("ArrowRight", 60); await sleep(80);
		await s.press("Escape", 60); await sleep(250);
		st = await reloaded(s); s.check(st.day_length === 60, "a setting too", st.day_length);
		st = await resetBoards(s); s.check(st.cats === 0 && st.bosses === 0, "the operator clears the boards", [st.cats, st.bosses]);
		st = await reloaded(s); s.check(st.cats === 0 && st.bosses === 0, "and closed at once they stay empty", [st.cats, st.bosses]);
		await s.close();
	},

	// The second copy in localStorage is not to be had, is damaged, or is older than the file: the
	// booth goes by the file, as it always did, with nothing on the page or in the console.
	async copy_trouble(open) {
		for (const [label, fault] of [["no localStorage", NO_STORAGE], ["a full localStorage", FULL_STORAGE]]) {
			const s = await open({ init: [[AUTO], [fault]], files: SHORT });
			await named(s); await s.stored("cats.json", /"name"/);
			const st = await reloaded(s); s.check(st.cats === 1, `${label}: the name is saved in the file`, st.cats);
			await s.close();
		}
		const s = await open({ ...auto, files: SHORT });
		await named(s); await s.stored("cats.json", /"name"/);
		const damaged = await s.page.evaluate(() => {
			const keys = Object.keys(localStorage).filter((k) => k.startsWith("busycat:"));
			for (const k of keys) localStorage.setItem(k, '{"at":9999999999,"text":"\\"ü\\\\ ');
			return keys;
		});
		s.check(damaged.some((k) => k.endsWith("cats.json")), "there is a second copy of the board", damaged);
		let st = await reloaded(s); s.check(st.cats === 1, "a damaged copy: the file is read", st.cats);
		await named(s); await s.stored("cats.json", /"name"[^]*"name"/);
		await sleep(1500); // a file's time is in whole seconds
		await s.put({ "cats.json": boardFile([["ONE", 3], ["TWO", 2], ["SIX", 1]]) });
		st = await reloaded(s); s.check(st.cats === 3, "a file written after the copy wins over it", st.cats);
		await s.close();
	},

	// Two tabs of one browser, both open before either saves: neither drops the other's names.
	async two_tabs(open) {
		const first = await open({ ...auto, files: SHORT });
		const second = await open({ ...auto, tabOf: first });
		await first.page.bringToFront(); await named(first); await first.stored("cats.json", /"name"/);
		// The first tab stands still behind the other, as a hidden one does, and leaves it the processor.
		await first.page.evaluate(() => { window.requestAnimationFrame = () => 0; });
		await second.page.bringToFront(); let st = await named(second);
		second.check(st.cats === 2, "the second tab's board has both names", st.cats);
		st = await reloaded(first); first.check(st.cats === 2, "and so has the next load", st.cats);
		await second.page.close(); await first.close();
	},

	// ---------------------------------------------------------------- the title
	// Title 7 s, demo 8 s, and today's board 5 s only when someone has scored today.
	async attract_cycle(open) {
		for (const [label, files, want] of [
			["no scores", {}, { title: 7, demo: 15 }],
			["a cat today", { "cats.json": boardFile([["ELE", 2310], ["BOB", 1770, 60]]) }, { title: 7, demo: 15, board: 20 }],
			["only a boss today", { "bosses.json": boardFile([["REX", 380]]) }, { title: 7, demo: 15, board: 20 }],
			["only yesterday's", { "cats.json": boardFile([["ELE", 2310, DAY * 1.5]]) }, { title: 7, demo: 15 }],
		]) {
			const s = await open({ files });
			await s.speed(4);
			// A part ends somewhere between the last look at it and the first look at the next one.
			const ends = {}, unseen = {}; let last = "title", at = 0, looked = Date.now(); const t0 = Date.now();
			while (Date.now() - t0 < 12000) {
				const asked = Date.now(), st = await s.state();
				if (st.attract !== last) {
					if (ends[last] !== undefined) break; // one whole cycle seen
					ends[last] = +at.toFixed(1); unseen[last] = (Date.now() - looked) / 1000 * 4; last = st.attract;
					await s.speed(1); await sleep(250); await s.shot(`${label.replace(/\W+/g, "-")}-${last}`); await s.speed(4);
				}
				at = st.screen_time; looked = asked; await sleep(15);
			}
			const names = Object.keys(ends);
			s.check(JSON.stringify(names) === JSON.stringify(Object.keys(want)), `${label}: the title shows ${Object.keys(want).join(", ")}`, ends);
			s.check(names.every((n) => ends[n] <= want[n] + 0.1 && ends[n] + unseen[n] >= want[n] - 0.1), `${label}: each part lasts as designed`, ends);
			await s.close();
		}
	},

	// A press starts a visit from the title, the demo and the board alike.
	async attract_start(open) {
		for (const [phase, key] of [["title", "z"], ["demo", "m"], ["board", "m"]]) {
			const s = await open({ files: { "cats.json": boardFile([["ELE", 2310]]) } });
			await s.speed(4); await s.until((x) => x.screen === "attract" && x.attract === phase, 12, "the " + phase); await s.speed(1);
			await sleep(700);
			await s.press(key);
			await s.until((x) => x.screen === "join", 1, `a press on the ${phase} joins`);
			await sleep(300); await s.shot("join-from-" + phase);
			const st = await s.until((x) => x.screen === "play", 4, "the day starts");
			s.check(st.strikes === 0 && st.score === 0 && st.elapsed < 0.4 && st.cups === 6, `from the ${phase}: a fresh day`, [st.score, st.strikes, st.elapsed, st.cups]);
			await s.close();
		}
	},

	// The second player has three seconds; a moment later the bot is in, and one press takes its place.
	async join_timing(open) {
		for (const [first, second] of [["m", "z"], ["z", "m"]]) for (const at of [2.6, 3.1]) {
			const s = await open(); await sleep(600);
			await s.press(first, 60);
			await s.until((x) => x.screen === "join", 1, "join");
			let st;
			if (at < 3) { await s.until((x) => x.screen_time >= at, 4, "just in time"); st = await s.state(); s.check(st.screen === "join", `${first} waits at ${at} s`, st.screen_time); }
			else { st = await s.until((x) => x.screen === "play", 4, "the bot steps in"); s.check(st.mode === (first === "m" ? "cat_vs_bot" : "boss_vs_bot"), `after 3 s a bot plays the other side`, st.mode); }
			await s.press(second, 60);
			st = await s.until((x) => x.screen === "play" && x.mode === "duel", 1, `${second} at ${at} s makes it a duel`);
			s.check(st.elapsed < 1, `${first} then ${second} at ${at} s: a duel from the start`, st.elapsed);
			await s.close();
		}
	},

	// Two started, one walked off: the other plays the day to its end.
	async one_leaves(open) {
		for (const [stays, plan] of [["the cat", { cat: "win" }], ["the boss", { boss: "hold" }]]) {
			const s = await open({ ...auto, files: SHORT }); await sleep(600);
			await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m");
			await s.until((x) => x.mode === "duel" && x.screen === "play", 2, "a duel");
			await s.page.evaluate((p) => window.__auto(p), plan); await s.speed(FAST);
			const st = await s.until((x) => x.screen !== "play", 45, "the day ends");
			s.check(st.screen === "result" && st.cause === (plan.cat ? "clocked_out" : "under_quota"), `${stays} plays on alone to the timesheet`, [st.screen, st.cause]);
			await s.close();
		}
	},

	// The cat has made the quota and both sit still: the day runs to 18:00 and the win counts.
	async quiet_winner(open) {
		const s = await open({ ...auto, files: { "booth.cfg": boothFile({ day_length: 90 }) } }); await sleep(600);
		await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m");
		await s.until((x) => x.mode === "duel" && x.screen === "play", 2, "a duel");
		await s.page.evaluate(() => window.__auto({ cat: "win" })); await s.speed(FAST);
		await s.until((x) => x.score + x.pot >= x.quota, 40, "enough in the pot"); await s.page.evaluate(() => window.__auto(null));
		const made = await s.until((x) => x.score >= x.quota, 3, "the quota");
		s.check(made.elapsed < 65, "with more than 20 s of the day left", made.elapsed);
		const end = await s.until((x) => x.screen !== "play", 40, "the day ends");
		s.check(end.screen === "result" && end.cause === "clocked_out", "a quiet cat with the quota made still wins", [end.screen, end.cause]);
		await s.close();
	},

	// Somebody takes the cat over while the boss is looking, drumming on the button.
	async newcomer(open) {
		const s = await open(); await sleep(600);
		await s.press("z"); await s.until((x) => x.screen === "play", 5, "play"); await s.down("z");
		await s.until((x) => x.sees, 3, "a look"); const before = await s.state(); await s.press("m");
		await s.shot("under-the-look"); await s.press("m"); await s.press("m"); const st = await s.state();
		s.check(st.human_cat && before.sees && !before.human_cat, "the cat is taken over under a look", [before.sees, st.human_cat]);
		await s.until((x) => x.boss === "away", 4, "he turns back");
		s.check((await s.state()).strikes === before.strikes, "and it costs no warning", [before.strikes, (await s.state()).strikes]);
		await s.up("z"); const taps = (await s.state()).taps; await s.press("m"); await sleep(150);
		s.check((await s.state()).taps > taps, "then the button works", taps); await s.close();
	},

	// ---------------------------------------------------------------- a button that never comes up
	async held_through(open) {
		for (const key of ["m", "z"]) {
			const s = await open({ files: SHORT }); await sleep(600);
			await s.down(key);
			await s.until((x) => x.screen === "play", 5, "the day starts");
			await s.speed(FAST);
			await s.until((x) => x.screen !== "play", 45, "the day ends");
			await s.speed(TIMERS);
			await s.until((x) => x.screen === "attract", 20, "the booth gets back to the title by itself");
			await sleep(1500); // nine seconds of booth time
			let st = await s.state();
			s.check(st.screen === "attract", `${key} lying on its button does not start the next day`, st.screen);
			await s.speed(1); await s.up(key); await sleep(700);
			await s.press(key); st = await s.until((x) => x.screen === "join", 1, "let go and pressed again, it plays");
			s.check(true, `${key} works again once let go`);
			await s.close();
		}
	},

	// ---------------------------------------------------------------- after a day
	async timesheet(open) {
		const s = await open({ ...auto, files: SHORT });
		let st = await quickDay(s, { cat: "win" });
		s.check(st.screen === "result" && !st.takes_press, "the timesheet comes up and does not take the button yet", [st.screen, st.takes_press]);
		s.check(st.cause === "clocked_out" && st.winner === "cat", "the quota made: the cat wins", [st.cause, st.score, st.quota]);
		await s.press("m", 60); await sleep(150);
		s.check((await s.state()).screen === "result", "a press in the first second does not skip it");
		st = await s.until((x) => x.takes_press, 3, "the timesheet takes the button");
		s.check(st.screen_time >= 1 && st.screen_time < 1.7, "the prompt appears after about a second", st.screen_time);
		await sleep(200); await s.shot("clocked-out");
		await s.press("m"); await s.until((x) => x.screen === "name", 1, "a press goes on to the name");
		await toTitle(s);
		// Again without touching anything: it moves on by itself.
		await quickDay(s, { cat: "lazy" }); let last = 0;
		st = await s.state(); s.check(st.cause === "under_quota" && st.winner === "boss", "a lazy cat: the boss wins on quota", [st.cause, st.score]);
		await sleep(900); await s.shot("under-quota");
		for (st = await s.state(); st.screen === "result"; st = await s.state()) { last = st.screen_time; await sleep(20); }
		s.check(Math.abs(last - 6) < 0.3, "left alone, the timesheet lasts 6 s", last);
		s.check(st.screen === "board", "a bot's win signs nothing", st.screen);
		s.check((await entries(s, "bosses.json")).length === 0, "and is on no board");
		await s.close();
	},

	// One button, three letters: hold to spin, let go to set, all the way round.
	async name_letters(open) {
		const s = await open({ ...auto, files: SHORT });
		let st = await toName(s);
		s.check(st.name === "AAA" && st.slot === 0 && st.name_side === "cat", "starts at AAA, first letter, the cat signs", [st.name, st.slot, st.name_side]);
		await sleep(300); await s.shot("first");
		await spinTo(s, 0, "E"); await sleep(400); await s.shot("setting");
		st = await s.until((x) => x.slot === 1, 2, "left alone it sets"); s.check(st.name[0] === "E", "the first letter", st.name);
		await spinTo(s, 1, "Z"); await spinTo(s, 1, "A"); s.check((await s.state()).name[1] === "A", "after Z comes A");
		await s.until((x) => x.slot === 2, 2, "the second sets");
		await s.press("z", 300); await sleep(100); s.check((await s.state()).name[2] === "A", "the loser's button spins nothing");
		await spinTo(s, 2, "C");
		st = await s.until((x) => x.screen === "board", 3, "the third letter saves");
		await sleep(700); await s.shot("board");
		const saved = await entries(s, "cats.json");
		s.check(saved.length === 1 && /^E[AB][CD]$/.test(saved[0].name) && saved[0].score === st.last_score, "the file has the name and the score", saved);
		await s.close();
	},

	// Nobody touches the name screen; the winner's hand (or bag) stays on it; the latch is left on.
	async name_timers(open) {
		const wait = async (s) => { await s.speed(3); let last = await s.state(), st = last; for (; st.screen === "name"; st = await s.state()) { last = st; await sleep(20); } await s.speed(1); return [last, st]; };
		let s = await open({ ...auto, files: SHORT }); await toName(s);
		await s.speed(3); await s.until((x) => x.name_left <= 4, 6, "the countdown"); await s.speed(1); await sleep(60); await s.shot("auto-save");
		let [last, st] = await wait(s);
		s.check(Math.abs(last.screen_time - 15) < 0.6 && st.screen === "board", "a quiet name screen saves after 15 s", last.screen_time);
		const kept = (await entries(s, "cats.json")).map((e) => e.name).join();
		s.check(kept === last.name, "with the letters shown", [kept, last.name]);
		await toTitle(s); await toName(s); await sleep(200); await s.down("m");
		[last, st] = await wait(s); await s.up("m");
		s.check(st.screen === "board" && last.screen_time < 32, "a button lying on it does not hold the booth", last.screen_time);
		await s.close();
		// "Press = hold": the boss pressed once to spin and walked away.
		s = await open({ ...auto, query: "?hold", files: SHORT }); await sleep(600);
		await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m");
		await s.until((x) => x.screen === "play", 2, "a duel");
		for (let i = 0; i < 3; i++) {
			await s.until((x) => x.boss === "away", 8, "he is back at his board"); await sleep(1700);
			await s.press("z", 60); await s.until((x) => x.sees, 3, "one press and he looks");
			await s.press("m", 60); await s.until((x) => x.strikes === i + 1, 1, `catch ${i + 1}`);
		}
		await s.until((x) => x.screen === "result", 6, "fired"); await next(s, "name", "z"); await sleep(400);
		await s.press("z", 60); await sleep(500); s.check((await s.state()).name !== "AAA", "one press spins the letters", (await s.state()).name);
		[last, st] = await wait(s);
		s.check(st.screen === "board" && last.screen_time < 20, "left spinning, it saves by itself", last.screen_time);
		await s.close();
	},

	async name_rude(open) {
		const s = await open({ ...auto, files: SHORT });
		await toName(s); await sleep(300);
		await s.press("m", 60); await s.until((x) => x.slot === 1, 3, "A");
		for (const slot of [1, 2]) { await spinTo(s, slot, "S"); if (slot === 1) await s.until((x) => x.slot === 2, 3, "set"); }
		const typed = (await s.state()).name;
		await s.until((x) => x.screen === "board", 3, "saved"); await sleep(700); await s.shot("board");
		const saved = (await entries(s, "cats.json")).map((e) => e.name);
		s.check(typed === "ASS" && saved.join() === "CAT", "a rude name goes on the board as CAT", [typed, saved]);
		await s.close();
	},

	// Five better cats today: no name screen. Five better ones yesterday do not count. One boss a day.
	async who_signs(open) {
		let s = await open({ ...auto, files: { ...SHORT, "cats.json": boardFile(FIVE) } });
		await quickDay(s, { cat: "win" }); let st = await next(s);
		s.check(st.screen === "board" && st.cats === 5, "a score below five others goes straight to the board", [st.screen, st.cats]);
		await sleep(500); await s.shot("full-board"); await s.close();
		s = await open({ ...auto, files: { ...SHORT, "cats.json": boardFile(FIVE.map(([n, v]) => [n, v, DAY * 1.5])) } });
		await quickDay(s, { cat: "win" }); st = await next(s);
		s.check(st.screen === "name", "yesterday's five keep nobody off today's board", st.screen); await s.close();
		for (const [best, want] of [[539, "board"], [1, "name"]]) {
			s = await open({ ...auto, files: { ...SHORT, "bosses.json": boardFile([["REX", best]]) } });
			await quickDay(s, BOTH); st = await s.state();
			s.check(st.cause === "fired" && st.minutes_left > 0, "three catches, fired with time left", [st.cause, st.minutes_left]);
			await sleep(1300); await s.shot("fired"); st = await next(s, undefined, "z");
			s.check(st.screen === want, `today's best boss at ${best} min: ${want === "name" ? "the faster one signs" : "a slower one does not sign"}`, [st.minutes_left, st.screen]);
			if (want === "name") { s.check(st.name_side === "boss", "the boss signs with his own button"); await saveName(s, "z"); await sleep(400); await s.shot("boss-of-the-day"); await s.stored("bosses.json", /"name"[^]*"name"/); s.check((await entries(s, "bosses.json")).length === 2, "and is saved"); }
			await s.close();
		}
	},

	// The board: how long it stays, and the next visitor's first press.
	async board_screen(open) {
		const s = await open({ ...auto, files: SHORT });
		await toName(s); let st = await saveName(s), last = 0;
		await sleep(300); await s.shot("board");
		for (st = await s.state(); st.screen === "board"; st = await s.state()) { last = st.screen_time; await sleep(20); }
		s.check(Math.abs(last - 6) < 0.3 && st.screen === "attract", "left alone, the board lasts 6 s, then the title", last);
		await s.speed(4); await s.until((x) => x.attract === "board", 8, "the title's own board"); await s.speed(1); await sleep(300); await s.shot("title-board");
		// The next visitor walks up while the board of the one before is still showing.
		await toTitle(s); await toName(s); await saveName(s);
		const t0 = Date.now(); let presses = 0;
		while (!["join", "play"].includes((await s.state()).screen) && Date.now() - t0 < 8000) { await s.press("m", 80); presses += 1; await sleep(620); }
		s.check(presses <= 3, "the next visitor gets from the board into a day", { presses, seconds: +((Date.now() - t0) / 1000).toFixed(1) });
		await s.close();
	},

	// Midnight at the booth.
	async new_day(open) {
		const s = await open({ ...auto, files: { ...SHORT, "cats.json": boardFile([["ELE", 99990], ["BOB", 2700, 30]]), "bosses.json": boardFile([["REX", 380]]) } });
		let st = await s.state(); s.check(st.cats === 2 && st.bosses === 1, "scores of today", [st.cats, st.bosses]);
		await s.page.evaluate(() => window.__shift(26 * 3600 * 1000));
		await s.until((x) => x.cats === 0 && x.bosses === 0, 4, "after midnight the day's boards are empty");
		await s.speed(4); let board = false; const t0 = Date.now();
		while (Date.now() - t0 < 6000) { if ((await s.state()).attract === "board") board = true; await sleep(40); }
		await s.speed(1); s.check(!board, "and the title stops showing them");
		await toName(s); st = await saveName(s);
		s.check(st.cats === 1, "the first cat of the new day is alone on the board", st.cats);
		await sleep(400); await s.shot("board"); await s.close();
	},

	// ---------------------------------------------------------------- the operator
	async operator_everywhere(open) {
		const s = await open({ ...auto, files: SHORT });
		const look = async (screen) => {
			await openMenu(s);
			const a = await s.state(); await sleep(900); const b = await s.state();
			s.check(a.screen === screen && b.screen === screen && a.screen_time === b.screen_time && a.elapsed === b.elapsed, `the menu opens on ${screen} and stops its clock`, [a.screen, a.screen_time, b.screen_time]);
			s.check(!b.music_on, `no music under the menu on ${screen}`);
			await s.shot(screen);
			await s.press("Escape"); await sleep(250);
			const c = await s.state();
			s.check(!c.menu && c.screen === screen && c.screen_time > b.screen_time, `${screen} goes on after it`, [c.screen, c.menu]);
			return c;
		};
		await look("attract");
		await sleep(600); await s.press("m"); await s.until((x) => x.screen === "play", 5, "play");
		const c = await look("play"); s.check(c.music_on, "and the day gets its music back", c.music_on);
		await s.page.evaluate(() => window.__auto({ cat: "win" })); await s.speed(FAST);
		await s.until((x) => x.screen === "result", 45, "the timesheet"); await s.speed(1); await s.page.evaluate(() => window.__auto(null));
		await look("result"); await next(s, "name"); await look("name");
		await saveName(s); await look("board");
		await s.close();
	},

	async operator_settings(open) {
		const s = await open({ files: { "cats.json": boardFile([["ELE", 2310], ["BOB", 1770]]), "bosses.json": boardFile([["REX", 380]]) } });
		await openMenu(s);
		const tap = async (k) => { await s.press(k, 60); await sleep(80); return s.state(); };
		let st = await tap("Enter"); s.check(st.toggle, "the boss's button: press = hold", st.toggle);
		await tap("ArrowDown"); st = await tap("ArrowLeft"); st = await tap("ArrowLeft"); s.check(st.day_length === 45, "the workday stops at 0:45", st.day_length);
		for (let i = 0; i < 5; i++) st = await tap("ArrowRight"); s.check(st.day_length === 90, "and at 1:30", st.day_length);
		await tap("ArrowDown"); for (let i = 0; i < 11; i++) st = await tap("ArrowLeft"); s.check(st.volume === 0, "volume goes down to 0 and stops", st.volume);
		for (let i = 0; i < 12; i++) st = await tap("ArrowRight"); s.check(st.volume === 1, "and up to 100 % and stops", st.volume);
		await tap("ArrowDown"); st = await tap("Space"); s.check(!st.music, "music off", st.music);
		await tap("ArrowDown"); st = await tap("ArrowLeft"); s.check(!st.shake, "screen shake off", st.shake);
		await s.shot("menu");
		st = await tap("ArrowDown"); s.check(st.menu_item === 7, "a browser skips Display and Fullscreen", st.menu_item);
		st = await tap("Enter"); s.check(st.reset_armed && st.cats === 2, "Reset asks again", [st.reset_armed, st.cats]); await s.shot("reset-armed");
		await tap("ArrowDown"); st = await tap("ArrowUp"); s.check(!st.reset_armed && st.cats === 2, "moving away forgets the first press", st.reset_armed);
		await tap("Enter"); st = await tap("Enter"); s.check(st.cats === 0 && st.bosses === 0, "two presses clear both boards", [st.cats, st.bosses]);
		await tap("ArrowDown"); await tap("Enter"); await sleep(300); st = await s.state();
		s.check(!st.menu && st.screen === "attract", "Close closes and starts nothing", [st.menu, st.screen]);
		for (const file of ["cats.json", "bosses.json"]) await s.stored(file, /"entries": ?\[\]/);
		await sleep(800); await s.reload(); st = await s.state();
		s.check(st.volume === 1 && !st.music && !st.shake && st.toggle && st.day_length === 90 && st.cats === 0 && st.bosses === 0, "everything survives a reload", [st.volume, st.music, st.shake, st.toggle, st.day_length, st.cats, st.bosses]);
		await sleep(600); await s.press("m"); st = await s.until((x) => x.screen === "play", 5, "a day");
		s.check(!st.music_on && st.quota === 2480 && st.cups === 8, "a 1:30 day: no music, quota 2480, 8 cups", [st.music_on, st.quota, st.cups]); await sleep(800); await s.shot("long-day-hud");
		await s.close();
	},

	// The operator walks off with the menu open.
	// The engine copied a whole decoded loop (26 MB) for every start of the music: WebKit on Linux kept
	// them all, 50 MB more with every day played. Every start plays the one decoded copy now.
	async music_memory(open) {
		const count = () => { window.__loops = 0; const real = BaseAudioContext.prototype.createBuffer; BaseAudioContext.prototype.createBuffer = function (c, n, rate) { if (n > 1e6) window.__loops++; return real.call(this, c, n, rate); }; };
		const s = await open({ init: [[count]] });
		await s.press("m"); await s.until((x) => x.screen === "play" && x.music_on, 8, "a day with music"); await sleep(1000);
		const loops = () => s.page.evaluate(() => window.__loops), first = await loops();
		await openMenu(s);
		const tap = async (k) => { await s.press(k, 60); await sleep(150); return (await s.state()).music; };
		for (let i = 0; i < 3; i++) await tap("ArrowDown");
		const music = []; for (let i = 0; i < 6; i++) music.push(await tap("ArrowLeft"));
		const last = await loops();
		s.check(music.join() === "false,true,false,true,false,true", "the music goes off and on three times", music);
		s.check(first <= 2 && last === first, "and no loop was copied again", [first, last]);
		await s.close();
	},

	async operator_left(open) {
		// A minute of booth time needs frames; Firefox without a graphics card draws about one a second.
		if (process.env.BROWSER === "firefox") return console.log("info operator_left: skipped in firefox, too slow without a graphics card");
		const s = await open(); await sleep(600);
		await s.press("m"); await s.until((x) => x.screen === "play", 5, "play"); await openMenu(s);
		const at = (await s.state()).elapsed, t0 = Date.now();
		await s.speed(TIMERS);
		await s.until((x) => !x.menu, 14, "a menu left alone closes");
		s.check(true, `a menu left alone closes after about ${Math.round((Date.now() - t0) / 1000 * TIMERS)} s of booth time`);
		await s.until((x) => x.elapsed > at, 3, "the day goes on");
		await s.close();
	},

	// ---------------------------------------------------------------- hands
	// ?hold: one press turns him and he looks his full two seconds; every look takes one press.
	async press_is_hold(open) {
		const s = await open({ query: "?hold" }); await sleep(600);
		const words = await s.page.textContent("#sub"); s.check(words.includes("boss: tap to look"), "the loading page says how ?hold works", words);
		await s.press("z"); await s.until((x) => x.screen === "play", 5, "play"); await sleep(2300);
		let whole = 0; // a bot cat caught under a look cuts it short with a lecture
		for (let i = 0; i < 3; i++) {
			const before = (await s.state()).strikes;
			await s.record(true); // by the game's clock, frame by frame: a busy browser answers late
			await s.press("z", 60);
			let st = await s.until((x) => x.boss === "look", 2, "he looks"); s.check(!st.boss_held, `look ${i + 1}: one press, the button is up`, st.boss_held);
			st = await s.until((x) => x.boss !== "look", 3, "and turns back");
			const seen = await s.frames(), from = seen.findIndex((f) => f.boss === "look"), to = seen.findIndex((f, n) => n > from && f.boss !== "look");
			const took = Math.round((seen[to].elapsed - seen[from].elapsed) * 1000);
			if (st.strikes === before) { whole += 1; s.check(Math.abs(took - 2000) < 100, "after his full two seconds", took); }
			await s.until((x) => x.boss === "away", 5, "he is back at his desk"); await sleep(1700);
		}
		s.check(whole > 0, "at least one look nobody was caught in", whole);
		s.check((await s.state()).cups === 3, "three looks, three cups", (await s.state()).cups);
		await s.press("z", 60); await sleep(50); await s.press("z", 60); await sleep(150);
		s.check((await s.state()).fakes >= 1, "two quick presses are a fake", (await s.state()).fakes);
		await s.close();
	},

	async every_key(open) {
		for (const [side, keys] of [["boss", ["KeyZ", "KeyA", "ArrowLeft"]], ["cat", ["KeyM", "KeyL", "ArrowRight", "Enter", "Space"]]]) for (const k of keys) {
			const s = await open(); await sleep(600);
			await s.press(k); const st = await s.until((x) => x.screen === "join", 1, `${k} joins`);
			s.check(side === "cat" ? st.human_cat && !st.human_boss : st.human_boss && !st.human_cat, `${k} is the ${side}`, [st.human_cat, st.human_boss]);
			await s.close();
		}
		// Tab, a click beside the field and a right click must not take the keys away from the game.
		const s = await open({ size: "1500x720" }); await sleep(600);
		await s.press("Tab"); await s.press("m"); await s.until((x) => x.screen === "join", 1, "a key works after Tab"); s.check(true, "a key works after Tab");
		const menu = await s.page.evaluate(() => { const e = new MouseEvent("contextmenu", { bubbles: true, cancelable: true }); document.getElementById("canvas").dispatchEvent(e); return e.defaultPrevented; });
		s.check(menu, "a right click opens no browser menu over the game", menu);
		await s.close();
	},

	// The browser's own shortcuts stay the browser's; the keys the game plays with stay the game's,
	// whatever is held with them: on one keyboard a hand on Ctrl must not cost the other player a press.
	async browser_keys(open) {
		const s = await open();
		// Asks the page itself: a key is the browser's when nothing on the page stopped it.
		const stopped = (init) => s.page.evaluate((i) => { const e = new KeyboardEvent("keydown", { bubbles: true, cancelable: true, ...i }); const c = document.getElementById("canvas"); c.dispatchEvent(e); c.dispatchEvent(new KeyboardEvent("keyup", { bubbles: true, ...i })); return e.defaultPrevented; }, init);
		for (const [label, init] of [["Ctrl+R", { code: "KeyR", key: "r", keyCode: 82, ctrlKey: true }], ["Cmd+R", { code: "KeyR", key: "r", keyCode: 82, metaKey: true }], ["Ctrl+plus", { code: "Equal", key: "+", keyCode: 187, ctrlKey: true }],
			["F5", { code: "F5", key: "F5", keyCode: 116 }], ["F11", { code: "F11", key: "F11", keyCode: 122 }], ["F12", { code: "F12", key: "F12", keyCode: 123 }]]) {
			s.check(!(await stopped(init)), `${label} is left to the browser`);
		}
		for (const [label, init] of [["the down arrow", { code: "ArrowDown", key: "ArrowDown", keyCode: 40 }], ["slash, which opens a search in Firefox", { code: "Slash", key: "/", keyCode: 191 }], ["Tab", { code: "Tab", key: "Tab", keyCode: 9 }],
			["Alt+left arrow, which would leave the page", { code: "ArrowLeft", key: "ArrowLeft", keyCode: 37, altKey: true }], ["Ctrl+L, a press of the cat", { code: "KeyL", key: "l", keyCode: 76, ctrlKey: true }],
			["Ctrl+A on a French keyboard, a press of the boss", { code: "KeyQ", key: "a", keyCode: 65, ctrlKey: true }]]) {
			s.check(await stopped(init), `${label} is not`);
		}
		await s.close();
	},

	// Two pads: the first is the boss, the second the cat. One pad: left hand boss, right hand cat.
	async gamepads(open) {
		let s = await open({ init: [[PADS]] });
		const plug = (i, yes) => s.page.evaluate(([a, b]) => window.__pad.plug(a, b), [i, yes]);
		const set = (i, b) => s.page.evaluate(([a, x]) => window.__pad.set(a, x), [i, b]);
		await plug(0, true); await plug(1, true); await sleep(700);
		for (const b of [0, 1, 2, 3, 4, 5, 6, 7, 9, 12]) {
			await set(0, [b]); await sleep(120); let st = await s.state(); const boss = st.boss_held && !st.cat_held; await set(0, []); await sleep(80);
			await set(1, [b]); await sleep(120); st = await s.state(); s.check(boss && st.cat_held && !st.boss_held, `two pads, button ${b}: the first is the boss, the second the cat`, [boss, st.cat_held]); await set(1, []); await sleep(80);
		}
		let st = await s.state(); s.check(["join", "play"].includes(st.screen), "and they start a day", st.screen);
		await s.until((x) => x.screen === "play", 5, "play"); await set(0, [0]); await sleep(200); await plug(0, false); await sleep(400);
		s.check(!(await s.state()).boss_held, "pulled out with its button down, the boss lets go"); await set(0, []);
		await plug(0, true); await sleep(300); await set(0, [0]); await sleep(150); st = await s.state(); s.check(st.boss_held && !st.cat_held, "plugged back in, it is the boss again", [st.boss_held, st.cat_held]);
		await s.close();
		s = await open({ init: [[PADS]] }); await plug(0, true); await sleep(700);
		for (const [side, buttons] of [["boss", [12, 13, 14, 15, 4, 6, 8]], ["cat", [0, 1, 2, 3, 5, 7, 9]]]) for (const b of buttons) {
			await set(0, [b]); await sleep(120); st = await s.state(); s.check(st.boss_held === (side === "boss") && st.cat_held === (side === "cat"), `one pad, button ${b}: the ${side}`, [st.boss_held, st.cat_held]); await set(0, []); await sleep(80);
		}
		await s.until((x) => x.screen === "play", 5, "play"); await s.shot("one-pad"); await s.close();
	},

	// Two pads of different makes, both out, and back in the other order under each other's numbers.
	async pads_back_swapped(open) {
		const s = await pads(open); await sleep(600);
		await s.plug(0, true, XBOX); await s.plug(1, true, SONY); await sleep(500);
		s.check(await s.sides(0, 0) === "boss" && await s.sides(1, 0) === "cat", "the first pad is the boss, the second the cat");
		await s.plug(0, false); await s.plug(1, false); await sleep(400);
		await s.plug(0, true, SONY); await sleep(300); await s.plug(1, true, XBOX); await sleep(500);
		const got = [await s.sides(0, 0), await s.sides(1, 0)];
		s.check(got.join() === "cat,boss", "each make gets its own side back under the other's number", got);
		await s.plug(0, false); await s.plug(1, false); await sleep(400);
		await s.plug(2, true, XBOX); await sleep(300); await s.plug(3, true, SONY); await sleep(500);
		const more = [await s.sides(2, 0), await s.sides(3, 0)];
		s.check(more.join() === "boss,cat", "and under numbers never used before", more);
		await s.close();
	},

	// Pads that were in before the page opened, a third pad, and a press that comes with the plug.
	async pads_odd(open) {
		let s = await pads(open, {}, [XBOX, SONY]); await sleep(700);
		let got = [await s.sides(0, 0), await s.sides(1, 0)];
		s.check(got.join() === "boss,cat", "two pads there before the page opened: the boss and the cat", got);
		await s.plug(2, true, XBOX); await sleep(400);
		got = [await s.sides(0, 0), await s.sides(1, 0), await s.sides(2, 0)];
		s.check(got[0] === "boss" && got[1] === "cat" && got[2] !== "nobody", "a third pad plays a side and takes none away", got);
		await s.plug(1, false); await sleep(400);
		got = [await s.sides(0, 0), await s.sides(2, 0)];
		s.check(got.sort().join() === "boss,cat", "of three the cat's pulled out: the other two cover both sides", got);
		await s.close();
		s = await pads(open); await sleep(700);
		await s.plug(0, true, XBOX); await s.set(0, [0]); await sleep(500);
		let st = await s.state();
		s.check(st.screen !== "attract" && st.human_cat, "the press that brings a pad in counts", [st.screen, st.human_cat, st.cat_held]);
		await s.set(0, []); await s.close();
	},

	// No standard mapping: raw numbers, and axes that rest at one end.
	async pads_nonstandard(open) {
		const s = await pads(open); await sleep(700);
		await s.plug(0, true, { id: "0079-0006-Generic USB Joystick", mapping: "", buttons: 12, axes: [0, 0, 0, 0, -1, -1, 0, 0] });
		await sleep(500);
		let st = await s.state();
		s.check(st.screen === "attract" && !st.boss_held && !st.cat_held, "plugged in, it presses nothing", [st.screen, st.boss_held, st.cat_held]);
		const got = [];
		for (let b = 0; b < 12; b++) got.push(await s.sides(0, b));
		s.check(got.includes("boss") && got.includes("cat"), "one of them: both sides have a button", got.join());
		await s.plug(1, true, SONY); await sleep(500);
		const two = []; for (let b = 0; b < 4; b++) two.push(await s.sides(0, b));
		s.check(two.every((x) => x === "boss"), "with a second pad it is the boss", two.join());
		await s.close();
	},

	// A pad comes in on each screen, and the one there goes out with its button down.
	async pads_each_screen(open) {
		const s = await pads(open, { ...auto, files: SHORT }); await sleep(600);
		const both = async (where) => {
			await s.plug(0, false); await s.plug(1, false); await sleep(200);
			await s.plug(0, true, XBOX); await sleep(200); await s.set(0, [12]); await sleep(400); await s.plug(1, true, SONY); await sleep(400);
			let st = await s.state();
			s.check(st.boss_held && !st.cat_held, `${where}: the boss's button stays down while a second pad comes`, [st.boss_held, st.cat_held]);
			await s.plug(0, false); await sleep(400); st = await s.state();
			s.check(!st.boss_held && !st.cat_held, `${where}: pulled out, it lets go`, [st.screen, st.boss_held, st.cat_held]);
			await s.set(0, []); await s.plug(0, true); await sleep(300);
		};
		await openMenu(s); await both("menu"); await s.press("Escape"); await sleep(300);
		await s.plug(0, true); await s.plug(1, true); await sleep(300);
		await s.press("m", 60); await s.until((x) => x.screen === "join", 2, "join"); await both("join");
		await s.until((x) => x.screen === "play", 8, "play");
		await s.speed(FAST); await s.page.evaluate(() => window.__auto({ cat: "win" }));
		await s.until((x) => x.screen === "result", 45, "the timesheet"); await s.page.evaluate(() => window.__auto(null)); await s.speed(1);
		await next(s, "name"); await both("name");
		await saveName(s); await both("board");
		await toTitle(s); await both("title");
		await s.close();
	},

	// The game in a frame on another site: a click in it, on the field or beside it, gives it the keys.
	async framed(open) {
		for (const [label, at] of [["on the field", 0.5], ["beside it", 0.02]]) {
			// A page of text first: the game left half-loaded would complain in the console.
			const s = await open({ unready: true, query: "NOTICES.txt" });
			// "localhost" and "127.0.0.1" are two sites to a browser, both allowed what the game needs.
			const host = http.createServer((q, r) => { r.writeHead(200, { "Content-Type": "text/html" }); r.end(`<body style="margin:0"><input id="other"><br><iframe src="http://127.0.0.1:${s.port}/" style="border:0;width:1200px;height:560px"></iframe></body>`); });
			await new Promise((r) => host.listen(0, "127.0.0.1", r));
			await s.page.goto(`http://localhost:${host.address().port}/`);
			await s.page.click("#other");
			const frame = await (await s.page.waitForSelector("iframe")).contentFrame();
			await frame.waitForSelector("#boot.gone", { state: "attached", timeout: 180000 });
			await frame.waitForFunction(() => window.__busycat, null, { timeout: 10000 });
			await sleep(700);
			const box = await (await s.page.$("iframe")).boundingBox();
			// The top of the frame, so that the click itself is the boss's at most.
			await s.page.mouse.click(box.x + box.width * at, box.y + 40);
			await sleep(4000); // the day it may have started is on
			const before = await frame.evaluate(() => window.__busycat);
			await s.page.keyboard.down("m"); await sleep(500);
			const st = await frame.evaluate(() => window.__busycat);
			await s.page.keyboard.up("m");
			s.check(st.cat_held, `${label}: the cat's key reaches the game`, [before.screen, st.screen, st.cat_held]);
			await s.close(); host.close();
		}
	},

	// A frame that may not read gamepads (Permissions-Policy): the page still comes back from lost graphics.
	async lost_without_gamepads(open) {
		const forbidden = () => { navigator.getGamepads = () => { throw new DOMException("disallowed by permissions policy", "SecurityError"); }; };
		const s = await open({ init: [[forbidden]] }); await sleep(600);
		await s.press("m"); await s.until((x) => x.screen === "play", 5, "a day without gamepads");
		await s.page.evaluate(() => { window.__old = true; document.getElementById("canvas").getContext("webgl2").getExtension("WEBGL_lose_context").loseContext(); });
		const back = await s.page.waitForFunction(() => !window.__old, null, { timeout: 30000 }).then(() => true, () => false);
		s.check(back, "it reloads by itself", s.errors.slice(0, 3));
		if (back) { s.errors.length = 0; await s.ready(); }
		await s.close();
	},

	// Somewhere else and back with the browser's own button.
	async back_button(open) {
		const s = await open({ ...auto, files: SHORT }); await sleep(600);
		await named(s); await s.page.keyboard.down("m"); await sleep(200);
		await s.page.goto(`http://127.0.0.1:${s.port}/NOTICES.txt`); await s.page.keyboard.up("m");
		await s.page.goBack(); await s.ready(); await sleep(800);
		let st = await s.state();
		s.check(["attract", "board"].includes(st.screen) && st.cats === 1 && !st.cat_held && !st.boss_held, "back: the title or the board, the name, no button down", [st.screen, st.cats, st.cat_held, st.boss_held]);
		await toTitle(s); await sleep(600); await s.press("m"); await s.until((x) => x.screen === "join", 2, "and it plays");
		await s.close();
	},

	// ---------------------------------------------------------------- phones
	// Turned upright in the middle of a day, and back.
	async phone_turned(open) {
		const s = await open({ size: "844x390", touch: true }); await sleep(600);
		const at = async (x) => { const f = await s.field(); await s.page.touchscreen.tap(f.x + f.w * x, f.y + f.h * 0.6); };
		await at(0.8); await s.until((x) => x.screen === "play", 5, "play"); await sleep(600);
		await s.page.setViewportSize({ width: 390, height: 844 }); await sleep(500); await s.shot("upright");
		let st = await s.state(); s.check(st.screen === "play", "turning the phone keeps the day", st.screen);
		// A tap under the bot boss's look is a warning, not a tap: both show that the half is heard.
		const heard = (x) => x.taps + x.strikes, before = heard(st); for (let i = 0; i < 4; i++) { await at(0.8); await sleep(200); }
		st = await s.state(); s.check(heard(st) > before, "and the cat's half still taps", [before, st.taps, st.strikes]);
		await s.page.setViewportSize({ width: 844, height: 390 }); await sleep(500); await s.shot("sideways");
		await s.close();
	},

	// ---------------------------------------------------------------- interruptions
	async reloads(open) {
		const s = await open({ ...auto, files: SHORT }); await sleep(600);
		await s.press("m"); await s.until((x) => x.screen === "play", 5, "play"); await s.reload();
		s.check((await s.state()).screen === "attract", "a reload in the middle of a day comes back to the title");
		await toName(s); await sleep(300); await s.reload(); const st = await s.state();
		s.check(st.screen === "attract", "a reload on the name screen comes back to the title", st.cats);
		await s.close();
	},

	// Another tab on top: the sound stops with the picture, and comes back.
	async hidden_tab(open) {
		const s = await open(); await sleep(600);
		await s.press("m"); await s.until((x) => x.screen === "play", 5, "play"); await s.down("m"); await sleep(200);
		const hide = (yes) => s.page.evaluate((h) => { Object.defineProperty(document, "hidden", { configurable: true, get: () => h }); document.dispatchEvent(new Event("visibilitychange")); }, yes);
		const sound = () => s.page.evaluate(() => window.__audio());
		// The browser suspends and resumes the sound in its own time, over a second in Firefox on a slow machine.
		const soundAfter = async (running) => { let now = await sound(); for (let i = 0; i < 100 && now.includes("running") !== running; i++) { await sleep(100); now = await sound(); } return now; };
		const before = await soundAfter(true); await hide(true); const during = await soundAfter(false);
		s.check(before.includes("running") && !during.includes("running"), "a hidden tab is silent", [before, during]);
		// The key comes up in the game's next frame; the sound can stop before it.
		await sleep(500); s.check(!(await s.state()).cat_held, "and holds no key"); await s.up("m");
		await hide(false); const after = await soundAfter(true); s.check(after.includes("running"), "back in front, the sound is back", after);
		await s.close();
	},

	// The browser drops the game's graphics: no alert, the page's own message and silence; then a
	// reload by itself or at a press, and after a few in a short time only the button.
	async graphics_lost(open) {
		const PHONE = { size: "844x390", touch: true };
		const lose = async (s) => {
			await s.page.evaluate(() => { window.__old = true; document.getElementById("canvas").getContext("webgl2").getExtension("WEBGL_lose_context").loseContext(); });
			await sleep(300);
		};
		const shown = (s) => s.page.evaluate(() => { const e = document.getElementById("lost"); return !!e && !e.hidden && e.getClientRects().length > 0; });
		const says = (s) => s.page.evaluate(() => (document.getElementById("lost") || {}).innerText || "");
		// True once a fresh page has loaded. What the dead one logged is the engine drawing into nothing.
		const reloaded = async (s, seconds) => {
			try {
				await s.page.waitForFunction(() => !window.__old, null, { timeout: seconds * 1000 });
			} catch (e) { return false; }
			s.errors.length = 0;
			await s.ready();
			return true;
		};
		// Not awaited: the press that reloads can take the page away before the browser answers for it.
		const poke = (input) => { input.catch(() => {}); };
		const alerts = [];
		const begin = async (opts) => {
			const s = await open(opts);
			s.page.on("dialog", (d) => { alerts.push(d.message()); d.dismiss().catch(() => {}); });
			await sleep(600);
			return s;
		};

		let s = await begin({ files: { "cats.json": boardFile(FIVE) } });
		await s.press("m"); await s.until((x) => x.screen === "play", 5, "play"); await sleep(500);
		const sound = () => s.page.evaluate(() => window.__audio());
		s.check((await sound()).includes("running"), "the day has its sound", await sound());
		await lose(s); await s.shot("message");
		const up = await shown(s);
		s.check(up && !alerts.length, "the page says the graphics are lost, with no alert", { up, alerts });
		s.check(!(await sound()).includes("running"), "and is silent", await sound());
		await s.press("m"); await sleep(200);
		s.check(await s.page.evaluate(() => !!window.__old), "a press in the first second is still the game's drumming");
		s.check(await reloaded(s, 8), "it reloads by itself");
		s.check((await s.state()).cats === FIVE.length, "the saved board survives", (await s.state()).cats);
		if (!up) { s.errors.length = 0; return s.close(); }

		await lose(s); await sleep(900); poke(s.page.keyboard.press("m"));
		s.check(await reloaded(s, 2), "a key reloads at once");
		await lose(s); await sleep(900); poke(s.page.mouse.click(60, 60));
		s.check(await reloaded(s, 2), "a click reloads at once");
		await lose(s); await sleep(6500);
		const text = await says(s);
		await s.shot("keeps-happening");
		s.check(await s.page.evaluate(() => !!window.__old) && /keeps happening/.test(text), "the fourth loss in two minutes does not reload by itself", text);
		await s.press("m"); await sleep(1500);
		s.check(await s.page.evaluate(() => !!window.__old), "nor at the cat's key");
		poke(s.page.click("#lost-button", { timeout: 2000 }));
		s.check(await reloaded(s, 3), "the button reloads");
		await s.close();

		for (const [label, size] of [["sideways", "844x390"], ["upright", "390x844"], ["small", "568x320"]]) {
			s = await begin({ ...PHONE, size });
			await lose(s); await s.shot("phone-" + label);
			const fits = await s.page.evaluate(() => { const r = document.querySelector("#lost .box").getBoundingClientRect(); return r.x >= 0 && r.y >= 0 && r.right <= innerWidth && r.bottom <= innerHeight; });
			s.check(fits, `the message fits a phone held ${label}`);
			await sleep(900); poke(s.page.touchscreen.tap(30, 30));
			s.check(await reloaded(s, 2), `a tap reloads at once (${label})`);
			await s.close();
		}

		s = await begin({ init: [[PADS]] });
		await s.page.evaluate(() => window.__pad.plug(0, true)); await sleep(300);
		await lose(s); await sleep(900); await s.page.evaluate(() => window.__pad.set(0, [0]));
		s.check(await reloaded(s, 2), "a gamepad button reloads at once");
		await s.close();
	},

	// The loudest moments, as the speakers get them: nothing above full scale.
	// The field fits every window, a desktop gets whole pixels, and one frame of the title and of play is kept.
	async sizes(open) {
		for (const [w, h, dpr, touch] of SIZES) {
			const s = await open({ size: `${w}x${h}`, dpr, touch: !!touch }), f = await s.field(), k = await s.page.evaluate(() => document.getElementById("canvas").width / 320);
			await sleep(600); await s.shot(`${w}x${h}-title`);
			s.check(f.x >= 0 && f.y >= 0 && f.x + f.w <= w + 1 && f.y + f.h <= h + 1 && (touch || Number.isInteger(k)), `${w}x${h}@${dpr}: the field fits, ×${k}, ${Math.round(f.w / w * 100)} % of the width`, [f, k]);
			await s.press("m"); await s.until((x) => x.screen === "play", 6, "play"); await sleep(1500); await s.shot(`${w}x${h}-play`);
			await s.close();
		}
	},

	// The brightest things the game does, at real speed: a ×5 party, and three catches in a row.
	async flashes(open) {
		const strobe = [...Array(120)].map((_, i) => [i / 60, Array(32 * 18 * 4).fill(i % 10 < 5 ? 255 : 0)]);
		const film = (seconds) => new Promise((done) => {
			const c = document.getElementById("canvas"), k = document.createElement("canvas"); k.width = 32; k.height = 18;
			const g = k.getContext("2d", { willReadFrequently: true }), list = []; g.imageSmoothingQuality = "high"; let t0 = null;
			requestAnimationFrame(function tick(t) { t0 = t0 === null ? t : t0; const s = (t - t0) / 1000; g.drawImage(c, 0, 0, 32, 18); list.push([s, Array.from(g.getImageData(0, 0, 32, 18).data)]); if (s < seconds) requestAnimationFrame(tick); else done(list); });
		});
		for (const [label, plan, seconds, more] of [["party", { cat: "win" }, 25], ["three catches", BOTH, 25], ["three catches without the shake", BOTH, 25, { context: { reducedMotion: "reduce" } }]]) {
			const s = await open({ ...auto, size: "640x360", ...more }); await sleep(600);
			if (label === "party") s.check(flashes(strobe).worst > GRID.limit, "the meter sees a strobe", flashes(strobe));
			if (plan.cat) await s.down("m"); if (plan.boss) await s.down("z"); await sleep(120); await s.up("m"); await s.up("z");
			await s.until((x) => x.screen === "play", 5, "play"); await s.page.evaluate((p) => window.__auto(p), plan);
			const frames = await s.page.evaluate(film, seconds), r = flashes(frames), bright = frames.reduce((m, [, d]) => d.reduce((n, v, i) => (i % 4 === 1 && v > n ? v : n), m), 0);
			s.check(frames.length > seconds * 20 && bright > 60, `${label}: ${frames.length} frames were filmed`, bright);
			s.check(r.worst < GRID.limit, `${label}: at most ${r.worst} of 66 cells flash more than 3 times a second (limit ${GRID.limit}), busiest cell ${r.peak}/s`, r);
			await s.close();
		}
	},

	async loudness(open) {
		// Each channel by itself: an analyser alone would mix them down to one and read too high.
		const meter = () => { const real = AudioNode.prototype.connect; const peak = (window.__peak = { v: 0 }); AudioNode.prototype.connect = function (to, ...a) {
			if (to instanceof AudioDestinationNode && !this.__metered) {
				this.__metered = true; const split = this.context.createChannelSplitter(8); real.call(this, split); const d = new Float32Array(2048);
				for (let c = 0; c < 8; c++) { const m = this.context.createAnalyser(); m.fftSize = 2048; real.call(split, m, c); setInterval(() => { m.getFloatTimeDomainData(d); for (const x of d) peak.v = Math.max(peak.v, Math.abs(x)); }, 20); }
			}
			return real.call(this, to, ...a); }; };
		const s = await open({ init: [[meter], [AUTO]], files: { "booth.cfg": boothFile({ volume: 1 }) } }); await sleep(600);
		await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m");
		await s.until((x) => x.screen === "play", 2, "a duel"); await s.page.evaluate(() => window.__auto({ cat: "mash" }));
		await s.until((x) => x.mult === 5, 12, "the ×5 party"); await sleep(1500);
		const party = await s.page.evaluate(() => window.__peak.v);
		await s.page.evaluate(() => window.__auto({ cat: "mash", boss: "hold" })); await s.until((x) => x.screen === "result", 40, "fired");
		await sleep(800); const all = await s.page.evaluate(() => window.__peak.v);
		s.check(party > 0.05 && all <= 1.0, "the party and three catches stay below full scale", { party: +party.toFixed(3), loudest: +all.toFixed(3) });
		await s.close();
	},

	// LONG: ten minutes of the title with nobody there.
	async attract_long(open) {
		const s = await open({ files: { "cats.json": boardFile(FIVE) } });
		await s.speed(8); const rows = []; const t0 = Date.now();
		while (Date.now() - t0 < 75000) { const st = await s.state(); rows.push([st.objects, st.nodes]); if (st.screen !== "attract") break; await sleep(500); }
		const st = await s.state();
		s.check(st.screen === "attract" && st.screen_time > 420, "the title runs on by itself", Math.round(st.screen_time) + " s");
		const mid = rows.slice(10, 40).map((r) => r[0]), end = rows.slice(-30).map((r) => r[0]);
		s.check(Math.max(...end) <= Math.max(...mid) * 1.03, "and nothing piles up", [Math.max(...mid), Math.max(...end)]);
		await s.shot("after"); await s.close();
	},

	// LONG: day after day in one tab, frame rate and object counts. SECONDS=600 by default.
	async many_days(open) {
		const s = await open(auto); const rows = [], end = Date.now() + Number(process.env.SECONDS || 600) * 1000;
		await s.page.evaluate(() => window.__auto({ cat: "win", boss: "hold" }));
		while (Date.now() < end) {
			let st = await s.state();
			if (st.screen === "attract") {
				const heap = await s.page.evaluate(() => performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : 0);
				rows.push({ objects: st.objects, nodes: st.nodes, fps: st.fps, heap });
				await sleep(700); await s.down("m"); await s.down("z"); await sleep(120); await s.up("m"); await s.up("z"); await sleep(400);
			} else if (st.screen !== "play") { await s.press("m", 60); await sleep(600); } else await sleep(500);
		}
		console.log("info many_days: " + rows.map((r) => `${r.objects}/${r.nodes}/${r.fps}fps/${r.heap}MB`).join(" "));
		const a = rows[Math.min(2, rows.length - 1)], b = rows[rows.length - 1];
		s.check(rows.length > 3 && b.objects <= a.objects * 1.03 && b.heap <= a.heap * 1.3 + 5, `${rows.length} days: objects and memory do not grow`, { first: a, last: b });
		await s.close();
	},
};

module.exports = { SCENARIOS, LONG: ["attract_long", "many_days"], PADS, AUTO, boardFile, boothFile };
