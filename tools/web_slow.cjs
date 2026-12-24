// A computer without a graphics card: the page draws a smaller canvas when frames have been slow for
// a few seconds, and only then. Run by tools/web_play.cjs.
// The page's watch of the frame rate reads the timestamp requestAnimationFrame hands it, so these
// scenarios hand it their own: __frame(ms) is how long every frame from now on claims to have taken,
// __jump(ms) adds one hitch. They then behave the same on a fast computer and on a slow one.
const { sleep } = require("./web_play.cjs");

const CLOCK = () => {
	const real = window.requestAnimationFrame.bind(window);
	let ms = 16, at = 1000, seen = -1, jump = 0;
	window.requestAnimationFrame = (cb) => real((t) => {
		if (t !== seen) { seen = t; at += ms + jump; jump = 0; }
		cb(at);
	});
	window.__frame = (x) => { ms = x; };
	window.__jump = (x) => { jump = x; };
	window.__claimed = () => at;
};

const canvas = (s) => s.page.evaluate(() => {
	const c = document.getElementById("canvas"), r = c.getBoundingClientRect();
	return { w: c.width, h: c.height, x: r.x, y: r.y, cssW: r.width, cssH: r.height };
});
const same = (a, b) => ["x", "y", "cssW", "cssH"].every((k) => Math.abs(a[k] - b[k]) < 0.5);

// Lets `ms` of the page's claimed time go by at `frame` ms a frame.
async function frames(s, frame, ms) {
	await s.page.evaluate((x) => window.__frame(x), frame);
	const end = await s.page.evaluate(() => window.__claimed()) + ms;
	while (await s.page.evaluate(() => window.__claimed()) < end) await sleep(100);
}

// Slow frames until the canvas is `width` wide, or 40 s have gone.
async function slowUntil(s, width) {
	await s.page.evaluate(() => window.__frame(150));
	for (const t0 = Date.now(); Date.now() - t0 < 40000; await sleep(100)) if ((await canvas(s)).w === width) break;
	return canvas(s);
}

const open4 = (open, more) => open({ init: [[CLOCK]], ...more });

const SCENARIOS = {
	// Slow for a few seconds: half the canvas, the same picture on the screen, and no way back and forth.
	async slow_computer(open) {
		const s = await open4(open);
		const full = await canvas(s);
		s.check(full.w === 1280 && full.h === 720, "a desktop starts at full size", full);
		const small = await slowUntil(s, 640);
		s.check(small.w === 640 && small.h === 360, "slow frames: half the canvas", small);
		s.check(same(small, full), "the field stays where it was, two screen pixels to one", small);
		await frames(s, 16, 10000);
		s.check((await canvas(s)).w === 640, "fast again: it stays, no flicker", await canvas(s));
		await frames(s, 150, 15000);
		const floor = await canvas(s);
		s.check(floor.w === 640, "still slow: no smaller than 640, for the small text", floor);
		await s.shot("small-title");
		await s.press("m");
		await s.until((x) => x.screen === "play", 30, "play on the small canvas");
		const f = await s.field();
		await s.page.mouse.move(f.x + f.w * 0.2, f.y + f.h / 2); await s.page.mouse.down(); await sleep(400);
		const st = await s.state();
		s.check(st.human_boss && st.boss_held, "a click on the left still is the boss", st);
		await s.page.mouse.up();
		await s.shot("small-play");
		await s.page.setViewportSize({ width: 1920, height: 1080 });
		await sleep(500);
		const big = await canvas(s);
		s.check(big.w === 960 && big.cssW === 1920, "a bigger window stays reduced: 960 wide, two pixels to one", big);
		await s.close();
	},

	// One long hitch, a slow start and a hidden tab are not a slow computer.
	async not_a_slow_computer(open) {
		let s = await open4(open);
		await frames(s, 16, 5000);
		await s.page.evaluate(() => window.__jump(30000));
		await frames(s, 16, 6000);
		s.check((await canvas(s)).w === 1280, "one hitch of 30 s changes nothing", await canvas(s));
		for (let i = 0; i < 3; i++) { await s.page.evaluate(() => window.__jump(1500)); await frames(s, 16, 2000); }
		s.check((await canvas(s)).w === 1280, "nor do hitches between fast frames", await canvas(s));
		await s.page.evaluate(() => {
			Object.defineProperty(document, "hidden", { configurable: true, get: () => window.__away === true });
			window.__away = true; document.dispatchEvent(new Event("visibilitychange"));
		});
		await frames(s, 1000, 20000);
		await s.page.evaluate(() => { window.__away = false; document.dispatchEvent(new Event("visibilitychange")); });
		await frames(s, 16, 6000);
		s.check((await canvas(s)).w === 1280, "a hidden tab's rare frames change nothing", await canvas(s));
		await frames(s, 33, 12000);
		s.check((await canvas(s)).w === 1280, "30 frames a second (power saving) is not slow", await canvas(s));
		await s.close();

		// Slow from before the game shows and for two seconds after.
		s = await open4(open, { init: [[CLOCK], [() => window.__frame(150)]] });
		await frames(s, 150, 2000);
		await frames(s, 16, 8000);
		s.check((await canvas(s)).w === 1280, "a slow start changes nothing", await canvas(s));
		await s.close();
	},

	// A phone's canvas is scaled to any size already: it gets about half, the field stays.
	async slow_phone(open) {
		const s = await open4(open, { size: "844x390", touch: true });
		const full = await canvas(s);
		const small = await slowUntil(s, 1280);
		s.check(full.w === 2240 && small.w === 1280 && same(small, full), "2240 wide becomes 1280, the field stays", [full, small]);
		await s.shot("small-phone");
		await s.close();
	},

	// Chrome without a graphics card gives no WebGL at all: the page says what to do about it.
	async no_webgl(open) {
		const s = await open({ unready: true, init: [[() => {
			const real = HTMLCanvasElement.prototype.getContext;
			HTMLCanvasElement.prototype.getContext = function (kind, ...a) { return String(kind).includes("webgl") ? null : real.call(this, kind, ...a); };
		}]] });
		await s.page.waitForSelector("#boot.failed", { timeout: 60000 });
		const says = await s.page.evaluate(() => document.getElementById("sub").textContent);
		s.check(/WebGL2/.test(says) && /acceleration/i.test(says) && /settings/i.test(says), "the advice names the browser's acceleration setting", says);
		s.check(/graphics card.*Firefox/.test(says), "and another way in for a computer with no graphics card", says);
		await s.shot("no-webgl");
		for (const size of [[1280, 720], [844, 390], [568, 320]]) {
			await s.page.setViewportSize({ width: size[0], height: size[1] });
			await sleep(300); // the page sizes its words once it hears of the new window
			const cut = await s.page.evaluate(() => { const r = document.getElementById("sub").getBoundingClientRect(); return r.bottom > innerHeight || r.top < 0; });
			s.check(!cut, `the advice fits ${size.join("x")}`, cut);
		}
		s.errors.length = 0; // the page logs why it could not start
		await s.close();
	},
};

module.exports = { SCENARIOS };
