#!/usr/bin/env node
// Checks where the loading screen's text really breaks, in headless Chromium, at phone and desktop sizes:
// no line may end in a short word (1–2 letters, an article, a preposition or a conjunction), and none may
// start with a dash or a middle dot. The engine is not started (?sim), so only the HTML shell is measured.
// Usage: NODE_PATH=<dir with playwright-core> node tools/shell_linebreaks.cjs [path/to/build/web]
// Prints one line per bad break and exits 1 if there is any.
const http = require("http"), fs = require("fs"), path = require("path"), os = require("os");
const { chromium } = require("playwright-core");

const ROOT = path.resolve(process.argv[2] || path.join(__dirname, "..", "build", "web"));
const SIZES = [[320, 568], [390, 844], [568, 320], [667, 375], [844, 390], [1024, 768], [1280, 720], [1440, 900], [1920, 1080]];
const SHORT = ["a", "an", "the", "and", "or", "but", "nor", "of", "to", "in", "on", "at", "by", "for", "with", "as", "if", "is", "it", "be", "up", "no", "so", "via", "from", "into", "onto", "per"];

(async () => {
	const server = http.createServer((req, res) => {
		const file = req.url.split("?")[0] === "/" ? "index.html" : req.url.split("?")[0].slice(1);
		const full = path.join(ROOT, file);
		if (!full.startsWith(ROOT) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": file.endsWith(".html") ? "text/html" : "application/octet-stream" });
		fs.createReadStream(full).pipe(res);
	});
	await new Promise((r) => server.listen(0, "127.0.0.1", r));
	const browser = await chromium.launch({ executablePath: process.env.CHROME_BIN || undefined, args: ["--mute-audio"] });
	let bad = 0;
	// The loading screen, then both forms of the lost-graphics message (the fourth loss reads differently).
	for (const losses of [0, 1, 4]) for (const [w, h] of SIZES) {
		const touch = w < 900;
		const page = await (await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch, isMobile: touch, deviceScaleFactor: touch ? 3 : 1 })).newPage();
		await page.goto(`http://127.0.0.1:${server.address().port}/?sim=60`);
		await page.waitForTimeout(400);
		if (losses) {
			await page.evaluate((n) => {
				sessionStorage.setItem("busycat.lost", JSON.stringify(Array(n - 1).fill(Date.now())));
				document.getElementById("canvas").dispatchEvent(new Event("webglcontextlost"));
				document.getElementById("boot").style.display = "none";
			}, losses);
			if (!(await page.isVisible("#lost"))) { console.log(`${w}x${h}: no lost-graphics message`); bad++; }
		}
		const lines = await page.evaluate(() => {
			// Every visible text node, split into words with their line (by the top of each word's box).
			const out = [];
			const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
			const blocks = new Map();
			while (walker.nextNode()) {
				const node = walker.currentNode;
				const el = node.parentElement;
				if (!el || ["SCRIPT", "STYLE", "NOSCRIPT"].includes(el.tagName)) continue;
				const cs = getComputedStyle(el);
				if (cs.display === "none" || cs.visibility === "hidden" || el.getClientRects().length === 0) continue;
				let block = el; while (block && getComputedStyle(block).display === "inline") block = block.parentElement;
				if (!blocks.has(block)) blocks.set(block, []);
				const re = /\S+/g; let m;
				while ((m = re.exec(node.data))) {
					const r = document.createRange(); r.setStart(node, m.index); r.setEnd(node, m.index + m[0].length);
					const rects = r.getClientRects(); if (!rects.length) continue;
					blocks.get(block).push({ word: m[0], top: Math.round(rects[0].top), lastTop: Math.round(rects[rects.length - 1].top) });
				}
			}
			for (const words of blocks.values()) {
				let line = [];
				for (const wd of words) {
					if (line.length && wd.top !== line[line.length - 1].lastTop) { out.push({ words: line.map((x) => x.word), end: false }); line = []; }
					line.push(wd);
				}
				if (line.length) out.push({ words: line.map((x) => x.word), end: true });   // a paragraph may end on a short word
			}
			return out;
		});
		for (const { words, end } of lines) {
			if (words.length < 1) continue;
			const last = words[words.length - 1].replace(/[^\p{L}]/gu, "").toLowerCase();
			const first = words[0];
			if (!end && ((last.length > 0 && last.length <= 2) || SHORT.includes(last))) { console.log(`${w}x${h}: line ends in "${last}": ${words.join(" ")}`); bad++; }
			if (/^[–—·-]/.test(first)) { console.log(`${w}x${h}: line starts with "${first}": ${words.join(" ")}`); bad++; }
		}
		await page.close();
	}
	await browser.close(); server.close();
	console.log(bad ? `${bad} bad line break(s)` : "line breaks clean at " + SIZES.length + " sizes");
	process.exit(bad ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
