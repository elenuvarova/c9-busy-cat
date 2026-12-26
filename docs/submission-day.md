# Submission day

One list, in order. Deadline: **12 Jan 2027, 11:00 PT (20:00 CET)**; the plan is to submit on **11 Jan**. On 26 Dec 2026, after Elena's yes, the agent did steps 2, 4, 5, 6 and 7 ahead of time, and the video of step 9 is public. The site and release v1.0 are commit `949b163`; later commits change only documents and the stand-in check. Step 3 was not done: search engines are still told to stay away from the game page.

**Who.** *Maintainer*: needs their account, their eyes or their decision. *Agent*: can be done by an agent, after the maintainer's explicit yes for anything public.

Run the commands from the main checkout of this repository, on `proto/greybox`. The site repository `busycat-web` is checked out next to it.

## 0. Days before (Maintainer)

| Do | Done when |
|---|---|
| Read <https://cloud9.devpost.com/rules> and <https://cloud9.devpost.com/details/submission-specifics> in a browser. Check: deadline, age and country eligibility, several entries by one person, video rules, licence, what the form asks, how long the build must stay online. | Nothing contradicts [devpost.md](devpost.md) |
| Look at and listen to everything `AI_SHOWCASE.md` marks "pending" (sprites of batches 8 and 9, the last three extras, all the sound). | Yes or no for each |
| Check the sentences about which tools were used: the About text, "JetBrains tools" and the top of `AI_SHOWCASE.md`. Take a screenshot or a short recording of Rider and Air at work. | The sentences are true and there is a picture of it |
| ~~Decide the author e-mail~~: the commits carry a personal address, public with the repository. | Decided 25 Dec 2026: Elena leaves it as it is |
| Watch the final video. | Approved |
| Optional: play it with one other person, on a phone and with a second monitor if possible. | Notes in `docs/playtest.md`, texts updated |

## 1. Bring the work together (Agent)

- Before: every finished branch is committed (`submission-prep`, the video work).
- Do: `git merge --ff-only submission-prep` (a plain `git merge` if `proto/greybox` has moved on).
- Check: `git status --short` prints nothing; `git log --oneline -1`.
- Undo: `git reset --hard ORIG_HEAD`, before anything is pushed.

## 2. Final tests (Agent)

- Before: the computer is not busy with other work, or the timed checks fail by themselves.
- Do:

```
tools/test.sh
tools/soak.sh 1000
tools/export.sh web && node tools/web_play.cjs /tmp/busycat-check
```

- Check: the tests end with 0 failures, the soak says `RESULT clean`, the browser check reports no failed check. If the number of tests changed, edit the one place in [devpost.md](devpost.md) ("Accomplishments").
- Undo: nothing changes.

## 3. Open the pages to search engines (Agent, with a yes)

Search engines are told to stay away in three files. Do this before the tag, so that the tag is what the site serves.

In this repository (`web/shell.src.html`, then the generated `web/shell.html`):

```
sed -i '' '/<meta name="robots"/d' web/shell.src.html
python3 tools/make_web_shell.py
git commit -am "Let search engines find the game [no mac]"
```

In `busycat-web` (commit only, step 6 pushes it): delete the `add_header X-Robots-Tag` line and the comment above it in `nginx.conf`, and write `robots.txt` as:

```
User-agent: *
Allow: /
```

```
git -C ../busycat-web commit -am "Open to search engines"
```

- Check: `grep -rn noindex web ../busycat-web/nginx.conf` prints nothing.
- Undo: `git revert` that commit in each repository, then step 6 again.

## 4. Push the work and move `main` (Agent, with a yes)

- Before: steps 1 to 3. `main` is still the empty project, so it fast-forwards.
- Do (`[no mac]` in the newest commit message keeps the macOS stand-in from running; it costs Actions minutes while the repository is private):

```
git push origin proto/greybox
git push origin proto/greybox:main
git push origin solo-loop
```

- Check: `git ls-remote origin main proto/greybox` shows the same commit for both. The last command publishes the tag of the dropped first version, which the plan refers to.
- Undo: `git push --force origin 7d3f5b4:main` (only while the repository is private); `git push origin :solo-loop`.

## 5. Make the repository public (Maintainer, or an agent with a yes)

- Before: step 4. Delete the agents' working branches, which would become public too: `git ls-remote origin 'refs/heads/claude/*'` lists them, `git push origin --delete <name>` removes one.
- Do: GitHub → Settings → General → Danger Zone → Change visibility → Public. Or `gh repo edit elenuvarova/c9-busy-cat --visibility public --accept-visibility-change-consequences`.
- Then the About panel. The description there still describes the first, dropped version and must be replaced:

```
gh repo edit elenuvarova/c9-busy-cat \
  --description "A two-button office duel for event booths: the cat taps to party, the bulldog boss holds to turn and look. Godot 4.7, made in JetBrains Rider." \
  --homepage "https://busycat.ontwrpn.com" \
  --add-topic godot --add-topic gdscript --add-topic game --add-topic pixel-art --add-topic jetbrains --add-topic hackathon
```

- Check: in a private window the repository opens, shows the README and "MIT license" in About.
- Undo: `gh repo edit elenuvarova/c9-busy-cat --visibility private --accept-visibility-change-consequences`. Whatever was cloned or indexed meanwhile stays out there.
- Then, public repositories run Actions free: `gh workflow run "Windows tests" --ref main` and `gh workflow run "Stand-ins" --ref main`. The last Windows run on `4c4efc9` did not start at all (GitHub billing), so the newest commit shows a red cross until a run succeeds.

## 6. Publish the site (Agent, with a yes)

- Before: `git status --short` is empty here, `tools/publish.env` exists, `busycat-web` is on `main`.
- Do: `tools/publish_web.sh`
- Check: it ends with `Live: https://busycat.ontwrpn.com serves <commit>`; `curl -sI https://busycat.ontwrpn.com | grep -i x-robots` prints nothing.
- Undo: in `busycat-web`, `git revert HEAD && git push`.

## 7. Build and release v1.0 (Agent, with a yes)

- Before: steps 4 to 6; nothing that changes the game is committed after this.
- Do:

```
git fetch origin
git tag -a v1.0 -m "Busy Cat 1.0" origin/main
git push origin v1.0
git clone --branch v1.0 https://github.com/elenuvarova/c9-busy-cat.git /tmp/busycat-v1
cd /tmp/busycat-v1 && tools/export.sh all
cat build.txt        # the tag's commit, without "-dirty"
gh release create v1.0 build/macos/BusyCat.zip build/windows/BusyCat-windows.zip \
  --title "Busy Cat 1.0" --notes-file docs/release-v1.0.md
```

- Check: `gh release view v1.0` lists two files; download each, unzip, find `NOTICES.txt` inside.
- Undo: `gh release delete v1.0 --cleanup-tag --yes`.

## 8. Try the downloads (Maintainer)

- Do: on a real Mac and, if there is one, a real Windows computer, download from the release page and follow "The first start" in the notes exactly.
- Check: the game opens, both buttons play, there is sound; hold Esc: the menu names the tag's commit.
- Undo: nothing. If it fails, delete the release (step 7) and fix.

## 9. YouTube (Maintainer)

- Before: the video is under 3 minutes, shows the game running, has no third-party music or logos, and was watched to the end.
- Do: studio.youtube.com → Create → Upload videos. Title, description and tags from [devpost.md](devpost.md) "YouTube upload". Audience: "No, it's not made for kids". Visibility: **Public**.
- Check: the link plays, with sound, in a private window.
- Undo: set it to Private, or delete it.

## 10. The Devpost form (Maintainer)

- Before: every link above works. All texts are in [devpost.md](devpost.md); paste from the file on GitHub with the "copy" button of each block.
- Do: cloud9.devpost.com → join if not yet joined → Create project.

| Field (names may differ on the live form) | What to put |
|---|---|
| Project name | "Project name" |
| Elevator pitch / tagline | "Tagline" |
| About the project | "About the project" |
| Built with | "Built with" |
| "Try it out" links | the three links |
| Image gallery | the files of "Gallery", in that order, with captions; a thumbnail (Devpost shows 3:2, the pictures are 16:9, so check the crop) |
| Video demo link | the YouTube address |
| Category | Category 3: Event Mini Game |
| Code repository | `https://github.com/elenuvarova/c9-busy-cat` |
| Did you use JetBrains IDEs with JetBrains Air? | Yes |
| Which JetBrains tools, and what for | "JetBrains tools" |
| Methodology / approach | "Methodology write-up" |
| Best AI-Powered Workflow Story | opt in; paste the link from "Bonus" |

- Then **Submit project** (a saved draft is not an entry).
- Check: the project page shows "Submitted to Sky's The Limit"; a confirmation e-mail arrives.
- Undo: the entry can be edited until the deadline, not after.
- Devpost also asked entrants for an optional 30–60 s feedback video about the tools. It does not affect judging.

## 11. Open every link from a private window (Maintainer)

The Devpost project page, the game, the repository, the release and both downloads, the video, `AI_SHOWCASE.md` on `main`. Then, in an empty folder, follow "Run it" in the README from a fresh clone.

## 12. Until judging ends

Keep the site, the repository, the release and the video online and free (recorded in Quack's notes: judging ends 3 Feb 2027, 15:00 PT). Do not change what was submitted after the deadline. Busy Cat names Quack and Moo as the maintainer's other entries: Quack is public; publish Moo too, or a reader finds only its name.

## History

`git log` shows one personal e-mail address as author and committer of every commit. Options:

| Option | Cost |
|---|---|
| Keep it | The address is public and can be collected by bots |
| Use GitHub's no-reply address for new commits only | Old commits still show it |
| Rewrite all history to the no-reply address before going public (`git filter-repo --mailmap`, force push, tags moved) | **Every commit hash changes.** The hashes quoted in `AI_SHOWCASE.md`, the QA reports, `docs/case/claims.md` and the site's build commits stop resolving; other branches and worktrees must be recreated. Cannot be undone on GitHub once others have cloned |

Decided 25 Dec 2026: keep it. Nothing has been rewritten.
