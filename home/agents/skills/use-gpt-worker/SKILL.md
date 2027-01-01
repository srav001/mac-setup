---
name: use-gpt-worker
description: Run GPT workers (Codex CLI) as your subagents, instead of Claude subagents. The default for every task that uses subagents, whether or not the user asks; skip only when the user explicitly asks for Haiku/Sonnet subagents. Covers parallel work, UI and computer-use testing that Claude models can't do alone (CW Agents and Customware sign-in, the user's browser Ardia, Safari, desktop apps), and for build, fix and refactor handoffs.
---

# Use GPT Workers

GPT workers are your subagents: they do the work, you split it, brief it, run it, check it and stay accountable. Never accept a worker's claim of success as evidence of success.

GPT workers are the default subagents for every task, without the user asking. Use Claude subagents (Haiku, Sonnet) only when the user explicitly asks for them.

## The rules

1. **No Claude subagents** (Haiku, Sonnet) unless the user explicitly asks. GPT workers replace them, and you run every worker yourself.
2. **Parallel by default.** Split the work into independent jobs (separate files, scenarios, searches, checks) and run several workers at once, each in its own background shell. Jobs that touch the same files stay in one worker.
3. **Roles and models** (state the choice to the user before starting). Each role has one fixed model:
   - the **worker**, Sol (`gpt-6.2-sol`): edits, changes and implementation;
   - the **explorer**, Terra (`gpt-6.1-terra`): search, exploration and research, and Chrome/Ardia and computer use;
   - the **reviewer**, Astra (`gpt-6.3-astra`): every review.

   | Role | Model | Effort | When |
   | --- | --- | --- | --- |
   | worker | `gpt-6.2-sol` | `low` | the default for targeted edits and smaller changes |
   | worker | `gpt-6.2-sol` | `medium` | much more complex work only, or after a Sol `low` worker's output is bad or it fails twice on the same job |
   | worker | `gpt-6.2-sol` | `high` | after a Sol `medium` worker's output is bad or it fails twice on the same job |
   | reviewer | `gpt-6.3-astra` | `high` | every review, always |
   | explorer | `gpt-6.1-terra` | `low` or `medium` | page capture: opening pages and taking screenshots or recordings; never above `medium` |
   | explorer | `gpt-6.1-terra` | `high` | the default for search, exploration and research; computer use and browser work, including UI checks: confirming a change landed, emulating a real user, and comparing screenshots whole and part by part |
   | explorer | `gpt-6.1-terra` | `xhigh` | only exploration that must go deep, of code or anything else; after a Terra `high` worker's exploration is bad or it fails twice on the same job |

   The explorer does only those two kinds of work, and only the explorer drives a browser or app; the worker and the reviewer never do.

4. **Tier:** default only. Pass `--fast` (priority tier) only when the user asks.
5. Honor an explicit model or effort request from the user. Never `max` or `ultra` (the scripts reject both).

## Escalating

- **Never change model or effort inside a session** (it burns money). Settings are fixed at `start`.
- On bad output or a second failure on the same job: find why it failed and what to do differently, `stop` the session, then `start` a new one on the next step with those findings in the brief.
- Ladders: for edits and changes, Sol `low` → Sol `medium` → Sol `high`; for page capture, Terra `low` → Terra `medium`; for computer use and UI checks, Terra `high` only; for exploration, Terra `high` → Terra `xhigh`. Start higher when the job is knowingly hard (long multi-step UI flows, flaky or stateful apps), up to the ladder's top step. If the top step also fails, report back instead.

## Computer use and browsers

Workers drive UIs through the Codex Chrome and computer-use plugins, which can do what Claude models can't:

- **Project testing skills** live in `/Users/sravan/.codex/skills/`. For CW Agents, tell the worker to follow `/Users/sravan/.codex/skills/cw-agents-testing/SKILL.md`; it covers sign-in, the browser and console checks.
- **The user's browser (Codex Chrome plugin first).** Drive browser work through the Codex Chrome plugin by default. "Chrome" here means **Ardia**, a Chromium browser with the ChatGPT/Codex extension already installed. Say so in every browser brief: if the worker reports Chrome missing, it should use Ardia (`open -a Ardia <url>`), never install Chrome or launch a Playwright browser.
- **`ardia` CLI as fallback only.** Use the `ardia` CLI only if the Codex Chrome plugin fails more than once or hits a known limitation (for example: file uploads, which need a consent prompt plus "Allow access to file URLs" that worker sessions refuse, or mutating page evaluation since the plugin's eval is read-only). The installed `ardia` command (`~/.local/bin/ardia`, skill `~/.agents/skills/ardia/SKILL.md`; Ardia Settings > Advanced > Command line is on) drives the same signed-in Ardia from the shell: `ardia browse --session <job> open|fill|click|press|wait|screenshot|eval`. `eval` can change the page, so a file upload works by building the file in the page: `new File([text], name, {type})` into a `DataTransfer`, set it on the `input[type=file]` and dispatch `change` (pass long JS with `eval -b <base64>`). `ardia browse upload`, `cookies` and `state` are gated (refused over the real connection). You can run it yourself instead of briefing a worker; a worker brief must name it explicitly. A worker that uses it must be started with `--full-access` (see Ardia CLI sessions below): in the normal sandbox every `ardia browse` command fails writing Ardia's daemon log.
- **All non-browser UI work via computer use.** Use the Codex computer-use plugin for everything outside the browser (native desktop apps, Safari, system dialogs, etc.).

Screenshots:

1. Each worker saves every screenshot into a fresh folder (`<scratchpad>/shots-<job>/`).
2. Page capture alone runs on Terra `low` or `medium`, never higher. UI checks run on Terra `high`: for each screenshot it compares the whole screen against the acceptance criteria, then each part (header, navigation, content, controls, empty and error states) one by one, and reports a pass or fail per part with what it saw.
3. You open the screenshots for the final review, delete the folder afterwards, and say so in the report.

## Tools

Scripts in `scripts/`; full usage in `references/worker-protocol.md`.

- `gpt-session.mjs` — **use for almost every job.** A persistent session you control while it runs: it keeps context, streams every message, and you can `steer`, `interrupt` and follow up.
- `gpt-batch.mjs` (plain `codex exec`) — only for one-off jobs that need no steering or follow-up. Once it starts you can't interact with it.

Rules:

- **Always run workers in background mode** — whether via `gpt-session.mjs` (`send`), `gpt-batch.mjs`, or `codex exec`.
  - **Why:** (1) so you can launch other workers in parallel and keep doing your own work without blocking, and (2) so the user can still talk to you while workers run — to check progress, add work, steer workers, or stop them.
  - **Tool choice (strict):** Before launching any worker, check **all** shell/command tools available to you and **use only the shell tool that natively supports background execution** (e.g., a `background` or `run_in_background` flag) with background mode enabled. **Never** run a worker in a blocking foreground shell when a background-capable shell tool exists — even if the background tool does not auto-notify on exit — and never fake backgrounding with `&` or `nohup` inside a foreground call.
  - **Never `sleep` or poll:** Launch all independent workers first, then keep doing your own work while they run. Never run `sleep`, never wait in a loop, and never poll after starting a worker — both foreground execution and `sleep` defeat background mode by blocking the turn. If you have no other work left, end your turn and wait for the notification (or, if your tool doesn't auto-notify, briefly state the running worker/command ID so the user can check in or talk to you while it runs). Use `tail`/`status` only for a deliberate progress check.
- One session per job. Never split one job across sessions or run two models on one job at once. A failed session is stopped before its replacement starts.
- Always `stop` a session when its job ends or fails; a leaked session is a leaked process tree.

## Prepare each brief

Finish the investigation that makes the job specifiable and decide acceptance criteria first. Then write one self-contained brief file per job in the scratchpad (absolute path) with:

1. exact task and definition of done;
2. repo root, files in scope, non-goals, files not to touch;
3. build/test commands, conventions, `CLAUDE.md`/`AGENTS.md` constraints;
4. original request or symptom, evidence so far, approaches tried and how they failed;
5. current diagnosis, marked as diagnosis, with your uncertainties;
6. how to verify (exact commands, or the UI flow and expected result);
7. for UI work: app URL, testing skill to follow, the screenshot folder, and the Chrome-means-Ardia note.

Don't use this skill when the job is faster to do yourself than to specify, or the scope is still undefined.

## Check the results

1. Read each worker's output and the diff it left (`git status`, `git diff`).
2. Confirm material claims yourself: read the code, run the checks, open the screenshots.
3. Separate verified, plausible-but-unchecked, and wrong/incomplete.
4. Get an Astra review (below).
5. Tell the user what changed, how it was verified, and what remains.

## Astra review

Run it read-only at `high`, in background mode using your background-capable shell tool:

```bash
codex exec -m gpt-6.3-astra -c model_reasoning_effort=high -s read-only "<brief>" < /dev/null
```

Add `-c service_tier=priority` only when the user asks for fast.

The review is three thorough passes. The brief asks for each by name, in this order, with a per-file answer for each; never brief Astra for bugs alone.

1. **Rules.** Check the change against the project's own design and code rules, never against what nearby code does. Name each decision that reads a boolean, `null`, an optional field or a missing record; each lifecycle spread across several fields instead of one explicit state machine; each second way of doing an existing operation; and each write that bypasses the data's owner.
2. **Simplification** (carries the most weight). Read every changed line and reduce it while behaviour and guarantees stay the same:
   - cut unnecessary checks, guards, flags and re-validation of values already guaranteed;
   - cut near-duplicate paths, single-use helpers and wrappers, and anything dead;
   - simplify the logic, especially fixes stacked on earlier fixes across review rounds;
   - replace anything that doesn't use the project's correct patterns.

   Report per file: what was cut or simplified, and lines before and after.
3. **Bugs** a real user could hit in normal use of the product. The brief asks, for each bug, the concrete user steps that reach it.

Scope: non-UI work, the code only. UI work, the code plus part-by-part screenshot comparisons against criteria you write.

**Which findings to act on.**

- **Rules and simplification findings: always apply them**, in every round, round 3 included, once you've confirmed behaviour and guarantees stay the same. They don't depend on a user hitting anything.
- **Bug findings: fix only what a real user could hit in normal use of the product.** Reviewers often report hypothetical issues no user will ever meet: constructed cases (invented layouts, adversarial inputs, unusual timing or race windows), states the product can't reach, and far-off edge cases. Never work on these, even when the reviewer reproduces them: a reproduction shows a finding is possible, not that it matters. Skip very minor ones too. List each skipped finding as not fixed, with the reason. Confirm every bug you accept yourself (with numbers for performance claims). When unsure whether a real user could hit it, ask the user instead of fixing.

**Rounds.** At most 3 review rounds per change in total, follow-up commits included. Stop after round 1 only if it led to no code edits; any edit from round 1 or 2 needs another round on the updated diff, and counts as verified only after a clean follow-up round. In round 3, still apply its rules and simplification findings and verify them with your own review and the checks, without a 4th round. Fix none of round 3's bug findings: stop and report them to the user to decide. Never start a new series.

## Constraints

- Workers never commit, push or touch production. Changes come back in the working tree.
- Never start a second session for a job because the first is slow.
- Never leave contrary evidence or failed approaches out of a brief.
- Permissions are fixed by the scripts: `workspace-write` sandbox with auto-review approvals. Never `danger-full-access` or approvals `never`. `start --full-access` exists only for the T3 Code relay, sign-in sessions and `ardia` CLI sessions.
- **Sign-in sessions (emailed codes, OTPs):** any flow that requests, reads and enters a one-time code runs in its own dedicated session, `gpt-6.1-terra` at `high`, started with `--full-access` (no sandbox, no approvals) so neither the approval reviewer nor the classifier blocks it. That session alone requests the code, reads it from the inbox, types it into the sign-in form, confirms sign-in and hands back. Stop it at once, then run every other worker in the normal mode. It never passes the code to a file, pipe or report. The project testing skill (e.g. `cw-agents-testing`) gives the exact flow.
- **Ardia CLI sessions:** like sign-in sessions, any worker that drives Ardia with the `ardia` CLI (for example when the Chrome plugin is restricted: read-only page eval, refused uploads or permission prompts) runs in its own session started with `--full-access`, because the normal sandbox blocks the CLI's writes outside the workspace. Keep its brief to the browser job, have it use its own `--session <job>` and new tabs, never other sessions' tabs, and stop it as soon as the job ends.
