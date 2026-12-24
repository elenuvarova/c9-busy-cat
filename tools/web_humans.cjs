// Visits at a person's pace, for tools/web_play.cjs (which runs them). The players are the stand-ins of
// tools/humans.json: they see the screen late, miss things, press real keys, click or touch, read the
// timesheet and sign the board.
//   visit_*   whole visits from title to title, filmed (visit.json and a video in the scenario's folder)
//   bots_*    the game's own bots on both sides (--demo), two days a pair, judged by the referee of web_duels.cjs
//   end_*     every ending, catch line and multiplier, one picture each
//   odd_*     what visitors do beside the main path
const fs = require("fs"), path = require("path");
const { sleep, BROWSER } = require("./web_play.cjs");
const { AUTO, boothFile } = require("./web_flows.cjs");
const { Referee } = require("./web_duels.cjs");
const MODELS = require("./humans.json");
const SHORT = { "booth.cfg": boothFile({ day_length: 45 }) };
const between = (a, b) => a + Math.random() * (b - a);

// ---------------------------------------------------------------- hands
const byKeys = (s) => ({ cat: { down: () => s.down("m"), up: () => s.up("m") }, boss: { down: () => s.down("z"), up: () => s.up("z") } });
async function byMouse(s) {
	const f = await s.field(), at = (x) => ({ down: async () => { await s.page.mouse.move(f.x + f.w * x, f.y + f.h * 0.6); await s.page.mouse.down(); }, up: () => s.page.mouse.up() });
	return { cat: at(0.8), boss: at(0.2) };
}
// Several fingers at once: each event names all the fingers still on the glass.
async function byTouch(s) {
	const f = await s.field(), on = new Map();
	const at = (id, x) => ({ down: () => { on.set(id, { x: f.x + f.w * x, y: f.y + f.h * 0.6, id }); return s.touches("touchStart", [...on.values()]); },
		up: () => { if (!on.delete(id)) return; return s.touches(on.size ? "touchMove" : "touchEnd", [...on.values()]); } });
	return { cat: at(1, 0.8), boss: at(2, 0.2) };
}
const press = async (button, ms) => { await button.down(); await sleep(ms); await button.up(); };

// Every state the game reports, with the time it was read; sees(late) is what a person saw then.
async function watch(s) {
	await s.record(true);
	const kept = []; let on = true;
	const read = async () => { const at = Date.now(); for (const f of await s.frames()) kept.push({ ...f, at }); };
	const loop = (async () => { while (on) { await read(); await sleep(15); } })();
	return { kept, now: () => kept[kept.length - 1] || {},
		sees(late) { const t = Date.now() - late * 1000; for (let i = kept.length - 1; i >= 0; i--) if (kept[i].at <= t) return kept[i]; return kept[0] || {}; },
		async stop() { on = false; await loop; await read(); await s.record(false); } };
}

async function catHand(w, button, m, presses) {
	let safe = 0, last = "", missing = false, startled = false, late = m.react;
	while (w.now().screen === "play" && !w.now().over) {
		const v = w.sees(late), phase = v.boss;
		if (phase !== last) {
			last = phase;
			if (phase === "hint") { missing = Math.random() < m.miss; startled = Math.random() < m.flinch; }
			if (phase === "away") missing = startled = false;
			if (phase === "hint" || phase === "away") late = m.react * between(0.75, 1.25);
		}
		if ((m.afraid.includes(phase) && !missing) || (startled && ["hint", "fake"].includes(phase))) { safe = Date.now() + m.shy * 1000 * between(0.7, 1.3); await sleep(15); continue; }
		if (Date.now() < safe) { await sleep(15); continue; }
		const t0 = Date.now(); presses.push(["cat", t0, w.now().boss]);
		await press(button, Math.min(60, 350 / m.rate)); await sleep(Math.max(5, 1000 / m.rate * between(0.85, 1.15) - (Date.now() - t0)));
	}
}

async function bossHand(w, button, m, presses) {
	let fakes = 0; const playing = () => w.now().screen === "play" && !w.now().over;
	await sleep(1000);
	while (playing()) {
		await sleep(between(...m.gap) * 1000);
		while (!m.blind && playing()) { const v = w.sees(m.react); if (v.boss === "away" && (v.pot > 0 ? v.mult : 0) >= m.when) break; await sleep(15); }
		if (!playing()) break;
		presses.push(["boss", Date.now(), w.now().boss]); const t0 = Date.now(); await button.down();
		if (m.blind) await sleep(between(400, 1300));
		else if (fakes < m.fakes || m.looks === false) { fakes += 1; await sleep(between(100, 220)); }
		else {
			fakes = 0; let looked = 0;
			while (playing() && looked < m.look * 1000) {
				const v = w.sees(m.react); if (v.boss === "look") looked += 15;
				if (v.boss === "lecture" || (Date.now() - t0 > 1100 && ["away", "return"].includes(v.boss))) break;
				await sleep(15);
			}
		}
		await button.up();
	}
}

// ---------------------------------------------------------------- whole visits
// days: [{cat, boss}] with model names, or null for a side the bot plays. The winner drums on the name
// screen as he did all day, then finds out that he has to hold.
async function visit(open, opts, days, hands, { reads = 4000 } = {}) {
	const t0 = Date.now(), s = await open({ video: true, ...opts }), buttons = await (hands || byKeys)(s), w = await watch(s), presses = [], log = [];
	const note = (what) => log.push([+((Date.now() - t0) / 1000).toFixed(2), what]);
	const snap = async (label) => { note("shot " + label); await s.shot(label); };
	let shown = "", caught = 0;
	const eyes = setInterval(() => { const v = w.now(); if (v.screen && v.screen !== shown) { shown = v.screen; note("screen " + shown); }
		if ((v.strikes || 0) > caught) note(`caught at ×${v.mult}, warning ${v.strikes}, ${v.clock}`); caught = v.strikes || 0; }, 30);
	const ends = [];
	try {
		for (const [n, day] of days.entries()) {
			await s.until((x) => x.screen === "attract", 30, "the title");
			await sleep(n ? 1200 : 3000);
			const first = day.cat ? "cat" : "boss"; note("presses " + first); await press(buttons[first], 130);
			if (day.cat && day.boss) { await sleep(900); note("presses boss"); await press(buttons.boss, 130); }
			await s.until((x) => x.screen === "play", 6, "the day"); await sleep(200);
			setTimeout(() => snap(`day${n + 1}-start`).catch(() => {}), 1200);
			await Promise.all([day.cat && catHand(w, buttons.cat, MODELS.cats[day.cat], presses), day.boss && bossHand(w, buttons.boss, MODELS.bosses[day.boss], presses)]);
			const end = await s.until((x) => x.screen !== "play", 6, "the timesheet"); ends.push(end);
			note(`day ${n + 1}: ${end.cause}, FUN ${end.score} of ${end.quota}, ${end.strikes} warnings, cups left ${end.cups}`);
			if (end.screen === "result") { await sleep(1300); await snap(`day${n + 1}-timesheet`); await sleep(reads - 1300); }
			if ((await s.state()).screen === "result") { note("presses on"); await press(buttons[day.cat ? "cat" : "boss"], 120); }
			const after = await s.until((x) => x.screen !== "result", 6, "after the timesheet");
			if (after.screen === "name") {
				const b = buttons[after.name_side]; await sleep(900); await snap("name-first");
				for (let i = 0; i < 4; i++) { await press(b, 70); await sleep(180); }
				note("drummed on the name screen: " + (await s.state()).name + ", letter " + ((await s.state()).slot + 1));
				while ((await s.state()).screen === "name") { await press(b, between(500, 900)); await sleep(1500); if ((await s.state()).screen === "name") await snap("name-later"); }
				note("signed " + (await s.state()).name);
			}
			await sleep(700); await snap(`day${n + 1}-board`);
		}
		await s.until((x) => x.screen === "attract", 10, "back on the title"); await sleep(1500);
	} finally { clearInterval(eyes); await w.stop(); }
	const film = await s.page.video().path(), r = new Referee(), judged = [];
	for (const [i, f] of w.kept.entries()) { if (i && r.over && f.screen === "play" && !f.over) { judged.push({ ...r }); Object.assign(r, new Referee()); } r.feed(f); }
	judged.push({ ...r });
	const broken = judged.flatMap((x) => x.broken);
	fs.writeFileSync(path.join(s.dir, "visit.json"), JSON.stringify({ name: s.name, days, film: path.basename(film), log, ends, presses: presses.map(([a, t, b]) => [a, +((t - t0) / 1000).toFixed(2), b]), broken }, null, 1));
	for (const [t, what] of log) if (!what.startsWith("shot")) console.log(`info ${s.name} ${t.toFixed(1)} s  ${what}`);
	s.check(ends.length === days.length && ends.every((e) => e.screen === "result"), "every day came to its timesheet", ends.map((e) => [e.cause, e.score]));
	s.check(broken.length === 0, "the days followed the design", broken.length ? broken.slice(0, 4) : undefined);
	await s.close();
}

const SCENARIOS = {
	visit_first_day_cat: (open) => visit(open, {}, [{ cat: "first_day" }, { cat: "second_day" }]),
	visit_usual_cat: (open) => visit(open, {}, [{ cat: "usual" }]),
	visit_card_boss: (open) => visit(open, {}, [{ boss: "card" }]),
	visit_bluffing_boss: (open) => visit(open, {}, [{ boss: "bluffer" }]),
	visit_duel: (open) => visit(open, {}, [{ cat: "drummer", boss: "card" }, { cat: "usual", boss: "watcher" }]),
	async visit_phone_duel(open) {
		if (BROWSER !== "chromium") return console.log("info visit_phone_duel: two fingers at once need Chromium");
		return visit(open, { size: "844x390", touch: true, dpr: 2 }, [{ cat: "drummer", boss: "watcher" }], byTouch);
	},
	odd_mouse_only: (open) => visit(open, { video: true, files: SHORT }, [{ cat: "usual" }], byMouse),
	async odd_one_finger(open) {
		if (BROWSER !== "chromium") return console.log("info odd_one_finger: touches need Chromium");
		return visit(open, { size: "844x390", touch: true, dpr: 2, files: SHORT }, [{ cat: "usual" }], byTouch);
	},
};

// ---------------------------------------------------------------- the game's bots on both sides
for (const cat of ["novice", "calm", "expert"]) for (const boss of ["weak", "average", "strong"]) SCENARIOS[`bots_${cat}_${boss}`] = async (open) => {
	const seed = 1 + ["novice", "calm", "expert"].indexOf(cat) * 3 + ["weak", "average", "strong"].indexOf(boss);
	const s = await open({ query: "?args=" + encodeURIComponent(`--demo --seed=${seed} --cat=${cat} --boss=${boss}`), init: [[() => { window.__rec(true); window.__speed(2); }]] });
	const days = []; let r = new Referee(), ended = null, back = true, shot = false;
	for (const t0 = Date.now(); days.length < 2 && Date.now() - t0 < 90000; await sleep(100)) for (const f of await s.frames()) {
		if (f.screen === "result" && !ended && r.p) { r.feed(f); ended = f; days.push({ end: f, broken: r.broken, judged: Object.values(r.seen).reduce((a, b) => a + b, 0), frames: r.frames }); shot = true; }
		if (f.screen === "play") { if (ended) { back = back && f.score === 0 && f.strikes === 0 && f.elapsed < 0.5; r = new Referee(); ended = null; } r.feed(f); }
		if (shot) { shot = false; await s.shot("timesheet-" + days.length); }
	}
	for (const d of days) console.log(`info ${s.name}: ${d.end.cause}, FUN ${d.end.score}, ${d.end.strikes} catches, ${d.end.looks} looks, ${d.end.fakes} fakes, ${d.judged} judgements`);
	s.check(days.length === 2 && days.every((d) => d.frames > 200), "two days bot against bot were played and seen", days.map((d) => d.frames));
	s.check(days.every((d) => d.broken.length === 0), "they followed the design", days.flatMap((d) => d.broken).slice(0, 4));
	s.check(back, "the next day starts fresh by itself");
	const st = await s.state(); s.check(st.mode === "demo" && st.cats === 0 && st.bosses === 0, "bots sign nothing", [st.mode, st.cats, st.bosses]);
	await s.close();
};

// ---------------------------------------------------------------- every ending
// A cat who stops once he has `aim` of the quota, against a bot who seldom looks.
const upTo = (aim) => async (open) => {
	const s = await open({ size: "1920x1080", files: SHORT, init: [[AUTO]], query: "?args=" + encodeURIComponent("--boss=weak --seed=5") }); await sleep(600);
	await s.press("m"); await s.speed(3); await s.until((x) => x.screen === "play", 5, "play");
	await s.page.evaluate(() => window.__auto({ cat: "win" }));
	if (aim < 9) { await s.until((x) => (x.score + x.pot) * 1.05 >= x.quota * aim || x.screen !== "play", 25, "enough"); await s.page.evaluate(() => window.__auto(null)); }
	const st = await s.until((x) => x.screen === "result", 30, "the timesheet"); await s.speed(1); await s.page.evaluate(() => window.__auto(null)); await sleep(1200); await s.shot("timesheet");
	console.log(`info ${s.name}: ${st.cause}, FUN ${st.score} of ${st.quota}, ${st.strikes} warnings`); s.check(true, "seen to its end"); await s.close();
};
Object.assign(SCENARIOS, { end_model_employee: upTo(0.15), end_quiet_quitter: upTo(0.65), end_senior_slacker: upTo(1.02), end_vice_president: upTo(1.32), end_promoted: upTo(9) });

// Fired before and after lunch, and what the boss says at each multiplier. The boss turns so that he sees
// the cat at the multiplier wanted.
const caughtAt = (mults, wait) => async (open) => {
	const s = await open({ size: "1920x1080" }); await sleep(600);
	await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m");
	await s.until((x) => x.screen === "play", 3, "a duel"); await s.until((x) => x.elapsed > wait, 40, "the hour");
	for (const [i, want] of mults.entries()) {
		await s.until((x) => x.boss === "away", 6, "his back"); await sleep(1700);
		let st = await s.state(), down = false; const t0 = Date.now();
		while (st.strikes === i && Date.now() - t0 < 14000) { await s.press("m", 45); await sleep(75); st = await s.state(); if (!down && st.strikes === i && (want === 1 || st.mult >= want)) { down = true; if (want > 1) await s.shot(`party-x${want}`); await s.down("z"); } }
		await sleep(250); await s.shot(`caught-x${want}-warning-${i + 1}`); await s.up("z");
		s.check(st.strikes === i + 1, `caught at ×${want}`, st.strikes);
	}
	const st = await s.state(); if (st.strikes === 3) { await sleep(900); await s.shot("walks-out"); await s.until((x) => x.screen === "result", 5, "the timesheet"); await sleep(1200); await s.shot("timesheet"); }
	await s.close();
};
Object.assign(SCENARIOS, { end_fired_before_lunch: caughtAt([1, 2, 1], 0), end_fired_later: caughtAt([3, 5, 2], 12) });

// ---------------------------------------------------------------- beside the main path
Object.assign(SCENARIOS, {
	// Presses that nothing answers at once: what the screen shows a third of a second after each.
	async odd_unanswered(open) {
		const s = await open(); await sleep(600);
		await s.down("z"); await s.down("m"); await sleep(120); await s.up("z"); await s.up("m"); await s.until((x) => x.screen === "play", 3, "a duel"); await sleep(1200);
		const hold = async (label, ms) => { const a = await s.state(); await s.down("z"); await sleep(330); const b = await s.state(); await s.shot(label); await sleep(ms - 330); await s.up("z"); console.log(`info odd_unanswered: ${label}: boss ${a.boss} to ${b.boss}, sounds ${JSON.stringify(b.sfx.slice(a.sfx.length ? -2 : 0))}`); return [a, b]; };
		await s.down("z"); await s.until((x) => x.boss === "look", 3, "a look"); await sleep(600); await s.up("z"); await s.until((x) => x.boss === "away", 3, "back"); await sleep(150);
		const [, late] = await hold("just-after-a-look", 3000); const still = await s.state();
		s.check(late.boss === "away" && still.looks === 2, "a button pressed too soon after a look and kept down is answered as soon as he can turn", [late.boss, still.looks]);
		await sleep(400); await s.down("z"); await s.until((x) => x.sees, 3, "a look"); await s.press("m", 50); await s.until((x) => x.boss === "lecture", 1, "the lecture"); await s.up("z"); await sleep(900);
		await hold("during-the-lecture", 500); const before = (await s.state()).taps; await s.press("m"); await sleep(200); await s.shot("cat-during-the-lecture"); s.check((await s.state()).taps === before, "the cat's button is off during the lecture");
		for (let i = 0; i < 6 && (await s.state()).cups > 0; i++) { await s.until((x) => x.boss === "away", 5, "away"); await sleep(1700); await s.down("z"); await s.until((x) => x.boss === "turn", 2, "a turn"); await s.up("z"); }
		await s.until((x) => x.boss === "away", 3, "away"); await sleep(1700); await hold("no-coffee", 700); await s.close();
	},

	// The winner has been tapping for a minute; here he has to hold.
	async odd_name_by_taps(open) {
		const s = await open({ files: SHORT, init: [[AUTO]] }); await sleep(600); await s.press("m"); await s.speed(3); await s.until((x) => x.screen === "play", 5, "play");
		await s.page.evaluate(() => window.__auto({ cat: "win" })); await s.until((x) => x.screen === "result", 30, "won"); await s.page.evaluate(() => window.__auto(null)); await s.speed(1);
		await sleep(1600); await s.press("m"); await s.until((x) => x.screen === "name", 2, "the name"); await sleep(500);
		const t0 = Date.now(); while (Date.now() - t0 < 6000) { await s.press("m", 70); await sleep(130); } let st = await s.state(); await s.shot("after-six-seconds-of-tapping");
		console.log(`info odd_name_by_taps: six seconds of quick taps: ${st.name}, letter ${st.slot + 1}, ${st.name_left} s left`);
		s.check(st.screen === "name", "drumming does not sign by accident", st.name);
		for (let i = 0; i < 3 && st.screen === "name"; i++) { await s.press("m", 70); await sleep(1500); st = await s.state(); }
		console.log(`info odd_name_by_taps: then one tap a letter: signed ${st.name}`); await s.close();
	},

	// The clock strikes six while both drum on their buttons.
	async odd_drumming_at_six(open) {
		const s = await open({ files: SHORT, init: [[AUTO]] }); await sleep(600); await s.press("m"); await s.speed(3); await s.until((x) => x.screen === "play", 5, "play");
		await s.page.evaluate(() => window.__auto({ cat: "win" })); await s.until((x) => x.elapsed > 43.5, 25, "nearly six"); await s.speed(1); await s.page.evaluate(() => window.__auto(null));
		const w = await watch(s), t0 = Date.now(); while (Date.now() - t0 < 5000) { await s.press("m", 60); await s.press("z", 40); await sleep(60); } await w.stop();
		const shown = w.kept.filter((f) => f.screen === "result"); s.check(shown.length > 0 && shown[shown.length - 1].screen_time > 2 && !w.kept.some((f) => ["name", "board"].includes(f.screen)), "presses meant for the day do not turn the timesheet", shown.length ? shown[shown.length - 1].screen_time : 0);
		s.check(shown.length === 0 || (await s.state()).human_cat, "and the cat is still the winner to sign"); await s.close();
	},

	// The browser repeats a key held down; the game must not hear new presses.
	async odd_key_repeat(open) {
		const s = await open(); await sleep(600); await s.press("m"); await s.until((x) => x.screen === "play", 5, "play"); await sleep(700); const taps = (await s.state()).taps;
		for (let i = 0; i < 25; i++) { await s.down("m"); await sleep(33); } await s.up("m"); s.check((await s.state()).taps === taps + 1, "a held key that repeats is one tap", (await s.state()).taps - taps); await s.close();
	},

	// Keyboards of Belgium and France, and of Germany: the letters the hints name lie elsewhere.
	async odd_other_keyboards(open) {
		for (const [layout, letter, code, side] of [["AZERTY", "z", "KeyW", "boss"], ["AZERTY", "m", "Semicolon", "cat"], ["AZERTY", "a", "KeyQ", "boss"], ["AZERTY", "l", "KeyL", "cat"], ["QWERTZ", "z", "KeyY", "boss"], ["QWERTZ", "m", "KeyM", "cat"]]) {
			const s = await open(); await sleep(600);
			await s.page.evaluate(([key, c]) => { const e = (t) => document.getElementById("canvas").dispatchEvent(new KeyboardEvent(t, { key, code: c, keyCode: key.toUpperCase().charCodeAt(0), which: key.toUpperCase().charCodeAt(0), bubbles: true, cancelable: true })); e("keydown"); setTimeout(() => e("keyup"), 120); }, [letter, code]);
			await sleep(400); const st = await s.state(); console.log(`info odd_other_keyboards: ${layout}, the key marked ${letter.toUpperCase()}: ${st.screen === "join" ? "plays the " + (st.human_cat ? "cat" : "boss") : "nothing happens"} (hint: ${side})`); await s.close();
		}
	},

	// Small, wide and zoomed pages: the field stays inside and whole.
	async odd_zoom(open) {
		for (const [w, h, dpr, what] of [[320, 180, 1, "the smallest"], [500, 300, 1, "a small window"], [3440, 1440, 1, "ultrawide"], [2560, 1440, 0.5, "zoom 50 %"], [1024, 576, 1.25, "zoom 125 %"], [853, 480, 1.5, "zoom 150 %"], [640, 360, 2, "zoom 200 %"], [320, 900, 1, "a narrow column"]]) {
			const s = await open({ size: `${w}x${h}`, dpr }), f = await s.field(); await sleep(500); await s.shot(`${w}x${h}@${dpr}`);
			s.check(f.x >= -1 && f.y >= -1 && f.x + f.w <= w + 1 && f.y + f.h <= h + 1, `${what} (${w}×${h}@${dpr}): the field is inside the page`, [f, dpr]); await s.close();
		}
	},

	// The browser stops drawing a tab that is covered: nothing may run out meanwhile.
	async odd_covered(open) {
		const stop = () => { const real = window.requestAnimationFrame.bind(window); let held = null; window.requestAnimationFrame = (f) => (held ? (held.push(f), 0) : real(f)); window.__cover = (yes) => { if (yes) held = held || []; else { const list = held || []; held = null; list.forEach((f) => real(f)); } }; };
		const s = await open({ files: SHORT, init: [[stop], [AUTO]] }); const cover = async (ms) => { const a = await s.state(); await s.page.evaluate(() => window.__cover(true)); await sleep(ms); await s.page.evaluate(() => window.__cover(false)); await sleep(150); return [a, await s.state()]; };
		await sleep(600); await s.press("m"); await s.until((x) => x.screen === "join", 1, "join"); let [a, b] = await cover(5000);
		s.check(b.screen === "join" && b.screen_time - a.screen_time < 1, "waiting for the second player waits for the tab too", [a.screen_time, b.screen, b.screen_time]);
		await s.until((x) => x.screen === "play", 5, "play"); await s.speed(3); await s.page.evaluate(() => window.__auto({ cat: "win" })); await s.until((x) => x.screen === "result", 30, "won"); await s.speed(1); await s.page.evaluate(() => window.__auto(null));
		await sleep(1600); await s.press("m"); await s.until((x) => x.screen === "name", 2, "the name"); await sleep(400); [a, b] = await cover(17000);
		s.check(b.screen === "name" && a.name_left - b.name_left <= 1, "a name is not signed behind another tab", [a.name_left, b.screen, b.name_left]); await s.close();
	},
});

module.exports = { SCENARIOS, LONG: Object.keys(SCENARIOS) };
