// Whole workdays of the real build, played with real keys by scripted people, under a referee who
// watches every frame. Run from tools/web_play.cjs:  node tools/web_play.cjs <out-dir> duel_calm_bluffer ...
//   node tools/web_duels.cjs <frames.json.gz> ...   judges kept days again after a change here
// The players see the screen late, as people do, and press no faster than a hand can. The numbers
// in D are copied from docs/design.md on purpose: a rule the code breaks, or a tuning value that
// drifts from the document, shows up as a broken rule. Each day writes duel.json and its frames.
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const { sleep } = require("./web_play.cjs");
const { boothFile } = require("./web_flows.cjs");

const D = {
	tap: 4, minGap: 0.12, streakGap: 0.5, tiers: [[0, 1], [1.5, 2], [3.5, 3], [6, 5]], closeCall: 0.5, spotless: 0.1,
	hint: 0.25, turn: 0.6, grace: 0.1, lookMin: 0.5, lookMax: 2, back: 0.3, cooldown: 1.5, fakeCooldown: 2,
	strikes: 3, caught: 2.8, quota: { 45: 1240, 60: 1650, 75: 2060, 90: 2480 }, cups: { 45: 5, 60: 6, 75: 7, 90: 8 },
};
const NEXT = { away: ["hint"], hint: ["turn", "fake", "away"], turn: ["look", "return"], look: ["return", "lecture"], return: ["away"], fake: ["away"], lecture: ["away"] };
// A frame is 1/60 s and the clock is reported to 0.01 s; a hitch steps at most 0.05 s.
const SLACK = 0.035;

class Referee {
	constructor() { this.broken = []; this.seen = {}; this.p = null; this.frames = 0; this.over = false; }
	count(rule) { this.seen[rule] = (this.seen[rule] || 0) + 1; }
	bad(rule, what, c) { this.broken.push({ rule, what, t: c.elapsed }); }
	expect(ok, rule, what, c) { this.count(rule); if (!ok) this.bad(rule, what, c); }
	feed(c) {
		// A day that reaches 18:00 goes to the timesheet within the same frame.
		if (!(c.screen === "play" || (this.p && c.over && c.screen === "result")) || c.elapsed === undefined || c.menu || this.over) return;
		if (!this.p) {
			this.p = c; this.phaseAt = c.elapsed; this.turnAt = null; this.backAt = this.fakeAt = -9; this.lastTap = -9; this.counted = -9; this.streakAt = null; this.tapInTurn = false;
			this.expect(c.quota === D.quota[c.day], "quota for the day", `quota ${c.quota} for ${c.day} s`, c);
			this.expect(c.cups === D.cups[c.day], "cups for the day", `${c.cups} cups for ${c.day} s`, c);
			return;
		}
		const p = this.p, dt = c.elapsed - p.elapsed;
		if (dt <= 0 && !c.over && c.elapsed < c.day) return;
		this.p = c; this.frames += 1;
		const slack = SLACK + Math.max(0, dt - 0.02);
		// ---- the boss
		if (c.boss !== p.boss) {
			const lasted = c.elapsed - this.phaseAt, about = (want) => Math.abs(lasted - want) <= slack;
			this.expect(NEXT[p.boss].includes(c.boss) || dt > 0.04, "the boss's order", `${p.boss} to ${c.boss}`, c);
			if (c.boss === "hint") this.expect(c.elapsed - this.backAt >= D.cooldown - slack, "1.5 s after a look", `a new move ${(c.elapsed - this.backAt).toFixed(2)} s after turning back`, c);
			if (c.boss === "turn") { this.expect(about(D.hint), "the ear shows 0.25 s first", `the ear showed ${lasted.toFixed(2)} s`, c); this.expect(c.cups === p.cups - 1, "a turn costs one cup", `cups ${p.cups} to ${c.cups}`, c); this.turnAt = c.elapsed; }
			else this.expect(c.cups === p.cups, "nothing else costs a cup", `cups ${p.cups} to ${c.cups} at ${c.boss}`, c);
			if (c.boss === "look") this.expect(about(D.turn), "the turn takes 0.6 s", `it took ${lasted.toFixed(2)} s`, c);
			if (c.boss === "fake") { this.expect(c.elapsed - this.fakeAt >= D.fakeCooldown - slack, "a fake at most every 2 s", `two fakes ${(c.elapsed - this.fakeAt).toFixed(2)} s apart`, c); this.expect(lasted <= D.hint + slack, "a fake is a short press", `${lasted.toFixed(2)} s`, c); this.fakeAt = c.elapsed; }
			if (p.boss === "look" && c.boss === "return") this.expect(lasted >= D.lookMin - slack && lasted <= D.lookMax + slack, "a look lasts 0.5 to 2 s", `${lasted.toFixed(2)} s`, c);
			if (p.boss === "return") { this.expect(about(D.back), "turning back takes 0.3 s", `${lasted.toFixed(2)} s`, c); this.backAt = c.elapsed; }
			// The clock stands at 18:00 while a lecture that began before it is played out: no measuring by it.
			if (p.boss === "lecture" && c.elapsed < c.day) this.expect(about(D.caught), "caught: 2.8 s of freeze and lecture", `${lasted.toFixed(2)} s`, c);
			this.phaseAt = c.elapsed;
		} else if (c.boss === "look") this.expect(c.elapsed - this.phaseAt <= D.lookMax + slack, "a look lasts 0.5 to 2 s", `${(c.elapsed - this.phaseAt).toFixed(2)} s and going`, c);
		this.expect(c.cups >= 0 && c.cups <= p.cups, "cups only go down", `${p.cups} to ${c.cups}`, c);
		if (c.sees) this.expect(c.boss === "look", "he sees only in a look", c.boss, c);
		if (c.sees && !p.sees) this.expect(c.elapsed - this.turnAt >= D.turn + D.grace - slack, "0.7 s from the turn to being seen", `${(c.elapsed - this.turnAt).toFixed(2)} s`, c);
		if (c.boss === "look" && !c.sees) this.expect(c.elapsed - this.phaseAt <= D.grace + slack, "the grace is 0.1 s", `still blind after ${(c.elapsed - this.phaseAt).toFixed(2)} s`, c);
		// ---- a catch
		if (c.strikes !== p.strikes) {
			this.expect(c.strikes === p.strikes + 1 && c.strikes <= D.strikes, "warnings come one at a time", `${p.strikes} to ${c.strikes}`, c);
			this.expect(p.sees || (p.boss === "look" && c.elapsed - this.turnAt >= D.turn + D.grace - slack), "caught only while he sees", `caught while ${p.boss}`, c);
			this.expect(c.pot === 0 && c.score === p.score, "a catch loses the pot, not the score", `pot ${p.pot} to ${c.pot}, score ${p.score} to ${c.score}`, c);
			this.streakAt = null; this.lastTap = this.counted = -9;
		}
		if (p.boss === "lecture" && c.boss === "lecture") this.expect(c.taps === p.taps && c.score === p.score && c.pot === 0, "no tapping during the lecture", `taps ${p.taps} to ${c.taps}`, c);
		// ---- taps and FUN
		if (c.taps > p.taps) {
			this.expect(!(p.sees && c.sees), "a tap he sees is a catch", "a tap went unseen", c);
			// The game takes the tap first and then counts the step's time, so its clocks start at the last frame.
			const fresh = this.streakAt === null, gap = p.elapsed - this.counted;
			if (fresh) this.streakAt = p.elapsed;
			const gain = c.pot - (fresh ? 0 : p.pot);
			if (gain > 0) {
				this.expect(fresh || gap >= D.minGap - 0.025, "taps closer than 0.12 s add nothing", `FUN for a tap after ${gap.toFixed(3)} s`, c);
				this.expect(gain === D.tap * c.mult || gain === D.tap * p.mult, "a tap adds 4 × the multiplier", `+${gain} at ×${c.mult}`, c);
				this.counted = p.elapsed;
			} else if (c.over && c.pot === 0) this.count("every tap in rhythm counts"); // the last tap's pot was banked at 18:00 in the same frame
			else this.expect(gain === 0 && gap <= D.minGap + slack, "every tap in rhythm counts", `nothing for a tap after ${gap.toFixed(3)} s`, c);
			this.lastTap = p.elapsed; this.tapInTurn = c.boss === "turn" || c.boss === "look";
		} else if (c.pot > p.pot) this.bad("FUN comes from taps", `pot ${p.pot} to ${c.pot} without one`, c);
		if (this.streakAt !== null && c.pot > 0) {
			const age = c.elapsed - this.streakAt, at = (t) => D.tiers.filter(([from]) => t >= from).pop()[1];
			this.expect([at(Math.max(0, age - 0.06)), at(age + 0.06)].includes(c.mult), "×2, ×3, ×5 after 1.5, 3.5, 6 s", `×${c.mult} after ${age.toFixed(2)} s`, c);
		}
		// ---- the bank
		this.expect(c.score >= p.score, "the score never falls", `${p.score} to ${c.score}`, c);
		if (c.score > p.score && !c.over) {
			const got = c.score - p.score, pause = c.elapsed - this.lastTap;
			this.expect(Math.abs(pause - D.streakGap) <= slack, "a pause of 0.5 s banks", `banked after ${pause.toFixed(2)} s`, c);
			this.expect(got >= p.pot && got <= Math.round(p.pot * (1 + D.closeCall)), "a bank is the pot, up to half more", `pot ${p.pot} banked ${got}`, c);
			if (!this.tapInTurn) this.expect(got === p.pot, "the bonus is only for a tap in his turn", `pot ${p.pot} banked ${got}`, c);
			this.streakAt = null; this.counted = -9;
		} else if (p.pot > 0 && c.pot === 0 && c.strikes === p.strikes && !c.over) this.bad("FUN is banked or caught", `a pot of ${p.pot} vanished`, c);
		// ---- the clock and the end
		const [h, m] = c.clock.split(":").map(Number), minutes = c.elapsed / c.day * 540;
		this.expect(Math.abs(h * 60 + m - 540 - minutes) <= 1.2, "09:00 to 18:00", `${c.clock} at ${c.elapsed} of ${c.day} s`, c);
		if (c.strikes >= D.strikes) this.expect(c.over, "three catches end the day", "still at work", c);
		if (c.over) {
			this.over = true; const want = c.strikes >= D.strikes ? "fired" : c.score >= D.quota[c.day] ? "clocked_out" : "under_quota";
			this.expect(c.cause === want && c.winner === (want === "clocked_out" ? "cat" : "boss"), "who wins", `${c.cause}, ${c.winner} with ${c.score} FUN and ${c.strikes} catches`, c);
			if (want !== "fired") this.expect(c.elapsed >= c.day - slack, "the day is as long as set", `${c.elapsed} of ${c.day} s`, c);
			this.end = c;
		}
	}
}

// ---------------------------------------------------------------- the players
// react: seconds before what is on screen reaches the hand; rate: taps a second.
const CATS = {
	novice: { rate: 4, react: 0.35, afraid: ["hint", "turn", "look"], shy: 0.9 },
	calm: { rate: 5, react: 0.28, afraid: ["turn", "look"], shy: 0.35 },
	master: { rate: 6.5, react: 0.2, afraid: ["turn", "look"], shy: 0.05 },
	masher: { rate: 14, react: 9, afraid: [], shy: 0 },
	holder: { hold: true },
	nobody: null,
};
// Each boss: wait between moves, then how long he holds. turn = a full look, fake = 0.09 s, cancel = 0.5 s.
const BOSSES = {
	looker: () => ({ wait: 0.2, hold: 2.6 }),
	bluffer: (n) => (n % 3 === 2 ? { wait: 0.9, hold: 1.7 } : { wait: 1.6, hold: 0.09 }),
	faker: () => ({ wait: 0.5, hold: 0.09 }),
	canceller: () => ({ wait: 0.7, hold: 0.5 }),
	masher: () => ({ wait: 0.04, hold: 0.04, blind: true }),
	statue: () => ({ wait: 0, hold: 999 }),
	nobody: null,
};

async function play(s, catName, bossName) {
	const cat = CATS[catName], boss = BOSSES[bossName] && BOSSES[bossName](0);
	const referee = new Referee(), kept = [], seen = []; let running = true;
	await sleep(600); await s.record(true);
	if (cat) await s.down("m"); if (boss) await s.down("z"); await sleep(110);
	if (cat && !cat.hold) await s.up("m"); if (boss && boss.hold < 900) await s.up("z");
	await s.until((x) => x.screen === "play", 5, "the day starts");
	// The press that started the day was no move: who holds all day lets go once and presses again.
	const again = [...(cat && cat.hold ? ["m"] : []), ...(boss && boss.hold >= 900 ? ["z"] : [])];
	for (const k of again) await s.up(k);
	if (again.length) await sleep(110);
	for (const k of again) await s.down(k);
	const eyes = (async () => { while (running) {
		const f = await s.frames(); if (f.length) { kept.push(...f); const last = f[f.length - 1]; seen.push([Date.now(), last]); if (last.over || last.screen !== "play") running = false; }
		await sleep(15);
	} })();
	const sees = (late) => { const t = Date.now() - late * 1000; for (let i = seen.length - 1; i >= 0; i--) if (seen[i][0] <= t) return seen[i][1]; return null; };
	const catHand = async () => { let safe = 0; while (running && cat && !cat.hold) {
		const v = sees(cat.react); if (v && cat.afraid.includes(v.boss)) { safe = Date.now() + cat.shy * 1000; await sleep(15); continue; }
		if (Date.now() < safe) { await sleep(15); continue; }
		const t0 = Date.now(); await s.press("m", Math.min(45, 400 / cat.rate)); await sleep(Math.max(5, 1000 / cat.rate * (0.92 + 0.16 * ((t0 * 7919) % 100) / 100) - (Date.now() - t0)));
	} };
	const bossHand = async () => { for (let n = 0; running && boss && boss.hold < 900; n++) {
		const m = BOSSES[bossName](n);
		if (!m.blind) while (running && (sees(0.2) || {}).boss !== "away") await sleep(20);
		await sleep(m.wait * 1000); if (!running) break;
		await s.down("z"); for (const end = Date.now() + m.hold * 1000; running && Date.now() < end; ) await sleep(10); await s.up("z");
	} };
	const limit = setTimeout(() => { running = false; }, 130000);
	await Promise.all([eyes, catHand(), bossHand()]); clearTimeout(limit);
	kept.push(...(await s.frames())); await s.record(false); await s.up("m"); await s.up("z");
	for (const f of kept) referee.feed(f);
	return { referee, kept };
}

const DAYS = [
	["novice", "nobody", 60], ["calm", "bluffer", 60], ["master", "looker", 60], ["masher", "looker", 60], ["holder", "nobody", 60], ["nobody", "statue", 60],
	["nobody", "masher", 60], ["calm", "faker", 60], ["master", "canceller", 60], ["masher", "nobody", 60], ["master", "bluffer", 90], ["calm", "looker", 45], ["calm", "nobody", 75], ["nobody", "bluffer", 60],
];
const SCENARIOS = {};
for (const [cat, boss, day] of DAYS) SCENARIOS[`duel_${cat}_${boss}`] = async (open) => {
	const s = await open({ files: { "booth.cfg": boothFile({ day_length: day }) } });
	const { referee: r, kept } = await play(s, cat, boss), e = r.end || r.p;
	fs.writeFileSync(path.join(s.dir, "frames.json.gz"), zlib.gzipSync(JSON.stringify(kept)));
	fs.writeFileSync(path.join(s.dir, "duel.json"), JSON.stringify({ cat, boss, day, end: r.end, seen: r.seen, broken: r.broken, frames: r.frames }, null, 1));
	console.log(`info ${s.name}: ${e.cause} at ${e.elapsed} s, FUN ${e.score} of ${e.quota}, taps ${e.taps}, catches ${e.strikes}, looks ${e.looks}, fakes ${e.fakes}, cups left ${e.cups}`);
	s.check(r.over && r.frames > 500, "the day was seen to its end", r.frames);
	s.check(r.broken.length === 0, `followed the design (${Object.values(r.seen).reduce((a, b) => a + b, 0)} judgements, ${Object.keys(r.seen).length} rules)`, r.broken.length ? [r.broken.length, r.broken.slice(0, 5)] : undefined);
	if (cat === "holder") s.check(e.taps === 1, "a held button is one tap", e.taps);
	if (boss === "statue") s.check(e.looks === 1, "held for ever, he looks once", e.looks);
	await sleep(400); await s.shot("end"); await s.close();
};

module.exports = { SCENARIOS, LONG: Object.keys(SCENARIOS), Referee, D };

if (require.main === module) for (const file of process.argv.slice(2)) {
	const r = new Referee(); for (const f of JSON.parse(zlib.gunzipSync(fs.readFileSync(file)))) r.feed(f);
	console.log(`${r.broken.length ? "FAIL" : "PASS"} ${file}: ${r.frames} frames, ${r.broken.length} broken`, JSON.stringify(r.broken.slice(0, 6)));
}
