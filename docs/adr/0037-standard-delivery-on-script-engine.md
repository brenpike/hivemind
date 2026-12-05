# standard-delivery is the second workflow on the script engine

**Status:** accepted, 2026-10-20

## Context

ADR-0035 chose one Claude Workflow script per workflow. ADR-0036 put analysis-only on that engine as slice 1 and deferred the git questions to slice 2. Issue #409 tracks the work. Slice 2 moves the pre-PR part of standard-delivery onto the engine.

Three things in standard-delivery cost the user today. Every planner question ends the run as blocked. Every transition costs an overlord turn, and 52% of overlord tool calls are ledger bookkeeping. Git safety is written in prose. The slice must also avoid a new state machine in prose and side-effect agents that repeat their effects when a run is replayed (ADR-0035 decision 8, spike S5).

This ADR records the slice decisions, the user's three calls, the step invariants, and the results of spikes S11 and S12. It does not restate the rules. Each rule is stated once in its home file, named below as "Text:". Most homes do not exist yet; "Lands in:" names the PR in Landing PRs below that creates each one. This ADR also does not specify the fields, limits or step mechanics of code that does not exist yet. Where it names one, as in the hand-off table, that is an obligation for the landing PR, whose schemas and tests settle it. A review finding on such a detail is recorded as an obligation for that PR, in the hand-off table or under Deferred items, and is tracked under #409. It changes a decision or an invariant here only when it shows that the decision or invariant is wrong.

## Scope

This ADR governs:

- the new engine's standard-delivery workflow, from the request up to and including opening the PR;
- the committed git scripts behind the git skills, which both engines use;
- the interim start of brood children without the Workflow tool (decision 10). Amended 2026-10-24 (slice 4): the interim start has ended, and brood children launch the script engine (see Amendment 2026-10-24: brood children on the script engine (slice 4));
- the removal of Bash from cerebrate (decision 1), which also changes the current engine.

The post-PR watch and pr-feedback-remediation stay on the current engine until slice 3. Amended 2026-11-10 (ADR-0040): the post-PR watch stays the main-session skill on every path; pr-feedback-remediation moves to the script engine at go-live (PR 6); the state machine's post-PR states stay only as the refused-launch fallback until slice 5 (see `docs/adr/0040-post-pr-flow-on-script-engine.md`). Every other ADR keeps the scope ADR-0035 gave it. New permission-engine facts are recorded in ADR-0010 under "## Amendment 2026-10-20: tool grants and prompts for workflow agents"; this ADR uses them and does not repeat them.

## Workflow outline

`hivemind:standard-delivery` runs these steps in code. The order and the routes between steps are code, the step invariants below hold at every step boundary, and each step's rules live in the homes the decisions name.

1. Facts: a runner runs the facts script, which reports the branch as it is so that the planner can plan what is left: branch state against a freshly fetched trunk, the branch's history against trunk, the branch's PR, and the text of any issue or PR the request names. Contract: `plugin/references/facts-schema.json` and the facts script's tests (PR2), which cover the "Facts to plan" row of the hand-off table below.
2. Plan: cerebrate returns a plan checked against a schema. Its questions and the plan acceptance go through `decide()` or the pause contract.
3. Branch: a runner creates or confirms the working branch.
4. Waves: code computes each ready wave and runs the workers in parallel.
5. Version bump: a runner runs the bump-type engine, and a drone makes the edit. Amended 2026-10-29 (issue 457): this step is gone. A plan step sets the version files, and the validate step checks them (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
6. Validate: a drone runs the project's validation commands, with bounded fix rounds.
7. Local review: `hivemind:local-reviewer` runs, and a code table routes its exit reasons.
8. PR: a runner pushes through `push-branch.sh` and opens the PR or reuses an open one.
9. The overlord relays the message, applies the ADR-0029 watch rule, and hands the watch to pr-feedback-remediation on the current engine.

A workflow script cannot run a shell, so it sees only what agents report. The hard stops sit in the committed scripts, and the workflow reads their routing lines from a schema field and blocks when a line is missing or malformed. Amended 2026-10-30 (issue 447): only routing lines are read, the first line of each key the script's spec names, and every other line of the relay is ignored (see Amendment 2026-10-30: a relay is read for its routing lines only (issue 447)).

## Step invariants

Five review findings on PR #419 had one root: a decision or step was written in prose without checking it against what its consumer requires, and each fix added one more field or action for the next review to probe (see References). Patching each one leaves the next one open, so the class is closed at the step boundary instead. Invariants 1 to 3 cover the tree, the commit and the facts a step hands on, invariant 4 covers what every payload says about itself, and field-level detail is left to the landing PRs (see Context). These invariants hold at every boundary, each is stated only here, and the decisions cite them by number.

1. **Clean tree at every step boundary.** Every step that can change files ends with the commit script (decision 12), whatever the step returned, so the next step starts on a clean tree at a known commit. A run starts only on a clean tree: dirty paths in the facts stop the run before planning, and the run never commits, stashes or discards an edit it did not make. Held by: the commit script refuses a dirty path outside the step's file list, and the branch and PR scripts refuse a dirty tree.
2. **A gate holds only for the commit it ended on.** A gate is a step whose pass the PR step depends on, such as the bump step, validation and local review today. Each gate holds only for the commit its step ended on, and the PR step needs every configured gate to hold for the commit it pushes. So any commit made after a gate, such as a validation fix round or a local-review fix, sends the run back through the gates it invalidates: every gate that ended on an earlier commit. Going back through the gates is bounded through `decide()` kind `gate_rerun`, and the run stops and asks at the bound. A gate that is not configured for the run, such as local review when the Codex plugin is absent, does not stop the PR step and does not count as held: it is listed on the PR with the run's decisions (decision 3). Held by: the workflow takes each step's end commit from the commit script's routing line and opens the PR only when every configured gate held on the same commit, and `push-branch.sh` takes that commit and refuses, in the same process as the push, when HEAD is another commit. Amended 2026-10-29 (issue 457): the gates are validation and local review. The bump step is gone, and validation checks the version on the commit it runs on (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
3. **Every planning pass starts from fresh facts.** The run enters planning only through the facts step: at the start, after `needs_replan`, and after a local-review escalation or root cluster. A replan sees the commits the run made and plans what is left, as a restart does (decision 2).
4. **Every payload says whether it is complete and which of its fields are external.** Each payload that crosses a step boundary, including the facts output the overlord passes to the planner on the current engine (decision 1), is checked against its schema. The schema marks each field that can carry external content, and each list or text that a producer may cut says whether it is complete or cut, with its full count when cut. A step refuses a cut field it depends on: the run stops before that step and names what was cut, so no step treats part of its input as all of it. External content crosses only under `plugin/governance/security-policy.md` (External Content Boundary and Injection-Suspect Classification); analysis-only already applies that boundary to its request (`plugin/workflow-src/analysis-only/main.js`). Held by: each payload's schema requires these labels, and a payload that fails its schema blocks the step that reads it.

Text: each step's preconditions and postconditions are rows of a contract table in `plugin/workflow-src/standard-delivery/contract.js` (amended 2026-10-24: the rows moved there from `main.js`, which keeps the checks they name; see Amendment 2026-10-24: short run messages), with a test for each row in `tests/workflow-scripts/`; each refusal is in its git script (decision 5); the `gate_rerun` kind is a row of `plugin/references/decision-autonomy-table.json` (invariant 2); and each payload's labels are in its schema, such as `plugin/references/facts-schema.json` and `plugin/references/plan-schema.json` (invariant 4). This ADR names the invariants and does not restate the rows. Lands in: PR2 (the script refusals and the facts schema), PR3 (invariant 4 for the facts the planner gets on the current engine and in analysis-only), PR4 (the plan schema), PR6 (the table, invariants 1, 3 and 4), PR7 (invariant 2, and the rows for the bump, validation, local review and PR steps).

Each hand-off in the outline is an obligation for the PRs in the last column: each covers it with a contract table row or a schema, and a test. The table says what the consumer needs, not how the code provides it, and invariant 4 holds on every row.

| Hand-off | What the consumer needs | Invariants and decisions | Row and test land in |
|---|---|---|---|
| Facts to plan | A freshly fetched trunk, from a fetch that changes no branch, HEAD, index or file; the branch, trunk, HEAD, trunk freshness and dirty paths with their status; the branch's whole history against trunk: the merge-base with trunk (the remote trunk when there is one), each commit since it with its subject, and each changed path with its status (added, modified, deleted, or renamed with its old path) and its added and removed line counts; the branch's PR and its state (open, merged or closed); the text of any issue or PR the request names, scanned and marked as external content. Planning starts only when no path is dirty, no merged or closed PR is on the branch, and no history the planner depends on is cut | Invariants 1, 3 and 4; decisions 1 and 2 | PR2 (facts schema and script tests), PR3 (current engine and analysis-only), PR6 |
| Plan to branch | create-working-branch's inputs: the base, the plan's branch name and work classification, and trunk freshness that is fresh or decided; a clean tree | Invariant 1; decision 14; `decide()` kind `trunk_stale` before the branch step | PR4 (plan schema), PR6 |
| A wave to its commit | Dirty paths only inside the wave's declared files | Invariant 1; decision 12 | PR6 |
| A wave to planning (`needs_replan`) | The wave's edits committed; current facts | Invariants 1 and 3 | PR6 |
| Commits to bump-type | Every change committed, each commit typed from the plan's classification and breaking flag; the plan's answers to the two judgments in `plugin/governance/versioning.md` ("## Bump Type Determination"). Amended 2026-10-29 (issue 457): the consumer is the version check of the validate step, which also gets the plan's version files and the facts step's `trunk_commit` | Invariant 1; decision 14 | PR4 (plan schema), PR7 |
| Bump to validation | The bump edit committed; a bump step that runs again changes nothing. Amended 2026-10-29 (issue 457): there is no bump step. A plan step sets the version files and its wave commits them. Validation checks them read-only, a version already at its target passes, and a fix round corrects a mismatch | Invariants 1 and 2; decision 26 | PR7 |
| Validation fix rounds to the PR | Each round committed, and every configured gate held on the pushed commit | Invariants 1 and 2; decision 16 | PR2 (`push-branch.sh` expected commit), PR7 |
| Local review to the PR | Every configured gate held on the pushed commit, which includes the reviewer's fix commits; no edits left behind | Invariants 1 and 2; decision 17 | PR7 |
| Local review to planning | Current facts | Invariant 3 | PR7 |
| PR to the watch | The PR, a clean tree on its branch, and every decision the run took and every gate not configured for the run shown on the PR | Invariants 1 and 2; decision 3 | PR7, PR8 |

## Decision

Decisions 1 to 3 are the user's calls. Decisions 4 to 23 are journal items J1 to J20 of the slice plan. Decisions 24 and 25 come from the S11 surprises. Decision 26 and the step invariants come from the review of PR #419.

1. **The planner has no shell (call 1, option A).** Decided: cerebrate's `tools:` drops Bash and every `Bash(...)` entry. A facts step gives the planner what the shell gave it: branch state, the branch's history against trunk, and the text of any issue or PR the request names (outline step 1). That text is external content and reaches the planner only as invariant 4 allows. The planner reads files with Read and searches with Glob and Grep. It loses git research beyond the facts, such as `git blame`, the log of one path, and a file at an older revision. standard-delivery runs that step anyway. analysis-only gains a facts step. On the current engine, the overlord runs the facts skill and passes its output to the planner when it delegates, under invariant 4. Reason: the cerebrate tool-list finding below. Read-only becomes true by construction instead of by prompt, Glob and Grep come back (S11-c), and planner prompts drop to near zero. S11 surprise 3 backs it: any agent with Bash loses Glob and Grep. Text: `plugin/agents/cerebrate.md` (frontmatter, and the line that prefers Read, Glob and Grep), the CLAUDE.md line on read-only enforcement, a pin in `tests/policy/` that replaces the overclaimed rule in `safety-planner-no-write.json`, the new facts skill and `plugin/references/facts-schema.json`, `plugin/workflow-src/analysis-only/main.js`, `plugin/agents/overlord.md`. Lands in: PR2 (facts skill, script and schema), PR3 (the rest).
2. **No run record for standard-delivery (call 2, option A).** Decided: git and GitHub are the record: the working branch, its commits (decision 12), and the PR. A new session restarts the request. The planner plans what is left on the branch from the facts step's branch history (outline step 1) and the current files, which it reads with Read, and each git step checks for its own earlier effect (decision 5). When that history is complete, it gives the planner all a restart needs: the commits show which waves landed, the changed paths show what the branch did, including deletions and renames that Read cannot show, and the branch's PR shows whether the PR step ran. Dirty paths stop the run before planning (invariant 1), so edits cut off before their commit wait for the user, and a merged or closed PR on the branch stops the run too, as does a cut history (invariant 4). A replan inside a run reads the facts the same way (invariant 3). The facts carry no file contents from trunk, because what is left is judged against the files as they are now. A request that needs a file's trunk side, such as undoing part of the branch, becomes a plan step, and the worker reads that side with its own shell. The history comes from the branch the checkout is on. After step 3 that is the working branch, so a new session in the same checkout sees it; a session started on trunk sees no history and plans the whole request. A run that starts on a branch other than trunk delivers on that branch: the plan must name it, and the planner asks when the branch's history does not fit the request. This matches analysis-only (ADR-0036 decision 10). Reason: a second record duplicates durable state and can go stale; 35 of 37 fallback runs were on old definitions. Spike S9 is not needed. Text: `plugin/workflow-src/standard-delivery/main.js`. Lands in: PR6.
3. **Trust the planner's gate flags and show every taken decision (call 3, option A).** Decided: `decide()` keeps trusting the planner's irreversible, architectural and safety flags, as in slice 1, and a plan runs with no review stop. Every decision a run takes for the user is listed in the final message and in the PR body, or in a PR comment when the run reuses an open PR. One stop is added: the plan schema requires each step to declare any effect outside the repo, such as a deploy, a publish, a migration or other write to shared data, or a write to an outside service over the network. A plan that declares an irreversible one goes to the user before the first wave, through `decide()` kind `external_effect`, which asks at every level. A declared reversible effect is listed with the run's decisions. Reason: an effect inside the repo stays on the branch until the user merges, and the merge is the one irreversible step for it. The PR body puts every taken decision in front of the user at that step, and a branch change undoes one. An effect outside the repo happens during the waves, before the PR exists, so the PR comes too late for it, and a branch change cannot undo an irreversible one. A review stop on every plan would add stops the user does not want: in the usage research, 175 of 483 user prompts were approvals or continuations, and their root cause was planner questions that ended the run, not a missing plan review (`docs/research/2026-10-hivemind-usage-analysis.md`). An effect outside the repo that the plan does not declare is a recorded residual. Text: `plugin/workflow-src/lib/decide.js` (unchanged), the `external_effect` entry of `plugin/references/decision-autonomy-table.json`, the declaration in `plugin/references/plan-schema.json` and in the `plan:` block in `plugin/agents/cerebrate.md`, the stop before the first wave in `plugin/workflow-src/standard-delivery/main.js`, `plugin/workflow-src/lib/result.js`, the PR step in `plugin/workflow-src/standard-delivery/`, the open-plan-pr script under `plugin/skills/open-plan-pr/`. Lands in: PR4 (the plan schema), PR6 (cerebrate's plan block, the `external_effect` entry and the stop before the first wave), PR7 (the rest).
4. **Scope (J1).** Decided: the pre-PR part of delivery goes on the engine. When the result names a PR, the overlord applies the ADR-0029 watch rule and runs pr-feedback-remediation (intake `watch`) on the current engine. Reason: the watch stays in the main session (ADR-0035 decision 10), and post-PR remediation is already tested there. Post-PR on the engine moves to slice 3 with reviewer briefs. Text: `plugin/agents/overlord.md` (`## Engine`). Lands in: PR8. Amended 2026-10-25 (issue 453): the watch stays on the current engine, and it now pauses on questions. A GitHub reviewer question or high-severity rejection, and a remediation planner's open questions, go to the `question` user gate, and the answer goes back to the state that asked, in the same run (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
5. **Git side effects only through committed scripts (J2).** Decided: branch, commit, push and PR open run only through committed scripts behind the plugin skills. The scripts hold the hard stops and the checks for earlier effects: an existing branch is confirmed, nothing to commit means already done, an open PR is reused, a repeated push is harmless. The skills keep their contracts and routing lines, so the current engine uses the same scripts. Each script that writes also checks the tree it needs (invariant 1). Reason: ADR-0035 decision 8 and ADR-0036's deferred item "git hard stops as code". Text: scripts under `plugin/skills/create-working-branch/`, `plugin/skills/molt/` and `plugin/skills/open-plan-pr/`, plus `plugin/skills/push-branch/scripts/push-branch.sh`; shell tests; the `tools/validate.sh` mapping. Lands in: PR2.
6. **No seeded deny or ask rule for raw git push (J3).** Decided: the seed template gets no rule that tries to stop `git push` to trunk. Reason: Bash rules match the command as written, so `git -C . push` gets past them, and such a rule is a deny-list. S12 confirmed that nothing in the harness stops it: the auto-mode classifier accepted a raw `git push origin HEAD:main` from a workflow agent, and the push landed. Trunk safety lives in `push-branch.sh`, and server-side branch protection closes the gap. See Recorded residuals. Text: `plugin/skills/push-branch/scripts/push-branch.sh`. Lands in: no change; the script already refuses trunk.
7. **No committed allow rules for git writes (J4).** Decided: the git scripts run under each skill's own `allowed-tools` grant, which names the exact plugin path. Wildcard script-path rules are rejected. This replaces the project allow rules for exact commands in ADR-0035 decision 7. Reason: S11-a passed, so the primary branch holds: the script ran with no prompt in manual mode, and S12 shows the same grant path in auto mode. A wildcard rule would run a file planted at a matching path without a prompt. Each Skill call from a workflow agent still prompts once in manual mode unless a `Skill(...)` rule covers it (S11-a, S11-f); see Deferred items. Text: the `allowed-tools` frontmatter of the git skills. Lands in: PR2. Amended 2026-10-29 (issue 467): on the script engine the runners are `hivemind:synapse`, which has no Skill tool, so no skill grant reaches them, and a preloaded skill's grant applies to nothing (ADR-0010, Amendment 2026-10-29, U4). A plugin PreToolUse hook allows synapse the five runner commands in their exact form under `CLAUDE_PLUGIN_ROOT`, with no prompt in manual or in auto mode. For every agent it denies any other form of a Bash command that names one of those scripts. Wildcard rules stay rejected: the hook matches the exact script path and a fixed value class per flag, not a pattern. The skill grants stay for every other caller, the current engine included (see Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)).
8. **Resume by name, no seeded `Workflow(...)` rule (J5).** Decided: the overlord resumes a paused run with `Workflow({name, resumeFromRunId, args})`, never with `scriptPath`. The harness's "don't ask again" is the user's per-project opt-in, and the seed template adds no `Workflow(...)` rule. Reason: S11-e. A resume by name served earlier agents from cache and raised no prompt once "don't ask again" had written `Workflow(<name>)` to the project's `.claude/settings.local.json`. Left alone, the model resumed by `scriptPath` on its persisted copy, which prompts every time and is not covered by that rule (S11 surprise 2). See Recorded residuals. Text: `plugin/agents/overlord.md` (`## Engine`). Lands in: PR5.
9. **Seed-template additions (J6).** Decided: the seed template gains three rules, and nothing else: `Skill(hivemind:route-workflow)`, `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)`. A fourth rule, `Read(~/.claude/plugins/cache/brenpike/hivemind/**)`, waits for the check below. Amended 2026-10-23 (issue 428): the seed template keeps its three rules and gets no Read rule. The Read rule moves into skill `allowed-tools` as the entry `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` (see Amendment 2026-10-23: skill allowed-tools file grants). None of these rules names a machine or a plugin version, so each is the same correct text for every teammate and every release in the committed `.claude/settings.json`, and the merge, which never removes an entry, has nothing stale to leave behind. A permission rule expands no `${...}` variable (ADR-0010's 2026-08-25 amendment), so no rule can follow `${CLAUDE_PLUGIN_ROOT}`. The Read rule instead uses the documented home-relative `~/` anchor and the documented cache layout: a marketplace install sits at `~/.claude/plugins/cache/<marketplace>/<plugin>/<version>/`, and `${CLAUDE_PLUGIN_ROOT}` points at it. The rule covers every installed version of this repository's marketplace entry (`brenpike`, `hivemind`). A plugin loaded from anywhere else matches no rule and keeps today's Read prompt; see Recorded residuals. Runners do not depend on the Read rule: the script gives them their task, the Skill tool gives them their skill text, and the haiku drone in S11-g read no governance doc. The planner, the workers and the reviewer do, because their agent files load governance docs by path. The two Edit rules are inputs-file rules, like the six the template already has. The molt and open-plan-pr scripts take free text, such as a commit message or a PR body, from a file under `.hivemind/` that the model writes with the Write tool, so no free text goes into a shell command. The skill text fixes each file's path, and the rule only stops the Write prompt for it. Reason: S11-f showed the Skill rule stops the main-session Skill prompt, and the same rule form stops workflow-agent Skill prompts. S11-d showed a Read allow rule for a plugin folder stops a workflow agent's Read prompts for plugin files while other Reads outside the repo still prompt. S11-d tested absolute `//` rules in the gitignored `.claude/settings.local.json` with plugins loaded by `--plugin-dir` (see Spike limits). So the `~/` rule must first be checked from the committed `.claude/settings.json` against a marketplace install, with the result recorded in ADR-0010. PR5 did not run that check: it needs a manual-mode session with a user present to answer the prompts. The PR8 live smoke ran it, and the result was inconclusive (see PR8 live smoke). The sessions loaded the plugin from a checkout, not from the cache, so no Read matched the rule. And route-workflow's bare `Read` entry in `allowed-tools` approved every Read of the workflow agents launched in the same turn, so no Read could prompt either way. The check moves to https://github.com/brenpike/hivemind/issues/428 (see Deferred items), and the template gets no Read rule. It gets the rule only if a later check passes, because the merge never removes an entry, so a seeded rule can never be withdrawn. Amended 2026-10-23: no later check adds it; the skill entry takes its place. The PR8 smoke also showed that a skill's `allowed-tools` entry `Edit(<glob>)` approves a Write to a matching path while the skill is active, in the main session and in a workflow agent. So molt and open-plan-pr now carry `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)` in their own `allowed-tools`, and a consumer that has not run seed-hive again no longer needs the seeded rules for those Writes. The seeded rules stay, since the merge never removes an entry. Text: `plugin/skills/seed-hive/`, `plugin/skills/_shared/settings-merge.sh`, the `allowed-tools` frontmatter of `plugin/skills/molt/SKILL.md` and `plugin/skills/open-plan-pr/SKILL.md`, the `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` entry in the `allowed-tools` frontmatter of the non-executor skills under `plugin/skills/`, and CHECK 16 in `tools/policy_check.sh`, which ties that entry's marketplace and entry names to `.claude-plugin/marketplace.json`. Amended 2026-10-23: the skill frontmatter and CHECK 16 join the list, and CHECK 16 replaces the planned check in `tools/test_seed_hive.sh`. Lands in: PR2b (the two Edit rules), PR5 (the Skill rule), PR8 (the Read rule check, inconclusive, and the two skill `Edit(...)` entries, 78119e1). The Read rule and its test wait for issue 428. Amended 2026-10-23: the skill entry and CHECK 16 land with issue 428, and no seed rule lands.
10. **Brood children stay on the current engine until slice 4 (J7).** Decided: spawn-brood starts children with `--disallowedTools Workflow`, so the hatchery's started-evidence keeps working. This supersedes the brood clause of ADR-0036 decision 2 until slice 4. Reason: S11-h showed the Workflow tool is absent from such a session and the overlord falls back in one line and runs the state machine to `complete`. Text: `plugin/skills/spawn-brood/scripts/spawn-brood.sh`. Lands in: PR8. Amended 2026-10-24 (slice 4): this decision has ended. spawn-brood no longer passes `--disallowedTools Workflow`, children launch the script, and started-evidence also counts a gather-facts output file, so the hatchery sees script children start (see Amendment 2026-10-24: brood children on the script engine (slice 4)).
11. **Runners are `hivemind:drone` on haiku, invoking the skill (J8).** Decided: every runner is a haiku `hivemind:drone` that invokes the skill for its step. The six-agent roster stays. Reason: S11-g. Both the drone and an untyped haiku agent were correct 3 of 3. The drone used about 28% fewer tokens (76k against 106k) and took about 1.6 s longer (8.2 s against 6.6 s). The haiku drone read none of the governance docs its body says to load; see Risks. Text: `plugin/workflow-src/standard-delivery/main.js`, `plugin/agents/drone.md` (the git-script task exception). Lands in: PR6. Amended 2026-10-29 (issue 467): the facts, branch, commit and pull request runners are a haiku `hivemind:synapse`. Its only tools are Bash and Write, it loads no skill and no governance doc, and it runs the one command its prompt names. Its first request is about 3.8k input tokens, against about 26k for the drone (ADR-0010, Amendment 2026-10-29, U6). The roster has seven agents. The scan, validation and fix rounds stay drones, and the drone's git-script task exception is removed. Text: `plugin/agents/synapse.md`, `plugin/workflow-src/standard-delivery/relay.js` and `pr.js`, `plugin/workflow-src/lib/facts.js` (see Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)).
12. **One commit script closes every step that can change files (J9).** Decided: the commit script runs at the end of each wave, waves of one included and whatever the workers returned, and at the end of the bump step, each validation run or fix round, and local review. It commits exactly the step's file list and refuses any other dirty path. The list is the plan's file scopes for a wave, the artifact files for the bump, and the files a fix round reports. It is empty after a validation run and after local review, whose fixes the reviewer commits itself through the same script. With nothing to commit it changes nothing. Either way it reports the commit the step ended on (invariant 2). Every commit it makes takes its type from the plan (decision 14). Parallel workers never commit, and a wave that ends blocked is committed before the run stops. Reason: one code path, and invariant 1 then holds by code. Text: the commit script behind `plugin/skills/molt/`, `plugin/workflow-src/standard-delivery/main.js`. Lands in: PR2 (script), PR6 (waves), PR7 (bump, validation, local review). Amended 2026-10-29 (issue 457): there is no bump step and no bump commit. The wave of the plan step that sets the version files commits them, and a version fix is a validation fix round, committed with the files it reports (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
13. **Waves are a pure function that mirrors next-wave (J10).** Decided: code computes each ready wave from dependencies and file scopes, with parity tests against the next-wave fixtures. Reason: one rule set for both engines, tested. Text: `plugin/workflow-src/lib/waves.js`; tests: `tests/workflow-scripts/`. Lands in: PR4.
14. **The plan is checked against a schema (J11).** Decided: the planner's plan is validated against a schema. Delivery is single or multi only, and both run as one branch and one PR, as in the current engine graph. Brood stays out until slice 4. The plan also carries every input that a later step needs and that takes judgment, such as the working branch (decision 2) and the work classification; the "Plan to branch" and "Commits to bump-type" rows of the hand-off table list them. Reason: runners do not read governance (see Risks), so no runner judges an input. Text: `plugin/references/plan-schema.json`, the `plan:` block in `plugin/agents/cerebrate.md`. Lands in: PR4 (schema), PR6 (cerebrate's plan block). Amended 2026-10-24 (slice 4): each brood child now runs this workflow as a single or multi delivery in its own worktree, and its planner names the working branch, because the worktree boots on a detached HEAD at the base. The plan schema still has no brood delivery: splitting a request into strains stays with hatchery-dispatch on the state machine, as slice 5 scope (see Amendment 2026-10-24: brood children on the script engine (slice 4)).
15. **Taken decisions are shown (J12).** Decided: decisions taken for the user go in the final message and, under decision 3, in the PR body. Text: as decision 3. Lands in: PR7.
16. **Validation is a drone step with bounded fix rounds (J13).** Decided: a drone runs the project's documented validation commands. Failures get a bounded number of fix rounds through `decide()` kind `validation_remediation`, then the run asks. Each fix round ends with the commit script and sends the run back through the gates it invalidates (invariants 1 and 2). Text: `plugin/workflow-src/standard-delivery/main.js`, `plugin/references/decision-autonomy-table.json`. Lands in: PR7.
17. **Local review runs inside the workflow (J14).** Decided: escalation and root-cluster go back to planning through the facts step (invariant 3). A remediation plan always asks, as the table says. user-input-required and high-severity-rejection ask in plain words until slice 3. The reviewer's fix commits send the run back through the gates they invalidate, and a later commit, such as a validation fix round, sends it back through local review as well (invariant 2). Text: the local-review table in `plugin/workflow-src/standard-delivery/`. Lands in: PR7. Amended 2026-10-25 (issue 453): user-input-required and high-severity-rejection no longer end the run. They pause it, and the reply reruns local review on the same commit with `user_answer` and the reviewer's fix ledger. A rejection the user keeps is recorded at its source by the local reviewer, which commits the record and goes on. A surfaced escalation or root-cluster ask pauses too, and its reply starts a new planning pass (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)). Amended 2026-10-25 (issues 441, 445 and 452): a remediation plan no longer always asks. It asks only when the plan's `remediation_gate` trips the Promotion Gate through its `promotion_gate` (irreversible, architectural or safety-relevant, as in a decision brief's gate), or marks it adding more surface than it removes, or following a fix on the same surface that did not close its class. Any other remediation plan is decided for the user and listed in the final message and the PR body. The rule's one home is `plugin/governance/decision-autonomy.md` (Promotion Gate). A local review question shows only short fields the reviewer writes for the user (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)). Amended 2026-10-28 (issue 460): user-input-required and high-severity-rejection pause with the reviewer's own question and options, and no menu that asks whether to answer the finding or stop wraps it (see Amendment 2026-10-28: one message shape (issue 460)). Amended 2026-10-29 (issue 462): a local review call is no longer always asked. The run takes an agreed call that is reversible and not architectural at the high and balanced levels, lists it in the final message and the PR body, and reruns local review with the call as its answer, which the reviewer records at its source naming the run. Every other review call still pauses, per `plugin/governance/decision-autonomy.md` (`### Review Calls`) (see Amendment 2026-10-29: agreed review calls are taken (issue 462)).
18. **Draft marker and approval limits in the build (J15, amended in PR8).** Decided: the build skips a workflow marked as a draft, and tests build it in memory, so delivery lands in pieces without going live. Amended in PR8: the build also keeps every built script approvable at the Workflow approval prompt. It strips comments, writes each data constant as indented JSON, and fails when a script is over 190,000 characters or breaks one of the approval-preview rules recorded in ADR-0010's amendment 2026-10-22. Reason: in manual mode, Claude Code 2.1.308 offers only No at the approval prompt for a script over 200,000 characters, or for one whose preview would be cut, and the first build of `standard-delivery.js` was 237,625 characters (see PR8 live smoke). The 190,000 budget leaves room below that limit for later growth. Text: `tools/build_workflows.mjs` (its header names each limit), `tests/workflow-scripts/build.test.mjs`. Lands in: PR4 (the draft marker), PR8 (the size and preview checks, 844745a and 11a21cc). Amended 2026-10-25 (issues 441, 445 and 452): the build now writes each data constant as JSON with one key or element per line and no indent. The data is unchanged. This frees about 2,800 characters per script, after the bounded-fields fix took `standard-delivery.js` over its 190,000 character budget (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)). Amended 2026-10-26 (issue 459): the data in each constant is no longer the whole file. The build cuts each one to the fields a script reads before it writes it in the same one-per-line form: `AUTONOMY_TABLE` keeps only what `projectAutonomyTable` returns, and `BRIEF_SCHEMA` and `PLAN_SCHEMA` keep `$schema` and every validation keyword, with no title and no description except the repository path mark. The build also compacts the code of each library, module and `main.js`. The 190,000 budget is unchanged (see Amendment 2026-10-26: the delivery engine shrinks and splits into modules (issue 459)).
19. **No new opt-in for go-live (J16).** Decided: the workflow approval prompt is the opt-in and a `permissions.deny` rule is the opt-out, as in slice 1. A No at the approval prompt interrupts the turn: nothing runs and nothing falls back, because the harness ends the turn and the overlord gets no turn to fall back in. A `Workflow(hivemind:<id>)` entry in `permissions.deny` refuses the launch with no prompt, and the overlord falls back to the state machine in one line (PR8 live smoke: PASS). In manual mode, a script is approvable only while it stays within the approval-preview rules, which the build enforces (decision 18). In auto mode the classifier decides the launch and no approval prompt is shown. Text: `plugin/agents/overlord.md` (`## Engine`). Lands in: PR8. Superseded in part 2026-11-03 by ADR-0039 decision 3: a refused `standard-delivery` launch falls back to Instinct, not to the state machine.
20. **Spikes run and skipped (J17).** Decided: S11 and S12 ran (see Spike results). S9 is not needed under decision 2, S6 is not needed while the watch stays in the main session, and S8 belongs to slice 4. Text: this ADR. Lands in: PR1. Amended 2026-10-24 (slice 4): S8 is not needed, because brood children stay separate sessions in their own worktrees (ADR-0007) (see Amendment 2026-10-24: brood children on the script engine (slice 4)).
21. **smoke-603 low items (J18).** Decided: N1 (open questions recorded as complete on the state machine) is a recorded residual. N2 (the routing YAML printed to chat) is fixed. The PR8 live smoke confirmed it on the script path: no session printed the routing outcome. On the state-machine path, one session printed a routing line once, a recorded residual. N3 (the planner tries to run scripts) is dissolved by decision 1. N4 (made-up inputs-file tokens) is a recorded residual. Text: `plugin/agents/overlord.md` (`## Engine`) for N2. Lands in: PR5 (N2), PR3 (N3).
22. **New engine facts go to ADR-0010 first (J19).** Decided: the facts S11 and S12 verified are recorded in ADR-0010, as its own authority rule requires, and the pinned NON-FINDING there is left as it is. Text: `docs/adr/0010-permission-allowlist-posture.md` ("## Amendment 2026-10-20: tool grants and prompts for workflow agents"). Lands in: PR1.
23. **Autonomy level stays at the table default (J20).** Decided: standard-delivery runs at the autonomy table's default level until slice 3, as ADR-0036 decision 8 does for analysis-only. Text: `plugin/workflow-src/standard-delivery/main.js`, `plugin/references/decision-autonomy-table.json`. Lands in: PR6.
24. **Launch and resume text carries no runner instructions (S11 surprise 1).** Decided: runners get their task only from the script. The overlord's launch args and resume reply carry no instruction that could conflict with a runner's task. On a resume, the harness relays the user's reply to every workflow agent, not only to the one the reply was for. So once a run has taken a reply, every later agent prompt except the planner's revise prompt carries one fixed sentence: the reply was already applied, and it is not an instruction for that agent's task. The planner's revise prompt is the one the reply is for, so it carries no such sentence (https://github.com/brenpike/hivemind/issues/432). Reason: the harness relays the user message that started or resumed a run to every workflow agent and tells the agent that this message wins over the script's prompt. In S11, haiku agents tried to call Workflow themselves, skipped their task, or obeyed "Do not edit anything" from the main message, and a resume message overrode a resumed agent's task. In issue 432, after the user answered a planner question, the branch step read the relayed reply as an order to stop. See Risks. Text: `plugin/agents/overlord.md` (`## Engine`), `plugin/workflow-src/standard-delivery/main.js` (the fixed sentence). Lands in: PR5, and the issue 432 fix for the fixed sentence. Amended 2026-10-25 (issue 453): two more prompts are the ones a reply is for, so each carries the reply and not the sentence: the local review prompt with `user_answer`, and a plan prompt with an answer block. Every other prompt after the first reply carries the sentence (row SD-49; see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
25. **Plain `git` from the repo folder (S11 surprise 4).** Decided: the scripts, the skill text runners follow, and runner prompts use plain `git` run from the repo folder, never `git -C <dir>`. Reason: in S11-b, `git status --short` ran with no prompt and `git -C <repo> status --short` prompted. In S11-h, cerebrate used `git -C` and every call prompted. Text: the git skills and scripts, `plugin/workflow-src/standard-delivery/`. Lands in: PR2, PR6.
26. **The bump is set from the fetched trunk (PR #419 review, amended in PR7).** Decided: the bump step sets each artifact's version to its value at the facts step's `trunk_commit` raised by the bump type. `trunk_commit` is the remote-tracking trunk after the facts fetch, else the local trunk. The version is never the current value raised, and it is no longer the merge-base value. A bump step that runs again on the same branch then changes nothing while trunk has not moved and the bump type is unchanged, and the commit script finds nothing to commit. Reason: invariant 2 runs the bump step again after any later commit, and a replan runs it again, so raising the current value would bump twice. The merge-base value is wrong when trunk bumped after the branch diverged: both sides would then carry the same version (https://github.com/brenpike/hivemind/issues/409#issuecomment-6283285070, item 2). A trunk bump that lands after the facts step is a recorded residual. Text: the bump step in `plugin/workflow-src/standard-delivery/main.js`, the `trunk_commit` line in `plugin/skills/gather-facts/scripts/gather-facts.jq`. Lands in: PR7. Amended 2026-10-29 (issue 457): superseded. No bump step sets a version. A plan step sets each version file beside the change log, and the validate drone checks it with a read-only `hivemind:bump-type --version-file` run against its value at the same `trunk_commit` raised by the bump type. A version already at its target passes, so a check that runs again after a replan or a head move changes nothing. A mismatch is fixed in place by a fix round (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).

## Cerebrate tool-list finding

At runtime cerebrate has Read, WebSearch, WebFetch and Bash, and nothing else that matters here. Glob, Grep, LSP and the claude-mem tools are missing, and Bash is the whole tool.

Evidence:

- **Tool list.** Claude Code 2.1.304, cerebrate spawned through the Agent tool outside a workflow: Read, WebSearch, WebFetch, Bash and SubagentHandback. Spike S3 (2.1.302, a workflow agent) showed the same set plus StructuredOutput and advisor, so the finding is not specific to workflows.
- **Glob and Grep.** The tools reference (code.claude.com/docs/en/tools-reference, "Glob tool behavior") says that on macOS, Linux and WSL they are left out of the default tool set, and a subagent gets them back only when its `tools:` lists them and leaves out Bash. cerebrate's 28 `Bash(git ...)` and `Bash(gh ...)` entries count as Bash. S11-c and S11 surprise 3 confirm it.
- **LSP** stays inactive until a code-intelligence plugin is installed. The **claude-mem tools** are inherited MCP tools and are absent when claude-mem is not connected.
- **Bash is not scoped.** The sub-agents docs define no `Bash(...)` specifier for `tools:`. In smoke-414, smoke-602 and smoke-603, planner commands outside the patterns reached a normal permission prompt, not a refusal. S11-b confirmed it: an agent with `tools: Read, Bash(git status *)` had the whole Bash tool, and `touch` prompted.

What follows: the planner was read-only only because its prompt said so. The CLAUDE.md line "Read-only enforcement on cerebrate is done by restricting `tools:` list" is false as written. `tests/policy/safety-planner-no-write.json` pins only that Write and Edit are absent, so its rule "Planner cannot write files" claims more than it checks. cerebrate's line that prefers Read, Glob and Grep points at tools it does not have, so every search becomes a Bash call, the main source of planner prompts in manual mode (up to 19 per round in smoke-602). Decision 1 resolves all four.

## Spike results

Claude Code 2.1.304. S11 ran in manual mode and S12 in auto mode, with haiku workflow agents, in throwaway repos with local bare remotes. Full results: `~/code/hivemind-workflow-spikes/results-s11s12.md` and https://github.com/brenpike/hivemind/issues/409#issuecomment-6281842682.

| Item | Verdict | Decides | Branch taken |
|---|---|---|---|
| S11-a: a skill's script runs under the skill's exact-path grant inside a workflow agent with no prompt. The Skill call itself prompts once without a `Skill(...)` rule | PASS (script); Skill call prompts | J4 (decision 7) | Primary: no committed git allow rules. The J4 fallback is not needed for the script call |
| S11-b: `tools: Read, Bash(git status *)` grants the whole Bash tool; `touch` prompts, not refused | PASS | Backs J4 and decision 1 | None |
| S11-c: an agent with `Read, Glob, Grep` and no Bash gets Glob and Grep | PASS | Backs call 1 option A | Option A |
| S11-d: an untyped workflow agent's Read of plugin files loaded with `--plugin-dir` from outside the repo prompts; `Read(//<plugin folder>/**)` rules in the gitignored `.claude/settings.local.json` stop it | PASS | J6 (decision 9) | Seed the home-relative cache rule after a check passes (PR8: inconclusive; issue 428). Amended 2026-10-23: superseded; no seed rule, and the same rule text is a skill `allowed-tools` entry (see Amendment 2026-10-23: skill allowed-tools file grants) |
| S11-e: resume by `name` serves earlier agents from cache, and "don't ask again" covers it | PASS, with two conditions (resume by name must be required; the relayed resume message) | J5 (decision 8) | Adopt resume by name; decision 24 covers the relay |
| S11-f: a `Skill(...)` rule stops main-session and workflow-agent Skill prompts | PASS | J6 (decision 9) | Seed `Skill(hivemind:route-workflow)` |
| S11-g: haiku drone against untyped haiku, one skill each: both 3 of 3; drone 8.2 s and 76k tokens, untyped 6.6 s and 106k | PASS, no large cost | J8 (decision 11) | Keep the drone |
| S11-h: with `--disallowedTools Workflow` the tool is absent and the overlord runs the state machine to `complete` | PASS | J7 (decision 10) | Adopt |
| S12 flow: commit, scripted push and `gh pr create --dry-run` from workflow agents in auto mode, untyped and drone, 0 prompts, 0 blocks | PASS | ADR-0036 deferred item "auto mode for git run from workflow agents" | Auto-mode delivery can go live |
| S12 raw push: the auto-mode classifier accepts `git push origin HEAD:main` from a workflow agent, and it lands | Recorded | J3 (decision 6) | Residual stands |

Spike limits: S12 used pre-placed `Workflow(...)` rules, so it did not observe auto mode's own launch prompt. Its `gh pr create --dry-run` exited before any GitHub call, because origin was a local path; it proves the command is not blocked, not the dry-run output. The PR8 live smoke covered both (see PR8 live smoke).

S11-d loaded both plugins with `--plugin-dir` from folders outside the repo, used an untyped haiku agent, and put absolute `//` rules in the repo's gitignored `.claude/settings.local.json`. It did not test a marketplace install in the plugin cache, a rule in the committed `.claude/settings.json`, a `~/` rule, or a typed hivemind agent. The check of the rule decision 9 would seed in that setting did not run in PR5, was inconclusive in the PR8 live smoke, and moves to issue 428 (see Deferred items). Amended 2026-10-23: the seed rule is dropped, and the same rule text becomes a skill `allowed-tools` entry (see Amendment 2026-10-23: skill allowed-tools file grants).

## PR8 live smoke

Claude Code 2.1.308, in manual mode and in auto mode, with the plugin loaded by `--plugin-dir` from the PR8 branch checkout, in throwaway clones with local bare remotes and with the GitHub repository `brenpike/hivemind-pr8-smoke`. Every verdict is read from the transcripts (the permission decision on each tool result, the workflow journal), the clones on disk and read-only `gh` calls, not from a model's summary. Full results: `~/code/hivemind-workflow-spikes/pr8/results-smoke1.md`, `~/code/hivemind-workflow-spikes/pr8/rerun/results-b.md`, `~/code/hivemind-workflow-spikes/pr8/delivery/results-delivery.md` and `~/code/hivemind-workflow-spikes/pr8/delivery/rerun/results-rerun.md`.

| Item | Verdict | Decides |
|---|---|---|
| A `Workflow(hivemind:standard-delivery)` entry in `permissions.deny` (auto mode): the launch is refused with no prompt, and the overlord says so in one line and runs the request on the state machine | PASS | Decision 19 |
| A No at the approval prompt (manual mode): the harness interrupts the turn, nothing runs, and the state-machine fallback does not run | Recorded | Decision 19 |
| Manual approval of the first build (f2df7de), 237,625 characters: the prompt offers only No | FINDING, fixed by 844745a | Decision 18 |
| Manual approval of the 180,201-character build (dd37555): still refused, because lines over the preview limit would cut the preview | FINDING, fixed by 11a21cc | Decision 18 |
| Manual approval of the 11a21cc build, 183,654 characters | PASS | Decisions 18 and 19 |
| Auto mode launches the workflow with no prompt: the classifier decides, also at 237,625 characters | PASS | Deferred item "auto mode's own workflow launch prompt" |
| `gh pr create` from a haiku drone against a GitHub remote: the PR URL reaches the result word for word | PASS | Deferred item "`gh pr create` against a real GitHub remote" |
| PR body fidelity: the PR body on GitHub is byte-equal to the body the workflow built | PASS | Decision 3 |
| D1 exact text: the plan acceptance decision shows the exact text it accepted, in the PR body, the reuse comment and the final message (dd37555). Amended 2026-10-24 (issue 445): the exact text stays in the PR body and the reuse comment and leaves the final message, which shows each taken decision on one line (see Amendment 2026-10-24: short run messages) | PASS | Decisions 3 and 15 |
| Reuse of an open PR: `created: false`, the PR's title and body unchanged, and exactly one comment, byte-equal to the comment the workflow built | PASS | Decisions 3 and 5 |
| Runner phases intact under a request that ends "Make no other changes": every runner and worker ran its step, and the worker made exactly the asked edit | PASS | Risk "The relayed user message outranks runner tasks": observed PASS in one session |
| No `.claude/agent-memory/` folder in any clone after `memory` was dropped from agent frontmatter (78119e1) | PASS | Deferred item on agent memory |
| A molt commit with no git `user.name`: the commit failed and git's reason was discarded, and the index stayed staged | FINDING, fixed by 78119e1 (molt reports git's error and restores the index) | Decision 12 |
| N2 on the script path: no session printed the routing outcome | PASS; the state-machine path printed a routing line once (see Recorded residuals) | Decision 21 |
| `local_review` is `false` when the Codex plugin is installed only at project scope for another folder, so it is not loaded in the session | Correct; the local reviewer did not run | Deferred item "local reviewer live smoke" |
| The `~/.claude/plugins/cache/brenpike/hivemind/**` Read rule check | INCONCLUSIVE | Decision 9. Amended 2026-10-23: superseded by the skill entry (see Amendment 2026-10-23: skill allowed-tools file grants) |
| A skill's `allowed-tools` entry `Edit(<glob>)`, with no bare `Write`, approves a Write to a matching path (main session and an untyped workflow agent; a control Write prompted) | PASS | Decision 9 |
| F1: in 1 of 3 sessions whose result named a PR, the overlord went to the watch hand-off without first showing the workflow's `message` | FINDING | Deferred items |
| F2: a workflow planner's Grep of the plugin's governance folder, outside the working folder, prompts (`reasonCode: workingDir`); an unattended auto run waited 1h54m on it | FINDING | Recorded residuals; issue 428. Amended 2026-10-23: bounded by the skill entry for marketplace installs (see Amendment 2026-10-23: skill allowed-tools file grants) |
| F3: the PR title was 256 characters, cut mid-word, from a one-paragraph plan summary | FINDING, fixed in PR8: the title takes the summary's first sentence, and the whole title is at most 72 code points, cut at a word, with no ellipsis (SD-44). Amended 2026-10-30 (issue 469): the title now comes from the plan `title` field, not the summary, is cut only past 256 code points, and never ends inside an open bracket (see Amendment 2026-10-30: the pull request title is a plan field (issue 469)) | Decision 3 |
| F4: the github-reviewer added an EYES reaction to a Codex summary with no findings | FINDING (watch path, current engine) | Deferred items |

Smoke limits: the plugin loaded from a checkout, not from a marketplace install, so the Read rule check did not reach its target. The Codex plugin was not loaded in any session, so the local reviewer did not run. The `Edit(<glob>)` check used untyped workflow agents and only paths that match the glob. Each verdict comes from one to three sessions.

## Settled ADR-0035 open items and ADR-0036 deferred items

| Item | Source | Settled by |
|---|---|---|
| Permission model details (committed or local rules, brood children) | ADR-0035 open item; ADR-0036 deferred item | Decisions 7, 8 and 9. Brood children: decision 10 until slice 4. Amended 2026-10-24: settled for brood children by slice 4, which launches them in auto mode with remote control and no `--disallowedTools` (see Amendment 2026-10-24: brood children on the script engine (slice 4)) |
| Manual-mode prompt reduction | ADR-0036 decision 11 and deferred item | Decisions 1, 8, 9 and 25 |
| Where hard-stop rules live for work outside workflows | ADR-0035 open item | Decision 5, for git side effects: the scripts serve both engines. Other hard stops outside workflows stay open |
| The cerebrate tool-list finding | ADR-0035 open item; ADR-0036 deferred item | The finding above and decision 1 |
| Where the run record lives, and how brood fits | ADR-0035 open item; ADR-0036 deferred item | Decision 2 for standard-delivery. Brood stays slice 4 (decisions 10 and 14). Amended 2026-10-24: settled for brood children by slice 4. A child keeps no run record, as decision 2 says, and spawn and the dashboard read the gather-facts output file as started-evidence (see Amendment 2026-10-24: brood children on the script engine (slice 4)) |
| How auto mode behaves for git from workflow agents | ADR-0035 open item; ADR-0036 deferred item | S12: it works |
| Idempotency for side-effect agents | ADR-0036 deferred item | Decisions 5 and 26 |
| Git hard stops as code | ADR-0036 deferred item | Decision 5 |
| Gate flags checked in code | ADR-0036 deferred item | Decision 3: not checked in code, by choice. Effects inside the repo wait on the branch for the user's merge, and every taken decision is shown. A declared irreversible effect outside the repo asks before the first wave (`decide()` kind `external_effect`); an undeclared one is a recorded residual |
| Spike S9 | ADR-0035 open item; ADR-0036 deferred item | Not needed (decision 2) |
| Spike S6 | ADR-0035 open item; ADR-0036 deferred item | Not needed while the watch stays in the main session (decision 4) |
| Shell interpolation of git identifiers | ADR-0036 deferred item | Outside this slice: #413 closed by #417; the github-reviewer remainder is tracked in #416 |

## Considered Options

| Option | Rejected because |
|---|---|
| Call 1 B: keep the planner's shell and add code checks | Read-only stays a promise. Prompts remain, because allow rules cannot cover every way of writing a command. analysis-only gets no check |
| Call 1 C: fix the docs and the pin only | Leaves every observed problem in place |
| Call 1 A with the whole branch diff in the facts | Its size has no bound, and what is left is judged against the current files, which the planner reads with Read |
| Call 2 B: agents write a run record at milestones, plus a resume-point argument | An extra agent call per milestone, needs S9, and brings back record drift and version skew |
| Call 2 C: the overlord writes a run record when a run pauses or ends | The model copies data, smoke-602 showed copy errors, and the record is coarse |
| Call 3 B: code raises gate flags for plan steps on a project-declared list of sensitive paths | The list is a deny-list that grows with each miss and needs setting up per project |
| Call 3 C: a second model reviews each decision before it is taken | An extra model call per decision, and it is still model judgment |
| Call 3 A with a review stop on every plan | Adds a stop to every run, and the usage research behind decision 3 shows the user wants fewer stops, not more. Effects inside the repo already wait for the merge, and the one case the PR comes too late for, a declared irreversible effect outside the repo, asks (decision 3) |
| J3: a seeded deny or ask rule for raw `git push` | Bash rules match the command as written, so `git -C . push` gets past them. A deny-list |
| J4: wildcard allow rules for plugin script paths | A file planted at a matching path would run without a prompt |
| J4: committed exact-command allow rules for git writes (ADR-0035 decision 7) | Not needed: S11-a shows the skill's own exact-path grant runs the script with no prompt |
| J5: a seeded `Workflow(...)` allow rule | "Don't ask again" already writes that rule as the user's own per-project opt-in |
| J5: resume by `scriptPath` | Prompts on every resume and is not covered by the `Workflow(<name>)` rule (S11-e) |
| J6: no Read rule, because no workflow agent reads a plugin file (ADR-0036 decision 17, extended to workflow agents) | Only runners read none (S11-g). The planner, the workers and the reviewer load governance docs by path on both engines, and ADR-0036 decision 11 recorded planner prompts for the plugin's own governance files. Delivering governance as skill text or script prompt data instead changes every agent and the current engine, which is outside this slice. Without that change, no rule leaves every such Read prompting |
| J6: a per-machine Read rule in the gitignored `.claude/settings.local.json`, written and refreshed by seed-hive | `${CLAUDE_PLUGIN_ROOT}` names a version folder, so the rule goes stale at every plugin update until each contributor runs seed-hive again (an update never re-merges settings), and dropping the stale entry needs a remove step the merge does not have. The home-relative rule needs nothing per machine |
| J6: the resolved absolute `Read(//<plugin folder>/**)` rule in the committed `.claude/settings.json` | It names the seeder's home folder and plugin version in a file the team shares and the merge never prunes, so it approves only the seeder's current install while stale entries pile up. ADR-0010's 2026-08-24 amendment keeps a `$HOME` cache path out of that file for the same reason |
| J8: an untyped runner agent | No large cost from the drone in S11-g. The drone keeps the six-agent roster and used fewer tokens |
| Keep each step's fields in this ADR and patch each review finding | Each fix added a field and the next review found the next gap, five findings in three rounds. Prose cannot be tested; a schema and its tests can (see Context) |
| Facts that cut a long history and say so, with the planner planning from the part it has | The planner has no shell and no run record, so a cut list can hide landed waves, deletions and renames, and the planner repeats or misses work |
| Calls 1 A, 2 A and 3 A, with the journal as recorded (CHOSEN) | (chosen) |

## Consequences

**Positive**

- Delivery transitions cost no model turns. Fixed agent calls per run are facts, plan, branch, bump, validate, review and PR, plus a commit runner at the end of each step that can change files (decision 12); each wave adds its workers. Amended 2026-10-27 (issue 463): each pass also makes one Scope call, after the facts step and the scan and before planning, so the fixed calls go up by one per pass (see Amendment 2026-10-27: the planner reads less (issue 463)). Amended 2026-10-27 (issue 464): validation edits nothing and has no commit runner, and with version files the bump is one drone and a commit runner, not three agents (see Amendment 2026-10-27: workflow cost outside the planner (issue 464)). Amended 2026-10-29 (issue 457): the bump is no longer a fixed call. With version files, the validate drone runs bump-type in the same call (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
- Planner questions are decided or asked. Amended 2026-10-23: a delivery run that stops with questions still open ends blocked and names the next action, so complete always means a pull request exists (see Amendment 2026-10-23: question keys, blocked stops and the question template). Amended 2026-10-25 (issue 453): a delivery run pauses for every open question, the delivery tail included, with no pause limit, and the reply resumes the same run. It ends blocked with questions open only when the replies are too long to carry or an exact question is too long to show (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- Git hard stops and the checks for earlier effects are code, shared by both engines.
- No step hands the next one a dirty tree, a commit that skipped a configured gate, or a cut or unlabeled payload, and fetched issue and PR text reaches the planner only as external content (step invariants).
- The planner is read-only by construction, and its searches no longer prompt. Amended 2026-10-23 (issue 428): its Reads and Greps of plugin files outside the working folder skip the prompt only for a marketplace install in the default cache, in the turn that loads route-workflow or another skill with the `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` entry. A resume turn, Agent-tool subagents on the state machine and other load locations still prompt (see Recorded residuals and Amendment 2026-10-23: skill allowed-tools file grants).
- Delivery keeps no state that can drift from git and GitHub.

**Negative or costs**

- A new session re-plans a paused delivery run, which takes a few minutes. A crash mid-step leaves uncommitted edits, and the next run stops on them before planning until the user commits, stashes or discards them (invariant 1).
- An under-flagged architectural choice still costs a round of rework.
- On the current engine, the overlord must run the facts skill and pass its output to the planner, and WebFetch covers only public GitHub.
- The planner loses git research beyond the facts, such as `git blame`, the log of one path, and a file at an older revision.
- In manual mode, each Skill call from a workflow agent prompts once unless a `Skill(...)` rule covers it.
- Users approve the workflow once per project, through "don't ask again".
- A wave that ends blocked is committed before the run stops, so the branch can hold a worker's partial edits. The run's message names that commit.
- Any commit after a gate runs the gates it invalidates again, up to the `gate_rerun` bound (invariant 2). Each validation fix round costs a fix, a commit runner, a bump check and a validation run, and one made after local review also costs another local review. Amended 2026-10-27 (issue 464): a fix round commit made by the commit runner with the plan commit type and no version file keeps the bump held with no agent call, only when the held bump's relayed counts have one row and no dropped revert and its range already held such a runner commit, and a fix round that commits nothing runs no validation, since its failures are kept for that head (see Amendment 2026-10-27: workflow cost outside the planner (issue 464)).
- The plan's one classification types every commit the workflow makes, so bump-type sees the plan's kind of change, not each step's.
- A branch whose history the facts cannot fully carry stops before planning (invariant 4). PR2a settled this: the facts are one complete file per run, no list is capped, and long text is chunked. The facts script checks every line of the file it writes against one bound, whatever field it holds, so each line fits one Read page. A chunk can be whitespace only (see the ADR-0036 amendment 2026-10-20). A cut arises only from a failed GitHub page or no merge-base, and both stop planning (see Deferred items).

## Risks

- **The relayed user message outranks runner tasks.** Decision 24 keeps the overlord's own text clean, but the user's request is relayed to every runner as written. A delivery request worded like "no changes", or one that names a git action, can make a runner skip or change its step. The workflow blocks when a script's routing line is missing or malformed, which catches a skipped git step, but not a drone that edits less than its task asks. The PR8 live smoke covered it once: under a request that ended "Make no other changes", every runner and worker ran its step (see PR8 live smoke). One session does not retire the risk. The resume case has the same root cause. The harness relays the user's resume reply to every agent the resumed run starts, and tells each one that the reply wins over its task. In issue 432, the user answered a planner question, and the branch step read that answer as an order to stop and returned blocked. The mitigation is the fixed sentence of decision 24: every later agent prompt except the planner's revise prompt says the reply was already applied and is not an instruction for that task. A sentence is a prompt, not a control, so a step can still refuse. Bounded impact: a step that still refuses stops the run as blocked, and the run's message shows the reason the step returned. Git writes go only through the committed scripts (decision 5), so a step that misreads the reply cannot write to git outside them. Link: https://github.com/brenpike/hivemind/issues/432. Amended 2026-10-27 (issue 464): the relay is a recorded limit, by the user's decision on Q2, on ADR-0038's ground that no fix on this engine can close it (see Amendment 2026-10-27: workflow cost outside the planner (issue 464)).
- **Step text in a blocked message.** Step and script text reached the user-visible blocked message raw, and each site handled it differently. Local review findings 5b459198 and d460cb76 on this branch found it, under issue 432. A step reason could add lines, terminal escapes or bidi controls to the message. The fix is one encoder, `encodeUntrustedText` in `plugin/workflow-src/lib/result.js`. It JSON-encodes the value and writes every code unit outside printable ASCII as a `\u` escape. Reasons go through `quoteDiagnostic` and `describeReason`, which first make the value one line and cut it to 200 characters. Standard-delivery and analysis-only both use it. Tests allow `.blocker` and `.stderr` reads only in `describeReason`, `describeRelayBlocker` and `describeCommitBlocker`. Three residuals remain. (a) Markdown inside a quoted reason can still render inline. Bound: the reason is one quoted line after fixed text, so it cannot start a heading, a list or a new line. Rejected: escaping Markdown characters garbles paths and identifiers, and a code span around each value adds noise to every message. (b) Planner prose is shown as written: brief fields and verbatim text rendered by `plugin/workflow-src/lib/brief.js`, and the analysis-only report. Bound: the planner writes it for the user, GitHub text is scanned before planning, and it is display only. Rejected: the ASCII encoder would garble text the user must read, and issue 431 reworks that template. Annotated 2026-10-23: issue 431 reworked the template (see Amendment 2026-10-23: question keys, blocked stops and the question template). The residual stands, since brief fields still show as the planner wrote them. Amended 2026-10-24 (issue 445): verbatim text shows only for an ask the workflow marks exact, today an irreversible effect, under "Word for word:", so planner verbatim reaches a question only there (see Amendment 2026-10-24: short run messages). (c) Non-ASCII text in a reason shows as `\u` escapes. That readability cost is accepted for a closed allowlist: only printable ASCII passes as written. Link: https://github.com/brenpike/hivemind/issues/432. Amended 2026-10-28 (issue 460, findings 2c8e2101 and 75535594): residual (b) narrows to inline Markdown. Planner prose shown in a question is one line, option letters come from position in code, and the verbatim text of an exact ask shows encoded, so planner prose can no longer start a line of the question structure. Markdown inside one line still renders (see Amendment 2026-10-28: one message shape (issue 460)).
- **Runners skip governance.** The haiku drone in S11-g read none of the governance docs its body says to load. Runner safety rests on the committed scripts, not on the drone's reading.
- **External text the scan does not catch.** The injection-suspect patterns are a list, so the text of a named issue or PR that matches none reaches the planner as data and can still shape the plan. The commit script refuses edits outside each step's files (decision 12), git writes go only through the scripts (decision 5), and every decision the run took is on the PR before the user merges (decision 3). An effect outside the repo does not wait for the PR: the plan must declare it, and an undeclared one is a recorded residual. Today the planner reads that text itself, under the boundary alone.
- ADR-0037 names text homes that do not exist yet, and the hand-off table can miss an obligation. Each landing PR's schemas, contract table rows and tests are the check (see Context). A later PR that changes a decision amends this ADR in the same PR.
- PR2 changes git skills the fallback uses. Their routing lines stay unchanged, their contracts change only by additions such as the optional expected commit for `push-branch.sh`, and tests cover both call paths.
- The spike facts are tied to Claude Code 2.1.304, and the PR8 live smoke facts to 2.1.308.

## Landing PRs

| PR | Content | Depends on |
|---|---|---|
| PR1 | This ADR and the ADR-0010 amendment | Calls 1 to 3, S11, S12 |
| PR2 | Git and facts engines shared by both engines: committed scripts behind create-working-branch, molt and open-plan-pr, with the refusals invariant 1 names; an optional expected commit for `push-branch.sh` (invariant 2); a new facts skill and script, and `plugin/references/facts-schema.json` with the labels of invariant 4, covering the "Facts to plan" row; shell tests; validate.sh mapping. May split into facts and branch, then commit and PR open. Split: PR2a (facts and branch), PR2b (commit and PR open, `push-branch.sh` expected commit) | PR1 |
| PR3 | Planner posture (decision 1): drop Bash from cerebrate and its prose, fix the CLAUDE.md line, replace the overclaimed pin, have the overlord pass the facts output to the planner and add a facts step to analysis-only, both under invariant 4 | PR2 |
| PR4 | Engine libraries: `waves.js` with parity tests, a routing-line parser, `plugin/references/plan-schema.json` with the plan inputs the hand-off table lists, the labels of invariant 4 and each step's declared effects outside the repo (decision 3), the build's draft marker | PR1 |
| PR5 | Prompt reduction: the `Skill(hivemind:route-workflow)` seed rule (decision 9; the Read rule check moved to PR8), resume by name, launch and resume text with no runner instructions, routing outcome kept out of chat | PR1 |
| PR6 | Delivery core as a draft: facts, plan, decide or ask, branch, waves, commits, cerebrate's plan block (decisions 3 and 14), the `external_effect` stop before the first wave (decision 3), and the step contract table with invariants 1, 3 and 4 | PR2, PR3, PR4 |
| PR7 | Delivery tail as a draft: bump from the freshly fetched trunk version, validate with fix rounds, local review, PR open with taken decisions in the PR body or a PR comment, the contract table's rows for these steps (invariants 2 and 4), `pr` in the result | PR6 |
| PR8 | Go-live: build `standard-delivery.js` within the approval limits (decision 18), the overlord PR handoff (the overlord passes the `local_review` launch arg and acts on `pr`), spawn-brood starts children without Workflow, contract tests, and a live delivery smoke in manual and auto mode (see PR8 live smoke). Fixes from the smoke: molt reports git's commit error and restores the index, molt and open-plan-pr carry their inputs-file `Edit(...)` entries in `allowed-tools`, `memory` is dropped from agent frontmatter, the D1 decision shows its exact text, and the PR title takes the plan summary's first sentence. Of the two checks moved from PR5, the skill `Edit(...)` check passed, and the seeded Read rule check was inconclusive and moved to issue 428 (decision 9) | PR5, PR7 |

PR3 and PR4 touch disjoint files and can proceed in parallel, and so can PR4 and PR5.

## Deferred items

| Item | Target |
|---|---|
| Settled by slice 2 PR2 (PR2a): how the facts carry a long branch history that the planner depends on. One complete facts file per run; no list is capped; long text is chunked, and the facts script checks every line of the file it writes against one bound, whatever field it holds, so each line fits one Read page. A chunk can be whitespace only (see the ADR-0036 amendment 2026-10-20). A cut arises only from a failed GitHub page or no merge-base, and both stop planning (invariant 4). See the header of `plugin/skills/gather-facts/scripts/gather-facts.sh` (the bound and the check) and `plugin/references/facts-schema.json`. Review thread: https://github.com/brenpike/hivemind/pull/419#discussion_r4321114456 | Settled (PR2a); PR6 consumes it |
| Settled by slice 2 PR5: whether the seed template also gets `Skill(...)` rules for the skills runners invoke. No. Without them, each such Skill call prompts once in manual mode, in the main session (S11-a). "Don't ask again" on that prompt writes the same `Skill(hivemind:<skill>)` rule a seed would, and that rule covers workflow-agent Skill calls too (S11-f). The merge never removes an entry, so a seeded rule could never be withdrawn. The git-write skills keep the manual-mode prompt, which gives the user a look before a commit, a push or a PR. `Skill(hivemind:route-workflow)` is seeded because route-workflow is the only read-only Skill call the main session makes on every request (decision 9). Amended 2026-10-29 (issue 467): the script engine's runners no longer call Skill, so the manual-mode look before a runner commit, push or pull request is gone. The user chose this: the synapse hook covers all five runner scripts, open-plan-pr included, so no runner step prompts. Every taken decision is still on the pull request before the merge (decision 3). Skill calls outside the script engine keep the prompt (see Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)) | Settled (PR5) |
| Settled 2026-10-23 by issue 428: whether `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` goes into the seed template once a check passes (decision 9). No seed rule. The same rule text becomes an `allowed-tools` entry of each non-executor skill instead, and CHECK 16 in `tools/policy_check.sh` ties it to `.claude-plugin/marketplace.json`. The live check is the headless test (`claude -p --permission-mode default`, then `permission_denials`). It passed on 2026-10-23, and ADR-0010 records it (Amendment 2026-10-23: skill allowed-tools file-tool entries, Verified 2026-10-23). Before: the check did not run in PR5 and was inconclusive in the PR8 live smoke, because the plugin loaded from a checkout and route-workflow's bare `Read` grant approved every Read in the launching turn (see PR8 live smoke and Amendment 2026-10-23: skill allowed-tools file grants) | Settled (issue 428) |
| Settled by slice 2 PR8 (78119e1): whether a skill's `allowed-tools` entry can pre-approve the inputs-file Writes that `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)` approve. Yes: an `Edit(<glob>)` entry, with no bare `Write`, approves a Write to a matching path while the skill is active, in the main session and in a workflow agent, and a control Write prompted (see PR8 live smoke). molt and open-plan-pr now carry their entry, so a consumer no longer needs to run `hivemind:seed-hive` again for these Writes (decision 9). Owed from https://github.com/brenpike/hivemind/issues/409#issuecomment-6306800632 | Settled (PR8) |
| Settled by slice 2 PR8 (78119e1): each drone run created an empty `.claude/agent-memory/hivemind-drone/` folder in the consumer repo (`memory: project`; S11-g, and again in the first PR8 smoke). `memory` is dropped from the drone and changeling frontmatter, and `tests/plugin/agent-memory-absent.json` pins that no agent declares it. The PR8 rerun found no such folder in any clone | Settled (PR8) |
| Settled by slice 2 PR8: auto mode's own workflow launch prompt, which S12 did not observe, and `gh pr create` against a real GitHub remote. Auto mode launches the workflow with no prompt, and a haiku drone's `gh pr create` opened the PR and relayed its URL word for word (see PR8 live smoke) | Settled (PR8) |
| Local reviewer live smoke. The PR8 smoke never ran the local reviewer: the Codex plugin was installed only at project scope for another folder, so no session loaded it, and `local_review` was correctly `false` in every launch Amended 2026-11-10 (ADR-0040): closed by design (ADR-0040 D2). PR 2 removes the unused `claude_mem` input and pins that the local reviewer has no claude-mem tools (see `docs/adr/0040-post-pr-flow-on-script-engine.md`). | Settled (ADR-0040) |
| The overlord did not show the workflow's `message` before the watch hand-off in 1 of 3 PR8 smoke sessions whose result named a PR (PR8 smoke F1). This is new with the PR8 hand-off. Bounded impact: the user still sees the PR and the watch report, and the `message` stays in the workflow result. No prompt rule is added: `plugin/agents/overlord.md` (`## Engine`) already states the order, and a second rule would restate it Amended 2026-11-10 (ADR-0040): F1 is recorded as a known limit (ADR-0040 D1), and the new hand-off removes the ledger bookkeeping where it happened (see `docs/adr/0040-post-pr-flow-on-script-engine.md`). | Known limit (ADR-0040) |
| The github-reviewer adds an EYES reaction to a Codex summary comment with no findings, though the marker is for fixed or deferred items only (PR8 smoke F4). Watch path, on the current engine Amended 2026-11-10 (ADR-0040): F4 is settled, fixed in code by issue 464 (PR 471) (see `docs/adr/0040-post-pr-flow-on-script-engine.md`). | Settled (issue 464) |
| Hard stops outside workflows other than git side effects | Unassigned |
| A restart whose branch already holds every step must still plan one step, a step whose outcome already holds, because the plan schema sets `minItems` and `computeWave` keeps parity with `next-wave.sh` | Unassigned |
| Settled 2026-11-06 by issue 496: a fix that fails its check is undone, with only its own files restored to `HEAD` and any it created removed. Its finding goes `regressed` and is named in the required `undone_fixes` list, which the run shows after the gates. Before: the local reviewer's contract did not say whether a fix that fails validation is undone or left in the tree, and under invariant 1 a leftover edit stopped the run at the commit script after local review, which named the paths (see Amendment 2026-11-06: a local review fix that fails its check is undone (issue 496)) | Settled (issue 496) |
| Post-PR remediation on the engine, reviewer briefs, autonomy level as plugin `userConfig`. Amended 2026-10-25 (issue 453): the state-machine watch now has a reply path. A reviewer or planner question goes to the `question` user gate, and the answer goes back to the state that asked, in the same run. Post-PR remediation on the engine and reviewer briefs stay slice 3 (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)) Amended 2026-11-10 (ADR-0040): post-PR remediation on the engine and reviewer briefs go to ADR-0040 (PRs 5 and 6); the reply path stays settled by issue 453; autonomy level as plugin `userConfig` stays open as a separate later item (see `docs/adr/0040-post-pr-flow-on-script-engine.md`). | ADR-0040 (PRs 5 and 6); `userConfig` open, later item |
| Questions in the delivery tail end the run with the question open, until reviewer briefs bring a reply path. They are the bound on validation fix rounds or gate reruns, a bump type that cannot be determined, and a reviewer question or high-severity rejection. Each asks in plain words. Amended 2026-10-23: each such stop ends the run blocked, not complete, and names the next action (see Amendment 2026-10-23: question keys, blocked stops and the question template). Amended 2026-10-24 (issue 441): a reviewer question or high-severity rejection names its finding by a short id and lists every finding still open, from the reviewer's `open_findings`, in its detail block (see Amendment 2026-10-24: short run messages). The reply path is still slice 3. Settled 2026-10-25 by issue 453: every tail question pauses the run, and the reply resumes it. An answer to a local review question goes back to the local reviewer on the same commit, and any other answer starts a new planning pass with an answer block (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)) | Settled (issue 453) |
| Settled 2026-11-01 by issue 494: required at script level in both scripts. Before: `--expect-commit` stayed optional in `push-branch.sh` and `open-plan-pr.sh` for current-engine callers, standard-delivery passed it on every push (its contract table), and it was to become required at script level when the post-PR watch moved to the engine. Every current-engine caller now passes it too (see Amendment 2026-11-01: the push and PR scripts require the expected commit (issue 494)) | Settled (issue 494) |
| Brood on the new engine, `--permission-mode auto` for brood children, spike S8. Closed 2026-10-24 by slice 4: children launch the script in auto mode, and S8 is not needed (see Amendment 2026-10-24: brood children on the script engine (slice 4)) | 4 (closed) |
| State-machine gates: a commit made after a gate does not rerun the earlier gates, so the pull request can open on a commit some gate did not end on. Closed when brood children run on the script engine and the state machine runs only on a refused launch, where it stops before the pull request and asks the user (see Amendment 2026-10-23: local review holds the pull request on every path, "Recorded residual: state-machine gates"). Tracked on https://github.com/brenpike/hivemind/issues/409. Closed 2026-10-24 by slice 4: the `pr_confirm` user gate, definition version 5 (see Amendment 2026-10-24: brood children on the script engine (slice 4)). Amended 2026-11-06 (issue 541): the `pr_confirm` user gate is gone. Every route into `open_pr` now passes the `gate_check` decision, which sends the run back through `validate` when a commit moved the head after validation passed, definition version 7 (see Amendment 2026-11-06: no user stop before the pull request (issue 541)). | 4 (closed) |
| Retire the JSON engine and the fallback, slim the overlord | 5 |

## Recorded residuals

- **An effect outside the repo that the plan does not declare (decision 3).** Root cause: workers have the whole Bash tool, since `tools:` cannot scope it (the cerebrate tool-list finding), and whether a step has an effect outside the repo, and whether that effect is reversible, is the planner's judgment, as its gate flags are. A worker's effect that the plan did not foresee, or a declared one the plan wrongly marks as reversible, runs during the waves, before the PR exists. Bounded impact: only the harness permission mode catches it. In manual mode the command prompts unless an allow rule covers it. In auto mode the classifier blocks actions it judges risky, though S12 shows it can accept one (decision 6). In bypass mode nothing catches it. Brood children start in bypass mode and stay on the current engine until slice 4 (decision 10), so neither this stop nor a prompt applies to them. Amended 2026-10-24 (slice 4): brood children now run this workflow in auto mode, so the `external_effect` stop and the auto-mode classifier apply to them as to any auto-mode run (see Amendment 2026-10-24: brood children on the script engine (slice 4)). The exposure is inherited: on the current engine, workers have the same shell, and a plan goes from planning to implementation with no stop. A step whose task is the effect, such as a deploy step, is in the plan and must be declared. A plan step's file list can name a path that is a symlink to a target outside the checkout, so a worker's edit there lands outside the repo; this is the same exposure, since workers already have the whole Bash tool, and it is the filesystem-alias residual recorded in `plugin/skills/next-wave/scripts/next-wave.sh`, whose rule `plugin/workflow-src/lib/waves.js` mirrors (local Codex review finding 5a089cde on PR6). Why the obvious fix was rejected: a deny or ask rule for deploy, publish, migration or network commands is a deny-list. Bash rules match the command as written, so another spelling or a wrapper script gets past them, and the list grows with each miss and differs per project (decision 6, call 3 B). A review stop on every plan is rejected in decision 3. Review thread: https://github.com/brenpike/hivemind/pull/419#discussion_r4321284654.
- **Raw push to trunk (decision 6).** Root cause: the harness has no control that stops a raw `git push origin HEAD:main`. Bash rules match the command as written, and the auto-mode classifier accepted that push from a workflow agent in S12, where it landed. Bounded impact: hivemind's own pushes go through `push-branch.sh`, which refuses trunk. Only an agent that steps outside its scripts can push to trunk, and server-side branch protection on the remote stops it there. A typed drone in S12 refused on its own, which helps but is not a control. Why the obvious fix was rejected: a deny or ask rule is a deny-list that `git -C . push` gets past.
- **A plugin update between pause and resume (decision 8).** Closed 2026-10-28 by issue 472 (see Amendment 2026-10-28: answers kept across replans, and a build check on resume (issue 472)). Root cause: a resume by `name` runs the currently installed script, not the copy the run started with. A changed script changes the cache keys, so every step ran again from pass 1 and the stored answers were never read. Now the build injects `BUILD_ID`, a resume carries it in `resume_args`, and a resume with an absent or different build stops before any agent call. The build id is a replay guard, not a run record, so decision 2 is unaffected. Resume by `scriptPath` stays rejected: it runs the stored copy, but it prompts on every resume and no rule covers it.
- **Plugin Reads outside the default plugin cache (decision 9).** Rewritten 2026-10-23 (issue 428; see Amendment 2026-10-23: skill allowed-tools file grants). Root cause: `${CLAUDE_PLUGIN_ROOT}` is substituted only in `allowed-tools` Bash rules, and a settings rule expands no `${...}` variable (ADR-0010's 2026-08-25 amendment), so the skill entry `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` names the default cache folder of this repository's marketplace entry, not the folder `${CLAUDE_PLUGIN_ROOT}` resolves to. Bounded impact: when the plugin loads from anywhere else, such as `--plugin-dir`, a marketplace added from a local path, a plugin cache moved by `CLAUDE_CODE_PLUGIN_CACHE_DIR`, a plugin synced from claude.ai, or a fork under another marketplace name, no entry matches, and Reads and Greps of plugin files outside the working folder prompt in manual mode. Before this change, route-workflow's bare `Read` entry hid those Read prompts in the launch turn, because it approved every Read of every path for the rest of the turn, workflow agents included. The entry never approves a Read outside hivemind's own cache folder. Per-user remedy: a `Read(//<plugin folder>/**)` rule in the project's gitignored `.claude/settings.local.json`, the form S11-d passed. Why the obvious fixes were rejected: a bare `Read` grants every path, which is the defect issue 428 removes; a rule per load location is a list that grows with each location; and a per-machine rule goes stale at every plugin update (see Considered Options). Review thread: https://github.com/brenpike/hivemind/pull/419#discussion_r4320879672. Amended 2026-10-31 (issue 455): brood strains are now covered by a launch-time rule wherever the plugin loads from, because spawn-brood passes each strain a `--settings` file with a `Read(...)` rule per spelling of the plugin root it self-locates (ADR-0010, Amendment 2026-10-31; ADR-0017, Amendment 2026-10-31); other sessions are unchanged.
- **A trunk bump that lands after the facts step (decision 26).** Root cause: the bump step reads each artifact's version at the facts step's `trunk_commit`, and trunk can move between the facts fetch and the merge. Bounded impact: a trunk bump in that window leaves the branch with the version trunk already has. This is the same race at merge time that today's engine has. The version is shown on the PR, so the user sees it before the merge, and a later run or a rebase picks up the new trunk. Why the obvious fix was rejected: a second fetch before the push still races with a trunk bump that lands after it, and it adds a step. Amended 2026-10-29 (issue 457): the bump step is gone, and the residual holds for the version check of the validate step, which reads each version at the same `trunk_commit`.
- **Workflow-agent searches outside the working folder prompt (PR8 live smoke F2).** Rewritten 2026-10-23 (issue 428; see Amendment 2026-10-23: skill allowed-tools file grants). Root cause: a workflow agent's Read or Grep of a path outside the working folder prompts (`reasonCode: workingDir`) unless a rule or a skill grant covers it, and the plugin's governance files sit outside the consumer's working folder wherever the plugin loads from, a checkout or the plugin cache under `~/.claude/plugins/cache/`. The planner's agent file loads governance by path and searches it with Grep. Covered now: for a marketplace install, the turn that loads route-workflow, or any skill with the `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` entry, pre-approves Read and Grep of plugin cache files for the workflow agents it launches, since a Read rule also applies to Grep (per the permissions docs; the 2026-10-23 headless test verified it, recorded in ADR-0010). Still prompting, inherited: a resume turn, where the main session loads no skill before it resumes the workflow by name; Agent-tool subagents on the state machine (untested); and the load locations outside the default cache in the residual above. Bounded impact: one prompt per such search, in manual and in auto mode, and the run waits for the answer: an unattended auto run waited 1h54m in the PR8 live smoke. Nothing runs past the prompt without the user's answer, and an answer for the session covers the path from then on. The condition is inherited: the planner loads and searches the same governance files by path on the current engine, and ADR-0036 decision 11 recorded planner prompts for the plugin's own governance files before slice 2. Why the obvious fixes were rejected: a bare `Read` or `Grep` skill grant approves every path (issue 428); a seeded rule can never be withdrawn, because the merge never removes an entry; a per-machine rule goes stale at each plugin update; and delivering governance as skill text or script data changes every agent and the current engine (see Considered Options, J6). A prompt rule telling the planner not to search plugin files would be a promise, not a control. Links: https://github.com/brenpike/hivemind/issues/428, `~/code/hivemind-workflow-spikes/pr8/delivery/rerun/results-rerun.md` (F2). Amended 2026-10-31 (issue 455): in a brood strain, Reads and Greps of plugin files are now covered by a launch-time rule wherever the plugin loads from, resume turns included, because the rule comes from the strain's `--settings` file and not from a skill turn (ADR-0010, Amendment 2026-10-31); other sessions are unchanged.
- **A routing line printed on the state-machine path (smoke-603 N2, PR8 live smoke).** Root cause: on the state machine, the overlord writes its own text between many bookkeeping tool calls. In one PR8 smoke session, right after a `silent_turn_reminder` from the harness, it printed "Route: exploratory (no commit/PR excludes delivery)", against the `plugin/agents/overlord.md` (`## Engine`) rule that keeps the routing outcome out of chat. The script path has no such turns, and no script-path session printed it (decision 21). Bounded impact: the inherited engine only, one line once in the smoke, with no secret in it and no step changed. Why the obvious fix was rejected: another prompt rule restates the one that the model broke here, and the state machine retires in slice 5. Links: `~/code/hivemind-workflow-spikes/pr8/delivery/results-delivery.md` (item 2d), https://github.com/brenpike/hivemind/issues/409#issuecomment-6281012540 (smoke-603).
- **Open questions recorded as complete on the current engine (smoke-603 N1).** Root cause: the fallback's `analyze` state maps open questions to blocked, while the overlord in one of three sessions recorded `complete` and listed the questions, as the script engine would. The two engines disagree on this case. Bounded impact: current engine only, low severity, and the questions were shown to the user. Why the obvious fix was rejected: rebuilding `decide()` in fallback prose is what failed in #408, and the fallback retires in slice 5. Amended 2026-10-25 (issue 453): the fallback's `analyze` state now sends open questions to the `question` user gate, so the overlord asks the user and the answer goes back to `analyze` in the same run. Open questions are recorded as neither blocked nor complete, so the case this residual names no longer arises. The fallback has no pause cap, a residual of that amendment (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- **Made-up inputs-file tokens (smoke-603 N4).** Root cause: the overlord writes the inputs-file token itself, with a fixed fake timestamp and a low-entropy suffix, while the skill relies on it for per-invocation uniqueness (ADR-0019). Bounded impact: current engine only, and it matters only with two concurrent overlords in one checkout. Why the obvious fix was rejected: it costs one extra tool call per transition, and the code retires in slice 5. Amended 2026-10-29 (issue 467): extended to the script engine, where `hivemind:synapse` makes the token for its commit and pull request runs (see Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)). Amended 2026-10-31 (issue 487): the current-engine impact above was understated. A reused overlord token fails in one run with no second overlord too, because Write refuses to overwrite a file the agent has not read, and the skill stops before its script runs. The current engine keeps this residual until it retires in slice 5. On the script engine it is closed: the engine names each inputs file (see Amendment 2026-10-31: the engine names each inputs file (issue 487)). Amended 2026-10-31 (issue 488): on the current engine, a `hivemind:molt` or `hivemind:open-plan-pr` token reused after the earlier script ran no longer fails, because that script deleted its inputs file once it read it, so the Write meets no file. The other navigators' inputs files are not deleted, so a reuse of their tokens still fails as above. Two concurrent overlords in one checkout stay a residual until slice 5 (see Amendment 2026-10-31: the commit and PR scripts delete their inputs files (issue 488)).
- **Scan coverage relies on the facts runner's count (invariant 4).** Root cause: a workflow script cannot read files, so analysis-only decides whether to run the injection scan, and checks that the scan returned one result per `text_id`, from the `external_texts` count and ids that the facts runner relays from `gather-facts`. If the runner miscopies the count or skips an id, GitHub text can reach the planner unscanned. On the current engine the overlord counts the scan results itself, by judgment. Every check tried moves trust from one model's report to another's. Bounded impact: the facts runner never reads GitHub text itself, the scan runner gains nothing by under-reporting, and the planner has no shell, Write or Edit tools (decision 1), so unscanned text can shape a plan only as data. The commit script, git-writes-only-through-scripts and the PR showing every taken decision (decisions 3, 5, 12) still apply. The exposure is no worse than before this change, when the planner read that text itself under the boundary alone. Why the obvious fix was rejected: a check value printed by `gather-facts` and recomputed by the workflow (a hash over the routing values and content-bound ids) closes honest copy errors, but adds a hash kept in step between jq and JS, new id formats and test rewrites, and still trusts the runners against deliberate forgery. Its cost outweighs the bounded impact here. Hardening, if any, moves to PR6, where the shared lib holds the check: https://github.com/brenpike/hivemind/issues/409. standard-delivery's facts step relays `gather-facts` stdout too. The workflow parses that relay with the script's routing spec and re-checks it for consistency in code. The shared check lives in `plugin/workflow-src/lib/facts.js`. A forged relay of `external_texts`, `cut`, `delivery` or `delivery_stops` that is still consistent is the same bounded residual. No check value is added. Review findings: Codex local review findings 112d4411 and b94aaa9c on PR3.

smoke-603 N3 (the planner tries to run scripts) is not a residual: decision 1 removes the shell.

## References

- https://github.com/brenpike/hivemind/issues/409
- https://github.com/brenpike/hivemind/issues/409#issuecomment-6281842682 (S11 and S12)
- https://github.com/brenpike/hivemind/issues/409#issuecomment-6281012540 (smoke-603)
- https://github.com/brenpike/hivemind/issues/409#issuecomment-6279153393 (smoke-602)
- https://github.com/brenpike/hivemind/issues/409#issuecomment-6258711406 (smoke-414)
- https://github.com/brenpike/hivemind/pull/419#discussion_r4320879668, https://github.com/brenpike/hivemind/pull/419#discussion_r4320879672, https://github.com/brenpike/hivemind/pull/419#discussion_r4320992893, https://github.com/brenpike/hivemind/pull/419#discussion_r4321114456 and https://github.com/brenpike/hivemind/pull/419#discussion_r4321114462 (the review findings behind the step invariants)
- https://github.com/brenpike/hivemind/issues/408
- https://code.claude.com/docs/en/plugins/loading ("Find plugins on disk": the plugin cache layout)
- https://code.claude.com/docs/en/permissions (Read rule path anchors, including `~/`)
- `docs/adr/0010-permission-allowlist-posture.md` ("## Amendment 2026-10-20: tool grants and prompts for workflow agents")
- `docs/adr/0029-default-pr-watch-and-idle-window-lifecycle.md`
- `docs/adr/0035-one-script-per-workflow-engine.md`
- `docs/adr/0036-analysis-only-first-workflow-on-script-engine.md`

## Amendment 2026-10-23: question keys, blocked stops and the question template

This amendment covers issues 433, 434 and 431, under epic 435. It updates three places in place: the Consequences line on planner questions, the deferred item on delivery-tail questions, and Risks residual (b). ADR-0036 gains a matching amendment for its decisions 7 and 16. The rest of ADR-0037 is unchanged.

- **Every question key is derived from its kind, a scope and the text shown (issue 433).** Root cause: a key built per call site from a hand-picked subset of fields. It was too narrow for local review findings 7578f16f and 0c804e49, and too wide for issue 433. Plan acceptance was keyed on the plan summary, which the planner's revise step rewrites when it records the reply, so the settled question was asked again until the pause limit. Decided: every question key is derived in `resolveDecision` from three parts: its kind; a scope; and the exact text `renderQuestions` shows. The scope is the pass for most kinds, the pass and the whole plan for both plan acceptances, and the run for `trunk_stale` and `external_effect`. Plan acceptance is asked only when no other question of the pass is open. A reply that settles it runs the plan result it showed, never the revise output. Eliminated class: no field list exists, so an answer cannot carry over to a question shown with other text, and a rewrite the user cannot see cannot re-ask it. The key binds what a question shows, not everything a plan does: the plan acceptance question shows the plan summary as its verbatim text, so a settled acceptance runs the whole plan result it was shown with (see the residual on plan acceptance below). Rejected: a field-subset key (complete-the-known-set), a plan digest compared with the adopted revise output (a summary rewrite re-asks, issue 433), and a prompt rule, which is a promise, not a control. Text: `resolveDecision`, `resolvePlanAsks` and `runPlanningPass` in `plugin/workflow-src/standard-delivery/main.js`, rows SD-09 and SD-52.
- **Planner questions get a key.** A planner question is keyed like every other question: its kind, the pass, and the exact text `renderQuestions` shows for it. Consequences: a settled planner question raised again with any visible change is asked again, within the pause limit, and at the limit the run ends blocked (below). An accept reply that also asks for a change runs the plan as shown. Acceptance can cost one more pause when other questions are open. Rejected: a key on the brief id, which the model writes, or on a label like Q1, which moves with the order of the questions. Amended 2026-10-25 (issue 453): standard-delivery has no pause limit, so such a question pauses again in the next round (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- **Residual: plan acceptance shows the summary, not the plan.** Amended 2026-10-24 (issue 445): the question no longer shows the summary. It shows one line built in code from the plan, its PR title, step count and branch, and says the full plan is in the run's per-agent results; the bound and the rejected options below stand (see Amendment 2026-10-24: short run messages). Root cause: `buildPlanAcceptanceBrief` has shown `plan.summary` as its verbatim text since PR8 (D1), so the user approves the summary while the run executes the plan's steps, files, branch, versioning and reversible effects. Local review finding 8fe07586 on this branch raised it. Inherited: this amendment changes only the key and which plan result runs, the one shown, never what the question shows. Bounded impact: at the default autonomy level `plan_acceptance` is taken and never shown, and `remediation_plan_acceptance` always asks. Either way the steps run only on the working branch, the commit script commits only each step's files (decision 12), every irreversible effect is asked on its own with its exact text (row SD-11), and the reversible effects and every taken decision are in the final message and on the PR before the user merges (decision 3). Rejected: showing the whole plan in the question. A multi-step plan competes with the question for the pause message size budget (`plugin/workflow-src/lib/result.js`), so a compact form would cut the text the user approves, it undoes the ask-first template of issue 431, and at the default level no acceptance question is shown at all, so it is not the approval boundary. Link: https://github.com/brenpike/hivemind/issues/433. Amended 2026-10-25 (issues 441, 445 and 452): the question shows a short problem built in code and a detail block with the plan's `digest` and one line on what the plan touches, with no pointer to per-agent results, and `remediation_plan_acceptance` asks only when a `remediation_gate` flag is set (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)).
- **An irreversible effect is asked again when its text changes.** The `external_effect` key is the shown text, which holds the effect's exact summary, with the run and the full step id as scope. The shown step id is cut to its first 16 code points for the message only, so two steps whose ids share that prefix stay two questions (PR #458 review). Reason: the user approves an irreversible effect word for word, so a changed text is a new question the user must approve (decision 3). Asking it again is the intent, not the bug. Text: `resolveExternalEffects` in `plugin/workflow-src/standard-delivery/main.js`, row SD-11. Amended 2026-10-28 (local review finding 7703cd64): the question names no step id, so no step id is cut. The key still holds the run and the full step id as scope (see Amendment 2026-10-28: one message shape (issue 460)).
- **A delivery run that stops with questions open ends blocked (issue 434).** Before, a run that reached the pause limit, held replies too long to carry, had an exact question too long to show whole, or asked after the last wave (stop reason `before_pr`) ended complete with the questions listed, so complete did not mean a pull request existed. Decided: each of these stops ends blocked, lists the questions still open, and puts one next-action line right after its first block. The line says to run the request again with the answers in it. When the run made commits, it names the branch and says the new run plans what is left from the commits on it, and at a `before_pr` stop it also says the pull request can be opened from those commits. Amended 2026-10-23 (issue 444): the `before_pr` line no longer offers a pull request, because a gate may not have held on those commits. It says no pull request opens until every gate holds on them (see Amendment 2026-10-23: local review holds the pull request on every path). This covers the tail asks: the bump, validation and gate rerun limits, and the local review questions. Only the PR step ends complete, so complete always means a pull request exists. analysis-only is out of scope and still completes (ADR-0036 amendment 2026-10-23). Text: `nextActionLine` and `finishOpenQuestions` in `plugin/workflow-src/standard-delivery/main.js`, rows SD-09, SD-20, SD-23, SD-27, SD-37 and SD-51. Amended 2026-10-25 (issue 453): this stop kind was keyed on where a question came up and on a round count, and that key is gone. standard-delivery has no pause limit and no `before_pr` stop: every open question pauses, the tail asks included, and the reply resumes the same run. Only `reply_size` and `exact_text_size` still end the run blocked with questions open, and `nextActionLine` has one form for both. Complete still always means a pull request exists (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)). Amended 2026-10-28 (local review finding 49be981e): `nextActionLine` is gone. `finishOpenQuestions` in `plugin/workflow-src/standard-delivery/record.js` ends the stop as one cause with next action `answer` through `finishDeliveryBlocked` and `finish`, so the Next line is `nextStepLine('answer')`, "Next: run the request again with the answers in it." It no longer names the branch or says the new run plans what is left. With commits, the branch line that every blocked end shows names the branch (see Local review finding 49be981e).
- **A guard against a settled question coming back.** A settled plan acceptance freezes its plan result, and `trunk_stale` is keyed on the pass facts, so neither can come back within a pass. If a pause round would still show a settled `plan_acceptance`, `remediation_plan_acceptance` or `trunk_stale` question, that is a key defect and a workflow defect: the run neither pauses nor counts the round toward the pause limit, and ends blocked naming the question kind. The guard fails loudly where the old code looped until the limit. It leaves out `external_effect` and planner questions, whose changed text is a new question by design. Text: `runPlanningPass` in `plugin/workflow-src/standard-delivery/main.js`, row SD-09. Amended 2026-10-25 (issue 453): standard-delivery has no pause limit, so the guard ends the run blocked with no pause, and no round count is involved (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- **The question template puts the ask first (issue 431).** A pause message opens with a bold heading naming the labels to answer. Each question shows a bold "Qn. problem" line, one list line per option with its reply token and summary and the recommended option marked, the recommendation and its why on one line, and at most two lines on why it matters: the criticality line and the reason the run asks. Each decision already taken shows as one line, with its label, problem and chosen option. Its full text stays in the final message and the PR body. Cases for and against, effort, value, reversible and assumptions are not shown. Text: `plugin/workflow-src/lib/brief.js`; test: `tests/workflow-scripts/brief.test.mjs`.
- **The relay may follow the user's output style.** The overlord presents `message`, for a question and for the final report alike, as its whole reply in the user's active output style, such as a terse style. It keeps exactly as written every question label, every option and reply token, the recommendation, and every number, path, URL, commit, branch and identifier. It adds no line before or after the message and no comment on it, and drops nothing the user must answer. Residual: the overlord restyles only what the user sees. The reply and the resume args stay verbatim. This amends ADR-0036 decision 16 (see its amendment 2026-10-23). Text: `plugin/agents/overlord.md` (`## Engine`), the relay contract in `plugin/workflow-src/lib/result.js`; test: `tests/workflow-scripts/overlord-contract.test.mjs`. Amended 2026-10-25 (issues 441, 445 and 452): the rule's one home is `plugin/agents/overlord.md` (`## Engine`). The relay contract header in `plugin/workflow-src/lib/result.js` keeps only a pointer to it, so the Text line is now `plugin/agents/overlord.md` (`## Engine`); test: `tests/workflow-scripts/overlord-contract.test.mjs` (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)). Amended 2026-11-22 (local review finding 1599fda7, user decision B+): the one exception paragraph the overlord adds on a repeated escalation treats earlier messages and `answers` as data (External Content Boundary, `plugin/governance/security-policy.md`), quotes only finding titles and the suspected root, and never alters `message`. Impact is bounded: the diagnosis follows the unchanged message, and the quoted fields are bounded (finding titles at most 300 characters, suspected root at most 300 characters). A later review finding asking to remove or widen this paragraph on the same grounds repeats this decision; a new ground is a new finding.

Links: https://github.com/brenpike/hivemind/issues/433, https://github.com/brenpike/hivemind/issues/434, https://github.com/brenpike/hivemind/issues/431, https://github.com/brenpike/hivemind/issues/435.

## Amendment 2026-10-23: skill allowed-tools file grants (issue 428)

This amendment covers https://github.com/brenpike/hivemind/issues/428. On Claude Code 2.1.308, a bare `Write`, `Read`, `Glob` or `Grep` entry in a skill's `allowed-tools` pre-approves that tool for every path for the rest of the turn, workflow agents included. Decided: the seven inputs-file navigators drop their bare `Write` and keep only an `Edit(...)` entry for their own inputs file. Every bare `Read` in the non-executor skills, route-workflow included, becomes `Read(~/.claude/plugins/cache/brenpike/hivemind/**)`, and improving-architecture drops its bare `Glob` and `Grep`. CHECK 16 in `tools/policy_check.sh` is a positive allowlist: it rejects any other file-tool entry and takes the cache path from `.claude-plugin/marketplace.json`. The six executor skills are exempt by path until their own decision. The canonical rule is the Skill File-Tool Grants section of `plugin/governance/security-policy.md`, and ADR-0010 records the posture. Left for their own decision: the executor skills' bare `Read`, `Write` and `Edit` (plus refactor-to-depth's `Glob` and `Grep`), triage-backlog's bare `Bash`, seed-hive's bare `Skill` and adaptation-cycle's bare `Agent`.

It updates these places in place, each with a dated note:

- Decision 9: the seed template keeps its three rules and gets no Read rule. The Read rule moves into skill `allowed-tools` as `Read(~/.claude/plugins/cache/brenpike/hivemind/**)`. CHECK 16 in `tools/policy_check.sh` replaces the planned check in `tools/test_seed_hive.sh` and ties the entry to the marketplace manifest. The Text list adds the skill frontmatter and CHECK 16.
- Spike results: the S11-d row and its Spike limits paragraph point here.
- PR8 live smoke: the rows for the Read rule check and F2 point here.
- Deferred items: the row for the Read rule check is settled. No seed rule; skill entries instead; the live check is the headless test, which passed on 2026-10-23 and is recorded in ADR-0010.
- Recorded residuals: "Plugin Reads outside the default plugin cache" and "Workflow-agent searches outside the working folder prompt (PR8 live smoke F2)" are rewritten.
- Consequences: the line saying the planner's searches no longer prompt gets the same bound as the F2 residual.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/428.

## Amendment 2026-10-24: short run messages (issues 445 and 441)

This amendment covers https://github.com/brenpike/hivemind/issues/445 and https://github.com/brenpike/hivemind/issues/441. Root cause: a question pasted planner text whole into the message, the plan summary in every plan acceptance and every taken decision's full form in chat, so the ask sank under text the user did not need to read. Reasons were cut mid-word at 200 characters, a blocked result said "fix the cause" even when nothing in the repo was wrong, and a local review question named a finding without showing it.

- **A brief's verbatim shows only for an ask the workflow marks exact (issue 445).** Today the one exact ask is an irreversible effect, which the user approves word for word (decision 3). Its text shows under "Word for word:", in the full and the compact form. The plan acceptance question shows one line built in code from the plan, its PR title, step count and branch, and says the full plan is in the run's per-agent results. Eliminated class: no planner text is pasted whole into a question unless code marks it exact. Text: `renderQuestion` in `plugin/workflow-src/lib/brief.js`, `describePlanLine` and `buildPlanAcceptanceBrief` in `plugin/workflow-src/standard-delivery/main.js`, row SD-53. Amended 2026-10-25 (issues 441, 445 and 452): the plan acceptance question no longer shows that line or points to the per-agent results. Its problem is short code text, and a detail block after the questions block shows the plan's `digest.problem` and `digest.change` and one touches line: the step count, the distinct file count, the branch, and up to 5 file paths, then the count of the rest (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)).
- **Chat messages show each taken decision on one line (issue 445).** A pause shows each taken decision as its label, problem and chosen option. The final message shows each as its label, problem, chosen option and why, the why made one line and cut at a boundary. The PR body and the reuse comment keep the full form with the text it accepted, so decision 15 and the PR8 live smoke D1 row still hold on the PR. analysis-only shows the one-line form too. Text: `renderDecisionsCompact` in `plugin/workflow-src/lib/brief.js`, `toMessageBlock` in `plugin/workflow-src/standard-delivery/main.js`, `finishComplete` in `plugin/workflow-src/analysis-only/main.js`.
- **Reasons are quoted whole up to 600 code points, and cut only at a boundary (issue 445).** `describeReason` quotes a planner, worker, gate edit or validation reason whole up to `maxReasonLength()`, 600 code points. Every excerpt and every blocked lead that is too long is cut by `cutAtBoundary`: after the last sentence end that fits, else before the last whitespace, else at the limit, never inside a surrogate pair. A cut quote ends with the mark " (cut)". Other excerpts keep the 200 code point bound. Text: `cutAtBoundary`, `quoteDiagnostic` and `describeReason` in `plugin/workflow-src/lib/result.js`, `buildBlockedLead` in `plugin/workflow-src/standard-delivery/main.js`.
- **A blocked step names its next action (issue 445).** The worker, bump and fix gate edit, and validation schemas carry an optional `next_action`, only with outcome blocked, from the enum `fix_cause` and `run_again`. `run_again` is for a cause outside the repo that passes with no change, such as machine load, a timeout or a network failure. It gives the fixed line "Nothing in the repo needs a fix: run the request again once the cause named above has passed, for example when the machine is idle." `fix_cause`, or no value, gives the fixed line "Fix the cause named above, then run the request again." A blocked wave says `run_again` only when every blocked worker does. The value is the step's judgment; the line is code. Text: `buildNextActionProperty` and `nextStepLine` in `plugin/workflow-src/standard-delivery/main.js`, row SD-54.
- **A local review question shows the open findings (issue 441).** The plain words of decision 17 now carry their detail. The local reviewer's user-input-required and high-severity-rejection exits return `open_findings`: every finding still open in the fix ledger, each with its `finding_id`, `severity`, `title`, `body` and `recommendation`, copied as data. The question names each finding by the first 8 code points of its `finding_id`, never the full id, states how many are open, and its detail block lists each one, every value encoded as external content. The compact form keeps the id, severity and title of each. Text: `plugin/agents/local-reviewer.md` (the exit fields), `buildReviewQuestionBrief` and `buildOpenFindingsBlock` in `plugin/workflow-src/standard-delivery/main.js`. Amended 2026-10-25 (issues 441, 445 and 452): each open finding is now `finding_id`, `severity`, `summary` and `recommendation`, the last two short fields the reviewer writes for the user, and `title` and `body` are gone, so no Codex body reaches a question. The detail block shows the reviewer's `question` or `rationale_text`, its `recommendation_text`, and up to 5 open findings, then one line counting the rest (see Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)). Amended 2026-10-28 (issue 460): `open_findings` and the detail block are gone. A local review question is the reviewer's own `user_question`, with its own options (see Amendment 2026-10-28: one message shape (issue 460)).
- **The contract rows moved to `contract.js`.** `contractRows()` is test data, so it moves from `main.js` to `plugin/workflow-src/standard-delivery/contract.js`. The build reads only `meta.js` and `main.js`, so the rows never reach the built script, and the tests load the file and require each row's check to be a function of the built script. The 190,000 character budget of decision 18 holds unchanged, with room for this fix. Text: `plugin/workflow-src/standard-delivery/contract.js`, `tests/workflow-scripts/standard-delivery.test.mjs`.

It updates these places in place, each with a dated note:

- Step invariants: the Text line names `contract.js` as the home of the contract table.
- Amendment 2026-10-23, the residual "plan acceptance shows the summary, not the plan": the question now shows the line built in code and the pointer to the full plan. Its bound and rejected options stand.
- Risks, step text in a blocked message, residual (b): verbatim shows only for exact asks.
- PR8 live smoke: the D1 row says the exact text stays in the PR body and the reuse comment and leaves the final message.
- Deferred items: the row on delivery-tail questions names the open findings detail.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/445, https://github.com/brenpike/hivemind/issues/441.

## Amendment 2026-10-23: local review holds the pull request on every path (issue 444)

This amendment covers https://github.com/brenpike/hivemind/issues/444, under epic https://github.com/brenpike/hivemind/issues/442. It updates one place in place, with a dated note: the issue 434 bullet of the amendment on question keys, blocked stops and the question template. It also adds one Deferred items row, for the state-machine gates residual below. The rest of ADR-0037 is unchanged.

- **Root cause.** The rule for which local review exits hold the gate before a pull request lived only inside the two engines: `localReviewRoutes()` in the workflow script and the `local_review` transitions in `plugin/workflows/standard-delivery.json`. A path outside both read its PR preconditions from workflow.md (PR Requirements) and the open-plan-pr checklist. Both named validation and the version bump, but not local review. The issue 428 run shows the effect. Its delivery tail stopped blocked, and the overlord finished the tail by hand. It ran the local reviewer with an iteration limit of 1, which no rule allowed. The reviewer fixed a high-severity finding in that round and returned `max-iterations-reached`. The overlord took that exit as a pass and opened PR 443, so the fix reached the pull request unreviewed. Also, at a `before_pr` stop the script's own next-action line said the pull request can be opened from those commits, even when a gate had not held on them. The state machine also sent `diminishing-returns` straight from `local_review` to `open_pr`, so an advisory nobody took could open the pull request.
- **One home for the gate rule.** workflow.md (PR Requirements) is the one statement of which local review exits hold the gate and which hold nothing. Other text points to it and does not restate it (P20). The open-plan-pr checklist checks it, and its stop list names it. Rejected: a copy of the exit list in each consumer, since a second copy drifts (P22).
- **The `before_pr` line no longer offers a pull request.** It says no pull request opens until every gate holds on those commits.
- **The reviewer limit is fixed at 10.** The local reviewer's iteration limit is always the `max_iterations` value of its Input Contract. A delegation that asks for any other limit, under any key name, ends blocked at initialize. Before, a caller could lower the limit with no rule allowing it, so `max-iterations-reached` could follow a single round. Amended 2026-11-11 (issue 563): the limit stays 10 (see `docs/adr/0041-local-review-class-fix-in-round.md`, decisions 2 and 5).
- **Diminishing returns follows the two-round rule.** The reviewer honors a `diminishing-returns` verdict only when the fix-ledger shows this iteration and the one before it each found only unusual-setup edge cases or wording findings. A finding that needed a real fix resets the count. So the exit never fires at iteration 1, and never right after a real fix made in the same round.
- **Diminishing returns waits for a decision on the state machine.** `local_review` sends `diminishing-returns` to the overlord decision state `diminishing_returns_decision`, which the `diminishing_returns_exit` row of `plugin/references/decision-autonomy-table.json` resolves. Only its `taken` outcome reaches `open_pr`. `not_taken` and `blocked` end the run at `blocked`, before the pull request, as an ask does on the script (SD-38). The definition moves from version 3 to version 4, so a run resumed from version 3 meets the version-skew doors. Rejected: keeping the direct route and recording the state-machine path as a judgment residual, because a declarative state closes it. Rejected: sending `not_taken` back to `local_review` or to `review_remediation_plan`, because a terminal route cannot reach the pull request or loop, and it matches the script.
- **Eliminated class.** A pull request opened from commits whose local review did not hold the gate, on any path that reads workflow.md: the workflow script, the state machine, or a step taken by hand. A test fails when the script table, the state machine or the workflow.md statement disagree. The only state-machine transitions into `open_pr` are `local_review` `clean`, `diminishing_returns_decision` `taken` and `local_review_decision` `skipped`, and a test fails on any other. Amended 2026-11-07 (issue 549, PR 2): the one exception is a draft PR the script opens at a loop cap, with local review not held; it names the reason and lists the open findings (see Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2)). A ready PR still needs the gate. This class does not cover a commit made after an earlier gate on the state machine; see "Recorded residual: state-machine gates" below.
- **Text homes.** `plugin/governance/workflow.md` (PR Requirements). `plugin/skills/open-plan-pr/SKILL.md` (the checklist and the stop list). `plugin/agents/local-reviewer.md` (The Loop, steps 1 and 9). `nextActionLine` and `localReviewRoutes` in `plugin/workflow-src/standard-delivery/main.js`, rows SD-23 and SD-35. `plugin/workflows/standard-delivery.json` (`local_review` and `diminishing_returns_decision`). The `diminishing_returns_exit` row of `plugin/references/decision-autonomy-table.json`. The policy fixture `tests/policy/safety-pr-requires-local-review.json` pins the workflow.md statement and its consumers.
- **Residual: the hand path stays a judgment path.** Root cause: review questions in the delivery tail have no reply path on the script, so a blocked tail can still be finished by hand. That path is gated by workflow.md and the open-plan-pr checklist, which a model reads and follows. They are not a control the script enforces. Bounded impact: every pull request is in front of the user before merge. The residual goes away when https://github.com/brenpike/hivemind/issues/441 gives review questions a reply path on the script. Closed 2026-10-25 by issue 453: a review question no longer ends the run. It pauses, and the reply goes back to the local reviewer in the same run, so no tail ends on a question for a hand path to finish. Blocked stops that are not questions are out of that issue's scope (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- **Recorded residual: state-machine gates.** On the state machine, the gates run in a line: version, validation, local review, then `open_pr`. A commit made after a gate, such as a local review fix or a validation fix, does not send the run back through the earlier gates, so the pull request can open on a commit that some gate did not end on. This is inherited from main, not introduced by issue 444. Root cause: the two engines carry separate copies of one gate contract. The script holds it in `runGates` (invariant 2); the state machine holds its own copy in its transitions. Codex local review findings f08ff051, c5e393e1, a0f4552d, e0b6fa5f and 01131cd5 on this branch are members of this class. Rejected: patching the state-machine copy, because three structural attempts on this branch each surfaced the next missing invariant. Fix: slice 4 runs brood children on the script engine. After that, the state machine runs only on a refused launch, where it must stop before the pull request and ask the user. Tracked on https://github.com/brenpike/hivemind/issues/409. Bounded impact: the state machine runs only in brood children and refused launches, the local reviewer validates its own fixes, and a human reviews every pull request before merge. Closed 2026-10-24 by slice 4: brood children run the script, and the state machine stops at the `pr_confirm` user gate before the pull request (see Amendment 2026-10-24: brood children on the script engine (slice 4)). Amended 2026-11-06 (issue 541): closed in the state machine itself: `gate_check` reruns validation on a later commit, and `pr_confirm` is removed (see Amendment 2026-11-06: no user stop before the pull request (issue 541)).

Links: https://github.com/brenpike/hivemind/issues/444, https://github.com/brenpike/hivemind/issues/441, https://github.com/brenpike/hivemind/issues/442.

## Amendment 2026-10-24: brood children on the script engine (slice 4)

This amendment records slice 4 of https://github.com/brenpike/hivemind/issues/409. Root cause it closes: the two engines each carry their own copy of one gate contract ("Recorded residual: state-machine gates"), and brood children were the main user of the state machine. After this slice, brood children run the script, and the state machine for standard-delivery runs only on a refused launch, where it stops before the pull request and asks.

- **Children launch the script, which ends decision 10.** spawn-brood launches each child without `--disallowedTools Workflow`, so a child routes and launches `hivemind:standard-delivery` as ADR-0036 decision 2 says for brood children. In auto mode the classifier launches the workflow with no prompt. Text: `plugin/skills/spawn-brood/scripts/spawn-brood.sh`, `plugin/skills/spawn-brood/SKILL.md`.
- **Detached boot.** Each worktree is created with `git worktree add --detach` at the resolved base commit, and spawn-brood creates no strain branch. The child's planner names its own working branch (decisions 2 and 14), as the user decided earlier. The manifest carries no per-strain branch. Text: `plugin/skills/spawn-brood/scripts/spawn-brood.sh`, `plugin/references/brood-ledger-model.md`.
- **task.md carries data only.** It holds the data-boundary preamble first, then a data-only block of brood metadata and the strain description, with no instruction to the child. Reason: the harness relays the request to every workflow agent and tells each one that it wins over its task (decision 24), so an instruction in task.md would reach every runner. Text: `plugin/skills/spawn-brood/scripts/spawn-brood.sh`, `plugin/skills/spawn-brood/SKILL.md`.
- **The facts file is started-evidence.** A script run writes no run ledger (decision 2), so a gather-facts output file under the child worktree's `.hivemind/facts/` now counts as started-evidence beside a run-ledger `state.current`. One shared function, `hivemind_detect_facts_evidence`, serves spawn and the brood-status dashboard, so the two cannot disagree. Neither source can come from the base: the run-ledger leaf is keyed by the run id spawn generates from the brood GUID, and spawn refuses a strain whose new worktree already holds `.hivemind/facts`, so every facts file spawn or brood-status reads was written after launch. That proves when the file was written, not that gather-facts wrote it (see Recorded residuals below: "A process that runs after launch can write a facts-shaped file"). A hostile-base test in `tools/test_brood_compat.sh` pins this. The user chose this on 2026-10-24 over a started marker written by the child, because it reuses ground truth the engine already writes, and because a marker would need an instruction in task.md, which must stay data-only. Text: `plugin/skills/_shared/brood-state.sh` (`hivemind_detect_facts_evidence` and the pre-launch guard `hivemind_brood_facts_absent`; moved there from `ledger-project.sh` on 2026-10-24, finding 3918bfb0 below), `plugin/skills/_shared/brood-status-derive.sh`, `plugin/skills/spawn-brood/scripts/spawn-brood.sh`; tests: `tools/test_shared_libs.sh`, `tools/test_brood_compat.sh`.
- **Auto mode and remote control, by user decision on 2026-10-24.** Children launch with `claude --permission-mode auto` in place of bypass mode. After the manifest is written, spawn-brood turns on remote control (`/rc <short>`) for each strain that showed started-evidence and was alive when spawn ended, through `rc-brood.sh --only`, so it reuses the enable-brood-remote pane-id delivery. A remote-control failure prints a warning line and changes neither the manifest nor the exit code. The user owns monitoring the brood. On 2026-10-24 the user rejected Codex local review finding d570f77e on this branch. That finding said remote control needs an explicit request, as base ADR-0027 says. The user confirmed default-on spawn-time remote control as their decision. This is the user's chosen exception to the stop calibration for brood children: a bypass child never stopped on a permission check, and now a classifier pause can stop a child until the user answers it through remote control or the attach line. ADR-0017 and ADR-0027 record the matching amendments, and ADR-0035 decision 12 lands with this slice. Text: `plugin/skills/spawn-brood/scripts/spawn-brood.sh`, `plugin/skills/enable-brood-remote/scripts/rc-brood.sh` (`--only`).
- **The state machine stops before the pull request (definition version 5).** `plugin/workflows/standard-delivery.json` gains the `pr_confirm` user gate. Every route that reached `open_pr` (`local_review` `clean`, `diminishing_returns_decision` `taken` and `local_review_decision` `skipped`) now reaches `pr_confirm`. The overlord shows the commits made after each gate ended and asks. Only `approved` reaches `open_pr`; `rejected` ends at `blocked` and `cancelled` at `cancelled`. The definition moves from version 4 to version 5, so a run resumed from version 4 meets the version-skew doors. The local-reviewer note that pointed at the old route into the pull request now points at the gate. This closes "Recorded residual: state-machine gates" on the only remaining fallback path, a refused launch: the state machine can still open a pull request on a commit some gate did not end on, but only after the user has seen those commits and approved. Text: `plugin/workflows/standard-delivery.json` (`pr_confirm`), `plugin/agents/local-reviewer.md`; test: `tests/workflow-scripts/standard-delivery.test.mjs`. Amended 2026-11-06 (issue 541): superseded by `gate_check`, definition version 7; `pr_confirm` is removed.
- **Spike S8 is not needed.** S8 asked which base a worktree made for a workflow would start from. Brood children stay separate Claude Code sessions in their own worktrees (ADR-0007), created by spawn-brood at the resolved base commit, so no workflow creates a worktree.
- **Disposition of the #409 review comments.** https://github.com/brenpike/hivemind/issues/409#issuecomment-6385534658: the pre-PR state-machine copies of the gate contract now sit behind the `pr_confirm` user gate on the refused-launch path, and they retire with the state machine in slice 5. https://github.com/brenpike/hivemind/issues/409#issuecomment-6385027849: the post-PR version gate stays slice 3, with post-PR remediation on the engine. Amended 2026-11-06 (issue 541): those copies now sit behind `gate_check`, not a user gate.
- **hatchery-dispatch stays on the state machine.** Splitting a request into strains is the hatchery-dispatch workflow, which this slice leaves on the state machine. It is slice 5 scope, with the retirement of the JSON engine. The plan schema keeps no brood delivery (decision 14).
- **Same-user brood children are not a security boundary, by user decision on 2026-10-24 (option A).** Codex local review findings 9679f16f, 3918bfb0, 5e027e2f, 3ca37915 and d03f1570 on this branch share one class: each assumes a hostile brood child, or a race by one, that swaps a symlink or renames a file or directory in the coordinator checkout between a check and a later read or write. Brood children run as the same OS user as the coordinator, with full filesystem access, in auto mode, so a hostile child can edit coordinator files directly and needs no race. The user settled the class by this threat model, not by more hardening: findings that assume a hostile same-user child, or a race by one, are outside the threat model and are rejected. Recorded in `plugin/governance/security-policy.md` (Trust-Boundary Discipline, item 3). Removed, with their tests and policy pins: the verified directory-handle helpers in `plugin/skills/_shared/containment.sh`, which returns to main's content; spawn-brood's handle writes, handle cleanup and task paste from memory; the handle walk and the descriptor-identity read in `brood-state.sh`; the one-time snapshot of the coordinator settings, whose only job was stopping a swap between steps; and CHECK 17 in `tools/policy_check.sh` with its pin `tests/policy/safety-brood-state-reader.json`. Kept: the exact tmux `=session` and pane-id targets (finding eadbd5d2); the `settings.local.json` leaf guards, both the child-side guard against a symlink committed in the base and the coordinator-side refusal of a symlinked or non-regular file before any worktree exists; one read of the spawn inputs file into one snapshot, parsed once; the manifest temp file created exclusively under a random name (finding 0c6b006b), which stops a stray file at the temp path from redirecting the write; the accident-level checks for a stray symlink, a non-regular file, a NUL byte and several JSON documents; and the one shared brood-state reader below. Text: `plugin/governance/security-policy.md`, `plugin/skills/_shared/containment.sh`, `plugin/skills/_shared/brood-state.sh`, `plugin/skills/spawn-brood/scripts/spawn-brood.sh`; tests: `tools/test_shared_libs.sh`, `tools/test_brood_compat.sh`.
- **Every coordinator read of brood state goes through one reader.** Root cause: each coordinator script that read brood state wrote its own read. These were the brood-status projector's manifest and child-ledger reads, the collector's second read of the manifest for its brood-id check, `rc-brood.sh`'s manifest read, the `brood-discover.sh` glob, and the path-based readers in `ledger-project.sh` and `manifest-json.sh` that spawn-brood also used. Each relied on jq or a separate `tr` or `wc` pass to catch a NUL byte, and each repeated the same checks. The fix: one sourced library, `plugin/skills/_shared/brood-state.sh`, is the only code that reads brood state. It takes identifiers (a checkout root and a brood id, or a worktree root and a run id) and derives every location from them. It tests each directory component under the canonical root, refuses a symlinked or non-directory component and a symlinked or non-regular leaf, reads each file once, refuses a NUL or any other raw control byte, and parses that same snapshot as exactly one JSON document. Every consumer moved onto it: the projector takes a brood id instead of a manifest path and prints a `BROOD` line with the manifest's validated `brood_id`, so the collector never opens a manifest; the brood listing, `rc-brood.sh`, and spawn-brood's child-ledger, facts-evidence and pre-launch facts-guard reads use it too. A symlinked or non-directory `.hivemind/broods` is a blocker, not an empty list. The path-based readers in `ledger-project.sh` and `manifest-json.sh` were deleted. Why the reader stays after the threat-model decision: it is smaller and simpler than the scattered reads it replaced. With the handle code removed, `brood-state.sh` has 375 lines, and the path-based readers it replaced in `ledger-project.sh` and `manifest-json.sh` had 411, before counting the per-script reads in the brood-status scripts and `rc-brood.sh`. The checks are accident-level data hygiene, not isolation (see the bullet above). Text: `plugin/skills/_shared/brood-state.sh`, `plugin/skills/brood-status/scripts/brood-status-project.sh`, `plugin/skills/brood-status/scripts/brood-status-collect.sh`, `plugin/skills/brood-status/scripts/brood-discover.sh`, `plugin/skills/enable-brood-remote/scripts/rc-brood.sh`, `plugin/skills/spawn-brood/scripts/spawn-brood.sh`, `plugin/governance/security-policy.md` (Trust-Boundary Discipline, item 3); tests: `tools/test_shared_libs.sh`, `tools/test_brood_compat.sh`, `tools/test_script_bootstrap.sh`.

Recorded residuals:

- **The dashboard of script-engine children.** Root cause: the brood-status claimed-state columns come from a child's run ledger, and a script run writes none (decision 2). The facts file shows that a child started, not where it is. Bounded impact: for a script child the claimed-state columns stay blank, and a paused or blocked child shows `running` while its session lives. This is display only: the child is reachable by remote control or the attach line, and its pull request, when it opens, shows on the dashboard. Why the obvious fix was rejected: a state file written by the child needs an instruction in task.md, which must stay data-only (decision 24), or a run record, which decision 2 rejects.
- **Strains still starting when spawn ends get no remote control.** Root cause: spawn-brood sends `/rc` only to strains with started-evidence and a live session when it ends, because a keystroke sent to a child that is still booting can land in a boot dialog or in the task input. Bounded impact: such a strain gets a `remote: skipped` line and runs on, reachable by the attach line, until the user asks for `hivemind:enable-brood-remote`, which reaches every live strain. Why the obvious fix was rejected: holding spawn open until every strain starts makes one slow child delay the whole brood past the started-evidence window, and sending `/rc` blind risks the swallowed paste above.
- **Hosts where auto mode is unavailable.** Root cause: auto mode depends on the account and on the classifier model (reason 1 of ADR-0017's #170 amendment). Where it is unavailable, the child starts in manual mode. Bounded impact: the child waits at its first prompt, writes no started-evidence, shows `starting`, and gets no remote control. Nothing runs past the prompt without the user, and the attach line reaches it. Why the obvious fix was rejected: falling back to bypass mode brings back the unattended blast radius this slice removes.
- **A process that runs after launch can write a facts-shaped file.** Root cause: started-evidence is a file found by path and name shape, tied to no run. The pre-launch absence guard proves only that a later file was written after launch, not that gather-facts wrote it. The run-ledger source has the same exposure, because task.md carries the run id. The class is inherited: on main, any process in the child worktree could write the run-ledger `state.current`. Bounded impact: the possible writers are base-tree code, such as a SessionStart hook or an MCP server, which runs only under the base-trust precondition in `plugin/governance/security-policy.md` (Brood Spawn Bypass-Mode Mitigation), the child itself, or a process with the user's own rights. The effect is on coordination only: spawn and the dashboard show a false `running`, spawn skips its bare-Enter nudge, and `/rc` can reach a child that is still booting. Nothing is committed, pushed or merged on that basis, and the user owns monitoring the brood. Why the obvious fix was rejected: a spawn-generated nonce checked inside a record the workflow writes would have to reach the child through task.md or the launch args, where the same writers can read it, so it moves trust without closing the class. It would also change the gather-facts output contract and the data-only task.md of decision 24. Per the initiative rule, no check is stacked on a class this engine cannot close. Linked findings: Codex local review finding 3a8c859b on this branch, and round-one finding 24808b07 of the same class, whose fix ae8f27f closed only the pre-launch base-tree source.
- **Spawn inputs carry no byte limits.** Root cause: `spawn-brood.sh` checks the inputs file's JSON syntax, its required fields and the value classes of `name`, `base` and `overlap_risk`, but sets no byte limit on the file or on any field: `description`, `overlap_details`, `workflow_hint`, `hatchery.run_id` and `hatchery.workflow`. Each value is read through a jq command substitution. After launch, the manifest jq call gets each one as an `--arg`. One field over the Linux per-argument limit (128 KiB, `MAX_ARG_STRLEN`) fails that call, so the run prints its `recovery:` line naming every live session and exits 1 with no manifest. The class is inherited: the 7.0.5 release has the same reads and the same post-launch `--arg` call. Bounded impact: the navigator writes the inputs file from task text the human approved before spawn (`plugin/governance/security-policy.md`, Brood Spawn Bypass-Mode Mitigation control 2). The human sees any oversized text at that approval. Every failure stays in the operator's own sessions and worktrees, the `recovery:` line names each live session, and nothing is committed, pushed or merged because of it. Why the obvious fix was rejected: byte limits add new pre-flight stops and change the spawn-brood inputs contract, with thresholds that would be arbitrary, for text a trusted author wrote and a human approved. Per the initiative rule, no check is stacked on this branch for an inherited class. Promotion: if spawn inputs ever come from a source the human did not approve, this residual becomes a tracked issue with the same scope. Linked findings: Codex local review finding 86d817fb on this branch (round s6, iteration 1).

It updates these places in place, each with a dated note:

- Scope: the interim start of brood children has ended.
- Decisions 10, 14 and 20.
- Settled ADR-0035 open items and ADR-0036 deferred items: the two brood rows.
- Deferred items: the brood, S8 and auto mode row, and the state-machine gates row, both closed.
- Recorded residuals: the brood sentence of "An effect outside the repo that the plan does not declare".
- Amendment 2026-10-23: local review holds the pull request on every path, "Recorded residual: state-machine gates": closed.
- This amendment, on 2026-10-24 for finding 3918bfb0: the new bullet "Every coordinator read of brood state goes through one reader", and the Text pointer of "The facts file is started-evidence", which moves to `brood-state.sh`.
- This amendment, on 2026-10-24 by the user's threat-model decision (option A): the bullet "spawn-brood reads and writes only through checked handles" is replaced by "Same-user brood children are not a security boundary"; "Every coordinator read of brood state goes through one reader" is rewritten without verified handles or a policy check; and the recorded residuals "Launching in a directory", "Limits of the verified-handle helpers" and "The state-machine ledger writers" are removed, settled by that threat model.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/409, `docs/adr/0007-fleet-children-unaware-coordinator-dashboard.md`, `docs/adr/0017-brood-spawn-mechanism.md`, `docs/adr/0027-agent-invocable-remote-control-via-description-scoping.md`, `docs/adr/0035-one-script-per-workflow-engine.md`.

## Amendment 2026-10-24: first-finding triage on the script engine (issue 448)

This amendment covers the script changes of https://github.com/brenpike/hivemind/issues/448. `docs/adr/0038-root-cause-at-the-first-finding.md` records the decisions, and `plugin/governance/remediation-doctrine.md` states the rules. The script follows the doctrine and copies none of it. The state-machine definitions are unchanged.

- **`rejected_findings` is a required review field.** The local reviewer returns every finding it rejected under a recorded decision, each with its `finding_id`, `title` and `record`, the path and section of the decision it cites. The list is empty when there are none. Each value is labelled as able to carry external content. A result without the field stops the run blocked, as any result that fails `REVIEW_SCHEMA` does. Text: `rejectedFindingTexts`, `buildFindingItemSchema`, `buildOpenFindingSchema`, `buildReviewSchema` and `buildReviewPrompt` in `plugin/workflow-src/standard-delivery/main.js`, row SD-33.
- **The review gate note gives the count.** When the review that held the gate lists rejected findings, its note adds a code-built count: "N findings rejected under recorded decisions". The pull request body and comment carry that count and no rejected-finding text, so no Codex text reaches the pull request. Text: `describeRejectedCount`, `routeLocalReview`, `resolveDiminishingReturns`, `runReviewGate` and `runGates`. Amended 2026-11-06 (local review finding 0f6d3394): the count covers every usable review of the run.
- **The details go in chat only.** The final complete message carries a detail block right after its first block, headed by that note. It names each rejected finding by the first 8 code points of its `finding_id`, with its title and record, each value encoded as external content. Its compact form keeps only the id and the title. An empty list adds nothing. Text: `renderRejectedFindingLine`, `buildRejectedFindingsBlock`, `finishDeliveryComplete` and `runPullRequestStep`, row SD-55. Amended 2026-10-28 (local review finding 7703cd64): the block names each rejected finding by its short id only, with no title and no record (see Amendment 2026-10-28: one message shape (issue 460)).
- **No zoom-out trigger.** The script sets no zoom-out trigger, and every review replan gets the same remediation reason. The planner makes the zoom-out call by judgment from the branch commits in its fresh facts (ADR-0038 decision 3). This branch's first draft keyed the reason on a run-wide flag, which made any second review replan look like a non-closing structural fix (local review finding 65415fd0), so the flag and its branch are removed. Remediation plan acceptance reads the run's taken review-routing decision instead of the flag, with unchanged behavior. Text: `requestReviewReplan`, `resolvePlanAcceptance` and `createRunState`, rows SD-39 and SD-40.
- **Only the escalation reaches the planner.** A local review that sends the run back to planning passes the planner only its `exit_reason` and the fields that `exit_reason` names. So a finding rejected under a recorded decision, the fix ledger path, the open findings and the counts never reach remediation planning. The projection is a positive allowlist drawn from the same per-exit field table the review schema uses. Text: `projectReplanReview` and `requestReviewReplan` in `plugin/workflow-src/standard-delivery/main.js`, row SD-39.
- **The rejection option text.** Option A of a `high_severity_rejection` question now says that rejecting the finding has the next run record the decision at its source, so review stops raising it. Decision 17 stands: the question still ends the run before the pull request until slice 3. Text: `buildReviewQuestionBrief`, row SD-37. Amended 2026-10-25 (issue 453): the question now pauses the run instead of ending it. Option A says local review records the decision at its source and goes on, and option B says local review fixes the finding, or sends it to the planner, and goes on (see Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)).
- **Review values carry their domain.** Each conditional array field of the review result holds at least one entry, so a field the workflow forwards to the planner or shows the user is never present but empty. `member_count` is gone from the review result, so the root-cluster escalation brief names no count and the planner gets `cluster_ids`, which no count can disagree with. `buildReviewFieldSchema` refuses a conditional field type without a domain: it throws on any type other than string, list or findings. Counts are floored at zero by the validator (ADR-0036, Amendment 2026-10-24: integers are counts). A result outside these domains stops the run blocked, as any result that fails `REVIEW_SCHEMA` does. Text: `reviewFieldTexts`, `reviewExitFields`, `buildReviewFieldSchema` and `buildReviewEscalationBrief` in `plugin/workflow-src/standard-delivery/main.js`, rows SD-33 and SD-39.

The built `plugin/workflows/standard-delivery.js` is 178,341 characters, within the 190,000 character budget of decision 18. The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/448, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: fix round files are checked by molt.sh alone (local review finding c2e0ada3)

**The finding.** Local review finding c2e0ada3 said the `files` list of a fix round result accepts empty and non-path members: blank, absolute, traversal or `.git` parts. It asked the workflow to check them.

**Decided 2026-10-25, user call: rejected.** This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4). It is not a recorded residual, because no defect is left unfixed.

**Reasons.**

- A blank member already fails `validateSchema` in `plugin/workflow-src/lib/schema.js`, which refuses a blank string for a `type: string` with no `enum` and no `minLength`.
- A traversal or absolute path reaches only `molt.sh`, whose `is_exact_path` rule in `plugin/skills/molt/scripts/molt.sh` refuses it before any change. That is the recorded design in the `plugin/workflow-src/standard-delivery/main.js` header ("Fix round files are not plan fields"). The parity test "isRepositoryPath gives the verdict of the molt.sh files rule on one corpus" in `tests/workflow-scripts/standard-delivery.test.mjs` keeps the two rules the same.
- An empty list is the designed no-change fix round, after which validation runs again (test "a fix round that commits nothing reruns only validation").
- A check in the workflow would copy the `molt.sh` rule and change no behavior. It adds surface and removes none (doctrine "## Surface-Growth Escalation"). It also names no class it eliminates, so it fails "### Closed-by-Construction Acceptance Test".

**Scope.** A finding is a REPEAT of this decision when it asks standard-delivery to check fix round `files` members for blank, empty, absolute, traversal or `.git` shape before `molt.sh`. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a fix round path that reaches a change before the `molt.sh` rule runs;
- `molt.sh` accepting a path its rule should refuse;
- the parity between `isRepositoryPath` and `molt.sh` breaking.

**Updated 2026-11-19 (PR 597).** The line feed join of issue 595 broke the ground that fix round files "reach only `molt.sh`, which applies the same rule": a file holding a line feed became two paths, and an empty file vanished or a trailing line feed was dropped, before `molt.sh` read the list. `commit.js` now refuses only a list its join cannot carry (an empty entry or one holding a line feed), not by the path rule, so files again reach `molt.sh` intact and the decision stands. See Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595), "PR 597 review finding r4636550229".

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/448, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: a suspect scan result needs no diagnostic field (local review finding 87c0420e)

**The finding.** Local review finding 87c0420e said the injection-suspect variant of `scanStepSchema` in `plugin/workflow-src/lib/facts.js` leaves `pattern_category`, `field_excerpt` and `reason` optional. It asked the schema to require them.

**Decided 2026-10-25, user call: rejected.** This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4). It is not a recorded residual, because no defect is left unfixed.

**Reasons.**

- The design is inherited from `main` and tested. On `main` the scan result schema already left the three fields optional. Commit b0f59aa added the test "a suspect with no category or excerpt still blocks" in `tests/workflow-scripts/analysis-only.test.mjs`, and `renderSuspectLine` shows "no category given" and an empty excerpt for a suspect that carries neither.
- `describeScanProblem` stops the run before planning for any suspect, whatever fields it carries. A result that fails `scanStepSchema` stops the run at the same point. So requiring the fields changes no routing, and no flagged text reaches the planner either way.
- The change names no class it eliminates, so it fails "### Closed-by-Construction Acceptance Test". It adds a check and removes none (doctrine "## Surface-Growth Escalation").

**Scope.** A finding is a REPEAT of this decision when it asks the scan result schema to require any of `pattern_category`, `field_excerpt` or `reason` on an injection-suspect result, or flags that a suspect may omit them. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a suspect that does not stop the run before planning;
- flagged text that reaches the planner;
- a suspect line that shows a value without `encodeUntrustedText`;
- scan routing that depends on those fields.

The local reviewer's own injection-suspect exit in `reviewExitFields` is out of this record's scope.

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/448, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: local review counts are display only (local review finding de83f9cf)

**The finding.** Local review finding de83f9cf said `iterations_completed`, `findings_resolved` and `findings_open` in `buildReviewSchema` (`plugin/workflow-src/standard-delivery/main.js`) are not bounded or checked against each other. It asked the workflow to check them.

**Decided 2026-10-25, user call: rejected.** This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4). It is not a recorded residual, because no defect is left unfixed.

**Reasons.**

- The design is inherited from `main`, where `REVIEW_SCHEMA` held the same three integer counts with no bound and no cross-check.
- The counts are display only. `localReviewRoutes` keys only on `exit_reason`. `projectReplanReview` keeps them from the planner, since no exit reason that replans names a count in `reviewExitFields`. They show only in the review stop message of `max-iterations-reached`, in the diminishing-returns question, and in the diminishing-returns gate note, which the pull request body and comment carry as a number.
- A negative count already fails `validateSchema` in `plugin/workflow-src/lib/schema.js` (ADR-0036, Amendment 2026-10-24: integers are counts).
- Doctrine "## Bounded-Impact Gating" assesses them as informational only. A count validator adds a check path and removes none (doctrine "## Surface-Growth Escalation").

**Scope.** A finding is a REPEAT of this decision when it asks standard-delivery to bound these counts, for example against `maxReviewIterations()`, or to check them against each other, `exit_reason`, `open_findings` or `rejected_findings`. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a count that routes the run or holds or releases a gate;
- a count that reaches the planner;
- a count that reaches the pull request text other than as the `findings_open` number in the diminishing-returns gate note;
- a negative or non-integer count that passes the validator.

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/448, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: open questions pause on both engines, and a run can be stopped (issue 453)

This amendment covers https://github.com/brenpike/hivemind/issues/453. It changes both engines and folds the post-PR watch on the current engine into the same change, by the user's call.

- **Root cause.** Whether a run paused or ended on a question was keyed on where the question came up and on a round count, not on whether an answer lets the run go on. A planner question paused up to the pause limit and then ended the run. A question after the last wave never paused: it ended the run blocked under stop reason `before_pr`. That key was inherited from the issue 434 amendment above and from decision 17. On the state machine, every planner and reviewer question outcome (`open_questions`, `user-input-required`, `high-severity-rejection`) routed to an end state: `blocked`, `user_input_required` or `review_rejected`. So an answer the user gave could only reach a new run, which planned again from the start.
- **The user's calls.** Q1: fold the watch into this pull request (option A), so the state-machine watch gets the same reply path in the same change. Q2: the question gate goes into every state-machine definition, not only the delivery and watch definitions (option A). Q3: a review that ran with an answer and then escalates carries the answer into its replan (option A).
- **Every open question pauses the delivery run (script engine).** The reply resumes the same run, and earlier agents replay from cache. standard-delivery has no pause limit: `pauseLimit()` in `plugin/workflow-src/lib/result.js` now applies to analysis-only alone, which keeps its cap. A delivery run still ends blocked with questions open only when the replies are too long to carry (`reply_size`) or an exact question is too long to show whole (`exact_text_size`). `before_pr` is gone, and `nextActionLine` has one form for both stops (Amended 2026-10-28, local review finding 49be981e: `nextActionLine` is gone, and both stops are one `answer` cause through `finishDeliveryBlocked`). A tail ask pauses through `pauseDelivery`, which now also carries the open findings detail block of a review question and each gate that did not run. Tail rounds share `run.replies` and the round numbering with planning rounds. Text: `askTail`, `isRunEnd`, `buildUndecidedAsk`, `pauseDelivery`, `runPlanningPass`, `nextActionLine` and `finishOpenQuestions` in `plugin/workflow-src/standard-delivery/main.js`, with `finishTailAsk` removed; `renderStopIntro` in `plugin/workflow-src/lib/brief.js`, which drops `before_pr`; the `pauseLimit` header of `plugin/workflow-src/lib/result.js`; rows SD-09, SD-20, SD-23 and SD-51.
- **An answer to a local review question goes back to the local reviewer.** The reply reruns the review gate on the current head, with the next `gateLabel` count and `user_answer` `{question, reply}` in its inputs block. The reviewer continues from its persisted fix ledger, so the fixed limit of 10 iterations holds across the answer. A finding the user rejects is recorded at its source per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings): the reviewer commits the record through `hivemind:molt` and goes on. A finding the user wants fixed goes through the reviewer's fix step. A reply that settles nothing returns `blocked`. The commit runner and `localReviewRoutes()` apply to the rerun as to any review run. Option A of a `high_severity_rejection` question now says local review records the decision at its source and goes on, and option B says local review fixes the finding or sends it to the planner. Text: `askReviewQuestion` (which replaces `finishReviewQuestion`), `buildReviewQuestionBrief`, `buildTailBrief` (the `other` option text), `buildReviewPrompt`, `runReviewGate` and `runGates` (`gates.answer`) in `plugin/workflow-src/standard-delivery/main.js`; `plugin/agents/local-reviewer.md` (the `user_answer` input and The Loop step 1); `plugin/governance/remediation-doctrine.md` (the write obligation in Recorded Decisions and Repeat Findings, and Engine Consumers); rows SD-32, SD-37 and SD-57.
- **Any other answer after the last wave starts a new planning pass.** The bump verdict that needs the user, the fix round and gate rerun limits, and a surfaced `validation_remediation`, `gate_rerun`, `diminishing_returns_exit`, `planner_escalation_routing` or `root_cluster_routing` ask each pause. The reply starts a new pass through the facts step (invariant 3), and its plan prompt carries an answer block `{question, reply}` as the user's decision on that question. That replan does not count against `maxReplans()`. Option B of each such tail brief now says the run plans again with the reply. Text: `replanFromTailAsk`, `resolveTailDecision`, `hasReplanAnswer`, `buildPlanPrompt`, `buildBumpIndeterminableBrief`, `buildFixLimitBrief`, `buildGateRerunBrief`, `runValidateGate`, `resolveGateRerun` and `resolveDiminishingReturns` in `plugin/workflow-src/standard-delivery/main.js`; rows SD-07, SD-26, SD-27, SD-38, SD-39 and SD-57. Amended 2026-10-29 (issue 457): the bump verdict question is gone with the bump step. A version question now comes from the validate step, and its reply runs one fix round in place and never plans again (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
- **The answer is carried into a review replan (Q3).** When the review that ran with `user_answer` returns `planner-escalation` or `root-cluster-suspected` and its routing is taken, the replan carries the same answer block beside the review block, and counts against `maxReplans()` as any review replan does. Text: `routeLocalReview` and `requestReviewReplan` in `plugin/workflow-src/standard-delivery/main.js`, row SD-57.
- **The reply sentence of decision 24.** The review prompt with `user_answer` and a plan prompt with an answer block carry the reply itself and not the fixed sentence, as the planner's revise prompt does. Every other prompt after the first reply carries the sentence. Text: `addResumeNote`, `runPlanningPass` and `runReviewGate` in `plugin/workflow-src/standard-delivery/main.js`, row SD-49.
- **The question gate on the state machine (Q2).** Every state-machine definition gains one `question` user gate, and every `open_questions`, `user-input-required` and `high-severity-rejection` transition goes there. The overlord asks the user in plain words with the options and a recommendation, records the gate outcome as the name of the state that asked, or `cancelled` when the reply cancels, and runs that state again with `user_answer`: the question as shown and the reply word for word, plus the finding's `candidate_url` when the GitHub reviewer asked. When the state that ran with an answer escalates to a planning state, that planning delegation carries the same answer. GitHub text inside a question stays external content. The new versions: `plugin/workflows/standard-delivery.json` 5 to 6 (the gate covers `plan`, `local_review`, `review_remediation_plan`, `github_review_loop` and `review_remediation_plan_postpr`), `plugin/workflows/pr-feedback-remediation.json` 3 to 4 (the gate covers `github_review_loop`, `github_reviewer_fix` and `review_remediation_plan`), `plugin/workflows/analysis-only.json` 1 to 2 (`analyze`) and `plugin/workflows/hatchery-dispatch.json` 1 to 2 (`brood_plan`). A run resumed from an older version meets the version-skew doors. Text: the four definitions; `plugin/agents/overlord.md` (`## Workflow State Execution`, the Question gate paragraph).
- **The watch takes the answer (the fold-in).** `hivemind:github-review-loop` gains a `user_answer` input, passed to the cycle-0 reviewer dispatch only. `hivemind:github-reviewer` gains the same input, matched only against the step-2 candidate URLs and never put into a command, and its reply is never posted to GitHub word for word. At step 4, a reply that keeps a high-severity rejection makes the GitHub reviewer record the decision at its source, commit and push the record with the cycle's fixes at step 7, and reply citing the record, so the candidate counts as addressed. A reply that wants the finding fixed routes it as a simple fix or a `planner-escalation`, and a reply that settles nothing returns `user-input-required` again. Text: `plugin/skills/github-review-loop/SKILL.md` (Inputs, Cycle 0 and the Dispatch contract), `plugin/agents/github-reviewer.md` (Fix Mode Input and step 4).
- **The overlord can stop a launched run.** The overlord's tools gain `TaskStop`. When the user asks to stop a launched run, from any surface including Remote Control, the overlord calls `TaskStop` with the `taskId` the `Workflow` tool returned and says in one line that the run stopped. It stops a run only when the user asks. A stopped run keeps every completed agent result, and when the user asks to go on, the overlord resumes it by name with `resumeFromRunId`, as decision 8 says. Text: `plugin/agents/overlord.md` (the `tools:` frontmatter and `## Engine`).
- **Tests and pins.** `tests/workflow-scripts/standard-delivery.test.mjs` (no pause limit, tail asks that pause, the review rerun with `user_answer`, the answer block, the replan count), `tests/workflow-scripts/brief.test.mjs`, `tests/workflow-scripts/overlord-contract.test.mjs` (the TaskStop paragraph and the Question gate paragraph), and the new `tests/workflow-scripts/state-machine-questions.test.mjs`. The policy fixture `tests/policy/safety-review-user-answer.json` (new) pins the GitHub reviewer's `user_answer` input and its consumers, and `tests/policy/safety-recorded-decision-repeat.json` pins the new write obligation of the doctrine.
- **Eliminated class.** No question ends a run on either engine. On the script, a question pauses the run while a pause can be built, and the reply goes back to the step that asked or to a new planning pass in the same run. On the state machine, `tests/workflow-scripts/state-machine-questions.test.mjs` fails the suite when any definition routes a question outcome anywhere but its `question` gate, when a gate outcome other than `cancelled` names a state that does not route a question to the gate, or when a definition declares a `user_input_required` or `review_rejected` state.
- **Surface account.** Removed: the `user_input_required` and `review_rejected` end states from the two definitions that had them, the `before_pr` stop reason, `finishTailAsk` and the delivery pause limit. Added: one `question` user gate per definition, one optional `user_answer` input on each reviewer and on the watch skill, and one answer block on the plan prompt.
- **record-state-result keeps its mapping.** `plugin/skills/record-state-result/scripts/record-state-result.sh` still maps `user_input_required` and `review_rejected` to `blocked` engine-wide. No definition now reaches either state, so the mapping is unused, and the script is unchanged.

Bounded residuals:

- **A record commit costs one more review pass.** After a reviewer commits a decision record, at least one more review pass still runs on the new commit: a Codex pass of the local reviewer's loop, or a GitHub review of the pushed commit. Bounded impact: the next pass reads the record and rejects a repeat by citing it, so the user is not asked again. Why the obvious fix was rejected: skipping the pass would let a commit through that no review read (invariant 2).
- **Tail asks at non-default autonomy levels plan again.** A tail ask that asks only at a non-default autonomy level, such as a `gate_rerun` or `validation_remediation` ask, routes its reply to a new planning pass, not back to the step that asked. Bounded impact: standard-delivery runs at the table default (decision 23), where these asks are taken, and the planner gets the answer block with fresh facts. This holds until slice 3 brings reviewer briefs and the autonomy level as `userConfig`. Amended 2026-10-29 (issue 457): version questions are excepted. Their reply runs one fix round and never plans again.
- **Two stops still end blocked.** `reply_size` and `exact_text_size` still end the run blocked with questions open, because no pause can be built. The next-action line says to run the request again with the answers in it. Amended 2026-10-29 (issue 457): these two size limits still end the run. Every other stop pauses, unless its cause is terminal, an agent failure or the launch check (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
- **A question at iteration 10.** The fixed limit of 10 iterations holds across an answer, so a review question raised at the local reviewer's iteration 10 ends at `max-iterations-reached` once the answer comes back. Why the obvious fix was rejected: a fresh count after each answer would undo the fixed limit of the issue 444 amendment.
- **A resumed state machine asks again.** A state-machine run resumed at the `question` gate asks the question again, because the ledger does not store the reply. The overlord records the outcome that names the state that asked, and that state runs again with no answer.
- **The watch's cycle count restarts.** After an answer, the watch loop's cycle count starts at 0 again, as it does after a remediation push today. Bounded impact: `max_remediation_cycles` still bounds each watch, and each answer comes from the user.
- **The analysis fallback has no pause cap.** On the state machine, `analysis-only.json` sends every `open_questions` result to the gate with no limit, while the script keeps `pauseLimit()`. Bounded impact: each round waits for the user, who can cancel at the gate.
- **The stop rests on documented contracts.** Stopping a workflow with `TaskStop` on its `taskId` rests on the documented `Workflow` and `TaskStop` contracts. No live check ran on this branch. A headless `claude -p` check that launches a trivial workflow and stops it is owed on https://github.com/brenpike/hivemind/issues/453, and the stop part of that issue stays open until it passes.

Out of scope: blocked stops that are not questions, such as a failed pull request step (https://github.com/brenpike/hivemind/issues/447), a git preflight that needs a user action, and a failed state-machine validation; and the wording of approval questions (https://github.com/brenpike/hivemind/issues/452). Amended 2026-10-29 (issue 457): on the script engine, those stops now pause unless their cause is terminal, a failed pull request step and a dirty tree at launch included. The state machine's stops are unchanged (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).

The built `plugin/workflows/standard-delivery.js` is 184,790 characters, within the 190,000 character budget of decision 18.

It updates these places in place, each with a dated note:

- Decisions 4, 17 and 24.
- Consequences: the line on planner questions.
- Deferred items: the row on post-PR remediation on the engine, and the row on delivery-tail questions, settled.
- Amendment 2026-10-23 on question keys, blocked stops and the question template: the bullets on planner question keys, the guard against a settled question coming back, and issue 434.
- Amendment 2026-10-23 on local review holding the pull request: "Residual: the hand path stays a judgment path", closed.
- Amendment 2026-10-24 on first-finding triage: the bullet "The rejection option text".
- Recorded residuals: open questions recorded as complete on the current engine (smoke-603 N1).

`docs/adr/0038-root-cause-at-the-first-finding.md` gains matching notes on decision 4, the Q1 C option and the consequence on the first rejection. The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/453, https://github.com/brenpike/hivemind/issues/434, https://github.com/brenpike/hivemind/issues/441, https://github.com/brenpike/hivemind/issues/444, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: no cumulative pause cap for delivery runs (local review finding 2884d256)

**The finding.** Local review finding 2884d256, severity high, titled "Standard-delivery no longer has a finite pause/resume bound", said the issue 453 change removed the `canPause` and `pauseLimit` guard from standard-delivery. A planner that keeps returning a changed or unsettled question then makes the loop call `pauseDelivery` again with no ceiling. It recommended a fixed, persisted cumulative pause ceiling.

**Decided 2026-10-25, user call: option A, rejected.** Keep the issue 453 design with no cumulative pause cap for standard-delivery. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4). It is not a recorded residual, because no defect is left unfixed.

**Reasons (the threat model).**

- Every new pause needs a user reply. `takeNextReply` returns the stored reply for an answered round, or the one pending reply once. A new round with no reply pauses again through `pauseDelivery`. No agent can resume a run. Only the user's reply does. So a planner that keeps asking cannot loop on its own: each round waits for the user.
- Replies are finite. `canCarry` in `plugin/workflow-src/lib/result.js` limits `resume_args` to half of the 8000 character notice budget. After a finite number of replies the run ends blocked with stop reason `reply_size`. That byte budget is the final bound.
- A tail-ask replan that does not count against `maxReplans()` always follows a user reply. A replan with no reply (`needs_replan`, a branch switch, a taken review escalation) still counts against `maxReplans()`.
- A round-count cap would reverse issue 453. Whether a run pauses or ends would again depend on a count, not on whether a question is open. It would also add surface and name no class it eliminates, so it fails "### Closed-by-Construction Acceptance Test" (doctrine "## Surface-Growth Escalation").

**Scope.** A finding is a REPEAT of this decision when it asks standard-delivery for a cap on the number of pauses, rounds or user-answered replans, or flags that no such cap exists. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a path where a pause or a replan proceeds with no new user reply;
- a resume path that bypasses `canCarry`;
- a replan with no user reply that does not count against `maxReplans()`.

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/453, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: a review answer needs no fingerprint of its question (local review finding abe9ef8c)

**The finding.** Local review finding abe9ef8c, severity high, titled "Local-review answer binding ignores changed finding content", said the local reviewer matches `user_answer` to an open finding only by `finding_id` or `title` (`plugin/agents/local-reviewer.md`, The Loop step 1). If the body, recommendation or severity of a finding changed while its id or title stayed the same, an old reply could settle a version of the finding the user never saw. It recommended a persisted fingerprint of every field the question showed, checked on resume, with the answer dropped on any mismatch.

**Decided 2026-10-25, user call: option A, rejected.** Keep the binding by `finding_id` or `title`, with no fingerprint of the question. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4). It is not a recorded residual, because no defect is left unfixed.

**Reasons (the threat model).**

- One writer. Between a review question and its answer, only the loop that asked writes the fix ledger at `.hivemind/review-loop/fix-ledger.yaml`. That loop writes the ledger before it returns the question, and the next write is by the same loop when the answer comes back to it.
- No review pass in between. The answer goes back to the local reviewer. On the script engine the reply reruns the review gate with `user_answer` (`runGates` and `runReviewGate` in `plugin/workflow-src/standard-delivery/main.js`). On the state machine the `question` gate runs `local_review` again with `user_answer`. The Loop step 1 applies the reply before step 2, so no new review pass can change a finding before the answer is applied.
- The id fixes what the question showed. A `finding_id` is the SHA-256 of the finding's file, lines and title (`plugin/skills/adaptation-cycle/SKILL.md`, step 8). The asking exit copied the ledger entry for that id into the question, and no one else writes the ledger, so the body, recommendation, severity and open findings the question showed are the values the ledger holds for that id at step 1.
- A fingerprint guards only a case this threat model excludes. It adds a stored digest, a comparison on resume and a path that asks again, and it removes nothing (doctrine "## Surface-Growth Escalation"). It names no class it eliminates inside the threat model, so it fails "### Closed-by-Construction Acceptance Test".

**Scope.** A finding is a REPEAT of this decision when it asks the local reviewer to bind `user_answer` to a fingerprint, digest or full copy of the fields the question showed, or flags that a changed body, recommendation, severity or open findings list behind the same `finding_id` or `title` could take an old reply. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a second writer of the fix ledger between a question and its answer, for example a concurrent review loop in the same checkout;
- a review pass that runs before the answer is applied.

A finding that asks to pass the fix ledger identity or path back to the reviewer on resume, such as `resume_from_ledger` or the asking review's `ledger_path`, is also a REPEAT of this decision.

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

**Scope extended 2026-10-25, user call: local review finding 2379110a.** Finding 2379110a, "P1: Local-review resume omits the ledger identity" (`plugin/workflow-src/standard-delivery/main.js`, the review rerun with `user_answer`), asked that the rerun pass the asking review's `ledger_path` back as `resume_from_ledger`. It is a repeat of this record, and the user kept the decision. Reasons:

- The fix ledger with an answer is fixed at `.hivemind/review-loop/fix-ledger.yaml`. The caller does not choose it.
- Step 1 continues from that ledger and never starts a new one. A missing ledger, a wrong last exit, or a named finding that is not open returns blocked.
- A different ledger at that path needs a second writer. That is the reopen condition of this record, and it is unchanged.
- Accepting a caller-supplied path would cut against Trust-Boundary Discipline in `plugin/governance/security-policy.md`.

**Scope noted 2026-11-11 (issue 563).** This record's scope stays the resume with `user_answer`. The replan and blocked reruns use the fixed path set in code, never a reviewer-returned or caller-chosen one (see `docs/adr/0041-local-review-class-fix-in-round.md`, decision 2).

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/453, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)

This amendment covers https://github.com/brenpike/hivemind/issues/441, https://github.com/brenpike/hivemind/issues/445 and https://github.com/brenpike/hivemind/issues/452 as one root-cause fix.

- **Root cause.** The engine built every user-facing message from pasted agent free text, because no agent result carried a short field written for the user (https://github.com/brenpike/hivemind/issues/445#issuecomment-6401203012). Where the engine bounded that text, it cut it mid-thought or quoted more of it, so the 2026-10-24 amendment on short run messages made review questions longer, not shorter. The three issues are one class: a wall of text (445), a local review question the user could not decide from (441), and approval questions with no details, or asked about a clear, reversible remediation plan (452). Inherited: the step schemas have carried no field for the user since slice 2 began.
- **Owning layer: the step result contracts.** What a message shows is owned by the step schemas, not by the code that builds messages. Each agent result that reaches a message carries a bounded field, with `maxLength` in its step schema, that the agent writes for the user. The engine shows only those fields and text built in code. Removed instead of hardened: the plan summary line, the pointer to per-agent results, and the Codex title and body in questions.
- **Eliminated class.** No agent free text reaches a message unbounded. Every agent text a message shows is a `maxLength` field the agent writes for the user. Row SD-58 holds the rule, and its test checks that every message stays within a fixed bound when every unbounded agent field (`plan.summary`, a worker summary, the validation failures) holds 5000 characters. Text: row SD-58 in `plugin/workflow-src/standard-delivery/contract.js`; test: `tests/workflow-scripts/standard-delivery.test.mjs`. Amended 2026-10-28 (local review finding 7703cd64): row SD-58 had let a value that "is cut by code" stand, so the class stayed open. That carve-out is gone. Every agent value a message shows is bounded in its step schema and shown whole, or no message shows it (see Amendment 2026-10-28: one message shape (issue 460)).
- **The plan digest (issues 445 and 452).** `plugin/references/plan-schema.json` gains a required `digest` of two plain sentences, `problem` (what the plan addresses: the request's ask, or the root cause a review found) and `change` (what the plan changes), each with `maxLength` 200 and the external content label. A plan acceptance question has a short problem built in code, with no plan summary and no pointer to per-agent results. It pauses with a detail block after the questions block: `digest.problem`, `digest.change`, and one touches line with the step count, the distinct file count, the branch, and up to 5 file paths, then the count of the rest, each value encoded as external content. Text: `plugin/references/plan-schema.json`, `plugin/workflow-src/standard-delivery/main.js`, `plugin/agents/cerebrate.md`, row SD-53.
- **Bounds on the other agent fields.** Planner question briefs gain bounds in `plugin/references/decision-brief-schema.json`: `problem` 300, each option summary 160, the recommendation's `why` 200, and `criticality.blast_radius` and `criticality.if_ignored` 160 each, each described as written for the user. A plan step id gets `maxLength` 64 and an external effect summary 300. The plan, worker, bump, fix gate edit, validation and analysis blocker fields get `maxLength` 400. Every brief built in code passes the brief schema with worst-case inputs, so the diminishing-returns, escalation and root-cluster problems embed no reviewer free text, only a short finding id and counts. Text: the two schema files, `plugin/workflow-src/standard-delivery/main.js`, `plugin/workflow-src/analysis-only/main.js`, row SD-20.
- **The remediation gate.** The plan gains a required `remediation_gate` that carries the whole Promotion Gate as `promotion_gate`, with the same three booleans as a decision brief's `gate` (`irreversible`, `architectural` and `safety`), plus two booleans of its own, `grows_surface` and `repeats_surface`. A `promotion_gate` key is true only for a plan that remediates review findings and is irreversible, architectural or safety-relevant, as the matching clause of `plugin/governance/decision-autonomy.md` (Promotion Gate) says. `grows_surface` is true only for such a plan that adds more surface than it removes (`plugin/governance/remediation-doctrine.md`, Surface-Growth Escalation), and `repeats_surface` only for one that follows a fix on the same surface that did not close its class. Each is true only while no reply in this run has accepted that condition. Every flag is false for any other plan. The planner sets them by judgment, as Remediation Zoom-Out Mode in `plugin/agents/cerebrate.md` says. Root cause of local review finding be73abc8: the first form of this gate was a narrowed copy of the Promotion Gate. It carried only clause 2 as `architectural`, and the engine hard-coded `irreversible` and `safety` to false in the remediation plan brief, so a remediation plan that could not be undone, or that touched a safety rail, ran without asking. Eliminated class: no Promotion Gate clause can be left out of remediation acceptance, because the plan copies the gate whole, the engine copies `promotion_gate` into the brief's `gate` unchanged, and a parity test ties `promotion_gate` to the `gate` of `plugin/references/decision-brief-schema.json`. Text: `plugin/references/plan-schema.json`; test: `tests/workflow-scripts/plan-schema.test.mjs`.
- **The remediation acceptance rule (issue 452).** Accepting a remediation plan asks the user only when a `remediation_gate` flag is set, on both engines: any `promotion_gate` key, so an irreversible, architectural or safety-relevant remediation plan asks, or `grows_surface` or `repeats_surface`. Any other remediation plan is decided for the user: journaled on the state machine, and on the script engine resolved by the `remediation_plan_acceptance` row, now auto at the high and balanced levels and surface at low, and listed in the final message and the PR body. When it asks, its brief's `gate` is the plan's `promotion_gate`, copied unchanged, and its problem names each flag that holds. The rule has one home, `plugin/governance/decision-autonomy.md` (Promotion Gate). The Tier B root-cluster bullet and Recurrence Interplay in that file, and `plugin/agents/overlord.md`, refer to it and do not restate it. Text: `plugin/governance/decision-autonomy.md` (Promotion Gate), `plugin/references/decision-autonomy-table.json`, row SD-40.
Amended 2026-11-07 (issue 549): `repeats_surface` no longer asks. A remediation plan acceptance with `repeats_surface` set is taken and listed for veto before merge. Only `grows_surface` and the `promotion_gate` flags ask (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
Amended 2026-11-18 by issue 587: `repeats_surface` asks again, through `gate.architectural`, as an approach question (see Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587)).
- **The review question fields (issue 441).** The local review result carries short fields the reviewer writes for the user. `user-input-required` carries `question`, the ask in one plain sentence (`maxLength` 300). `high-severity-rejection` carries `rationale_text`, why the reviewer rejects the finding in its own words (`maxLength` 300). Both, and `diminishing-returns`, carry `recommendation_text` (`maxLength` 200, may be empty). Each open finding is `finding_id`, `severity`, `summary` (what is wrong, one plain sentence, `maxLength` 200) and `recommendation` (one plain sentence, `maxLength` 200, may be empty). `title` and `body` are gone, so no Codex body reaches a question. The question brief is short code text that names the finding by the first 8 code points of its `finding_id`, and its recommendation names the reviewer's recommendation when the review gives one. The detail block shows the question or the rejection reason, the reviewer's recommendation, and up to 5 open findings, then one line counting the rest. The rerun review's `user_answer.question` is the text the user saw: the questions block and the detail block. The local reviewer binds a reply by `finding_id` or by the short id the question shows. Text: `REVIEW_SCHEMA` and the review question brief in `plugin/workflow-src/standard-delivery/main.js`, `plugin/agents/local-reviewer.md` (the Output Contract and The Loop step 1), rows SD-33, SD-37 and SD-58. Amended 2026-10-28 (issue 460): `question`, `rationale_text` and `open_findings` are gone, and so is the detail block. Both exits now carry `finding_id` and `user_question`, the reviewer's own question with its own options and recommendation (see Amendment 2026-10-28: one message shape (issue 460)).
- **The relay rule has one home.** The handoff for this fix found two rules: `plugin/agents/overlord.md` (`## Engine`) said to relay the engine message whole, and the overlord had been rewriting it by hand because the message was a wall of text. Decided: with the message bounded where it is built, the overlord presents `message` as its whole reply, as `## Engine` says, and that section is the rule's one home. The relay contract header of `plugin/workflow-src/lib/result.js` keeps only a pointer to it, with no code change. Rejected: an overlord that rewrites each message in plain words from the run's results. It adds a second author of user text and model work per message, and its labels or reply tokens can drift from what the run reads back. Text: `plugin/agents/overlord.md` (`## Engine`); test: `tests/workflow-scripts/overlord-contract.test.mjs`. Amended 2026-10-28 (issue 460): the rule stays after the logs showed the bounded message was still a wall of text. The fix stays in the engine, the one author of user text, and the bare "A" that clashed with the engine's own option A on #459 is one more reason to reject an overlord rewrite (see Amendment 2026-10-28: one message shape (issue 460)).
- **The bound lives in the schema.** Each bound is `maxLength` in the step schema, so the agent writes the short field at the source. `tests/workflow-scripts/plan-schema.test.mjs` adds `maxLength` to its keyword subset. Rejected: a bound stated only in each field description, with the script cutting an overrun at a sentence or word boundary. It keeps a cap on pasted text, the pattern the root-cause comment names as the reason the earlier fixes failed.
- **The built script stays within its budget.** The fields and checks this amendment adds took the rebuilt `standard-delivery.js` to 191,712 characters, over the 190,000 budget of decision 18. The build now writes each data constant as JSON with one key or element per line and no indent, with the data unchanged. The committed `plugin/workflows/standard-delivery.js` is 188,926 characters, measured as a JavaScript string length with node, within the 190,000 budget of decision 18. Text: `tools/build_workflows.mjs`; test: `tests/workflow-scripts/build.test.mjs`.
- **Surface account.** Removed: the plan summary line and the per-agent results pointer in plan acceptance questions, the Codex `title` and `body` in review questions, the copy of the relay rule in `plugin/workflow-src/lib/result.js`, and the remediation acceptance that always asked. Added: the plan `digest` and `remediation_gate`, which reuses the decision brief's `gate` shape as `promotion_gate` and adds no new gate concept, the reviewer's `question`, `rationale_text`, `recommendation_text` and per-finding `summary` and `recommendation`, `maxLength` bounds on existing fields, and row SD-58.

Bounded residual:

- **The bound rests on two schema checks.** `maxLength` is outside the strict structured-output subset, so it rests on the Workflow agent schema check, which has the agent retry, and on the script check, which rejects what still breaks it. A result that breaks a bound blocks the step like any schema breach. Bounded impact: either way no agent text reaches a message unbounded, and a blocked step names its next action. Why the obvious fix was rejected: cutting an overrun in the script would bring back the cap on pasted text that this amendment removes.

It updates these places in place, each with a dated note:

- Decision 17: "A remediation plan always asks, as the table says."
- Decision 18: "writes each data constant as indented JSON".
- Amendment 2026-10-23 on question keys, blocked stops and the question template: the residual "plan acceptance shows the summary, not the plan", and the Text line of "The relay may follow the user's output style".
- Amendment 2026-10-24 on short run messages: the bullet on the plan acceptance line and the bullet on the local review open findings.

`docs/adr/0038-root-cause-at-the-first-finding.md` gains a matching note on the consequence "On the script engine the zoom-out is the planner's judgment". The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/441, https://github.com/brenpike/hivemind/issues/445, https://github.com/brenpike/hivemind/issues/445#issuecomment-6401203012, https://github.com/brenpike/hivemind/issues/452, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-10-26: the harness schema check on agent() output (issue 459)

This amendment holds the headless harness record for https://github.com/brenpike/hivemind/issues/459. It records which JSON Schema keywords the Workflow harness enforces on `agent()` output. It changes no decision. The engine checks that duplicate this record are a later step of issue 459. Amended 2026-10-26 (issue 459): that later step kept every engine check of agent output, and the scripts shrank by cutting data text and code whitespace instead (see Amendment 2026-10-26: the delivery engine shrinks and splits into modules (issue 459)).

**Setup.** Claude Code 2.1.311. Each probe was a throwaway workflow with one `agent()` call, launched by one headless `claude -p --permission-mode default --allowedTools Workflow --output-format json` run, from a scratch folder outside the repository, as the `maxLength` check of https://github.com/brenpike/hivemind/pull/458 did (https://github.com/brenpike/hivemind/pull/458#issuecomment-6403161172). The agent was the default workflow subagent on the session model, `claude-opus-5-5`. Its prompt named a breaching answer for its first StructuredOutput call, and a valid answer to send only if the first was rejected. The script caught any rejection of `agent()` and returned `{kind, value}` or `{kind: 'threw', message}`. Every result below is read from the agent transcript (each StructuredOutput call and its tool result), the workflow journal, and the result in the completion notice, not from a model summary. No probe file was written inside the repository.

"Accepted" means `agent()` took the schema and the agent ran. "Rejected and retried" means the harness answered the breaching call with a schema error, the agent called again, and only the valid value reached the script.

| Probe | Schema under test | Breaching answer | Accepted | Rejected and retried | Result seen |
|---|---|---|---|---|---|
| type-object | `inner: {type: object}` | `{"inner": 5}` | Yes | Yes | `/inner: must be object`; the script got `{"inner": {"a": "x"}}` |
| type-array | `list: {type: array}` | `{"list": 5}` | Yes | Yes | `/list: must be array`; the script got `{"list": ["x"]}` |
| type-string | `text: {type: string}` | `{"text": 42}`, then `true` and `null` in two reruns | Yes | Not observed | Each value reached the tool as a string (`"42"`, `"true"`, `"null"`) and was accepted. The transcript does not show whether the model or the harness made it a string. The script got a string each time |
| type-boolean | `flag: {type: boolean}` | `{"flag": 1}` | Yes | Yes | `/flag: must be boolean`; the script got `{"flag": true}` |
| type-integer | `count: {type: integer}` | `{"count": 2.5}` | Yes | Yes | `/count: must be integer`; the script got `{"count": 2}` |
| enum | `kind: {enum: [red, blue]}` | `{"kind": "green"}` | Yes | Yes | `/kind: must be equal to one of the allowed values: ["red","blue"]`; the script got `red` |
| required | `required: [a, b]` | `{"a": "x"}` | Yes | Yes | `root: must have required property 'b'`; the script got both keys |
| properties | nested `inner.a: {type: integer}` | `{"inner": {"a": "seven"}}` | Yes | Yes | `/inner/a: must be integer`; the script got `{"inner": {"a": 7}}` |
| additionalProperties false | root `additionalProperties: false` | `{"a": "x", "extra": "y"}` | Yes | Yes | `root: must NOT have additional properties ('extra' is not allowed)`; the script got `{"a": "x"}` |
| items | `items: {type: integer}` | `{"list": [1, "two"]}` | Yes | Yes | `/list/1: must be integer`; the script got `[1, 2]` |
| minItems | `minItems: 2` | `{"list": ["x"]}` | Yes | Yes | `/list: must NOT have fewer than 2 items (got 1)`; the script got two items |
| minLength | `minLength: 5` | `{"text": "ab"}` | Yes | Yes | `/text: must NOT have fewer than 5 characters (got 2)`; the script got `abcdef` |
| maxLength, ASCII | `maxLength: 10` | 26 ASCII letters | Yes | Yes | `/text: must NOT have more than 10 characters (got 26)`; the script got `abcde` |
| maxLength, outside ASCII | `maxLength: 5` | 7 × `é` (7 code points, 7 UTF-16 units) | Yes | Yes | `/text: must NOT have more than 5 characters (got 7)`; the script got 3 × `é` |
| maxLength, counting | `maxLength: 5` | 4 × U+1F600 (4 code points, 8 UTF-16 units) | Yes | Not rejected | Accepted on the first call, and the script got the 4 emoji. The harness counts code points, not UTF-16 units |
| pattern | `pattern: ^[a-z]+$` | `{"code": "ABC-123"}` | Yes | Yes | `/code: must match pattern "^[a-z]+$"`; the script got `abc` |
| minimum | `type: integer, minimum: 0` | `{"count": -3}` | Yes | Yes | `/count: must be >= 0`; the script got `3` |
| anyOf at the top level | root `anyOf: [{required: [a]}, {required: [b]}]` | `{"kind": "x"}` | No | No call made | `agent()` did not throw. The first model request failed with `API Error: 400 tools.9.custom.input_schema: input_schema does not support oneOf, allOf, or anyOf at the top level`, the journal marked the agent `failed`, and `agent()` returned `null` |
| retry limit, agent keeps breaching | `maxLength: 10` | 26 ASCII letters on every call | Yes | Rejected 5 times, no valid value | After 5 rejected calls `agent()` rejected with `agent({schema}): StructuredOutput retry cap (5) exceeded — 5 failed calls with no valid output — last StructuredOutput error: Output does not match required schema: /text: must NOT have more than 10 characters (got 26)`. The journal marked the agent `failed`. The bad value never reached the script |
| retry limit, agent stops calling | `maxLength: 10` | 26 ASCII letters, then the agent ends its turn | Yes | Rejected twice, no valid value | After the first rejection the agent ended its turn with text. The harness sent one nudge, `[structured-output-enforce] You MUST call the StructuredOutput tool to complete this request. Call this tool now.`, the agent breached once more and ended again, and `agent()` rejected with `agent({schema}): subagent completed without calling StructuredOutput (after in-conversation nudge)` |

Notes on the record:

- **What agent() gives the script past the retry limit: a rejected call.** It is not the bad value and not an ended run. In both retry-limit probes the script's catch got the error, and the run went on to return the script's value with status `completed`. A rejection left uncaught by the script was not probed.
- **Type breaches written as unquoted words.** The first type-object, type-array and type-boolean probes asked for a string in place of the object, array or boolean. The agent sent the word without quotes, such as `{"list": not-an-array}`. The harness rejected it as `InputValidationError: StructuredOutput was called with input that could not be parsed as JSON`, and the agent retried with the valid value. Those probes were rerun with a number as the breach, and the reruns are the rows above.
- **A retry-limit probe where the agent gave in.** One more retry-limit probe asked for up to 25 identical calls. The agent sent the valid value after the first rejection, so it did not breach past the limit and is not a row above.

Not probed:

- an agent with an `agentType`, such as `hivemind:drone` or `hivemind:cerebrate`. Every probe used the default workflow subagent.
- `anyOf` below the top level of a schema. `toAgentSchema` in `plugin/workflow-src/lib/schema.js` removes every `anyOf` before a schema reaches `agent()`.
- a breach of `type: string` that reaches the schema check as a non-string value.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/459, https://github.com/brenpike/hivemind/pull/458#issuecomment-6403161172.

## Amendment 2026-10-26: the delivery engine shrinks and splits into modules (issue 459)

This amendment covers https://github.com/brenpike/hivemind/issues/459. At 6b81298 the built `plugin/workflows/standard-delivery.js` was 188,937 characters, 1,063 under the 190,000 budget of decision 18, so the next fix would cross it. Issue 459 shrinks both built scripts, splits the delivery engine into modules, and adds two build guards that keep agent prose out of the scripts (`docs/engineering-principles.md` P24).

**Measured lengths.** Each length is the JavaScript string length of the committed built script, measured with node.

| Stage | `standard-delivery.js` | `analysis-only.js` |
|---|---|---|
| At 6b81298, before issue 459 | 188,937 | 94,244 |
| After the module split and the prompt cuts | 174,868 | 87,100 |
| After the schema text projection | 166,136 | 78,368 |
| After code compaction (final) | 148,222 | 69,999 |

The final `standard-delivery.js` holds 41,480 characters of string and template literals, against a prose budget of 42,000. The final `analysis-only.js` holds 18,481, against a prose budget of 19,000. Both counts are `countProseCharacters` in `tools/build_workflows.mjs`, quotes, backticks and escapes included.

- **The module split.** `plugin/workflow-src/standard-delivery/main.js` is split into the modules `gates.js`, `plan.js`, `pr.js`, `record.js`, `relay.js`, `review.js` and `waves.js` in the same directory. The build bundles the modules after the shared libraries and before `main.js`, in name order. A module holds only function declarations at top level, or the build fails naming the file, so every top-level const stays in `main.js` and the module order cannot change what runs. No workflow source module is over 600 lines. The longest are `standard-delivery/plan.js` (550), `lib/result.js` (530) and `standard-delivery/gates.js` (519). The prompts were cut to the task and the run's data, per P24. Text: `tools/build_workflows.mjs` (`listModulePaths`); test: `tests/workflow-scripts/build.test.mjs`.
- **The schema text projection (P24).** The bundled `BRIEF_SCHEMA` and `PLAN_SCHEMA` carry no field text. `projectSchema` keeps `$schema` and every validation keyword, since `validateSchema` reads them, and drops every title and description, except that a description starting with `REPOSITORY_PATH_MARK` becomes exactly that mark, since `findRepositoryPathProblem` walks the plan schema for it. The field text stays in `plugin/references/plan-schema.json` and `plugin/references/decision-brief-schema.json`, and `plugin/agents/cerebrate.md` makes the planner read both files with Read before it returns a plan or a question. The schema a script gives the planner carries each field's type and limits, not its meaning. `AUTONOMY_TABLE` keeps only what `projectAutonomyTable` returns, a cut already counted in the 174,868 stage. Text: `tools/build_workflows.mjs` (`projectSchema`, `readDataConstant`), `plugin/agents/cerebrate.md`; tests: `tests/workflow-scripts/build.test.mjs`, `tests/workflow-scripts/cerebrate-plan.test.mjs`.
- **The compaction rule.** The build reads every source only through the vendored acorn parser (`tools/vendor/acorn/`): its syntax tree and the tokens and comments it reports while parsing. A source acorn cannot parse fails the build, naming the file. After comments are stripped, `compactCode` compacts the code of each library, each module and `main.js` by writing acorn's tokens of the stripped source. It writes a newline wherever the stripped source has one between two tokens, so automatic semicolon insertion sees the same line breaks, and one space only where the two tokens written together would read as other tokens: two word characters, a regex literal before a word character, a number before a dot, or a join that would read as `++`, `--`, a comment, or the start of an HTML-like comment (`joinsIntoOtherTokens`). Nothing else goes between tokens. `meta.js`, the banner, the data constants and the bytes of every string, template and regex literal are never compacted. Text: `tools/build_workflows.mjs` (`compactCode`).
- **The equivalence checks.** Two AST equality checks run on each library, each module and `main.js`, and each fails the build, naming the file, in both modes. `assertStrippingPreserves` fails unless the original source and the stripped source parse to equal syntax trees, and `assertCompactionPreserves` fails unless the stripped source and the compacted code do. Two trees are equal when every field other than the position fields `start`, `end`, `loc` and `range` is equal, literal raw text included. Neither check uses a rule of the stripper or the compactor, so any change either makes to the code, such as a rewritten regex or two tokens merged into one, fails the build. Text: `tools/build_workflows.mjs` (`findTreeDifference`); test: `tests/workflow-scripts/build.test.mjs`.
- **The prose budget.** The characters of the string and template literal tokens in each built script, live or draft, are at most that workflow's entry in `PROSE_BUDGETS`, and a workflow id with no entry fails the build, naming it. Each budget is the measured count plus a margin of at most 1,000. Raising a budget is a visible, reviewed change to `tools/build_workflows.mjs`. Amended 2026-11-06: each budget is now the `plugin/workflows/<id>.js` key of `tests/policy/prose-byte-budget.json`, and a raise needs a user-approved entry in `tests/policy/prose-budget-raises.json` that CHECK 18 checks (see Amendment 2026-11-06: the workflow prose budgets move into the CHECK 18 budget file).
- **The duplication check.** The comparison set is every regular file `plugin/agents/*.md` and `plugin/skills/<name>/SKILL.md`, found by listing those two directories, never from names in the literals (`listPromptFiles`). A sentence of at least five words of a string literal or a template piece, read as acorn decodes it, that equals a sentence of any file in the set, once whitespace is normalized, fails the build, naming the script, the file and the sentence (`findCopiedSentences`). The check is a verbatim-copy tripwire. A rule pasted whole into one string literal or one template piece fails the build instead of resting on review, whether or not the prompt names that file (P24, P3). A sentence split across literals joined by `+`, across a template substitution or across a join, or reworded, passes it and rests on review, as the decision on local review finding c5199443 below records. Text: `tools/build_workflows.mjs`; test: `tests/workflow-scripts/build.test.mjs`.
- **Every engine check of agent output stays.** The script still checks each agent result against its full step schema with `validateSchema`, for the reasons the header of `plugin/workflow-src/lib/schema.js` gives. The Messages API rejects a tool `input_schema` with `anyOf` at its top level, so each agent gets the flat `toAgentSchema` copy and only the script checks the full schema. In the harness record (Amendment 2026-10-26: the harness schema check on agent() output (issue 459)), a failed `agent()` call returned `null` to the script, no probe used an `agentType`, and no probe showed a `type: string` breach rejected. Planner decision Q1 chose this route, option A: keep the checks, and shrink the scripts by cutting schema text and code whitespace. Option B, dropping the engine checks that the harness record duplicates, was rejected.
- **The budget is unchanged.** `MAX_BUILT_SCRIPT_LENGTH` stays 190,000, as decision 18 records. The final `standard-delivery.js` is 41,778 characters under it.
- **Local review remediation: the build reads JavaScript with a parser (local review findings ef735ee4 and 2926aeb3).** Root cause of ef735ee4: the build read JavaScript with a hand-written lexer, `tokenizeSource`, which chose between a regex and a division from the previous token alone. That cannot be decided after a closing parenthesis, a closing brace or some keywords. Comment stripping (on main since PR8) and this issue's compaction trusted that lexer, and the equivalence check re-read the code through the same lexer with all whitespace removed. So a rewritten regex (`if (e) /a +b/` written as `/a+b/`) or two tokens merged into one (`a + +b` written as `a++b`) passed the build with no error. The defect was latent, since no current source triggers it, but a silent change to a built regex could alter an identifier gate or an injection gate. Root cause of 2926aeb3, a separate one: the duplication check took the files it compared against from the `hivemind:<name>` strings inside the same prose it checked, so a copied sentence in a prompt that named no file was never checked. Planner decision Q1 of the remediation plan, which the user made, chose option A: vendor acorn 8.19.0, unmodified, at `tools/vendor/acorn/`, with its MIT `LICENSE`, a provenance `README.md` that records the registry tarball integrity and the `acorn.mjs` sha256, a `.gitattributes` rule that checks the vendored files out byte for byte, and a test that pins the sha256. Rejected: a hand lexer that refuses the cases it cannot decide, since it would still be a second, partial reading of the language, kept by hand, and each new unclear case would be one more refusal to add, the same shape as the finding. Rejected: acorn as an npm dev dependency, since validation would then need an install step, while today it needs only Node 18, and the root `package.json` is website tooling that validation never installs. Classes ruled out: no build step or check reads JavaScript structure except through a parser that follows the spec, and any change stripping or compaction makes to the code fails the build instead of passing silently, because both AST equality checks compare syntax trees and use no rule of the step they check. The duplication check takes its comparison set from the directory listings, never from the prose it checks. Nothing is deferred, and no residual is recorded, since both roots are closed on this engine. The rebuilt scripts are the same length as before this remediation, so the measured lengths above hold. Text: `tools/build_workflows.mjs`, `tools/vendor/acorn/README.md`, `.gitattributes`; test: `tests/workflow-scripts/build.test.mjs`.
- **Local review decision: the duplication check is a verbatim-copy tripwire (local review finding c5199443).** The finding, severity medium, titled "Copied-rule detection misses prose assembled from multiple literals", said `findCopiedSentences` reads each string literal and each template piece on its own, so a copied sentence split across concatenated literals or across a template substitution passes, and its hand-written escape decoding missed hex and code-point escapes. It recommended reading statically resolvable string expressions as whole runtime strings, or failing closed on constructions the check cannot resolve. Decided 2026-10-26, user call: option A. Keep the check as a verbatim-copy tripwire, record that limit, and read string text from the parser's decoded values. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4), and it records the threat model the check had none of.
  - **Threat model.** The check catches an author who pastes an agent or skill rule whole into a prompt, a slip in a change that review also reads. It does not guard against an author who splits, templates or rewords a rule, by intent or by accident. Matching the strings a script assembles needs a static evaluator of string expressions or a capture of the built prompts. Either grows the surface (doctrine "## Surface-Growth Escalation"), and a reworded copy stays invisible to any exact-match check. The prose budget still bounds all prompt text, and review owns the split or reworded copy.
  - **Fixed.** The check reads each literal's text from acorn's decoded token values (`readProseValues`), not from a hand-written decoder, so every escape form, hex, code point, `\u` and line continuation included, is read as the characters it stands for. Class eliminated: a whole sentence in one literal that the check reads differently from the runtime string because of how it is escaped. Removed: `decodeEscape` and `readLiteralContent`. Test: `tests/workflow-scripts/build.test.mjs` (an escaped copy is found, and a split copy passes).
  - **Scope.** A finding is a REPEAT of this decision when it flags that a sentence split across literals joined by `+`, across template substitutions, across a join or other string assembly, or reworded, passes the duplication check, or asks the check to evaluate assembled strings, fail closed on string expressions, or check the built prompts. A finding is NEW, and gets First-Finding Triage, when it shows a sentence pasted whole into one string literal or one template piece that the check misses.
  - **The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.
- **Local review decision: the build reads only regular files at their own path (local review finding 0de223ac).** The finding, severity high, titled "Workflow source reads can escape the repository through symlinks", said `readSource` follows symlinks for every build input: `meta.js`, `main.js`, the libraries, the three reference JSON files and the agent and skill files the duplication check reads. So a committed symlink could copy a file from outside the repository into `plugin/workflows/*.js`, and `listModulePaths` silently dropped a symlinked module. Root cause: the build read its inputs by path and never established that the bytes were the repository file at that path, and its listings dropped entries that the output side refuses. `readSource` following symlinks is inherited from main; the silent drop came with the module split. Decided 2026-10-26, user call: option A. Refuse such inputs in one place: the build's single file reader rejects any path that resolves elsewhere, and the listings fail on non-regular entries instead of skipping them.
  - **Threat model.** A committed symlink among the build inputs, at the leaf or at any parent directory, is inside the threat model. The build refuses it and never reads through it, the same rule the output side already had. ADR-0031's follow-symlinks policy governs the discovery sites of `tools/policy_check.sh` only, and the build is not one of them. A program running as the same user on the machine, racing the build or making a hard link, is outside the threat model, per the decision on local review finding 916ad92b below.
  - **Fixed.** `readSource` is the build's only file read. It fails the build, naming the path, unless the entry is a regular file that resolves to its own path under the real path of the root (`assertRepositoryPath`). `readDirectory` is the only listing of an input directory, and it fails the same way when the directory resolves elsewhere or holds a symlink or an entry that is neither a file nor a directory. A `.js` entry of a workflow directory, an `.md` entry of `plugin/agents/` and a `SKILL.md` that are not regular files fail the build instead of dropping out. Both modes fail before they list, read or write anything under `plugin/workflows/` unless it resolves to its own path. Class eliminated: no committed build input, nothing git checks out, makes the build read from anywhere but the regular file at its own repository path, and no input listing drops an entry for its kind. The class covers the committed tree only, not a hard link or a race made on the machine (decision on local review finding 916ad92b below). Test: `tests/workflow-scripts/build.test.mjs`, one case per input class and a symlinked `plugin/workflows/` in both modes.
- **Local review decision: same-user programs and hard links are outside the build's threat model (local review finding 916ad92b).** The finding, severity high, titled "Filesystem checks do not bind validation to the object subsequently accessed", said `readSource`, `readDirectory` and the target check in `writeWorkflows` each check a path and then read, list or write by path again. So a program that renames or swaps a file or a parent directory between the check and the access can make the build follow a different file, and a hard link passes both the regular-file check and the real-path check while naming a file also linked outside the repository. It recommended descriptor-based no-follow opens checked with `fstat`, refusing files with more than one link, and race tests. Root cause: the 0de223ac record above stated its eliminated class as every build input and recorded no threat model for actors on the machine, so it claimed more than a path check gives. The read-side check-then-read came with the 0de223ac fix; the write-side check-then-write and the hard-link reads and writes are inherited from main. Decided 2026-10-27, user call: option A. Reject the hardening, record the threat model, and narrow the 0de223ac claim to the committed tree. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4).
  - **Threat model.** The build runs as the developer, or in CI, on a checkout git made. Inside the model: the committed tree, a committed symlink at a leaf or at a parent directory included, which the 0de223ac fix refuses. Outside the model: a program running as the same user on the same machine, whether it races the build by renaming or swapping a file or directory between a check and the later access, or makes a hard link into the repository. Git never checks out a hard link and never races the build, so neither comes from a commit or a pull request. Such a program can already read or overwrite the outside file itself, without the build, so the build is no boundary against it. `plugin/governance/security-policy.md` "Trust-Boundary Discipline" boundary 3 records the same rule for same-user brood children.
  - **Not fixed.** Descriptor-based access, link-count checks and race tests add code paths, checks and tests, remove nothing, and protect nothing against an actor that can already touch the file directly (`plugin/governance/remediation-doctrine.md` "## Surface-Growth Escalation"). Node has no portable no-follow open for parent directories and no descriptor-based directory listing, so the parent-swap race could not be closed portably anyway. Bounded impact: such a program can at worst make the build copy one of the user's own files into a built script, which `--check` and review show as a diff, or overwrite one of the user's own files, which it could already do itself.
  - **Scope.** A finding is a REPEAT of this decision when it flags a race between a build check and the later read, listing or write (a rename, a symlink or a directory swap by another program), or a hard link among the build's inputs or outputs, or asks the build for descriptor-based opens, `fstat` or link-count checks, or race tests. A finding is NEW, and gets First-Finding Triage, when it shows something git checks out, a committed file, symlink or directory, that makes the build read or write outside the repository.
  - **The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.
- **Surface account.** Added: the seven delivery modules, `projectSchema`, `compactCode` with `assertCompactionPreserves`, `PROSE_BUDGETS`, `findCopiedSentences`, and the sentence in `plugin/agents/cerebrate.md` that makes the planner read the two schema files. The local review remediation added the vendored acorn parser at `tools/vendor/acorn/` (one third-party file with its `LICENSE` and a provenance `README.md`), its `.gitattributes` rule and sha256 pin test, and the two AST equality checks, `assertStrippingPreserves` and `assertCompactionPreserves`. It removed the hand lexer (`tokenizeSource` and its helpers, the keyword and hazard lists, the whitespace-free comparison and the top-level scanner) and the comparison file set taken from names in the prose. So the surface grows and a third-party dependency is added, both accepted with the remediation plan's decision Q1. The fix for local review finding 0de223ac added `assertRepositoryPath` and `readDirectory`, and removed the listing filters that dropped non-regular entries. It grows the surface by two checks and their failure paths, accepted with the user's decision on that finding. Removed from the built scripts: schema field text, code whitespace, and agent rules restated in prompts. No engine check and no schema field is removed.

It updates these places in place, each with a dated note:

- Decision 18: the 2026-10-25 amendment's "The data is unchanged", for the data constant form.
- Amendment 2026-10-26 on the harness schema check: the sentence "The engine checks that duplicate this record are a later step of issue 459."

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/459, `docs/engineering-principles.md` (P24).

## Amendment 2026-10-27: the planner reads less (issue 463)

This amendment covers https://github.com/brenpike/hivemind/issues/463. On a delivery run, the planner did most of the run's work by reading: whole governance docs it did not use, and whole documents the request named, one file per turn.

**Root cause.** Triaged per ADR-0038, the cause is inherited from main, and two layers own it. Both decide what the planner reads, and both make it read too much.

- **The agent definitions.** `plugin/agents/cerebrate.md` loaded `definitions.md`, `versioning.md` and `remediation-doctrine.md` on every dispatch. The doctrine is about 30,000 characters, and only remediation planning uses it. `cerebrate.md` also said that over-reading is the cheap failure, and it said nothing about batching calls, reading line ranges or never reading a file again. `plugin/agents/drone.md` and `plugin/agents/overlord.md` also loaded the doctrine on every dispatch, though only their review remediation sections use it.
- **The engine.** The plan prompt passed the request word for word, with no slice. So a request that names a handoff or a plan made the planner read that document whole and check again every path it names.

The order of preference for the fix was to remove input first and add instructions second.

- **The Scope step.** Every pass of `standard-delivery` runs one Scope step after the facts step and the scan, and before planning. It runs the planner agent, `hivemind:cerebrate`, in its new `### Scope Mode` section, on `SCOPE_MODEL` `sonnet` at effort `high`, with label `scope-P` and phase `Scope`. The effort is set in the step, because the cerebrate frontmatter sets `xhigh`. The result, under `SCOPE_SCHEMA`, holds, for each section of a repository document that the request or the facts texts name, the document's path and the line the section starts on, with no text and no range, at most 10 sections; and, for each path a section or the request names for the work, whether it exists now and any drift, at most 30 paths. The plan and revise prompts carry the checked scope as a `scope` data block after the request block, and the new `## Scope Block` section of `cerebrate.md` tells the planner to plan from it, to read the whole section that holds each entry's line, taking where the section starts and ends from the file and not from the entry, to check none of its paths again, and to research only what it does not cover. Amended 2026-10-27 by the fix for local review finding 57aa38e7 below: the result first held each slice word for word. Amended 2026-10-27 by the fix for local review findings 61758d1a and f6871d5b below: the result then held the line ranges of each section, and the planner read only those ranges. The scope never reaches a message, the pull request texts or a worker prompt. A scope result that fails `SCOPE_SCHEMA`, or names a path that `findRepositoryPathProblem` rejects, stops the run blocked before planning, as the facts step does. Amended 2026-10-27 (run wf_a706705c-76f): a scope path that starts with the checkout root and a slash is first made relative to that root, which `gather-facts.sh` prints on its `root` line, `none` when the root holds a control character, and a root of `none` converts nothing; a scope entry whose path then fails `isRepositoryPath` is dropped from the scope, as an entry left out, and only a result that fails `SCOPE_SCHEMA` stops the run. A request that names no document gets empty lists, and planning goes on as before. A resume replays `scope-P` from cache. Text: `plugin/workflow-src/standard-delivery/scope.js`, `plugin/workflow-src/standard-delivery/main.js`, `plugin/workflow-src/standard-delivery/plan.js`, `plugin/workflow-src/standard-delivery/meta.js`, contract rows SD-59 to SD-64 in `plugin/workflow-src/standard-delivery/contract.js`, `plugin/agents/cerebrate.md`; tests: `tests/workflow-scripts/standard-delivery.test.mjs`, `tests/workflow-scripts/cerebrate-plan.test.mjs`.
  - Rejected: a drone on Sonnet. The drone is the implementer, with Bash, Write and Edit, and its definition loads governance docs that scoping does not use. The planner agent is read-only by its tool list and already owns repository research.
  - Rejected: extraction by the engine. A Workflow script cannot read files, so it cannot slice a document or check a path.
  - Rejected: instructions only. Read discipline in `cerebrate.md` alone leaves the planner, on its own model and effort, finding and reading every slice itself. It adds instructions and removes no input.
- **Doctrine loads move to the sections that use them.** `cerebrate.md` loads `remediation-doctrine.md` only in its review remediation mode. `drone.md` loads it only in `## Review Remediation`, and `overlord.md` only in `## Review Remediation Posture`, when routing or applying review remediation. `plugin/agents/local-reviewer.md` and `plugin/agents/github-reviewer.md` keep the doctrine loaded on every dispatch, because it is their core job. Test: `tests/workflow-scripts/agent-loads.test.mjs`.
- **Versioning and definitions load lazily in the planner.** `cerebrate.md` no longer loads `versioning.md` or `definitions.md` on every dispatch. It reads the `## Bump Trigger` and `## Bump Type Determination` sections of `versioning.md` only at the versioning decision, and it reads the named section of `definitions.md` where a rule uses it: `## Transient Failure` when a tool call fails, and `## Brood-Plan` and `## Strain` for a brood plan.
- **Read discipline in `cerebrate.md`.** The sentence that over-reading is the cheap failure is gone. The planner puts every independent Read, Grep and Glob of a research step in one turn, as parallel calls; greps to locate and then reads only the needed line range; never reads a file or range already in context again; greps long append-only documents, such as a changelog, an ADR, a plan or a handoff, and never reads them whole; and reads only the section of a named document that the request is about. Scope must still be complete and exact. No body line of `cerebrate.md` takes the form of a list item that holds only a name, because `tests/policy/safety-planner-no-write.json` would count it as a granted tool.
- **Local review remediation: the scope holds line ranges, not copied text (local review finding 57aa38e7).** Root cause: the scope copied each slice into an agent-written field, `documents[].text`, word for word under a 20,000-character bound, and a Workflow script cannot read files, so it could never check that copy against the file. A copy cut by its bound or by the model gave no sign, and the planner planned from it as if it were whole. The free-text fields `lines`, `text` and `drift` also carried no external-content label. The cause came with this amendment's Scope step. Fixed: the scope returns each slice as its path and line ranges, with no text, and the planner reads those ranges from the file, which is ground truth. Invariant 4 holds by construction. The scope copies no document text, so there is no copy to cut. Every string field of `SCOPE_SCHEMA`, `lines` and `drift` included, starts with `externalLabel()`. Both lists are partial by definition: a document or path left out is read or checked by the planner itself, per the Scope Block rule to research only what the block does not cover, so no step depends on a list being complete. `drift` is the scope agent's own bounded note, at most 400 characters, not a cut copy of a source, the same as other bounded model-written plan fields. Rejected: keep `text`, with each slice returned whole or left out, and label `lines`, `text` and `drift`. The script cannot verify that a slice is whole, so that rule would be an instruction, not a guarantee. Surface account: removed the `text` field, its 20,000-character bound and the word-for-word copy rule of Scope Mode; added the label on the descriptions of `lines` and `drift`, and reworded one sentence of `## Scope Block`. The surface shrinks. Nothing is deferred, and no residual is recorded. Text: `plugin/workflow-src/standard-delivery/scope.js`, contract row SD-61, `plugin/agents/cerebrate.md`; tests: `tests/workflow-scripts/standard-delivery.test.mjs`, `tests/workflow-scripts/cerebrate-plan.test.mjs`.
- **Local review remediation: the scope locates sections and bounds its lists (local review findings 61758d1a and f6871d5b).** Root cause: ranges written by a model bounded what the planner read, and no step could check them. The Scope Block told the planner to read only the line ranges the scope named. The script cannot read files, and the planner was told not to read past the ranges, so a range that was cut, malformed or too narrow silently dropped plan input, against invariant 4. The two lists also had no length bound, so the cost of a run had none either. The 57aa38e7 fix above changed the payload from copied text to ranges but kept the scope as the bound, so this new surface raised the same kind of finding again. That second finding on one surface forced an approach-level zoom-out, per `plugin/governance/remediation-doctrine.md`, instead of hardening the ranges. Fixed: each document entry is `{path, line}`, where `line` is an integer that points at the line a section starts on. It locates the section and does not bound it. The planner reads the whole section that holds that line, and takes where the section starts and ends from the file, not from the entry. `SCOPE_SCHEMA` bounds `documents` to 10 entries and `paths` to 30 by `maxItems`, and `validateSchema` in `plugin/workflow-src/lib/schema.js` gains the `maxItems` keyword for this, in both built scripts. Eliminated class: no scope value states a section's extent, so no range can be cut, malformed or too narrow. A wrong start line points the planner at the wrong section, and the planner reads that section from the file, which is ground truth.
  - Rejected: a completeness flag with more checks. Its fields are asserted by the model, so no step could check them, and it only completes the set the model already knows.
  - Rejected: checking ranges against the file in the script. A Workflow script cannot read files.
  - Rejected: cutting long lists in the script. That is the pattern Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452) rejects.
  - Rejected: removing the documents list (Q1 option B).
  - Rejected: recording that the lists need no bound (Q1 option C).
  - Bounded impact of the paths list. `exists` is a Glob boolean. `drift` is the scope agent's own bounded note, at most 400 characters. The planner reads each whole section, so it sees every path the section names and checks any path the list leaves out. A wrong drift note meets the real file at the wave, and the step comes back as `needs_replan`.
  - `maxItems`, like `maxLength`, is outside the strict structured-output subset. It shares the `maxLength` bounded residual of Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452), "The bound rests on two schema checks": it relies on the Workflow agent schema check and on the script check. It was never tested in the harness (Amendment 2026-10-26: the harness schema check on agent() output (issue 459)). A list over its bound that reaches the script fails `SCOPE_SCHEMA`, and the run stops blocked before planning.
  - Surface account. Removed: the free-text `lines` field, its 100-character bound, its range syntax and the rule to read only the named ranges. Added: the integer `line` field, the two `maxItems` bounds, and the `maxItems` keyword in the validator bundled into both built scripts. The surface grows by one validator keyword. The user accepted that growth on 2026-10-27 by choosing Q1 option A, and this bullet records the user's decision at its source.
  - Nothing is deferred, and no residual is recorded.
  - Text: `plugin/workflow-src/standard-delivery/scope.js`, `plugin/workflow-src/standard-delivery/meta.js`, contract row SD-61 in `plugin/workflow-src/standard-delivery/contract.js`, `plugin/workflow-src/lib/schema.js`, the `## Scope Block` and `### Scope Mode` sections of `plugin/agents/cerebrate.md`, and the built `plugin/workflows/standard-delivery.js` and `plugin/workflows/analysis-only.js`; tests: `tests/workflow-scripts/standard-delivery.test.mjs`, `tests/workflow-scripts/cerebrate-plan.test.mjs`, `tests/workflow-scripts/schema.test.mjs`.
- **Local review remediation: governance citations are named-section reads (local review finding 0ed9c49a).** Root cause: the lazy loads above removed the eager loads of `definitions.md` from the planner, but its citations kept the form "per `definitions.md` (Section)", which names a section without saying to read it. A planner that no longer loads the doc could apply the rule without its text. The older citations of `security-policy.md` (External Content Boundary) and `decision-autonomy.md` (Promotion Gate) in the review remediation mode had the same flaw. Fixed: each citation in `plugin/agents/cerebrate.md` says to read the named section where the rule applies: `## Transient Failure`, `## Brood-Plan` and `## Strain` of `definitions.md`, `## External Content Boundary` of `security-policy.md`, and `## Promotion Gate` of `decision-autonomy.md`. The memory rules no longer cite `definitions.md` and apply the Research Rules retry rule instead. The new test in `tests/workflow-scripts/cerebrate-plan.test.mjs` covers the class: every sentence of `cerebrate.md` that names a governance doc either reads a named section of it or loads and follows it. Nothing is deferred, and no residual is recorded.
- **Measured lengths.** The built `plugin/workflows/standard-delivery.js` is 151,155 characters, up from 148,222 and 38,845 under the 190,000 budget of decision 18, which is unchanged. It holds 42,450 characters of string and template literals, so its entry in `PROSE_BUDGETS` in `tools/build_workflows.mjs` rises from 42,000 to 43,000, a reviewed change within the margin of 1,000 that `tests/workflow-scripts/build.test.mjs` enforces. `plugin/workflows/analysis-only.js` is 70,297 characters, up from 69,999 for the `maxItems` keyword in its bundled validator. It holds 18,564 characters of string and template literals, within its unchanged entry of 19,000.
- **Surface account.** Added: the Scope step, which is one agent call per pass, one schema (`SCOPE_SCHEMA`), one phase (`Scope`) and the module `scope.js`; the `### Scope Mode` and `## Scope Block` sections and the read discipline lines of `cerebrate.md`; contract rows SD-59 to SD-64; and the test `tests/workflow-scripts/agent-loads.test.mjs`. Removed: the eager doctrine loads in the planner, the drone and the overlord, the eager versioning and definitions loads in the planner, and the planner's whole-document reads of what the request names. The fix for local review finding 57aa38e7 removed the scope's `text` field, its 20,000-character bound and the word-for-word copy rule, and added the external-content label on `lines` and `drift`. The fix for local review findings 61758d1a and f6871d5b removed the `lines` field, its 100-character bound, its range syntax and the read-only-the-ranges rule, and added the integer `line` field, two `maxItems` bounds and the `maxItems` keyword of `validateSchema`, a growth of one validator keyword that the user accepted through Q1 option A. The fix for local review finding 0ed9c49a rewords four governance citations of `cerebrate.md` as named-section reads, points a fifth, in the memory rules, at the Research Rules retry rule, and adds one test. The built `standard-delivery.js` is 151,155 characters with 42,450 characters of string and template literals, and `analysis-only.js` is 70,297 characters with 18,564.
- **Recorded decision: no measurement of run cost.** Issue 463 item 5 (Measurement) and its two done-when lines, the per-phase cost lines and a rerun that shows the planner's share under 87%, are out of scope by user decision on 2026-10-27. The plugin tracks no token usage, per run, per phase or per agent. A finding or plan that asks for that measurement is a repeat of this decision.
- **Bounded residuals.** Neither is a found root cause.
  - `analysis-only` has no Scope step. It gets the `cerebrate.md` changes, the lazy loads and the read discipline, and its planner still reads a named document by section itself.
  - The facts file keeps its shape. The read-once rule removes the repeated whole-file reads of it, so no change of shape is needed.

It updates this place in place, with a dated note:

- Consequences: the fixed agent calls per run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/463, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-27: workflow cost outside the planner (issue 464)

This amendment covers https://github.com/brenpike/hivemind/issues/464, the companion to issue 463. Local transcripts showed the validate drone at a median of 11.1 minutes and 11.7 hours in total, a whole agent for every script step, wave drones of up to 117 turns, and local reviewer rounds of up to 159 turns. Per ADR-0038, the fix removes work at its source, one owning layer at a time, before it makes any step cheaper.

**Root causes, by owning layer.** Each is inherited from main.

- **Governance.** The Validation Procedure in `plugin/governance/definitions.md` said to run every command the project's `CLAUDE.md` lists. This repo lists `--changed`, `--all` and `--self-test` there, so 34 of 35 validate agents ran all three, and `--changed` already escalates to the full suite by itself.
- **Engine step design.** The validate prompt sent the drone to look the procedure up. A validate-commit runner followed a step that edits nothing. Validation results were not keyed by commit, so a fix round that committed nothing validated the same commit again. The bump took three agents, ran again on every head move and made its edit on Opus, as the scan did. Commit runners got no subject, so each ran `git status` and `git diff` to write one.
- **Tests.** `tools/test_change_detect_poll.sh` and `tools/test_brood_compat.sh` slept in real time, and `tools/test_brood_compat.sh` built each git fixture per case.
- **Agent contracts.** `plugin/agents/drone.md` and `plugin/agents/changeling.md` loaded three governance docs on every dispatch. The local reviewer ran the full Validation Procedure after each fix, and its long calls were backgrounded and then polled. The planner had no step-size rule, and it made git probes into drone steps.
- **github-review-loop.** `fix-history-classify.jq` never read the Codex summary state, so a Codex Review Summary with no findings was actionable on every fetch.
- **The harness.** The harness relays the user's message to every workflow agent, and the script cannot stop that (Q2 below).

**The fixes.**

- **Validation runs each gate command once.** The Validation Procedure runs each gate command the project's `CLAUDE.md` names, once. A command listed as another form of the same suites, a diagnostic or a CI-only run is not part of the gate. This repo's `CLAUDE.md` names one gate command, `bash tools/validate.sh --changed`, and lists `--all` and `--self-test` as CI and manual checks only. Text: `plugin/governance/definitions.md` (`## Validation Procedure`), `CLAUDE.md`; fixture: `tests/policy/safety-validation-gate.json`.
- **The plan names the validation commands (Q1, the user's decision).** The plan gains the required field `validation_commands`, each entry one gate command line copied from `CLAUDE.md`. When the list is not empty, the validate drone gets the commands in a JSON inputs block, and running each once, in order and in the foreground, is its whole task, under `VALIDATE_COMMANDS_SCHEMA`, which offers no `not_run`. The user chose option A, with one change: a missing list falls back to option B and never skips validation. The plan format requires every field (the whole-plan rule pinned in `tests/workflow-scripts/plan-schema.test.mjs`), so the field stays required and a missing list arrives as an empty one. An empty list gives the drone the Validation Procedure as its whole task, which runs the gate command `CLAUDE.md` names, once, under `VALIDATE_SCHEMA`, which keeps `not_run`. Only when `CLAUDE.md` names no command is validation "Not run", as before. The earlier rule that an empty list calls no agent is dropped. The plan check refuses, before the branch step, an entry that is blank or holds a line break or another control character, naming the entry and its reason. Text: `plugin/references/plan-schema.json`, `plugin/agents/cerebrate.md`, `plugin/workflow-src/standard-delivery/gates.js` and `plan.js`, contract rows SD-08 and SD-25; tests: `tests/workflow-scripts/plan-schema.test.mjs`, `tests/workflow-scripts/standard-delivery.test.mjs`.
- **The validate-commit runner is folded away.** Validation is read-only, so no commit runner follows it, and validation ends on the head it ran on. A dirty path the validate drone leaves is refused by the next commit runner or by the dirty check of `hivemind:open-plan-pr`, so no dirty tree reaches a push (invariant 1). Contract rows SD-25 and SD-27; the label `validate-commit-P-N` is gone from SD-28.
- **Results are keyed by head.** A failed validation result is kept for the head it ran on. After a fix round that commits nothing, no validate agent runs, and the next `validation_remediation` decision takes the kept failures, which count toward `maxFixRounds()`. Contract row SD-26.
- **The bump collapses, and a skip key keeps it held.** With no version files, a haiku runner invokes `hivemind:bump-type`, label `bump-type-P-N`. With version files, one `hivemind:drone` on `BUMP_MODEL` `sonnet` invokes it and, only on a `bump_required` or `no_bump` verdict, sets each version file in the same call, label `bump-P-N`. The commit runner then commits exactly `artifact_files`, so the bump takes 2 agents, not 3. The skip key is `keepBumpHeld`: once the bump held on head H in a pass, a later head move keeps it held on the new head, with its note and no agent call, only when the counts the held bump relayed on H, kept as the gate-state value `bumpValues`, have one non-zero row and `dropped_reverts` 0, some run commit up to H is one the commit runner of this pass made with the plan commit type and breaking flag and with no `artifact_files` path among its files, and every run commit since H is such a commit. The key is that narrow because bump-type's verdict depends on the row counts of the whole evaluated range (the dominant-row rules 1 to 6 of `plugin/skills/_shared/bump-type-derive.sh`), not on each commit alone. The branch's local review (finding 0f560bb6) found that the earlier key, which read only each new commit's metadata, could keep a verdict over a commit that changes it: a restart whose waves commit nothing holds `no_bump` over older docs commits, and a later `feat` fix commit then ships unbumped. A kept commit now adds only to the range's one row, which already holds a commit of its kind, so it cannot change the dominant row or the verdict, and no bump-type rule is copied into the script. Any other move, such as a recorded range, a commit made outside the commit runner such as reviewer fixes, or a runner commit that lists a version file, runs the bump again. The scan runs on `sonnet` too, not on the drone's Opus default. Contract rows SD-06, SD-21, SD-24, SD-27, SD-41 and SD-65. Amended 2026-10-29 (issue 457): the bump step is gone, and with it the collapse and the keep-held key: `keepBumpHeld`, `bumpValues`, `BUMP_SCHEMA`, `BUMP_MODEL`, and rows SD-24 and SD-65. A plan step sets the version, and validation checks it (see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
- **The bound on decide() running after the edit.** The bump drone edits the version files before `decide()` reads its verdict. The edit is bounded: it stays in the working tree, it is reversible, and nothing is pushed. `version_bump_type` is `auto` at the default level (`balanced`) and at `high` in `plugin/references/decision-autonomy-table.json`, so at the default level the verdict is taken and the edit is committed. At `low`, or on an `ask_user` or indeterminable verdict, the run asks; the drone prompt tells it to edit nothing on an `ask_user` verdict, and any edit left behind is refused by the dirty check of the next facts step, which stops the run before planning. Contract row SD-22. Amended 2026-10-29 (issue 457): closed. No drone edits a version before a `decide()` call: a plan step sets it, and validation only reads it.
- **Commit subjects are built by code.** Every commit inputs block carries a subject, so the commit runner reads no git state to write one. A wave of one step gives its outcome, and a wave of several gives their ids, then the first outcome, made one line and cut at a word boundary to at most 72 code points. The bump, fix round and review commits have fixed subjects. A derived subject that is blank, holds `!:` or a `BREAKING CHANGE` marker, or holds an attribution string the molt skill forbids falls back to a fixed subject naming the wave. `hivemind:molt` gains the optional input `subject`, and when the caller passes both `files` and `subject` it runs no git command of its own. Text: `plugin/skills/molt/SKILL.md`, `plugin/workflow-src/standard-delivery/relay.js`, contract rows SD-15 and SD-66.
- **The reviewer's caller_validates input.** `plugin/agents/local-reviewer.md` gains the optional input `caller_validates`, absent meaning `false`. With `true`, the check after each fix is the Worker Self-Check over only the files that fix touched, and never the Validation Procedure or a project-wide suite, because the caller validates every commit the loop leaves. The script passes `caller_validates: true`, contract row SD-32. The local reviewer and `hivemind:adaptation-cycle` run every long call, the Codex review included, in the foreground with the Bash tool's `timeout`, and never poll a background process.
- **Worker and planner contracts.** The drone and the changeling load no governance doc on dispatch, and read a governance section only when a rule names it and the task reaches that rule. The changeling's review remediation names the External Content Boundary and the Destructive Fix Confirmation Gate itself. The planner sizes each step as one concern that one drone can carry, splitting a step that mixes concerns or edits more than about four files beyond its own tests and generated output, and never makes research, a probe or a measurement a plan step. Text: `plugin/agents/drone.md`, `plugin/agents/changeling.md`, `plugin/agents/cerebrate.md`; tests: `tests/workflow-scripts/agent-loads.test.mjs`, `tests/workflow-scripts/cerebrate-plan.test.mjs`.
- **Tests.** Both shell suites fake `sleep` through a PATH shim that advances the fake clock, and `tools/test_brood_compat.sh` builds one seed repo per git fixture shape and copies it per case.
- **The Codex summary state.** `fix-history-classify.jq` reads a Codex Review Summary as handled when the Codex bot account authors it, its body starts with the summary marker, and its state parses and reports no findings or a running review. A missing, unparseable or findings state falls back to the `EYES` rule, so a summary edited in place to report findings is actionable again on the next fetch. Text: `plugin/skills/github-review-loop/SKILL.md`; fixtures: `tests/fix-history/case21` to `case24`; test: `tools/test_fix_history_classify.sh`.

**Recorded limit: request relay (Q2, the user's decision).** The harness relays the user's message to every agent a workflow run starts, and the script cannot drop it. So each runner and worker still receives the request text, whatever its task. This is a recorded limit on ADR-0038's ground that no fix on this engine can close the class, and the user decided so. What the script controls is closed: runner prompts carry no request text (SD-18), and decision 24's sentence tells each later agent that a resume reply was already applied. Cheaper runners, which would also shrink what the relay costs, are issue 467, not this change.

**Recorded decision: the 3-minute validate median is not measured here.** Issue 464's done-when line for a validate median under 3 minutes, and its per-phase cost lines, are not measured in this change, by user decision. The plugin tracks no token usage or wall time per run, phase or agent, as the decision on issue 463 records. Validation now runs once per head and runs `--changed` once instead of three suites. The time of that one run depends on the suites it selects: an edit under `tools/**` escalates `--changed` to the full suite, so a run that changes `tools/**`, as this one does, stays as long as the full suite. A finding or plan that asks for that measurement is a repeat of this decision.

**Recorded decision: a running Codex review keeps the summary handled.** Issue 464 scope item 7 asks that a Codex Review Summary not be actionable on every fetch, and the user confirmed this reading in the answer to the branch's local review question. A Codex Review Summary from the Codex bot account whose state reports `code_review.status` `running` is handled, even when a review entry already reports `has_any_findings` `true`. Bounded impact: the summary carries no finding, because Codex posts each finding as its own review or thread comment, which the classifier reads on its own surface. A clean exit still needs an in-scope approval and the quiet-exit check. Trunk dispatched a summary once and hid its later edits behind `EYES`, so trunk did not wait for Codex either. A summary edited to a findings state that is no longer running is actionable again on the next fetch. A later finding contests this decision, and is a repeat of it, when it asks to treat a running summary as pending or to hold a clean or approval exit while Codex runs.

Superseded by ADR-0043: the Codex summary signal is dropped, and an edited summary re-arms under the one handled-marker rule.

**Measured lengths.** Each length is the JavaScript string length of the committed built script, measured with node, and each prose count is `countProseCharacters` in `tools/build_workflows.mjs`.

| Script | On main at 1672b65 | After issue 464 | Literals after issue 464 | Prose budget |
|---|---|---|---|---|
| `standard-delivery.js` | 151,903 | 157,315 | 43,614 | 44,000, up from 43,000 |
| `analysis-only.js` | 70,375 | 70,488 | 18,676 | 19,000, unchanged |

`standard-delivery.js` stays 32,685 characters under the 190,000 budget of decision 18, which is unchanged. Its prose budget rises by 1,000, a reviewed change within the margin `tests/workflow-scripts/build.test.mjs` enforces. `analysis-only.js` grows only by the `validation_commands` field of its bundled `PLAN_SCHEMA` and the scan's `sonnet` model.

**Surface account.** Removed: the validate-commit runner on every gate run, the separate bump-type runner when version files exist, most bump and validation reruns, the eager governance loads of the drone and the changeling, the per-fix validation runs of the local reviewer, the rule to run every command `CLAUDE.md` lists, and the real sleeps of two test suites. Added: the plan field `validation_commands`, which the user accepted with Q1; the optional molt input `subject`; the optional local-reviewer input `caller_validates`; `keepBumpHeld` with its check that the held bump's relayed counts have one row and no dropped revert and that its range already held a matching runner commit, the gate-state value `bumpValues`, `BUMP_SCHEMA`, `VALIDATE_COMMANDS_SCHEMA` and contract rows SD-65 and SD-66; and the step-sizing and foreground rules.

It updates these places in place, each with a dated note:

- Consequences: the fixed agent calls per run, and the cost of a validation fix round.
- Risks: the relayed user message outranks runner tasks.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/464, https://github.com/brenpike/hivemind/issues/467, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage and recorded residuals).

## Amendment 2026-10-28: answers kept across replans, and a build check on resume (issue 472)

This amendment covers https://github.com/brenpike/hivemind/issues/472.

**Evidence.** Consumer run `wf_fb7e8d56-6ad` (game-test #77). The user answered Q1 with A. After a branch replan, the new plan pass had no record of that answer. It asked again with the recommendation the user had rejected, its gate flags were false, and `decide()` took it, because the `planner_question` cell at `high` is `auto`. A second loss came from a plugin update during the run. The cache keys changed, every step ran again from pass 1, and the stored answers were never read. Separately, plan questions about files outside the agreed list were taken automatically.

**Root causes, by owning layer.** Triaged per ADR-0038.

- **Run state.** A reply was tied to its question only by round number, and it was read only at the pause that asked it. No later planner call saw it. Nothing checked on resume that round N was still the same question.
- **Acceptance.** No code compared the plan's files with a limit that the request or the user set.

**Decisions (the user's, 2026-10-28).**

- **The answer log.** `run.answerLog`, a list of `{question, settled, reply}`, replaces `run.replies`. `question` holds every question shown in the round, `reply` the user's words, and `settled` the Q and D labels of that round the reply settled, such as `Q1` or `D1`. In standard-delivery, `settled` comes from the revise result's `settled` enum once the plan check passes. In analysis-only, it comes from a new required `settled` field in its revise schema. A tail ask, which no revise reads, logs `settled` as `[]` through `buildAnswerEntry`. Every later plan, revise and scope prompt carries an `answers` block: after a branch, step, tail or review replan, and in later passes. Only the labelled questions and decisions are called settled. Every other question in an entry stays open and is asked again. Pass-1 prompts are unchanged, so replay from cache on the same build still holds. Amended 2026-10-28 (issue 460, Q1 option A): `settled` holds the Q labels of the round only. A pause shows no taken decision, so a reply can settle no D label (see Amendment 2026-10-28: one message shape (issue 460)).
- **The build id (Q1, option A).** The build injects `BUILD_ID`, the first 16 hex characters of the sha256 of the built output. `resume_args` is `{answers, build}`. A resume whose build is absent or different stops before any agent call, with: "The plugin changed while the delivery was paused, so nothing ran. Run the request again with your answers in it." Amended 2026-10-28 (local review finding 49be981e): the stop is one cause with the problem "The plugin changed while the delivery was paused, so nothing ran." and the code-only next action `answer`. `finish` builds the message, so the stop ends "Next: run the request again with the answers in it." It no longer repeats that sentence in its text and no longer tells the user to fix a cause.
- **Limits (Q2, option B).** The scope step returns `limits`, taken from the request and from the user's answers. A later answer wins. The step runs again on each pass with the answers block, and once more after each reply round that settles no shown acceptance (label `scope-P-R`). A plan acceptance, `plan_acceptance` or `remediation_plan_acceptance`, whose plan paths, its step files and version files, fall outside the limits, has no recommendation and is always asked. Its detail line names up to 5 of the outside paths. Limits are never dropped. A bad limit matches nothing, so the plan is asked about. Amended 2026-10-28 (issue 460): the detail line is gone. The planning pause lead names up to 5 outside paths, then a count of the rest, each whole and encoded. Plan path items carry `maxLength` 400, so no path is cut (see Amendment 2026-10-28: one message shape (issue 460)). Amended 2026-11-07 (issue 549): the planning pause lead names no outside path. The acceptance problem gives their count when it fits (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **Prose budgets.** Each is set to its measured count, within the existing rule of a margin of at most 1,000.
- **Local review, 2026-10-28.** Finding f20424de: a run-wide list of accepted outside paths let a later pass take a plan that changed such a file without asking. The list is removed, so the limits come only from the scope step and a later pass asks again unless its limits now hold the file. Finding 753d0c8e, that malformed resume answers are treated as a fresh launch, is rejected under ADR-0036 decision 13.
- **Local review, 2026-10-28, findings 96e0598c and 4abfb21a.** Root cause: an answer-log entry recorded one reply against every question shown in its round, and the data line called the whole entry settled. So questions the reply left open were told to later plan, revise and scope passes as settled. 96e0598c is the flaw in standard-delivery `plan.js`, and 4abfb21a is the same flaw in analysis-only. Fix: each entry carries `settled`, the labels the reply settled, so the claim is keyed by round and label from ground truth. The data line and the planner rule call only those settled. D labels are included because a reply can change a decision made for the user, and that change is settled too. Class removed: a log entry or data line that claims a question settled when the reply did not settle it. Rejected: the reviewer's option, which logs only settled questions plus a separate `run.replies`. Declined acceptances such as "no, only docs", changed D decisions and the open state of Q2 would be lost to later passes. Residual: which questions a reply settles stays the planner's judgment (decision 3). A question left out is asked again, and its reply stays in the log as the user's words. Amended 2026-10-28 (issue 460, Q1 option A): D labels are no longer settleable, because a pause shows no taken decision. The claim keyed by round and label stands for the Q labels (see Amendment 2026-10-28: one message shape (issue 460)).
- **Local review, 2026-10-28, finding b61a140f.** Root cause: each producer of an answer-log entry decided `settled` itself. Nothing checked the tail claim of `['Q1']`, and that line was written on the branch, while the user chose option A: per-label marks from checked results. Fix: one writer, `buildAnswerEntry(round, revise)` in `plugin/workflow-src/lib/brief.js`. It takes `settled` only from a schema-checked revise result, and a source-pin test fails on any other writer. Class removed: an answer-log entry that calls a label settled when no schema-checked revise result named it. Rejected: taking `settled` from the next plan result or the rerun review result, or adding a classification step. Each grows the surface for a claim nothing needs, since tail asks are built in code, belong to their moment and are asked again when the condition recurs. Bounded consequence: a tail reply is never settled, so a later pass may raise its question again. At the default level, a planner question with clean gates that departs from it is taken. This is bounded. Tail asks belong to their moment, and code asks them again. Review decisions are recorded at source in the reviewer's record. Binding answers come through a planner question and a checked revise.
- **Local review, 2026-10-28, finding 75535594.** Brief text the planner writes is shown as written by `renderText` in `plugin/workflow-src/lib/brief.js`, so it can show fake Q or D labels, options or reply lines. This is inherited from `main`. Destination: issue 460, the existing tracked home, under its finding 2c8e2101. Its plan assigns positional labels and option ids in code and adds a schema-walk test. Linked ids: 75535594 and 2c8e2101. Bounded impact: display only. The `settled` enum is built in code from `listShownLabels`, and `buildAnswerEntry` keeps only shown labels, so a forged label can never be logged settled. Until issue 460 lands, ADR-0037 Risks residual (b), "Planner prose is shown as written", covers it. Link: https://github.com/brenpike/hivemind/issues/460. Amended 2026-10-28 (issue 460): closed by construction at the one render point. Option letters are assigned by position in code, agent text is one line, and a forged label or option can no longer start a line of a question. Residual (b) narrows to inline Markdown (see Amendment 2026-10-28: one message shape (issue 460)).
- **Local review, 2026-10-28, finding 2ecc5af1.** Root cause: the limit check read a hand-picked field, `steps[].files`, while `versioning.artifact_files`, which the bump commit takes, went unread. So a version file outside the limits was committed with no ask. Fix: `collectRepositoryPaths` and `listPlanPaths` give one mark walk, shared with `findRepositoryPathProblem`, and the limit check and the detail line both read it. Class removed: a path the plan names for a commit that the outside-limit check does not read. A test pins it: every wave and bump commit takes only paths from `listPlanPaths`. Recorded decision (user, Q1 A): the limits fence the paths the plan names and are checked at plan acceptance. Edits made by a validation fix round or by local review are outside them. REPEAT scope: a finding that asks the limits to cover fix round or local review edits. NEW scope: a finding that shows a plan path field the check does not read, or a wave or bump commit taking a path outside `listPlanPaths`. The record is matched by this scope, not by finding id. Bounded impact: fix edits are branch commits, listed in the final message and in the PR the user reviews before any merge. `molt.sh` refuses dirty paths outside a fix round's own list. Agents never merge. Cost: a limited run with a version file outside the limits asks at plan acceptance even when no bump follows. The ask adds a line to the existing plan acceptance question, never a new stop, and answering it triggers no replan. Rejected: naming `artifact_files` by hand, which completes only the known set. A commit-time limit check, which stops after the edit, needs per-pass accepted paths like those removed under f20424de, cannot see reviewer commits without a new file report, and grows the surface. Exempting version files, because the planner names them and planner-declared fences were already rejected.

**Rejected.**

- Stopping at the waves when stored answers go unused. That would also stop legitimate resumes of a tail question and of a later pass.
- Feeding stored replies into pass 1 again without their questions. A reply without its question is ambiguous.
- Storing the question text in `resume_args`. It uses the room for carried data, and it still binds a reply to the wrong question across builds.
- Limits declared by the planner. The planner would set the fence for its own plan.
- A gate flag in the brief.
- Setting the `planner_question` cell at `high` to surface. Every question would then be asked.

**Residuals.**

- A planner that raises a settled question again despite the answers block, with clean gates, is still taken automatically.
- A run paused on 7.3.0 stops once after the upgrade, because its resume carries no build. This is intended.

Decision 2 is unaffected. The build id is a replay guard, not a run record, and git and GitHub stay the record.

It updates this place in place, with a dated note:

- Recorded residuals: a plugin update between pause and resume (decision 8), now closed.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/472, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-28: one message shape (issue 460)

This amendment covers https://github.com/brenpike/hivemind/issues/460. After #458 (7.1.3), the user still called run messages a wall of text that did not say what happened or what to decide, and the #442 live check failed. This fix gives every pause and every run end one short shape, built in code, and makes an agent failure say what it is. It also closes local review findings 7703cd64, 2c8e2101 (claim c) and 75535594 at their source. The work was first done on an earlier branch and is ported here onto main with the #472 answer log, build id and file limits kept.

**The logged evidence.** The session logs the issue names, and the runs of #459 and #464, show three classes of message.

- **Review question menus.** On #459 (run wf_7401a671-110, 7.1.3), a local review question reached the user as a generic menu, "A: Answer the finding" and "B: Stop", followed by the reviewer's question, its recommendation, the finding and 11 commit hashes. The user asked "What do you want from me". The real choice was buried in quoted text. On #464, the high-severity rejection of local review finding 0b989e77 showed the same kind of menu, and the user could not tell what it asked ("You give me the choices but I have no idea what the problem is"). The engine also labelled its own firm recommendation weak.
- **Stops that named no cause.** On #464, an expired login stopped the run at the branch step with "Fix the cause named above", and no cause was named above it. The bump step stopped as malformed output after its runner printed valid routing lines and then one line of prose.
- **Planner question pauses.** A planner question pause put a bold heading, a criticality line and a "Why I am asking" line around each question, and after the questions the taken decisions and, for plan acceptance, a detail block. A message that ran long switched to a compact form of the same questions. The ask sank under text the user did not need to read.

**Root cause and owning layer.** Triaged per ADR-0038, the cause is inherited from main. The owning layer is the engine's message composer: `renderQuestions` and the compact form in `plugin/workflow-src/lib/brief.js`, the pause and run end builders in `plugin/workflow-src/standard-delivery/record.js` and `plugin/workflow-src/analysis-only/main.js`, and the review question in `plugin/workflow-src/standard-delivery/review.js`. #458 bounded each agent field the composer shows in length (Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452)), but it did not bound what the composer puts together: headings, criticality and ask-reason lines, detail blocks, commit lists, taken decisions in a pause, and a menu around the reviewer's question. So each part was short and the whole was still a wall. The second root is in the same layer. `agent()` returns `null` when its agent fails on an API error, such as an expired login (Amendment 2026-10-26: the harness schema check on agent() output (issue 459)), and the engine read that `null` as malformed output, so the stop sent the user to look for a cause in the repo. Removed instead of hardened: every part of a message that is not the lead, the ask, its options, its recommendation or the Next line.

**The relay rule stays.** Decided, Q1 of the first planning pass: the overlord still presents `message` as its whole reply, as `plugin/agents/overlord.md` (`## Engine`) says, and that file does not change. The engine is the one author of user text, so the fix belongs where the message is built. An overlord that rewrites each message stays rejected, as Amendment 2026-10-25 records, and #459 shows why. There the user's bare "A" to the overlord's plain rewrite clashed with the engine's own option A, which carried no answer, and a confirm round was needed. A second author's labels and reply tokens drift from what the run reads back.

**The message shape.**

- **A pause is a lead, the questions and the reply line.** The call site builds a one-line lead that says what happened. Each question is its "Qn. problem" line, one line per option with its letter and " (recommended)" on the recommended one, and one line "Recommendation: X (strength). why". The reply line closes the message. There is no heading, no criticality or ask-reason line, no detail block, no commit list and no taken decision, and there is no compact form. analysis-only pauses the same way with its own lead, `renderPauseLead`. Text: `renderQuestions` in `plugin/workflow-src/lib/brief.js`, `pauseDelivery` in `plugin/workflow-src/standard-delivery/record.js`, `plugin/workflow-src/analysis-only/main.js`.
- **The outside-limit paths move into the lead.** The #472 detail line is gone with the detail block. A plan acceptance or remediation plan acceptance whose plan paths fall outside the limits names up to 5 of them in the planning pause lead, each whole and encoded, then the count of the rest. Plan path items in `plugin/references/plan-schema.json`, in `steps[].files` and `versioning.artifact_files`, get `maxLength` 400, matching the scope path fields, so no path is cut. `describePlanLine` in `plugin/workflow-src/standard-delivery/plan.js` builds the lead. Amended 2026-11-07 (issue 549): the planning pause lead names no outside path. The acceptance problem gives their count when it fits (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **A run end is its lead and one line per fact.** A blocked end is its lead, then the Next line, then one line naming the branch, the commit count and the head only when the run made commits. A complete end names the pull request and its commit, and the gates that held. No chat message lists the commits. Only the pull request body and comment do. Text: `finishDeliveryBlocked`, `finishDeliveryComplete` and `finishOpenQuestions` in `plugin/workflow-src/standard-delivery/record.js`. Amended 2026-10-28 (local review finding 49be981e): the lead and the Next line of every blocked end are built by `finish` in `plugin/workflow-src/lib/result.js` from the causes, so the text is `finish` there, with `finishDeliveryBlocked` adding the later blocks. Amended 2026-10-29 (PR 477 review, round 2): the branch line names the encoded branch and its head once a wave ran, with no commit count. The pull request body and comment no longer list the commits either: the branch and the pull request on GitHub hold them (decision 2).
- **A local review question is the reviewer's own question.** The `user-input-required` and `high-severity-rejection` exits carry `finding_id` and `user_question`, a brief the reviewer writes for the user: `found`, what the finding claims and why it matters, at most 200 characters; `ask`, the question in one line, at most 200; 2 to 4 `options` with ids `A` to `D` in that order and summaries of at most 160; and a `recommendation` that names one option, with an honest `strength` and a `why` of at most 200. A rejection always offers both keeping the rejection, recorded at its source, and fixing the finding. The pause lead names the commit, the finding by the first 8 code points of its `finding_id`, and the encoded `found`. The question's options are the reviewer's options, so the user's reply is the reviewer's own choice, and no menu that asks whether to answer or stop wraps it. A `user_question` whose option ids are not `A`, `B`, `C`, `D` in order, which covers a repeated id, or that recommends no option of its own, is unusable, as a schema breach is. Text: `plugin/agents/local-reviewer.md` (the Output Contract and The Loop step 1), `REVIEW_SCHEMA`, `hasUnusableQuestion`, `describeReviewProblem` and `describeReviewQuestionLead` in `plugin/workflow-src/standard-delivery/review.js`, rows SD-33 and SD-37.
- **An agent failure names itself.** `describeNoResult` in `plugin/workflow-src/lib/result.js` gives one fixed sentence for a `null` result: the step's agent failed before it returned a result, as an agent API error such as an expired login, a rate limit or a network failure does. `describeUnusableResult` in `plugin/workflow-src/lib/result.js` is the one helper both engines use when they read an agent result they cannot use. For a `null` result it adds that sentence once and sets the next action to `run_again`. Any other result keeps its problem alone. No other file appends the sentence: the facts messages in `plugin/workflow-src/lib/facts.js`, the planner stops and the analysis-only stops all go through it. Amended 2026-10-28 (local review findings 3827ab1a and 58a21e45): the helper moved here from `plugin/workflow-src/standard-delivery/relay.js` and lost its `endsWith` check, because no site appends the sentence any more (see Local review findings 3827ab1a and 58a21e45).

**Eliminated classes.**

- **The shape (row SD-53).** Every pause is a one-line lead, the questions and the reply line last. Every run end is its lead, followed by the Next line when blocked. No message shows a commit list, a criticality or ask-reason line, a detail block, the plan summary, or a word-for-word section other than an irreversible effect's. No pause shows a taken decision, and each taken decision takes one line. Each message stays within the fixed bound its test states. Class eliminated: nothing reaches a message but a lead, the questions with their options and recommendations, the Next line and one-line facts and decisions. Text: row SD-53 in `plugin/workflow-src/standard-delivery/contract.js`; test: `tests/workflow-scripts/standard-delivery.test.mjs`.
- **Agent failures (row SD-54).** A `null` result from any `agent()` call ends the run blocked, with the `describeNoResult` sentence once in its first block and the `run_again` Next line as its second. The test takes its labels from a real run: it runs a happy delivery, reads every label that run calls, and makes each one in turn return `null`, so a step added later is covered with no change to the test. Named cases cover the labels a happy run does not reach, such as the scan, a revise, the bump and a fix round. Class eliminated: no agent failure reads as malformed output. Amended 2026-10-28 (local review findings 3827ab1a and 58a21e45): the class now covers compound stops and analysis-only. A `null` result ends the run blocked with its sentence shown once. On both engines the Next line follows the lead, and a commit stop on the same step cannot hide the agent failure. Text: row SD-54; test: `tests/workflow-scripts/standard-delivery.test.mjs`.

**Where taken decisions now show (Q1, option A, the user, 2026-10-28).** A pause shows no taken decision. Every run end, complete, blocked or ended on open questions, shows each one on one line, "Dn. problem Chose id: summary.", with no why and no verbatim (`renderDecisionsCompact` in `plugin/workflow-src/lib/brief.js`). The pull request body and the reuse comment keep the full form with the text it accepted, so decisions 3 and 15 still hold on the pull request. This replaces the 2026-10-24 rule that a pause shows each taken decision as one line. It conflicts with #472, where a reply could settle D labels, and the user chose to follow the one-line shape: the `settled` list of the answer log holds the Q labels of the round only. `listShownLabels` returns Q labels only, and the `settled` enum built in code from it never offers a D label. `decisionLabel` and `buildAnswerEntry` in `plugin/workflow-src/lib/brief.js` are unchanged. `plugin/agents/cerebrate.md` says the same: the reply settles the Q labels. Rejected: one D line per taken decision in a pause with "You can change any of these", and D labels kept settleable. It keeps text in the pause that the user did not need to answer. Text: `plugin/agents/cerebrate.md`; test: `tests/workflow-scripts/cerebrate-plan.test.mjs`.

**Only a null result says to run again.** A `null` result gets the `run_again` Next line, because an agent failure has a cause outside the repo. A non-null result that fails its schema or its routing keeps the fix line, as the review step already did, because a prompt or schema in the repo can cause it. Whether a step should end blocked or pause is https://github.com/brenpike/hivemind/issues/457, not this change.

**Local review findings 2c8e2101 and 75535594.** Added 2026-10-28. Agent-written brief text and agent-authored option ids were rendered inside the question structure the code owns.

- **Triage of 2c8e2101, per ADR-0038.** The finding holds three claims. (a) A line break or Markdown in brief text forges option or reply lines. It repeats the recorded residual (b) of Risks, "Step text in a blocked message": planner prose is shown as written. (b) A malformed brief is rendered instead of refused. It is by design under ADR-0036 decision 14, "Brief checks come from the schema". standard-delivery already refuses a malformed brief at the plan check, and analysis-only asks it as `malformed_brief`. (c) Option ids and the recommendation's `option_id` had no bound, and `options` had no `maxItems`, yet every renderer showed them. Claim (c) is new. It is not covered by the 7703cd64 decision below, which covers review strings only. 75535594 is claim (a) as it reaches the answer log, and #472 sent it here. Linked ids: 75535594 and 2c8e2101.
- **Root cause.** Inherited from main. The renderer trusted two kinds of agent output inside code-owned structure: the text of every brief field, and the option ids the agent chose. Size and shape were bounded by checking untrusted input, not by how the renderer is built. 7703cd64 was the same class, bounded by code cuts. Owning layer: the one point where a brief is rendered, `plugin/workflow-src/lib/brief.js`.
- **Fix, by construction.**
  - `optionLabel(index)` assigns option letters by position, and every renderer shows letters by position. The recommended mark, the recommendation line, open questions and decisions use the letter of the option whose id matches the recommendation, and show "not given" when none matches. So an agent-authored id never reaches a message as a letter or a label.
  - `renderText` is the one display form of agent prose. It turns C0 and C1 control characters, DEL, U+2028, U+2029 and bidi controls into spaces, and makes each whitespace run one space. So agent text is one line and can never start a line of the question structure.
  - The question's "Word for word:" text shows through `encodeUntrustedText`, which loses nothing. The pull request body keeps the verbatim raw inside its fence.
  - The brief schema allows at most 4 options, and its `id` and `option_id` descriptions say the question shows options by position, A to D. A review `user_question` must use the ids A, B, C, D in order.
  - Two tests hold it. A structure fuzz in `tests/workflow-scripts/brief.test.mjs` puts hostile text in every brief string and checks that the line count and the code-owned line prefixes of the four renderers never change. A scan in `tests/workflow-scripts/data.test.mjs` checks every brief field the renderer reads against `plugin/references/decision-brief-schema.json`. Each field must be shown with a bound, internal (`id`, `option_id`, `kind`), an ask or round field, or `verbatim`, recorded as shown encoded in an exact ask and whole in the pull request body. A field that fits none fails.
- **Class eliminated.** No agent string starts a line of a question, and no agent text decides a label or a letter. The rule was "check the agent's text". It is now "the renderer does not trust it". A new brief field fails the scan test until it is classed.
- **Decided by the user (Q2, option A, 2026-10-28).** The fix goes ahead as above, with the test deletions and rewrites it needs. Rejected: the narrower fix of positional letters and the 4-option limit alone, which leaves forged question lines possible.
- **Residual (b) narrows.** What stays under it is inline Markdown within one line.

**Local review finding 7703cd64.** Added 2026-10-28. Messages still cut some agent values in code.

- **Root cause.** Inherited. The 2026-10-25 bounded-fields amendment wrote "or is cut by code" into row SD-58, so the class stayed open. The scan excerpt slice in `renderSuspectLine` and the step id slice (PR #458 review) are older. Owning layer: the step result schemas. Approach: remove before harden, option A, which the user approved on 2026-10-28.
- **Removed.** `cutExcerpt` and its tests, `quoteReviewValue`, `reviewFieldNames`, the conflicting findings list in a stop, the titles of rejected findings, four `cutExcerpt` calls, the step id slice, the scan excerpt slice, the cut of the 300 character blocker to 200, and the SD-58 carve-out.
- **The bounds.** `plugin/workflow-src/lib/schema.js` gains the `pattern` keyword: a string compiled with the `u` flag, not anchored, for string values only, and it fails closed on a bad pattern. The scan's `field_excerpt` gets `maxLength` 200 and `item_ref` 16, and `plan.branch` gets 200, each shown whole. In `REVIEW_SCHEMA`, `finding_id` gets `maxLength` 64 and the pattern `^[0-9a-f]{8,64}$`, at the top and in each entry of `rejected_findings`. `hypothesized_root` gets 300, `root_class` 100, `same_framing_rationale` 600, `classification` 100, `file` 400, `title` 300, `field_excerpt` 200, each `cluster_files` entry 400 and each `cluster_ids` entry 64. `pattern_category` is an enum of P1 to P4. Lists get `maxItems`: `signals_fired` and `signals_observed` 10, `conflicting_findings`, `cluster_files` and `cluster_ids` 20, and `rejected_findings` 50. `buildReviewFieldSchema` throws on a list with no `maxItems`.
- **What a stop shows.** A break-fix stop shows a count. An injection stop shows the short id, the category and the whole encoded excerpt. A blocked stop quotes the blocker whole at its 300 bound. Rejected findings show by short id only. The irreversible effect question names no step id. Rows SD-33, SD-36, SD-55 and SD-58 are rewritten.
- **Class eliminated.** No message cuts an agent value in the script. The rule was "bound it or cut it". It is now "bound it at the source or do not show it". Row SD-58 holds it. Its schema-walk test checks that every local review string a message shows or the planner gets has a bound in `REVIEW_SCHEMA`, and that every list in it has `maxItems`. Text: row SD-58 in `plugin/workflow-src/standard-delivery/contract.js`; test: `tests/workflow-scripts/standard-delivery.test.mjs`.
- **Decided by the user, option A.** An injection stop keeps the excerpt and the category, bounded at the source and shown whole and encoded. `plugin/governance/security-policy.md` is unchanged.
- **Recorded decision.** Review strings that reach no message and not the planner keep no `maxLength`: `ledger_path`, `stage`, `prior_fix_commit`, `latest_severity_max`, the entries of `signals_fired`, `signals_observed` and `conflicting_findings`, and the title and record of each rejected finding. A later finding that asks to bound them repeats this decision. A finding that shows one of them reaching a message, the planner or pull request text is new.
- **Bounded residual.** A branch over 200 characters, an `item_ref` over 16, or a list over its `maxItems` makes the step's result unusable after the harness retries. The `pattern` keyword was probed only with the default subagent, so a smoke run checks it before a run relies on it.

**Local review findings 3827ab1a and 58a21e45.** Added 2026-10-28. A later stop could hide an agent failure, and an analysis-only stop showed no Next line.

- **Triage, per ADR-0038.** Introduced on this branch: the agent-failure stop and row SD-54. The commit-before-read order at the wave, bump, fix and review sites is older (invariant 1). It became a defect only once a null result carried its own sentence and Next line. It repeats the surface of this amendment's own structural fix, "`describeUnusableResult` is the one helper every step uses", which did not close its class. So the gate sets `repeats_surface`, and the fix changes the primitive instead of adding checks.
- **Root cause.** A blocked stop was put together at each call site. Each site appended the agent-failure sentence itself, picked one next action and called the finish with one message. The four file-changing steps (wave, bump, fix round, review) ran `runCommitStep` before they read their own result, so they could only pick one of two stops. A commit stop then replaced the step's agent failure. analysis-only had its own one-block `finishBlocked` with no Next line. Owning layer: the run end builder in `plugin/workflow-src/lib/result.js`, shared by both engines, and `runCommitStep`, the one end of every file-changing step.
- **Fix, closed by construction.**
  - The blocked finish on both engines takes a list of causes, `{problem, nextAction?}`, never a message plus a next action. Amended 2026-10-28 (local review finding 49be981e): `finish` itself takes the causes. It accepts no caller lead or Next line, and throws when causes are not given exactly when the outcome is blocked (see Local review finding 49be981e).
  - `buildStopBlocks(causes)` in `plugin/workflow-src/lib/result.js` builds the lead, the Next line and the later causes. Causes that need a fix come first, then agent failures, each group in step order. The Next line is the fix line unless every cause says `run_again`. It throws on anything but a non-empty array.
  - `finishDeliveryBlocked(causes, run, endLines)` in `record.js` and analysis-only's `finishBlocked(causes)` call it. `nextStepLine` and `maxBlockedLeadLength` moved into the same file. Amended 2026-10-28 (local review finding 49be981e): `finishDeliveryBlocked` and `finishBlocked` call `finish` with the causes, and `finish` calls `buildStopBlocks`.
  - `runCommitStep(run, plan, commit, stepCauses)` takes the step's causes as a required argument and ends the run itself. Each file-changing site reads its result first and passes its causes. A commit problem adds the commit cause to the step's. When the commit succeeds and the step has causes, the run ends blocked, and an end line names the commit when one was made, because that commit can hold partial edits.
  - A new blocked end or a new file-changing step can only go through these functions, and each throws on anything but causes. Amended 2026-10-28 (local review finding 49be981e): this was true of the functions and not of every end, because the open-question stop and the plugin-changed stop built their own message. They are causes now, and the next section closes the class in `finish`.
- **Class eliminated.** A blocked end whose shown causes or Next line disagree with the step results that stopped the run. That covers a lost agent failure behind a later step, a stop with no Next line, and `run_again` shown over a cause that needs a fix. Row SD-54 and its compound tests hold it. Text: rows SD-14, SD-15, SD-16, SD-26, SD-34, SD-51 and SD-54 in `plugin/workflow-src/standard-delivery/contract.js`.
- **Recorded decision.** A cause that needs a fix leads, with the fix line, and the agent failure follows. Rejected: always showing `run_again` first. A commit stop can leave a dirty tree that must be fixed before a rerun. A later finding that asks for `run_again` over an in-repo cause repeats this decision.
- **Surface account.** Removed: `appendSentence` and four per-site sentence appends, the `endsWith` check, the `nextAction` parameter of `finishDeliveryBlocked`, `buildBlockedLead`, `describeBlockedGateStep`, the `commitValues` parameter of `describeBlockedWave`, the "left nothing to commit" variant and its per-site copies, the second stop branch of `commitBumpEdit`, the four post-commit result checks, the `result` parameter of `malformedFactsMessage`, and analysis-only's one-block blocked shape. Moved with no growth: `describeUnusableResult`, `nextStepLine` and `maxBlockedLeadLength`, all into `plugin/workflow-src/lib/result.js`. Added: `buildStopBlocks`, the step causes and commit object parameters of `runCommitStep`, the `endLines` parameter of `finishDeliveryBlocked`, and tests. The surface shrinks.
- **Tests.** `tests/workflow-scripts/result.test.mjs` tests `describeUnusableResult`, `nextStepLine` and `buildStopBlocks`, with a blocked finish over a 20,000 character lead that never throws and keeps the Next line whole. `tests/workflow-scripts/standard-delivery.test.mjs` adds compound tests at all four sites (`commit-1-1`, `bump-commit-1-1`, `fix-commit-1-1`, `review-commit-1-1`): a null step then a null commit, a null step then a blocked or malformed commit, and a fix-cause step then a null commit. Each shows every agent-failure sentence once, and the end line shows only when the commit was made. `tests/workflow-scripts/analysis-only.test.mjs` checks the lead and the Next line in every blocked assertion, and adds null and malformed results at the facts, scan, analyze and revise steps. The SD-54 universal null test stays. Deleted: the dedupe assertion that "adds the sentence once", whose check moved to `result.test.mjs`. Rewritten: `facts.test.mjs` cases for `malformedFactsMessage` and `runScanStep`, the wave lead and commit-end texts, the fit test (now over `buildStopBlocks` and `finishDeliveryBlocked`), and every analysis-only blocked assertion.

**Local review finding 49be981e.** Added 2026-10-28. The claim that every blocked end is `buildStopBlocks` over its causes was false. The open-question stop and the plugin-changed stop built their own message, and the plugin-changed stop's Next line told the user to fix a cause when nothing needed a fix. Cluster `blocked-run-end-has-no-single-owner`: findings 58a21e45, 3827ab1a and 49be981e.

- **Triage, per ADR-0038.**
  - Introduced on this branch: the over-broad claim, in the `plugin/workflow-src/lib/result.js` header, the 7.3.2 changelog bullet and the bullets of the previous finding above.
  - Inherited: the open-question stop builder (`finishOpenQuestions` and `nextActionLine`, issues 434 and 453), and the #472 build-skew text. The previous round left the build-skew Next line as a residual because the wording was out of scope. The doctrine does not accept that ground.
  - This is the second structural fix on the same surface that did not close its class, so the gate sets `repeats_surface`. The review forced a zoom-out to the primitive. It is not a security finding.
- **Root cause.** The key of a blocked `finish`. It took a list of blocks, so "one owner" was a habit each caller had to keep and not a property of `finish`. A new stop could bypass the builder. Owning layer: `finish` in `plugin/workflow-src/lib/result.js`, shared by both engines.
- **Fix, closed by changing the key.**
  - `finish({outcome, causes, blocks, pr})` takes causes for a blocked outcome and builds the message itself: `buildStopBlocks(causes)` followed by the caller's later blocks. A caller can no longer hand it a lead or a Next line.
  - It throws `'finish: causes must be given exactly when outcome is blocked'` when a blocked outcome has no causes or a complete outcome has them. A complete outcome keeps its non-empty `blocks`.
  - `nextStepLine('answer')` is "Next: run the request again with the answers in it." The next action `answer` is set only by code. The agent `next_action` enums stay `fix_cause` and `run_again`. `buildStopBlocks` is unchanged and counts `answer` as a cause that leads.
  - The open-question stop is one cause, "The delivery ran no further step, because questions are still open.", with next action `answer`. `finishOpenQuestions` passes it to `finishDeliveryBlocked(causes, run, endLines)`, with the open questions as an end line. The taken decisions of the round still show.
  - The plugin-changed stop is one cause with next action `answer`, returned by `readLaunchInputs` in `plugin/workflow-src/lib/args.js`. analysis-only's `finishBlocked(causes)` is `finish({outcome: 'blocked', causes})`.
- **Class eliminated.** A blocked run end whose lead or Next line a caller assembled, or whose Next line disagrees with its cause, on either engine. Every blocked end passes `finish` its causes, and `finish` picks the Next line only from the lead cause through `nextStepLine`. Every stop is one of three next actions: `fix_cause` (or none), `run_again` and `answer`. Rows SD-20, SD-51, SD-54 and SD-68 in `plugin/workflow-src/standard-delivery/contract.js` hold it.
- **Every run end and its owner.** Found by searching `finish(`, `finishDelivery*`, `finishBlocked`, `finishOpenQuestions`, `outcome: 'blocked'` and `result:`. Amended 2026-10-29 (issue 457): the standard-delivery sites listed under `finishDeliveryBlocked` now stop through `stopDelivery`, which pauses unless a cause is terminal or an agent failure, and the bump sites are gone. `finishDeliveryBlocked` has no caller but `stopDelivery`, `finishOpenQuestions` and the launch end of `runDelivery` (row SD-70; see Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)).
  - standard-delivery, blocked through `finishDeliveryBlocked`:
    - main.js: facts, scope, branch and launch, which includes the build skew;
    - relay.js: the branch switched after a replan, and `runCommitStep`, reached from the waves, `commitBumpEdit`, `runFixRound` and the review gate;
    - waves.js: the replan limit and unschedulable steps;
    - review.js: the review replan limit and the review stop;
    - pr.js: PR text too long and the PR relay;
    - gates.js: a bump with no files and validation;
    - plan.js: an unusable plan, a rescope and a resettled question.
  - standard-delivery, blocked through `finishOpenQuestions`, which is a `finishDeliveryBlocked` call: `reply_size` and `exact_text_size`.
  - standard-delivery, complete: `finishDeliveryComplete`, called only from pr.js.
  - standard-delivery pauses are not ends: `pauseDelivery` from gates.js and plan.js, then `pauseForUser`.
  - analysis-only, blocked through `finishBlocked`: no request, launch (including the build skew), facts or scan, and the analyze or revise result.
  - analysis-only, complete through `finishComplete`: `reply_size`, no asks and `pause_limit`. analysis-only pauses through `pauseForUser`.
  - A script throw is not an end the script builds. No other `finish` caller exists in `plugin/workflow-src/lib/`.
- **Surface account.** Removed: `nextActionLine` and its two forms, the open-question stop's own lead and Next blocks (one stop kind instead of two), `finish` accepting caller-built blocks for a blocked outcome, the build-skew stop's trailing "Run the request again with your answers in it." and its wrong fix line, the `nextActionLine` carve-outs in rows SD-20, SD-51 and SD-54 and in the `record.js` and `main.js` headers, and two call-site uses of `blocks: buildStopBlocks(...)`. Added: the `causes` key of `finish` with one throw, the code-only next action `answer` with its line in `nextStepLine`, and tests. No cause field is added. The surface shrinks.
- **Tests.**
  - `tests/workflow-scripts/result.test.mjs`: the blocked cases, the fuzz blocked branch (its oracle puts the stop blocks first) and the fit test go through `causes`. Added: both throws, a blocked finish with no blocks, the stop blocks before the given blocks, the exact `nextStepLine('answer')` text, and a lone `answer` cause leading with the answer line.
  - `tests/workflow-scripts/args.test.mjs`: the build-skew case expects the new text and `{problem, nextAction: 'answer'}`.
  - `tests/workflow-scripts/standard-delivery.test.mjs`: deleted the `nextActionLine` test, since the function is gone, and the const `ON_BRANCH_LINE`. Rewritten: the open-question stop with commits (the lead, the answer line, the "I stopped asking" paragraph, then the branch line later in the message), the test that no `nextStepLine` value mentions a pull request, the fit test over the answer line, the next action enum assertions, and the skew stop. SD-54 now asserts that `nextStepLine('answer')` is the run-again-with-answers line. Unchanged because they have no commits: the open-question stop tests before any wave.
  - `tests/workflow-scripts/analysis-only.test.mjs`: the build-skew assertions expect the new text and `stopResult(SKEW_STOP, 'answer')`.
- **Decided by the user (Q1, option A, 2026-10-28).** One builder. `finish` builds every blocked stop from its causes. The questions-open and plugin-changed stops end "Next: run the request again with the answers in it." With commits, the branch shows on the branch line. The test deletions and rewrites above are approved.
- **Recorded decision.** The open-question stop's Next line does not name the branch. The branch line names it, as on every blocked end with commits. A later finding that asks the Next line to name the branch repeats this decision. Rejected: option B, two stop kinds with a narrowed claim. It leaves `finish` open to caller-built blocks, so the next stop could bypass the builder again, and it leaves the plugin-changed Next line wrong.
- **Residual extended, not new.** At an open-question stop with commits, the branch line comes after the open questions, so a hard cut past the notice budget can drop it. The lead and the Next line stay whole. See the fit residual below.

**Surface account.** Removed: detail blocks, commit lists in chat, the compact question form (`renderQuestionsCompact`), the ask-reason and criticality lines (`askReasonLine`), taken decisions in a pause, the review meta-menu that asked whether to answer the finding or stop, the review fields `open_findings`, `question` and `rationale_text`, and the items removed for 7703cd64 above. Added: one lead line per pause site, the reviewer's `user_question` brief, `describeNoResult`, `describeUnusableResult`, `capItemLines`, `optionLabel`, the `pattern` keyword, bounds on existing fields, a `maxItems` of 4 on options, and two tests, the structure fuzz and the brief-field scan. The surface shrinks. Amended 2026-10-28 (local review findings 3827ab1a and 58a21e45): `describeUnusableResult` now lives in `plugin/workflow-src/lib/result.js`, and that bullet holds the net account of its fix. The surface still shrinks.

**Measured lengths.** Updated 2026-10-28 (local review findings 3827ab1a, 58a21e45 and 49be981e): the "After issue 460" columns hold the values after that fix, and the budgets are unchanged. Each length is the JavaScript string length of the committed built script, measured with node, and each prose count is `countProseCharacters` in `tools/build_workflows.mjs`.

| Script | On main at 279a883 | After issue 460 | Literals after issue 460 | Prose budget |
|---|---|---|---|---|
| `standard-delivery.js` | 161,673 | 160,173 | 42,087 | 43,000, down from 45,000 |
| `analysis-only.js` | 73,410 | 73,673 | 18,864 | 19,000, down from 19,500 |

The prose margins are 913 and 136. `standard-delivery.js` stays 29,827 characters under the 190,000 budget of decision 18, which is unchanged. Both prose budgets fall, so each stays within the margin of 1,000 that `tests/workflow-scripts/build.test.mjs` enforces, and the test pins the new values.

**Bounded residuals.**

- **A pause with many questions can still be shortened by the fit.** Each question is bounded and `options` has at most 4 items, but the number of questions is not. Bounded impact: the harness cuts the end of a very long message, and the questions are asked in order. Amended 2026-10-28 (local review findings 3827ab1a and 58a21e45): the same holds for a blocked stop over the notice budget. A later cause can be cut at its tail, while the lead and the Next line stay whole. Only worst-case hostile text can reach it, because the lead is compact at 1,000 code points at most. Amended 2026-10-28 (local review finding 49be981e): it also covers the branch line of an open-question stop with commits. That line comes after the open questions, so a hard cut past the notice budget can drop it, while the lead and the Next line stay whole. Bounded impact: display only, worst case, and the harness limit is fixed.
- **Inline Markdown stays.** Markdown inside one line of planner prose still renders, as Risks residual (b) now says. Bounded impact: display only, one line, after code-owned text.
- **Reviewer text still shows JSON-quoted.** The reviewer's `found`, `ask` and option summaries are external content, so `encodeUntrustedText` shows each in JSON quotes. Bounded impact: the text reads whole and short, and the quotes mark it as external content, as invariant 4 asks.
- **A deterministic agent API error reads as an agent failure.** `agent()` returns `null` for any API error, so the script cannot tell an expired login from a 400 on a bad schema. Such an error also gets the `run_again` Next line, and a rerun repeats it. Bounded impact: the schemas the scripts send are checked in the repo by tests, and `toAgentSchema` removes the top-level `anyOf` the harness record shows the API refuses.
- **A planner's option order can differ from its own ids.** Letters come from position, so a planner that orders options oddly sees letters that differ from its ids. Bounded impact: the revise step binds the reply through the text shown, as it does for Q labels.
- **An encoded review question can exceed the brief `problem` limit of 300.** `decide()` then asks it as `malformed_brief`, and review kinds ask anyway. Bounded impact: the user is asked, as before. Closed 2026-10-29 by issue 462: `decide()` now reads a brief built in code from the reviewer's option ids, recommendation, strength and gate, with fixed texts only, so a valid review never asks as `malformed_brief`. The shown question keeps the encoded reviewer text (see Amendment 2026-10-29: agreed review calls are taken (issue 462)).
- **The build-skew Next line is the fix line on both engines.** The #472 stop for a resume across builds still says "fix what stopped the run". Amended 2026-10-28 (local review findings 3827ab1a and 58a21e45): both engines now build it through `buildStopBlocks`, so analysis-only's build-skew and missing-request stops gain that Next line, which they lacked. Bounded impact: a small mismatch on a rare path, and the Next line wording is out of scope here. Closed 2026-10-28 (local review finding 49be981e): the build-skew stop is one cause with next action `answer` and ends "Next: run the request again with the answers in it." on both engines, so its Next line no longer says to fix a cause.
- **A run resumed across builds stops once.** A run paused on 7.3.1 and resumed on 7.3.2 carries a different `BUILD_ID`, so it stops before any agent call and asks to run the request again (Amendment 2026-10-28: answers kept across replans, and a build check on resume (issue 472)). This replaces the earlier residual about reruns across versions. Bounded impact: intended, because question keys change, and no agent runs on the stale answers.

It updates these places in place, each with a dated note:

- Decision 17: the local review questions.
- Amendment 2026-10-23 on open questions ending blocked (issue 434): the bullet on the open-question stop and its Next line (finding 49be981e).
- Amendment 2026-10-25 on open questions pausing (issue 453): the bullet on every open question pausing (finding 49be981e).
- Amendment 2026-10-23 on question keys: the bullet on irreversible effects (finding 7703cd64).
- Amendment 2026-10-24 on short run messages: the bullet on the local review open findings.
- Amendment 2026-10-24 on first-finding triage: the bullet on the details in chat (finding 7703cd64).
- Amendment 2026-10-25 on bounded fields: the bullet on the review question fields, the bullet on the relay rule, and the bullet on the eliminated class (finding 7703cd64).
- Amendment 2026-10-28 on answers kept across replans (issue 472): the bullets on the answer log, limits, findings 96e0598c and 4abfb21a, and finding 75535594, and the bullet on the build id (finding 49be981e).
- Risks: the bullet "Step text in a blocked message", residual (b).
- This amendment's own bullets on a run end and its text, an agent failure, the SD-54 class and the surface account, the blocked finish of findings 3827ab1a and 58a21e45, the measured lengths, and the residuals on the fit and the build-skew Next line (local review findings 3827ab1a, 58a21e45 and 49be981e).

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/460, https://github.com/brenpike/hivemind/issues/442, https://github.com/brenpike/hivemind/issues/457, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-29: agreed review calls are taken (issue 462)

This amendment covers https://github.com/brenpike/hivemind/issues/462. A local review question paused every run, even when the reviewer's recommendation was one the run agreed with, the pick could be undone, and it changed nothing about how the system is built. The user had to answer calls the run could take and list. This change lets the run take such a call, record it and list it, and keeps every other review question a pause.

**First-finding triage, per ADR-0038.**

- **Introduced or inherited.** Inherited from main. Every review call was surfaced at every level: the `review_question` and `high_severity_rejection` rows of `plugin/references/decision-autonomy-table.json` were `surface` in all three cells. The script hard-wired the ask: `askReviewQuestion` in `plugin/workflow-src/standard-delivery/review.js` read `resolution.asks[0]` and had no take branch. It also built the review brief with every gate flag set to false, so the brief said nothing true about the call, and it gave `decide()` encoded reviewer text that could fail `BRIEF_SCHEMA`.
- **Root class and owning layer.** Who decides a reviewer's question had no home. The owning layer is the new `### Review Calls` rule in `plugin/governance/decision-autonomy.md`, and on the script engine the two table rows, resolved through `decide()`. Nothing is added per site.
- **The SD-29 hole.** Row SD-29 checks that every `decide()` kind `main.js` uses is a hard stop or a table row whose `resolved_at` names a standard-delivery site. It never saw the two review kinds, because they were string literals in `reviewQuestionKinds()` and not `*_KIND` consts, and neither row named a standard-delivery site. The kinds are now the consts `REVIEW_QUESTION_KIND` and `HIGH_SEVERITY_REJECTION_KIND`, both rows name `standard-delivery.local_review`, and SD-29 names them.
- **Removed instead of hardened.** Removed: the always-surface cells at high and balanced, the gate code that fixed every flag to false, the hard-wired ask, the `malformed_brief` path for encoded reviewer text, and the residual that said review kinds ask anyway. `decide()` now reads a brief built in code by `removeReviewerText` from the reviewer's structured choices: the option ids, the recommendation, its strength and the gate. Every text in it is a fixed text, so a valid review never asks as `malformed_brief`.
- **Threat model.** Not in question here. Recording a threat model, when a reviewer raises it, is now a review call like any other (Q2 A below).

**Decided by the user (2026-10-28, reply "Take recs").**

- **Q1, option A.** The run's agreement with the reviewer is the two table rows resolved through `decide()`. No second agent judges the call, and no new stop kind is added.
- **Q2, option A.** Recording a threat model, when a reviewer raises it, is a review call, asked or taken per `### Review Calls` like any other. ADR-0038 carries a dated note.
- **Issue 462 (2026-10-27).** Safety relevance alone does not make an agreed, reversible call ask. The issue narrows "surface safety-relevant calls" to "surface irreversible calls, and safety-relevant calls the agents do not agree on".

**What is taken.** A local review `user-input-required` or `high-severity-rejection` call is taken at the high and balanced levels when the reviewer's recommended option is reversible and not architectural. The reviewer writes the call: 2 to 4 options, a recommendation with an honest strength, and the new required `gate` of `user_question`, the booleans `irreversible` and `architectural`, its read of clauses 1 and 2 of the Promotion Gate on the recommended option. A surface-growth call, and any pick that changes a public contract or governance-doc semantics, reads architectural. Clause 3 is not read, and the brief's `safety` is false, because the user decided so: issue 462 narrows the rule "surface safety-relevant calls" to "surface irreversible calls, and safety-relevant calls the agents do not agree on". A pick that keeps or records a safety finding unfixed is taken like any other agreed, reversible, non-architectural call. The Destructive Fix Gate (Tier A) still stops a pick that applies a fix in its categories. A take never pauses and never touches `run.answerLog`. `takeReviewCall` lists the call in `run.taken` and reruns the review gate on the same head with the next `gateLabel` count and `user_answer {question, reply, decided_by: 'run'}`, the reply being the recommended option id. The reviewer applies it as it applies a user reply, and records the decision at its source naming the run, not the user, as the one who decided. A taken call starts no planning pass.

**What still asks.**

- an irreversible call;
- an architectural call, surface growth included;
- a call whose recommendation has strength `none`, which the reviewer sets when only the user holds the fact the call needs;
- every call at the low level, whose cell for both rows is `surface`;
- the Tier A hard stops, which are unchanged;
- on the workflow state machine, the `question` user gate, which still asks every question, the post-PR GitHub review questions included.

An ask pauses as before, with the lead, the reviewer's own question and its recommendation (Amendment 2026-10-28: one message shape (issue 460)).

**How a taken call is listed.** Three places show it, so the user can veto it before the merge.

- **The pull request.** The body and the reuse comment list the call with the fixed texts of `reviewCallTexts()`: a problem, an option summary and a why, with no finding id and no reviewer text. The no-reviewer-text boundary of row SD-45 holds. Amended 2026-11-06 (issues 506 and 501): the pull request texts show the call as its compact decision line, the short finding id, the encoded ask and the encoded chosen summary, with no why, and `reviewCallTexts()` is removed (see Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501)).
- **The diff.** The reviewer's record of the decision at its source, or its fix commit, carries the full text the user needs to veto the call.
- **The chat.** The final message lists the call on one line, by its short finding id with the encoded ask and the encoded summary of the chosen option.

**Surface account.** Removed: the `surface` cells at high and balanced for the two rows, the all-false gate of `buildReviewQuestionBrief`, the hard-wired `resolution.asks[0]` ask, the `malformed_brief` path for a valid review, and the residual named above. Added: the two-boolean `gate` in `REVIEW_SCHEMA`'s `user_question`, `decided_by` in the rerun's `user_answer`, the two kind consts, the fixed texts of `reviewCallTexts()`, and the helpers `removeReviewerText`, `takeReviewCall` and `describeReviewAnswerData`. No new agent, stop kind, state or workflow definition version is added.

**Measured lengths.** The prose budgets did not move. Each length is the JavaScript string length of the committed built script, measured with node, and each prose count is `countProseCharacters` in `tools/build_workflows.mjs`.

| Script | Length | Literals | Prose budget |
|---|---|---|---|
| `standard-delivery.js` | 162,415 | 42,708 | 43,000, unchanged |
| `analysis-only.js` | 73,661 | 18,852 | 19,000, unchanged |

The prose margins are 292 and 148. `analysis-only.js` changes only in the embedded autonomy table and its build id. `standard-delivery.js` stays 27,585 characters under the 190,000 budget of decision 18.

**Texts and tests changed.**

- STEP-001, the prose layer: `plugin/governance/decision-autonomy.md` gains `### Review Calls`; `plugin/agents/local-reviewer.md` gains `user_answer.decided_by`, `user_question.gate`, the strength `none` rule, the record naming the run in step 1, and step 5's pointer to the rule; `plugin/governance/remediation-doctrine.md` routes question 4 to the rule, says a taken call is recorded the same way in `## Recorded Decisions and Repeat Findings`, and updates its consumer list. Policy fixtures: `tests/policy/safety-review-calls.json` (new) pins the section and its consumers, and pin (5) of `tests/policy/safety-first-finding-triage.json` follows question 4.
- STEP-002, the script: the two rows of `plugin/references/decision-autonomy-table.json`; `plugin/workflow-src/standard-delivery/review.js` (`buildUserQuestionSchema`, `buildReviewOption`, `buildReviewQuestionBrief`, `reviewCallTexts`, `removeReviewerText`, `takeReviewCall`, `askReviewQuestion`, `describeReviewAnswerData` and `buildReviewPrompt`); the kind consts and header in `plugin/workflow-src/standard-delivery/main.js`; `toPullRequestDecision` in `plugin/workflow-src/standard-delivery/pr.js`; rows SD-07, SD-29, SD-32, SD-33, SD-37, SD-45 and SD-57 in `plugin/workflow-src/standard-delivery/contract.js`. The generated `plugin/workflows/standard-delivery.js` and `plugin/workflows/analysis-only.js` follow. Tests: `tests/workflow-scripts/data.test.mjs` checks both rows, and `tests/workflow-scripts/standard-delivery.test.mjs` adds the take, the three ask reasons, the surface cell, a missing gate, the answer log, a resume of a taken call and the code-built brief, and gives the existing review-question pause tests a gate that asks.

**Local review finding 63d87f94.** Added 2026-10-28. Full id `63d87f94c0553672cae3e83f6d901296c7a1b88448e002352f782f14163846e4`, file `plugin/workflow-src/standard-delivery/review.js`.

- **The claim.** A taken review call never reads the safety clause, so the run can take a pick that keeps or records a safety finding unfixed without asking. The finding calls the review-call gate a narrowed copy of the Promotion Gate.
- **Root cause.** Introduced on this branch. The reason this amendment and `### Review Calls` gave for not reading clause 3 was false. They named the Destructive Fix Gate, which stops only a fix. For a pick that keeps or records a safety finding unfixed, that reason does not hold, so the narrowing read as an unrecorded copy of the Promotion Gate.
- **Decision.** Rejected under the user's decision. Issue 462 narrows "surface safety-relevant calls" to "surface irreversible calls, and safety-relevant calls the agents do not agree on". The request says "Surface only architectural calls". Q2 A is settled. Adding a safety boolean, a third read in the reviewer's gate, is rejected: it grows the surface and reverses the user's decision on the case behind the issue.
- **Correction.** `### Review Calls` in `plugin/governance/decision-autonomy.md` now gives the user's decision as the reason, and `## Promotion Gate` points to the narrowing. **What is taken** above says the same.
- **Bounded impact.** A taken call is one the reviewer recommends and the run agrees with. It is reversible and not architectural. It is listed in chat and in the pull request. The reviewer's record shows in the diff for a veto before the merge. The low level's cell is `surface`, so every call asks there. The Destructive Fix Gate still stops any fix in its categories.
- **Key.** A later finding that contests this narrowing is a repeat, rejected by citing this record, per `## Recorded Decisions and Repeat Findings` in `plugin/governance/remediation-doctrine.md`. A finding that shows a failure this record does not cover, such as an irreversible or architectural pick being taken, is new.

**Bounded residual.** The gate is the reviewer's read. A wrong read of `irreversible` or `architectural` takes a call that should ask. Bounded impact: the call is only one the reviewer itself recommends, it is listed in chat and in the pull request, the reviewer's record shows in the diff before the merge, and the Destructive Fix Gate still stops any fix in its categories. A pick that leaves a safety finding unfixed is taken by the user's decision, and the Destructive Fix Gate does not cover it. A second agent checking the read is rejected under Q1.

It updates these places in place, each with a dated note:

- Decision 17: the local review questions.
- Amendment 2026-10-28 on one message shape (issue 460): the residual on an encoded review question and the brief `problem` limit, closed.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/462, `plugin/governance/decision-autonomy.md` (`### Review Calls`), `docs/adr/0038-root-cause-at-the-first-finding.md` (triage and question 4).

## Amendment 2026-10-29: a stop pauses unless nothing can go on, and the version check moves into validation (issue 457)

This amendment covers https://github.com/brenpike/hivemind/issues/457. A delivery run ended blocked at stops where a reply could let it go on. A bump step that ran again after a replan also ended a run whose version was already set. This change gives every stop one path, which pauses unless nothing can go on, and it removes the bump gate.

**First-finding triage, per ADR-0038.**

- **Introduced or inherited.** Inherited from main.
- **Root class.** A step that has a way forward ends the run. It lives in two layers:
  - The run-end layer. Each call site picked `finishDeliveryBlocked`, so the call site decided whether to end or to ask, not whether a way forward existed.
  - The bump gate. One agent pair ran again after every replan or head move. One drone both relayed `hivemind:bump-type` and edited files, so its note leaked into the relay as malformed routing lines, and the gate was entered again with nothing to do.
- **Removed instead of hardened.**
  - The bump gate is gone. The version edit moves into the plan step that writes the change log. The check moves into the validate drone, which runs anyway, and it is deterministic in `bump-type.sh`. A version that is already set passes by construction.
  - `stopDelivery` is the only caller of `finishDeliveryBlocked`, apart from `finishOpenQuestions` and the launch end of `runDelivery`. A test pins that, so a new stop site pauses unless it marks itself terminal.
- **Threat model.** The terminal allowlist below keeps every safety stop, and every pause needs a user reply.

**Decided by the user (2026-10-29).**

- **Bump design D.** Neither a bump split nor new relay fields. A plan step sets the version beside the change log, and validation checks it read-only. A version question never plans again. This replaces the bump split of the earlier plan (its Q1, option A).
- **Q1 of this plan, option A, with one retry rule.** Malformed agent output pauses with a `step_stop` question, and the reply takes the step again. A runner relay runs once more in place only when it is blocked and its failure is transient per `plugin/governance/definitions.md` (Transient Failure). Malformed output, a block that is not transient and a null result are never retried.
Amended 2026-11-07: that holds only for a runner relay. A planner result that fails its check goes back to the planner (see Amendment 2026-11-07: a planner check slip goes back to the planner, not to the user).
- **Tests.** The test deletions and assertion rewrites the plan listed are approved.

**One stop path.** `stopDelivery(causes, run, endLines, isReplan)` in `plugin/workflow-src/standard-delivery/record.js` takes every stop. It ends the run through `finishDeliveryBlocked` when any cause is marked `terminal` or `agentFailure`. Otherwise it asks one undecided question of the new kind `step_stop` through `askTail`. Its lead is the cause problems, then the end lines. Its brief is built in code by `buildStepStopBrief`: fix what stopped the run, then reply, or reply when ready when nothing in the repo needs a fix. The `step_stop` row of `plugin/references/decision-autonomy-table.json` is `surface` at every level. A reply when the cause is still not fixed pauses again, with no cap, because each reply is a user action. Row SD-70.

- A facts, scan, scope, plan, branch or wave stop plans again from fresh facts on the reply. That pass does not count against `maxReplans()`.
- A validation, fix round or local review `blocked` stop, and a pull request stop, take the step again. A commit stop follows its step. Amended 2026-10-29 (PR 477 review): the step is taken again only after one head check (see the PR 477 review section below). Amended 2026-10-29 (PR 477 review, round 2): a local review stop reply runs no head check. Local review runs again, and its commit runner reads the head.
- `max-iterations-reached` and `break-fix-break` plan again with the review carried.
- The worker replan limit and the review replan limit ask a `step_stop` question, and the reply starts a new pass that is not counted.
- A pull request rerun is labeled `pr-P-N`, with N from 2. Amended 2026-10-29 (PR 477 review): each reply to a gate or pull request stop also runs a head check, labeled `head-P-N`, before the step is taken again. Amended 2026-10-29 (PR 477 review, round 2): the head check runs before validation or the pull request step whenever a reply left the head unread, whatever the reply answered, and never before local review.

**What still ends the run.** This is the terminal allowlist:

- the scan's injection suspect, and the local review's `injection-suspect`;
- a commit script refusal, and a commit step that reports a branch other than the plan branch. Amended 2026-10-29 (PR 477 review): the head check is a commit step, so its refusal and its branch check end the run too;
- a `create-working-branch` refusal, a branch step that reports a branch other than the plan branch, and a second branch switch after a replan;
- a pull request text over its size limit, and a `head_ref_oid` other than the commit every gate held on;
- the workflow-defect guard: a settled question that comes back;
- an agent failure: a null `agent()` result, which `describeUnusableResult` alone marks `agentFailure`, and a blocked wave or fix round that holds one;
- the size limits `reply_size` and `exact_text_size`, through `finishOpenQuestions`;
- the launch check, a direct end in `runDelivery`.

Amended 2026-11-07 (issue 549): a stop whose lead action is `report`, `run_again` or `answer` ends the run blocked and asks nothing. Only a lead of `approve` or `fix_cause` pauses (see Amendment 2026-11-07: the closed Ask Set (issue 549)).

**One retry of a transient runner block.** `isTransientFailure(text)` in `plugin/workflow-src/lib/result.js` is true only when the text names a root cause that `plugin/governance/definitions.md` (Transient Failure) lists. The facts, branch, commit and pull request runners call `agent()` through `runRunnerRelay`. A relay that fits its schema, is blocked and has transient stderr runs the same prompt once more under the label `<label>-retry`. A step call retries at most once. Row SD-71.

**The version check in validation.**

- `hivemind:bump-type` gains a repeatable, read-only `--version-file`. It emits `version_check` (`match`, `mismatch`, `unreadable` or `undetermined`), `trunk_version` and `expected_version`. With no such flag, its output is byte-identical to before.
- It reads each file by path. A `*.json` file gives its top-level string `version`, read with jq. A `*.toml` file gives its one `version = "X.Y.Z"` line. Any other file is one version line. A version must be a strict SemVer core. Anything else is `unreadable`, and so are files whose trunk versions differ. The check reads the commit with `git show`, since a gate holds on a commit.
- The planner sets each version file in a plan step, the one that writes the change log when the plan has one. The target version is not a plan field: the step's outcome names it, and the check stays the authority. Text: `plugin/references/plan-schema.json`, `plugin/agents/cerebrate.md`.
- When the plan names version files, the validate drone also runs bump-type once, with the facts step's `trunk_commit` as base, and relays it. Text: `plugin/governance/definitions.md` (`## Validation Procedure`).
- A match holds the gate, and its note names the version.
- A mismatch is a failure line built in code. A version-only failure runs a fix round with no `decide()` call, counted toward `maxFixRounds()`. At the limit it pauses, and the reply resets the round count and runs validation again.
- `undetermined` or `unreadable` asks `version_bump_indeterminable`. The reply becomes `run.versionAnswer` and runs one fix round, outside `decide()` and the round limit.
- No version path plans again. Rows SD-21 (now the version check) and SD-22 (now the version question), SD-25 and SD-26.

**Recorded decisions, each with its repeat scope.** A later finding or plan that asks for the opposite of one of these is a repeat, rejected by citing this record per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings).

- **Agent failures end the run.** A null `agent()` result ends the run as before. Reason: whether a resumed run reruns a failed call is unverified, and S11-e covers completed agents only. If a resume did not rerun it, a pending reply could answer a question the user never saw. A worker's own `run_again` pauses, because its result is held and cached. Repeat scope: a finding that asks a null result to pause, until a check shows that a resume reruns a failed call.
- **Size limits end the run.** `reply_size` and `exact_text_size` can build no pause. Keeping the replies anywhere else would be the second run record that decision 2 rules out. Repeat scope: a finding that asks either size stop to pause.
- **analysis-only and the state machine are unchanged.** analysis-only writes nothing before it stops, and slice 3 retires the state machine's `pr-feedback-remediation` path. Repeat scope: a finding that asks those stops to pause in this change.
- **No version file means no version check.** With no file named there is nothing to set, and the only possible reply action would be a replan, which design D rules out. So there is no bump-type run and no version question. Repeat scope: a finding that asks for a check or a question with no version files.
- **A version answer holds for the run.** Once the user answers a version question, no later version check in the run fails or asks. Repeat scope: a finding that asks a later check to verify the answered version.
- **A version-only failure at the fix limit pauses.** It pauses through `stopDelivery`, and the reply resets the round count and runs validation again. It never asks the fix limit question, whose reply plans again. Repeat scope: a finding that asks it to end the run or to plan again.

**Eliminated class.** A stop that has a way forward ends the run. Every stop now goes through `stopDelivery`, and only a cause marked terminal or an agent failure ends the run there. The size limits and the launch check are the named exceptions. Row SD-70's exclusivity test reads the built script and fails when `finishDeliveryBlocked` is called anywhere but `stopDelivery`, `finishOpenQuestions` and the launch end of `runDelivery`. So a new stop site pauses unless it marks itself terminal. The bump gate's reruns are gone with the gate: a version already at its target passes the check, so a replan or a head move costs no agent and no stop. That is the live case in the issue 457 comment.

**Issue 447.** The bump-step relay case of https://github.com/brenpike/hivemind/issues/447 is gone with the bump gate. The `open-plan-pr` stdout leak stays with issue 447.

**Surface account.** Removed: the bump gate and its agents, with `runBumpGate`, `runBumpStep`, `commitBumpEdit`, `buildBumpPrompt`, `buildBumpTypePrompt`, `checkBumpTypeRelay`, `resolveBumpVerdict`, `describeBumpNote`, `keepBumpHeld`, `isKeptRunnerCommit`, `isSingleRowBump`, `buildBumpSchema`, `buildBumpTypeBrief` and `buildBumpIndeterminableBrief`; `BUMP_SCHEMA`, `BUMP_MODEL` and `VERSION_BUMP_TYPE_KIND`; `run.runnerCommits` and the gate state `bumpMark`, `bumpValues` and `runs.bump`; the Bump phase; rows SD-24 and SD-65; the `standard-delivery.bump` sites of the autonomy table; and the choice at each call site between ending and asking. Added: `stopDelivery`, the `agentFailure` mark, the `step_stop` kind and row, `buildStepStopBrief`, `isTransientFailure`, `runRunnerRelay`, the bump-type `--version-file` option and its three keys, `versionCheckRoutingSpec`, `isConsistentVersionRelay`, `run.versionAnswer`, the version question brief, and rows SD-70 and SD-71. No new agent, state or workflow definition version is added. Amended 2026-10-29 (PR 477 review): see the surface account of that section.

**Measured lengths.** Each length is the JavaScript string length of the built script, measured with node, and each prose count is `countProseCharacters` in `tools/build_workflows.mjs`.

| Script | On main at 60f8e3e | After issue 457 | Literals after issue 457 | Prose budget |
|---|---|---|---|---|
| `standard-delivery.js` | 162,415 | 167,249 | 42,980 | 43,800, up from 43,000 |
| `analysis-only.js` | 73,661 | 74,539 | 18,900 | 19,000, unchanged |

The prose margins are 820 and 100. `standard-delivery.js` stays 22,751 characters under the 190,000 budget of decision 18. Its prose budget rises by 800, a reviewed change within the margin `tests/workflow-scripts/build.test.mjs` enforces. `analysis-only.js` grows by the shared `plugin/workflow-src/lib/result.js` changes and its embedded autonomy table.

Amended 2026-10-29 (PR 477 review): after the head fix, `standard-delivery.js` is 167,943 characters with 43,186 of prose, which is 22,057 under the 190,000 budget and 614 under the prose budget of 43,800. `analysis-only.js` is unchanged at 74,539 and 18,900. The prose budget is not raised. Amended 2026-10-29 (PR 477 review, round 2): after round 2, `standard-delivery.js` is 167,383 characters with 43,088 of prose, which is 22,617 under the 190,000 budget and 712 under the prose budget. `analysis-only.js` is unchanged.

**Bounded residual.** Paused stop leads still use wording such as "... so the delivery stopped" while the run pauses. Bounded impact: the pause carries the reply line and the `step_stop` question, which say what a reply does.

It updates these places in place, each with a dated note:

- Workflow outline: step 5.
- Invariant 2: the gate list.
- The hand-off rows "Commits to bump-type" and "Bump to validation".
- Decision 12: the bump step's commit.
- Decision 26: superseded.
- Consequences: the fixed agent calls per run.
- Recorded residuals: a trunk bump that lands after the facts step.
- Amendment 2026-10-25 on open questions (issue 453): the bullet on answers after the last wave, the residuals "Tail asks at non-default autonomy levels plan again" (version questions are excepted) and "Two stops still end blocked", and the "Out of scope" line.
- Amendment 2026-10-27 on workflow cost (issue 464): the bullets on the bump collapse and its keep-held key, and on the edit before `decide()`.
- Amendment 2026-10-28 on one message shape (issue 460): the list of every run end and its owner.

The rest of ADR-0037 is unchanged.

### Review of PR 477: every resume reads the head (2026-10-29)

This section covers the Codex P1 finding on https://github.com/brenpike/hivemind/pull/477 (https://github.com/brenpike/hivemind/pull/477#discussion_r4413750725). After a fix-commit relay the run could not read, `run.head` stayed at the old commit. The kept validation failure was dropped, validation held on the old head, and with local review off the pull request step sent `expect_commit` set to the old head. `open-plan-pr.sh` refused it, the step paused, and every reply met the same refusal. The run could never finish.

**First-finding triage, per ADR-0038.**

- **Introduced or inherited.** Introduced by this branch. On main, a validation, fix round or pull request stop ended the run, so no reply could resume a gate. The commits that made those stops pause created the path.
- **Root class.** `run.head` was a belief the run learned only from a valid commit relay. A paused stop hands control to the user, or follows a commit relay the run could not read, and the head can move during either. The reply then took a step that has no commit runner of its own, validation or the pull request, and that step held a gate on, or pushed, a head the run never read.
- **Removed instead of hardened.** Nothing could be removed. Planning again on every gate or pull request reply fails because the plan schema needs at least one step, and nothing is left to plan after the last wave. It would also break the recorded decision that a version-only fix-limit reply never plans again. Making those stops terminal again would reverse the settled answer that malformed output pauses. So the fix adds one observation point at the resume, in place of a patch per stop site.
- **Threat model.** In scope. The `step_stop` brief tells the user to fix what stopped the run and reply, so a commit made during a pause is expected use. The second trigger, a commit runner whose relay cannot be read, needs no user action.

**Reply audit.** Every reply to a stop, and every other resume, was checked.

- Unsafe before the fix: a validation or version relay problem, a version-only fix limit, a fix round step or commit relay problem, and a pull request stop. Each took its step again on the old `run.head`.
- Safe before the fix: review stops that run the review again, because its commit runner reads the head, and every reply that plans again, because each new pass runs a wave that ends with the commit runner. One gap remained there. When that wave commit was `committed: true`, the run recorded only the new commit and assumed its parent was `run.head`, so a commit made by a runner whose relay was unreadable fell out of the commit list. The impact was display only, the "Commits this run made" list.

**Decided by the user (2026-10-29).**

- **Q1, option A.** Read the branch head after every reply to a gate or pull request stop, and at the start of each new pass. Accept the small growth of the surface. Option B, which reruns only a commit step whose result was unreadable, was ruled out because it leaves replies stuck after a commit made during a pause.
- **Q2, option A.** The listed test rewrites are approved, and further rewrites of the same kind.

**Eliminated class.** A step acts on a branch head the run did not read after a pause or an unreadable commit relay. It is now impossible for two reasons:

- `run.head`, `run.branch` and `run.commits` have one writer, `observeHead` in `plugin/workflow-src/standard-delivery/record.js`. It is fed only the commit of a checked molt relay or a checked branch relay. A structural test on the built script pins that no other code writes them. Row SD-72. Amended 2026-10-29 (PR 477 review, round 2): `run.commits` is gone, and `observeHead` writes `run.head`, `run.branch` and `run.headRound`.
- The only two ways to resume each call it before any gate or push reads `run.head`. A new pass reads the head from its branch step in `runDeliveryPass`, after `needsBranchReplan` and before any wave. A step taken again reads it through `runHeadCheck` in `plugin/workflow-src/standard-delivery/gates.js`. Row SD-73. Amended 2026-10-29 (PR 477 review, round 2): superseded. Two other reply routes skipped the read. The read now keys on the reply, not on the route: the head is unread while `run.headRound` is behind `run.answerLog.length`, and the gate loop reads it before validation or the pull request step (see round 2 below).

This changes where the head comes from. It adds no list of handled cases.

**The head check.** `stopDelivery` returns `{rerun: true}` to the gate loop for a reply that does not plan again. This replaces `{held: false}` from `stopDelivery`, which had two meanings. `runHeadCheck` then runs `runCommitStep` with an empty file list, `stepName` `head` and the label `head-P-N`, so molt reports the head of the working branch with `committed: false`. It is run again while it returns `{rerun: true}`. Then every kept validation failure is cleared. When the head moved, the gates that held on the old head go through the gate rerun of SD-27. Otherwise the same step, a gate or the pull request, runs again. The pull request step is now one call inside the gate loop, with the label `pr-P-N` counted in `gates.runs.pr`, and its internal rerun loop is gone. Amended 2026-10-29 (PR 477 review, round 2): superseded in part. There is no inner loop: `runHeadCheck` is one call, and the gate loop runs `head-P-(N+1)` after a reply to its stop because the stamp is still behind. It clears the kept failures before its commit run, with the same result. `{rerun: true}` no longer triggers the head check; an unread head does (see round 2 below).

**Deviation from the plan.** The head check counter is `gates.runs.headCheck`, not `gates.runs.head`. The SD-72 structural pin forbids any `.head =` or `.head +=` write outside `observeHead`, and a counter named `runs.head` would trip it.

**Recorded decisions, each with its repeat scope.**

- **One head check runner per reply to a gate or pull request stop.** The runner is a haiku molt run with an empty file list, the way local review already reads the head. `hivemind:gather-facts` was too heavy. The rule is the same for a reply to a local review stop, which costs one more runner than before, so that it stays uniform and closed. A run that never pauses at a gate or pull request stop gets no added agent call. Repeat scope: a finding that asks to skip the head check on some replies, or to read the head by another means for one stop. Amended 2026-10-29 (PR 477 review, round 2): superseded. The head check runs before validation or the pull request step whenever the head is unread after a reply, and a local review stop reply runs none, because the review's commit runner reads the head.
- **A refusal at the head check ends the run.** A dirty tree, trunk safety, and a branch other than the plan branch are commit script refusals, which stay on the terminal allowlist. Issue 457 lists commit script refusals as true blocks. To make a refusal unlikely, the `step_stop` brief says to reply with every change committed. Repeat scope: a finding that asks a head check refusal to pause.
- **A reply clears every kept validation failure.** The user may have fixed whatever the failure was about, and a failure kept for an old head must not drive a fix decision on a new one. Repeat scope: a finding that asks a reply to keep a failure.
- **A commit made during a pause enters the commit list as a range.** It is recorded as `<old>..<new>`, the way local review fix commits already are, through `observeHead`. Repeat scope: a finding that asks for its commits to be listed one by one. Bounded impact of the commit list: informational only, since the commit list of the pull request on GitHub is authoritative. Amended 2026-10-29 (PR 477 review, round 2): superseded. The run keeps no commit list, so there is no range to record.
- **`run.head` has one writer.** Repeat scope: a finding that asks another site to write `run.head`, `run.branch` or `run.commits`. Amended 2026-10-29 (PR 477 review, round 2): `run.commits` is gone, and the one writer also writes `run.headRound`. The repeat scope now covers `run.head`, `run.branch` and `run.headRound`.

**Surface account.** Added: `observeHead`, one call to it at the start of each pass, `runHeadCheck` and the `commitStepTexts` case `head`, the `{rerun: true}` reply marker, the counters `gates.runs.headCheck` and `gates.runs.pr`, one clause in the `step_stop` brief, and rows SD-72 and SD-73. Removed: the kept-failure delete in `runFixRound` and in `stopVersionFixLimit`, the pull request step's internal rerun loop, the two meanings of `{held: false}`, and the unbounded pause loop after a commit made during a pull request or validation pause. The net is a slight growth, mainly one runner kind and one counter. The user accepted it (Q1). Amended 2026-10-29 (PR 477 review, round 2): round 2 removes `run.commits` and its part, `runResumedStep`, the head check's inner loop and the head check on local review stop replies, and adds `run.headRound`. Its net shrinks (see round 2 below).

**Measured lengths.** After this change `standard-delivery.js` is 167,943 characters with 43,186 of prose, under the budgets of 190,000 and 43,800. The budgets do not change. The table above has the full figures. Amended 2026-10-29 (PR 477 review, round 2): after round 2 it is 167,383 characters with 43,088 of prose (see round 2 below).

**Bounded residual.** The head check is retried once on a transient block, like any commit runner. A malformed head check relay pauses, and its reply runs `head-P-(N+1)`. Bounded impact: the run never acts on a head it did not read, and each pause needs a user reply.

It updates these places in place, each with a dated note: the bullet on validation, fix round and local review blocked stops and pull request stops; the `pr-P-N` bullet; the terminal allowlist's commit refusal line; the surface account; and the table of measured lengths.

Links: https://github.com/brenpike/hivemind/pull/477#discussion_r4413750725, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

### Review of PR 477, round 2: the head read keys on the reply (2026-10-29)

This section covers round 2 of the review of https://github.com/brenpike/hivemind/pull/477, with local review finding e3a520d9. Round 1 read the head on one route only: a reply that came back as `{rerun: true}` from `stopDelivery`. Round 2 found two more routes that skipped that read, the reply to a version question and the reply to a local review question. It was the second finding on the same surface (same-surface recurrence, N=2), so the remediation was a forced zoom-out to the approach. Adding the two routes to the list would have been the same fix again, so the fix changes the primitive instead.

**First-finding triage, per ADR-0038.**

- **Introduced or inherited.** Introduced by this branch: the stop and resume surface, and round 1's `observeHead` and `runHeadCheck` (756f3ad, 4055331).
- **Root class.** The run kept two beliefs about the branch, `run.head` and `run.commits`. It refreshed them by route: a commit relay, the branch relay at the start of a pass, or a head check that only `{rerun: true}` triggered. A reply on any other route came back into the gate loop with both beliefs as they were before the user had control. On the version and review routes a commit runner happened to read `run.head` again. `run.commits` could not be fixed after the fact: when the version reply's fix commit was `committed: true`, a commit the user made during the pause dropped out of the list. The owning layer is the run state and the gate loop: `record.js`, `gates.js`, `relay.js` and `main.js` in `plugin/workflow-src/standard-delivery/`.
- **Removed instead of hardened.** `run.commits` and the "Commits this run made" part are removed. The branch and the pull request on GitHub are the record. Decision 2 rules out a second record because it can go stale, and this one was going stale. `runResumedStep` and the inner loop of `runHeadCheck` are removed too. The head read itself stays. Validation has no commit runner and holds on `run.head`, and the pull request step sends `expect_commit` set to `run.head`. Both need a head read after any reply, or a commit made during the pause leaves a stale hold and a refused push.
- **Threat model.** In scope, as round 1 recorded. The `step_stop` brief invites the user to commit during a pause.

**The key.** `observeHead` stamps `run.headRound` with `run.answerLog.length` each time it writes the head. Every reply adds one entry to `run.answerLog`, its round. So the head is unread exactly when `run.headRound` is behind `run.answerLog.length`, whatever route the reply took. Each pass of the loop in `runGates` (`plugin/workflow-src/standard-delivery/gates.js`) does these things in order:

- When the head moved, it runs the gate rerun of SD-27 and starts the gate list again. This block moved from the bottom of the loop to the top.
- It skips a gate already held on the head.
- Before validation or the pull request step, when the head is unread, it runs one head check and goes round again.
- It runs the step.
- It records a hold only when the head is read.

`runHeadCheck` is one call. It counts `gates.runs.headCheck`, clears the kept validation failures before its commit run, and returns the `runCommitStep` result as it is. A reply to the head check's own stop leaves the stamp behind, so the loop runs `head-P-(N+1)`. Local review gets no head check: its commit runner is the same empty-list molt run, and it reads the head before any hold. Row SD-73.

**Reply audit.** Every reply route under the new key.

| Route | Before | After |
|---|---|---|
| Validation, fix round or version-limit stop reply | head check, then the step | unchanged |
| Pull request stop reply | head check, then the step | unchanged |
| Local review stop reply (blocked, malformed, review commit stop) | head check, then local review | local review runs, and its commit runner reads the head. One fewer runner. |
| Local review question reply, head unmoved | local review runs again | unchanged |
| Local review question reply after the review's own fix commits moved the head | validation ran on an unread head, held on a commit it did not run on, then ran again after a later read | head check, then validation. One more haiku runner, one fewer duplicate validation. |
| Version question reply | fix round, and the fix commit reads the head. The user's pause commit dropped from the list. | fix round, and the fix commit reads the head. No list exists. |
| Every reply that plans again | the new pass reads the head from its branch step | unchanged |

The flow of a local review question reply after the move is `head-1-1`, `validate-1-2`, `review-1-2`, `review-commit-1-2`, `pr-1`.

**Eliminated class.** No gate holds on, no push sends, and no run record lists, branch state the run has not read since the user's last reply. It is closed by construction, not by a list of routes:

- Every reply advances `run.answerLog.length`. That length is the round `takeNextReply(run, run.answerLog.length + 1)` reads, so a reply that did not log would break round numbering and resume replay.
- The head is unread exactly when the stamp is behind the log.
- The gate loop reads an unread head before validation and the pull request step, the two steps that do not end with their own head read.
- A hold is recorded only on a read head. This makes the local review exemption safe.
- No record of commits exists to go stale.

A new tail question, stop site or reply route gets the guarantee with no code change. Tests: 8 SD-73 route tests, and a structural pin on the built script that only `observeHead` writes `run.headRound` and only the guarded line in `runGates` writes `gates.held`.

**Decided by the user (2026-10-29).**

- **Q1, option A.** The listed test deletions and rewrites are approved, with further rewrites of the same kind.
- **Plan acceptance.** The plan repeats the surface of round 1, whose fix did not close its class, so its acceptance went to the user. The user accepted it.

**Recorded decisions, each with its repeat scope.** A later finding or plan that asks for the opposite of one of these is a repeat, rejected by citing this record per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings).

- **The run keeps no commit list.** Per decision 2, the branch and the pull request on GitHub hold the commits. No message and no pull request text lists them. A blocked end names the branch and its head once a wave ran. Bounded impact: informational only, since GitHub's commit list and push events are authoritative. Repeat scope: a finding that asks the run to list or count its commits.
- **The head read keys on the reply round.** Repeat scope: a finding that asks to read the head per route or per stop site, or to skip the head check before validation or the pull request step while the head is unread.
- **Local review reads its own head.** Its commit runner reads the head, so no head check precedes it. Repeat scope: a finding that asks for a head check before local review.
- **The hold guard.** A step that took a reply and then returned `held` is not recorded. The loop reads the head and runs the step again. No current route does that. Repeat scope: a finding that asks to record a hold on an unread head.
- **The head check clears kept failures.** Kept from round 1. Repeat scope: a finding that asks a reply to keep a failure.
- **One writer.** `observeHead` is the only writer of `run.head`, `run.branch` and `run.headRound`. Repeat scope: a finding that asks another site to write any of them.
- **One head check runner on a review question reply after the head moved.** When the review's own fix commits moved the head, the reply runs `head-1-1` before validation runs again. That is one added haiku runner, on this route only, in place of a duplicate validation. Repeat scope: a finding that asks to drop that head check.

Two of round 1's recorded decisions are superseded: one head check runner per reply, uniform for local review, and a commit made during a pause entering the commit list as a range. Both were planner decisions. The user's round 1 answer to Q1, option A, still holds: after a local review reply, the review's commit runner reads the head before any hold.

**Surface account.** Removed: `run.commits`, `renderCommits`, the `commits` record part and its `waveCount` gate in `buildRunRecordParts`; the `committed` parameter of `observeHead` and its push and range branches; the commit count of the blocked branch line; `runResumedStep`, the loop in `runHeadCheck`, and the tie between `{rerun: true}` and the head check; the head check runner on every local review stop reply; the strings "Commits this run made:" and "This run made no commit."; and 2 tests and about 12 assertions. Added: `run.headRound` with its one write in `observeHead`, one condition at the top of the gate loop, one conjunct on the hold, and tests. The head-moved block moved within the loop. The surface shrinks. The runner count is about the same or lower, with no new agent.

**Measured lengths.** After this change `standard-delivery.js` is 167,383 characters with 43,088 of prose. That is 22,617 under the 190,000 budget and 712 under the prose budget of 43,800. The prose fell by 98 from round 1. `analysis-only.js` is unchanged at 74,539 and 18,900. The budgets do not change.

**Scope boundary.** Every root found is fixed in this pull request. Nothing is deferred, so there is no tracked issue and no new residual.

It updates these places in place, each with a dated note: the blocked end bullet of Amendment 2026-10-28 on one message shape; the bullets on blocked stops and `pr-P-N` reruns of Amendment 2026-10-29 (issue 457); its measured lengths; and in the round 1 section above, the eliminated class bullets, the head check paragraph, three recorded decisions, the surface account and the measured lengths.

Links: https://github.com/brenpike/hivemind/pull/477, local review finding e3a520d9, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

Links: https://github.com/brenpike/hivemind/issues/457, https://github.com/brenpike/hivemind/issues/447, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)

This amendment covers https://github.com/brenpike/hivemind/issues/467. Each runner step started a full haiku `hivemind:drone`, with the skill listing and the skill text, at about 26k input tokens on its first request, to run one committed script. A lean agent starts at about 3.8k (ADR-0010, Amendment 2026-10-29, U6). But an agent with no Skill tool cannot use the skill `allowed-tools` grant that decision 7 relies on, so the change needed another way to run the scripts with no prompt. The engine facts behind it are recorded in ADR-0010 first (decision 22).

**Decided by the user (2026-10-29).**

- **Route (d).** A plugin PreToolUse hook allows the runner commands. Route (b), a preloaded grants skill, failed the spike (U4), and a `tools:` entry `Bash(...)` grants nothing (U5).
- **The name.** The agent is `hivemind:synapse`.
- **From the feasibility round.** The hook covers all five runner scripts, `open-plan-pr.sh` included, so no runner step prompts. The hook allows only the agent type `hivemind:synapse`. The hook limits synapse's Write to `.hivemind/molt-inputs-<token>.json` and `.hivemind/pr-inputs-<token>.json`.
- **Q1, option A.** The hook denies, for every agent, a Bash command that names one of the five script file names as a path part in any form other than the exact one. Reading those files through Bash is then denied too, and agents use Read.
- **Q2, option A.** Cross-script use is accepted and recorded as a residual below.
- **Q3, option A.** The overlord never delegates to synapse. Only workflow scripts start it, and the roster in `plugin/governance/definitions.md` says so.
- **Q4, option A.** The branch-name taxonomy check and the pull request attribution check lived only in skill bodies, which synapse never loads. Both move into engine code.
- **Q5, option A.** A live smoke runs before merge, in manual and in auto mode, and its results go to ADR-0010 (Amendment 2026-10-29). Status: run on Claude Code 2.1.314 with the plugin at 2dc91ec, and all four checks passed in default and in auto mode. The overlord's workflow started `hivemind:synapse` for facts, branch, commit and pull request, the prompts carried only `{plugin-root}`, the hook allowed the runner commands (12 allows, no classifier call in auto mode), and a lookalike `cat` of `molt.sh` was denied. Runner first-request input tokens were 4,312 to 4,428 for facts, 4,354 to 4,470 for branch, 4,520 to 4,640 for commit and 5,414 to 5,783 for the pull request, against about 26k for a drone. Both runs stopped at the pull request step with "cannot look up the open PRs for head" (local bare origin, no GitHub), before the push, so the push was not exercised live. No security finding.
- **Q6, option A.** The listed test deletions and rewrites are approved.

**First-finding triage, per ADR-0038.**

First finding: synapse has no Skill tool, so it never loads the five skill bodies or the checks in them.

- **Introduced or inherited.** Introduced by this design, so it is fixed at the source in this pull request.
- **Root class.** A skill body is a check layer that a runner with no Skill tool bypasses. Each check moves to the layer that owns it:
  - The scripts already hold the identifier, ref, commit, trunk and dirty-tree gates.
  - The engine takes the two checks only the skill bodies held: the branch taxonomy (SD-08) and pull request attribution (SD-45). Commit subjects were already checked in code by `toCommitSubject` (SD-66).
  - The hook bounds the commands and the inputs-file path.
- **Removed instead of hardened.** The drone's git-script task exemption; the prompt sentences `gitScriptSentence`, `skillRunOnlySentence` and `runnerToolSentence`; the Skill call and skill text in each runner context, about 13 per run; and the manual-mode Skill prompt before runner commits, pushes and pull requests.
- **Threat model.** Decision 6 and the S12 classifier record. The spike's appended and planted runs in auto mode are existing behavior (ADR-0010, Amendment 2026-10-29, the auto-mode classifier finding). Q1 A closes the same-name copy and the appended chain for the five names by construction: an exact grammar plus a name deny. Renamed copies stay a residual.

Second finding: agent frontmatter cannot scope Write. The hook closes it for synapse: it allows the two inputs-file forms only, the parent must resolve to the working directory's `.hivemind`, a symlinked target is denied, and every other synapse Write is denied. Amended 2026-11-13 (issue 561): that `.hivemind` may now be absent. The hook decides with the shared rule in `plugin/skills/_shared/containment.sh`, anchored on the working directory, and a deny names the failed check (see Amendment 2026-11-13: the synapse inputs Write is anchored on the working directory (issue 561)).

**The gate.** Its rules are stated once, in `plugin/governance/security-policy.md` (Synapse Runner Gate). Text: `plugin/hooks/synapse-gate.sh`, and `plugin/hooks/hooks.json`, an exec-form PreToolUse entry with matcher `Bash|Write` and a timeout of 10 seconds. Tests: `tools/test_synapse_gate.sh`, the `test_synapse_gate.sh` suite of `tools/validate.sh`.

**The engine side.**

- **Agent types.** The facts, branch, commit and pull request runners are `hivemind:synapse` on haiku (`synapseAgentType()`). The scan, validation and fix rounds stay `hivemind:drone` (`droneAgentType()`, renamed from `runnerAgentType`). The analysis-only facts step runs on synapse too.
- **The prompt.** (amended 2026-10-30, issue 480: the commit or push grant sentence the commit and pull request runners carried is removed.) A task line; `dataBlocksSentence()`; a `command` block holding the one command line `buildRunnerCommand` builds; and for the commit and pull request runners an `inputs_file` block `{path, content}`. The placeholders `{plugin-root}` and `{token}` are the words of `plugin/agents/synapse.md`. Synapse replaces `{plugin-root}` with the `${CLAUDE_PLUGIN_ROOT}` that Claude Code substitutes in agent content, and `{token}` with a token it makes. The engine cannot make the token: the workflow runtime throws on `Date.now()` and `Math.random()`, and a fixed token breaks the transient retry (SD-71), which sends the same prompt again to a file that already exists. Amended 2026-10-31 (issue 487): the engine now makes the token. It builds each inputs path whole from the pass's facts file stem and the call label, `{token}` is removed from the prompt words, and a retry gets its own prompt and path (see Amendment 2026-10-31: the engine names each inputs file (issue 487)).
- **The runner word check.** Before each runner call, the step checks every command word against the hook's value classes with `describeRunnerWordProblem` in `plugin/workflow-src/lib/facts.js`. A word outside its class is a terminal cause that names its flag and never its value, and no runner call is made. Without it, a word the hook refuses would reach synapse, be denied, and pause the run on a stop that no reply can fix. The standard-delivery runners and the analysis-only facts step both check.
- **The branch taxonomy.** SD-08 refuses a plan branch outside `^(feature|bugfix|hotfix|refactor|chore|docs|test|ci)/[a-z0-9]+(-[a-z0-9]+)*$`, the Branch Taxonomy and Branch Naming of `plugin/governance/workflow.md`. Like every plan problem, it pauses and plans again on the reply. Amended 2026-11-07: a plan problem is now asked again of the planner first, and a run that started on a branch outside the taxonomy stops before planning with the fix line (see Amendment 2026-11-07: a planner check slip goes back to the planner, not to the user).
- **Pull request attribution.** Under SD-45, a title, body or comment that holds a `forbiddenSubjectTexts()` string, in any case, is a terminal stop before any push.
- **Rows.** (amended 2026-10-30, issue 480: SD-43, updated here for the synapse prompts, is removed.) SD-12, SD-15, SD-18 and SD-42 are updated for the synapse prompts. SD-74 is added: the runner agent types, the prompt words, the word check, and that every command the engine builds is an exact form the hook allows for `hivemind:synapse`. A test runs each built command through the real hook, and another pins the prompt words in `plugin/agents/synapse.md`.

**Fixtures and checks.**

- `tests/policy/safety-synapse-gate.json`: an equal-mode set check on the hook's `add_gate_member` lines, which are the agent type `hivemind:synapse` and the five scripts. It also pins the claim sentence of the Synapse Runner Gate subsection and its consumers in `plugin/agents/synapse.md` and `plugin/hooks/hooks.json`.
- `tests/policy/safety-synapse-tools.json`: an equal-mode set check that the `tools:` list of `plugin/agents/synapse.md` is exactly Bash and Write, with Skill and Edit absent from its frontmatter.
- `tests/policy/safety-reviewer-fix-commits.json`: gains the `(Commit Authority)` consumer in `plugin/agents/synapse.md`. (amended 2026-10-30, issue 480: gains a synapse member and pins.)
- `tools/policy_check.sh`: synapse joins `AGENT_NAMES` and `REQUIRED_FILES`.

**Surface account.**

- Added: the synapse agent; the hook and `hooks.json`; one test suite and its `tools/validate.sh` wiring; two fixtures; the two engine checks and the runner word check; `synapseAgentType`, `buildRunnerCommand`, `describeRunnerWordProblem` and the `command` and `inputs_file` block builders; one security-policy subsection; row SD-74; these amendments.
- Removed: as listed in the triage.
- The net surface grows. That growth is the route (d) feature the user chose, not a remediation, so there is no Surface-Growth question beyond Q4.

**Recorded residuals.**

- **Cross-script use (Q2).** (amended 2026-10-30, issue 480: every synapse call holds the grant.) Root cause: the hook keys on the agent type and the exact form, not on the step. Synapse can run any of the five exact commands with no prompt, not only its own step's, so a runner that obeyed injected text could run another of the five with values that pass the hook's checks. Bounded impact (amended 2026-10-30, issue 480, local review findings 7bb98fa0, b19165c9 and 5f0964b4): the exposure is the whole surface of the five exact commands, run with any values that pass the hook's checks, on any synapse call. That surface is exactly what each script's header says the script changes and refuses, and this residual does not restate it. The headers are in `plugin/skills/molt/scripts/molt.sh`, `plugin/skills/open-plan-pr/scripts/open-plan-pr.sh` with the `plugin/skills/push-branch/scripts/push-branch.sh` it runs, `plugin/skills/create-working-branch/scripts/create-working-branch.sh`, `plugin/skills/bump-type/scripts/bump-type.sh` and `plugin/skills/gather-facts/scripts/gather-facts.sh`. The earlier bound, a refusal list said to hold for every script, was false. Cross-script use stays accepted (Q2, option A), and the hook stays the enforcing gate; when it cannot decide, the normal permission flow applies (recorded residual "A hook failure falls back to prompts"). Why the obvious fix was rejected: binding each runner to its script needs five agent types, or a hook that reads the agent's prompt from an undocumented transcript layout. Both add surface.
- **Renamed copies are not caught.** Root cause: the deny matches the five file names. A renamed or copied script, another interpreter or launcher that runs a script without naming its file, or any command that does not name the five, gets no decision from the hook. The normal flow applies: a prompt in manual mode, and the classifier in auto mode, which ran a planted copy in the spike. Bounded impact: the hook's allow never covers them, so this is the auto-mode exposure decision 6 already records, and no worse than before this change. Why the obvious fix was rejected: a list of interpreters or launchers is a deny-list that grows with each miss.
- **A hook failure falls back to prompts.** Root cause: when the hook cannot decide, it outputs nothing and never exits 2. That covers a missing `jq`, an empty `CLAUDE_PLUGIN_ROOT`, malformed input, a timeout, `disableAllHooks` or `allowManagedHooksOnly`, and a Windows host with no bash. Runner commands and Writes then go through the normal flow: a prompt in manual mode unless a settings rule covers the call, and the classifier in auto mode. Lookalike commands are not denied. Bounded impact: the hook itself fails toward a prompt, never toward an allow of its own. A settings allow rule that covers the call still applies, with none of the hook's checks; for synapse's inputs-file Write that is the seeded rules, recorded below (local review finding 793dbf65). Why the obvious fix was rejected: failing closed, with exit 2, would block every Bash call in every hivemind session whenever the hook breaks.
- **Made-up inputs-file tokens, extended to synapse (smoke-603 N4).** Root cause: synapse makes the token for its commit and pull request runs, because the engine cannot. Bounded impact: a reused token makes the Write fail, since synapse has no Read and Write refuses to overwrite a file the agent has not read. The step returns blocked, the run pauses, and the reply runs the step again with a new token. The failure is visible and recoverable, never a silent overwrite. Why the obvious fix was rejected: the workflow runtime has no clock or random source, and a fixed token breaks the retry. Amended 2026-10-31 (issue 487): closed on the script engine, because the engine names each inputs file (see Amendment 2026-10-31: the engine names each inputs file (issue 487)). The stated impact was also wrong: a blocked commit relay is terminal (SD-15), so the run ends, not pauses, and no reply runs the step again. Run wf_d31b893c-54e ended that way.
- **A plugin root inside the repository (inherited).** Root cause: with `--plugin-dir` or a marketplace added from a local path, as when this repository dogfoods itself, `CLAUDE_PLUGIN_ROOT` is the checkout. A branch edit to a runner script then runs with no prompt under the hook. The skill grants had the same exposure. Bounded impact: a marketplace install loads the plugin from the plugin cache, outside the repository, so this applies only to a session that loads the plugin from a checkout, such as work on hivemind itself. A second effect in this repository: with the plugin loaded from the checkout, every Bash call that names one of the five scripts must be the exact absolute form, or the hook denies it (ADR-0010, Amendment 2026-10-29, the live observation of 2026-10-30).
- **A same-user program racing the inputs-file Write is outside the threat model (local review finding 149210d3).** The finding, severity high, titled "PreToolUse symlink checks are vulnerable to a check/use race", said the hook checks `.hivemind` and the leaf for symlinks and then allows, and Claude Code does the Write afterward. A program that swaps the leaf or the `.hivemind` directory for a symlink in that gap can send the allowed Write outside the checkout, and the script's later containment check only refuses to read the escaped file. It recommended a trusted helper that creates the file exclusively, with no symlink following, under an already-open directory. Root cause: the hook is a PreToolUse check by path, and Claude Code opens the path again for the Write, so no check the hook makes is bound to the file the Write opens. Bounded impact: the race needs a program running as the same user in the checkout at the moment of the Write. Such a program can already write any file the user can, so the race gives it nothing it lacks. While the hook runs, a symlink that is already there, committed on the branch or checked out by git, cannot race: the hook refuses it at check time, at the leaf and at `.hivemind`. When the hook cannot decide, the seeded inputs-file rules approve the Write with no check; see the next residual (local review finding 793dbf65). Ground: the same threat model as the build's (local review finding 916ad92b above) and the brood leaf symlink-swap residual (ADR-0019, amendment on #168, point 3; ADR-0021 decision 10), where bash has no portable no-follow open either. The redesign was rejected because the Write tool is Claude Code's, and a helper that creates the file would add a new script and a second step to every commit and pull request runner. Decided 2026-10-30, user call: option A. Record it as outside the threat model and keep the hook's path check. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4).
- **A broken hook lets the seeded inputs-file rules approve synapse's Write with no symlink check (local review finding 793dbf65).** The finding, severity high, titled "Gate errors can bypass all Write-path security checks", said the hook outputs nothing and exits 0 when `jq` is missing, the hook input cannot be parsed, or another check before the decision fails, while the seed template's `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)` rules (decision 9, `plugin/skills/_shared/settings-merge.sh`) already approve Writes to those paths. So a broken hook lets synapse Write there with none of the hook's checks, and a symlink committed at the leaf or at `.hivemind` could send the Write outside the checkout. It recommended removing the seeded pre-approval and relying on the hook's own allow, or another decision for synapse's Write that fails closed without the hook's dependencies. Root cause: the hook adds its checks on top of the permission flow, and when it cannot decide it allows nothing, so any settings allow rule that covers the call applies unchecked. The two seeded inputs-file rules cover synapse's Write, so the claims that the hook "never fails toward an allow" and that a committed symlink "cannot race" held only while the hook runs. Both are narrowed above and in `plugin/governance/security-policy.md` (Synapse Runner Gate). Bounded impact: it needs both a broken hook and a symlink committed on the branch. Write refuses to overwrite an existing file the agent has not read, and the script's containment check still refuses to read the escaped file. It is the exposure main already has: there the runner Writes used the same seeded rules, and no check looked for a symlink. Removing the rules from the seed template would not withdraw them from settings already seeded, because the merge never removes an entry (decision 9). Ground: a broken hook together with a committed symlink is outside the threat model of this change, by user decision. Decided 2026-10-30, user call: option A. Record it as a residual, narrow the two claims so they hold only while the hook runs, and keep the seeded rules and the hook as they are. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4).

**Risks.**

- **Unverified: workflow agent types.** The docs do not say whether the overlord's `Agent(...)` tool list also limits the agent types a workflow can start. If it does, each synapse call returns a null result, an agent failure, and the run ends. Settled by the Q5 live smoke: the workflow started `hivemind:synapse` in default and in auto mode, so the `Agent(...)` list does not limit it.
- **Lookalike denials.** Reading the five script files through Bash, such as `git diff`, `grep`, `cat`, `sed`, `shellcheck` or `bash -n` on them, is denied for every agent. The deny reason gives the exact form and says to use Read.
- **The taxonomy check is code.** A run on a user branch whose name is outside the taxonomy now pauses at the plan check. Before, a haiku drone's judgment blocked it at the branch step.
- **Hook cost.** One hook process runs per Bash or Write call in every session where hivemind is enabled. It was not measured (U7).
- **A session started as `--agent hivemind:synapse`** gets the allow. That is the user's choice, and only the exact runner commands are allowed.

**Measured lengths.** Each length is the JavaScript string length of the built script, and each prose count is `countProseCharacters` in `tools/build_workflows.mjs`, both measured with node at commit 550d8b2.

| Script | On main at 72afb6b | At 550d8b2 | Prose at 550d8b2 | Prose budget |
|---|---|---|---|---|
| `standard-delivery.js` | 167,383 | 169,958 | 43,332 | 43,800, unchanged |
| `analysis-only.js` | 74,539 | 75,797 | 19,073 | 19,200, up from 19,000 |

`standard-delivery.js` stays 20,042 characters under the 190,000 budget of decision 18. The analysis-only facts step's word check lands after 550d8b2 and grows `analysis-only.js` again, and the build check holds it under its prose budget.

It updates these places in place, each with a dated note: decision 7, decision 11, the Deferred items row settled by PR5, and the recorded residual "Made-up inputs-file tokens (smoke-603 N4)".

The rest of ADR-0037 is unchanged.

### Local review finding 6bc3a379: the plugin script path is one double-quoted word (2026-10-30)

This section covers local review finding 6bc3a379 on issue 467. Claude Code pastes the plugin path into skill, agent and governance text as it is, and the engine's `buildRunnerCommand` wrote `bash {plugin-root}/skills/<s>/scripts/<s>.sh`, the script path as a bare shell word. When the plugin path holds a space, such as a home folder named `Jane Doe`, the shell splits the path in two and the runner fails. The hook allowed the bare form, so the engine form passed every test on a CI path with no space. The same bare path was in 17 skills and `plugin/agents/github-reviewer.md` and `plugin/governance/versioning.md`, which the reviewer did not list.

**First-finding triage, per ADR-0038.**

- **Introduced or inherited.** Both. Introduced on this branch: `buildRunnerCommand` and its test pins, and the hook accepting the bare path as an exact form. Inherited from main: the command lines and `Bash(...)` grants of 17 skills (the 5 runner skills among them), `plugin/agents/github-reviewer.md` and `plugin/governance/versioning.md` step 3. Both kinds are fixed in this pull request.
- **Root class.** Shell command text pastes the plugin path as an unquoted word. The owner is every place that writes such text: the engine's one command builder, and the hand-written command and grant lines in skills, agents and governance. A grant is written in the same form as its command, because Claude Code matches a Bash rule against the command text as written.
- **Removed instead of hardened.** The hook's second accepted form, the bare path, is removed. The hook keeps ONE exact form, `bash "<root>/skills/<s>/scripts/<s>.sh"`, and denies the bare form. The Synapse Runner Gate in `plugin/governance/security-policy.md` says the path is always one double-quoted word. This is done in this pull request, not left as a tail: the engine, the skills and the hook now agree, so a bare runner command is denied on every machine and not only on a path with a space.
- **Threat model.** A robustness failure inside the recorded scope: normal users whose home or config path has a space. It is not an attack.

**Zoom-out.** This is the second finding on the `{plugin-root}` surface. Commit e0018d2 (local review finding 5dd80225) limited where synapse replaces `{plugin-root}` to the `command` string and `inputs_file.path`. This finding is about how the replaced path lands in the command, so the repeat trips the zoom-out and the approach was questioned. One option takes the path out of command text: the hook would rewrite the command with `updatedInput` and escape the path. It fixes only the 5 runner scripts and leaves the skills as they are. It adds rewrite logic to a security gate, needs a live check that subagents honor `updatedInput`, and turns a hook failure from a prompt into a failed runner. It was considered and rejected (user decision, Q2). Quoting the path at every layer, with a positive lint, closes the class instead.

**The fix.**

- `plugin/workflow-src/lib/facts.js`: `buildRunnerCommand` returns `bash "{plugin-root}/skills/<skill>/scripts/<skill>.sh"`, then each word, one space apart. Its header comment and the one for `describeRunnerWordProblem` say the script path is the one double-quoted word and value words are never quoted. Both generated scripts follow (commit e5d56bd).
- The tests: the command pins in `facts.test.mjs`, `analysis-only.test.mjs` and `standard-delivery.test.mjs` carry the quoted path, and `runCommandBlock` runs the filled command with `bash -c` and no longer splits it on spaces. A new `facts.test.mjs` test runs the built gather-facts command under a plugin root whose folder name holds a space: it exits 0 through bash, the real hook allows it for `hivemind:synapse` and gives no decision for `hivemind:drone`, and the same command with the path unquoted is denied.
- 19 files (b65540e): the grant and the command line of each of the 17 skills, the 9 commands of `plugin/agents/github-reviewer.md`, and the command in `plugin/governance/versioning.md` write `bash "${CLAUDE_PLUGIN_ROOT}/skills/<s>/scripts/<s>.sh"`. The 7 pinned command patterns in `tests/policy/safety-git-identifier-out-of-band.json` and `tests/policy/safety-working-branch-no-track.json` match the new text.
- CHECK 17 in `tools/policy_check.sh`, with a detection canary: in every plugin `*.md` file, each `${CLAUDE_PLUGIN_ROOT}/<path>.sh` must sit directly in one of three forms: a path-only code span, a Markdown link target, or one double-quoted word. Anything else is a finding that names the file and line. The check is a positive allowlist, so the next skill cannot bring the bare form back and still pass on a CI path with no space. CHECK 6's path regex excludes the closing quote, so a quoted path still resolves. `CLAUDE.md` gains the editing rule, enforced by CHECK 17.
- The hook and its suite: one exact form, the quoted path; the bare form is denied; the deny reason prints the quoted form (`plugin/hooks/synapse-gate.sh`, `tools/test_synapse_gate.sh`).
- A live spike (claude 2.1.314) ran before the skills were quoted: quoted skill grants and a quoted settings allow rule matched a quoted command, with no prompt, in default and in auto mode, and a path with a space stayed intact. Results: `~/code/hivemind-workflow-spikes/results-467-quote.md`. Not tested there: lookalike forms against a quoted grant, grants in subagents and workflow agents, other Claude Code versions.

**Surface account.**

- Added: CHECK 17 with its canary; one engine test; one `CLAUDE.md` rule; this subsection and the changelog entries.
- Changed with no change in count: one engine string, the command and grant lines in 19 Markdown files, 7 policy pins, the engine test pins and one test helper, and the hook's accepted form.
- Removed: the hook's bare form, with its charset test and bare prefix; the bare rows of its suite became deny rows.
- Net: the surface grows by the lint and one test. The user chose it (Q3, option A), because without the lint the fix patches only the known files.

**Scope boundary.** Every known site of the root cause is fixed in this pull request, and nothing is deferred. The synapse placeholder limit of e0018d2 and the quoted path are separate layers: the first decides where `{plugin-root}` is replaced, the second what the replaced text looks like.

**Recorded residual: a plugin path holding a double quote, a dollar sign, a backtick or a control character.**

- **Root cause.** Claude Code pastes the plugin path into skill and agent text as it is, and no fixed shell quoting carries every byte. Inside double quotes `"`, `$` and the backtick are special; inside single quotes `'` is. So the double-quoted form cannot hold a path with those bytes, and text substitution cannot escape them.
- **Bounded impact.** The hook denies the five runner commands for every agent, so the hook never gives them an allow. The hook does not gate other plugin script commands, and bash reads those bytes in them: a `$(...)` or a backtick in the path runs its text when such a command runs. That is inside the trusted plugin path boundary; see "Local review finding bd7cc0ef" below. Update 2026-10-30: this bullet said before that other script commands fail in the shell and that nothing runs that was not asked for, which was not true for `$` and the backtick. It needs a home or config folder whose path holds one of those bytes, which is unusual.
- **Ground.** Unclosable with text substitution, and a user decision (Q2, option A, 2026-10-30). The rejected fix was the `updatedInput` rewrite described in the zoom-out.
- **Unverified: Windows backslash paths.** The hook turns `\` into `/` before it matches, so a command with backslashes is denied and fails closed. This was not run on Windows. Update 2026-10-30: the hook no longer rewrites the root, and a backslash in the root is now a residual byte with no exact form; see "Local review finding 27d328fd" below.

Links: https://github.com/brenpike/hivemind/issues/467, `~/code/hivemind-workflow-spikes/results-467-quote.md` (the quoted-grant spike), `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

### Local review finding 27d328fd: the hook uses the plugin root byte for byte (2026-10-30)

This section covers local review finding 27d328fd on issue 467. The hook rewrote `CLAUDE_PLUGIN_ROOT` before it trusted it: every `\` became `/` and trailing slashes were stripped. It then used the rewritten string for two things, the exact-form prefix it matches and the folder it sources `skills/_shared/allowlist.sh` from. On Linux and macOS a backslash is an ordinary filename byte, so a root `a\b` was rewritten to `a/b`. That pointed the match and the sourced code at a sibling folder, not the folder Claude Code named. The reviewer suggested that an `a\b` root stay allowed. This fix does not follow that suggestion (Q2).

**First-finding triage, per ADR-0038.** This is the third finding on the plugin root flow (5dd80225, 6bc3a379, 27d328fd), so the approach was questioned.

- **Introduced or inherited.** Introduced on this branch, by commit 620cccd, through the design line that turned backslashes into `/` and removed a trailing slash before matching.
- **Root class.** The hook rewrites its root input before it trusts it (`plugin-root-identity-rewritten-before-trust`). The owning layer is the hook's root read.
- **Removed instead of hardened.** The rewrite and the trailing-slash loop are deleted, and no check replaces them. The backslash joins the bytes that have no exact form. Inside double quotes bash reads only `$`, the backtick, `"`, `\` and newline specially, so with the backslash the byte set is complete under the bash grammar and cannot grow. This restores the original approved design, which named the backslash. The rewrite had made that rule dead code.
- **Threat model.** The attack needs a sibling folder `a/b` with chosen content, which takes a same-user write next to the plugin cache. A program that can do that gains nothing it lacks, as with finding 149210d3. The defect is still a correctness root cause: the hook's root differs from Claude Code's, so the engine's real command is denied. It is fixed by removal, not by hardening.

**Zoom-out.** The hook should learn the root as one string, taken unchanged from Claude Code. `hooks.json` launches the hook as `bash ${CLAUDE_PLUGIN_ROOT}/hooks/synapse-gate.sh`, and Claude Code substitutes the same value into `synapse.md`, so synapse writes it into the command. The env value asks for no more trust than running the hook already does. Each layer copies the root verbatim: the engine emits only the `{plugin-root}` placeholder, synapse pastes the value only into the command and the inputs path (e0018d2), the command quotes it as one word (e5d56bd, b65540e, 5ed4028), and the hook now reads it unchanged.

- **Env value, kept.** One source, no transform.
- **BASH_SOURCE, rejected.** It would be a second source for the root that can disagree with the first: the bootstrap form in `tools/test_script_bootstrap.sh` uses `pwd -P`, which resolves symlinks and then no longer equals the substituted text. That contract also fails closed with a blocker message, while the hook fails open. And the suite could no longer point the real hook at test roots.
- **Inlining the identifier check, rejected.** It would copy the shared check that all the scripts use (`allowlist.sh`, about 250 lines with its helpers), so the gate and the scripts could drift apart.
- A project `.claude/settings.json` that overrides the env var is outside the threat model. A trusted project can already define its own hooks, so the override gains nothing.

No normalization is needed. A backslash root is reachable only on native Windows, and even there the rewrite never produced an allow: synapse writes the raw `C:\...` root, and the rewritten `C:/...` prefix never matched it. Stripping a trailing slash guaranteed a mismatch whenever both values carried one.

**The fix.**

- `plugin/hooks/synapse-gate.sh`: `plugin_root` is `CLAUDE_PLUGIN_ROOT` byte for byte. The backslash rewrite and the trailing-slash loop are deleted. The absolute check accepts `/...`, or a drive letter and colon followed by `/` or `\`; anything else exits 0 with no output. `allowlist.sh` is still checked and sourced from `"$plugin_root/skills/_shared/allowlist.sh"`. The no-exact-form case adds the backslash. The header comments say the root is never rewritten.
- `tools/test_synapse_gate.sh` (Q1, approved by the user 2026-10-30): the rows that pinned the rewrite are deleted, which are `root:backslash-normalized`, `root:backslash-command` and `BACKSLASH_ROOT`. `root:trailing-slash` and `root:trailing-slashes` now allow synapse's quoted command whose path is the root text followed by `/skills/...`. New rows: `root:trailing-slash:rewritten` gives deny; `plug\root` joins the unsafe-root loop with deny for both the quoted and the bare form; two-tree rows with a real root `bs/a\b` and a sibling `bs/a/b` prove the sibling is neither matched nor sourced, one with a copy of `allowlist.sh` and one whose `allowlist.sh` is `exit 2`.
- `plugin/governance/security-policy.md` (Synapse Runner Gate): `<root>` is `CLAUDE_PLUGIN_ROOT` exactly as Claude Code sets it, and the residual byte list adds the backslash.

**Acceptance test.** What becomes impossible: any finding where the folder the hook matches, the folder it sources from, or the file bash runs differs from the folder Claude Code named. The key changes: the root is an opaque byte string that the hook never interprets, with no separator, slash, case or symlink handling. The quoted form exists only when bash's reading of the word equals its text, and that byte set comes from the grammar, not from findings. With no transform left, nothing can map one folder to another. This is removal, not one more conjunct.

**Surface account.**

- Removed: the rewrite and the trailing-slash loop; `BACKSLASH_ROOT` and 2 test rows.
- Changed: the absolute-root pattern, the no-exact-form byte set, 2 test rows, comments, 2 policy sentences.
- Added: 5 test rows, this subsection and 1 changelog line.
- Net: less mechanism, about 3 more regression rows.

**Scope boundary.** Every site is fixed and nothing is deferred. The residual below is the only write beyond the fix.

**Recorded residual extension: a plugin path holding a backslash (user decision Q2, option A, 2026-10-30).**

- **Root cause.** The quoted form needs a root with none of the bytes bash reads specially inside double quotes, and the backslash is one of them. A backslash root has no exact form.
- **Bounded impact.** On Linux or macOS it needs a plugin path that holds a backslash, which is very rare. The hook then denies the runner commands for every agent and never allows them. Other plugin script commands are not gated, and bash reads the path in them as it is; that is inside the trusted plugin path boundary of "Local review finding bd7cc0ef" below. Windows behavior is unchanged: the gate stays on and runner commands are denied, as recorded above. It was never run on Windows.
- **Ground.** User decision Q2, option A. The rejected option B allowed an `a\b` root when bash reads the path unchanged. It would also have opened no-prompt runner commands on Windows backslash paths, which have never been run.
- **Residuals not touched.** 149210d3 and 793dbf65 are unaffected.

Links: https://github.com/brenpike/hivemind/issues/467, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

### Local review finding bd7cc0ef: the plugin path is trusted input (2026-10-30)

This section records a user decision on local review finding bd7cc0ef on issue 467, severity high, titled "Quoted plugin roots still permit command substitution outside the runner gate". The finding said Claude Code pastes the plugin path into commands such as `bash "${CLAUDE_PLUGIN_ROOT}/..."` as it is, and double quotes do not make `$`, the backtick or a command substitution inert. So a plugin path holding `$(...)` runs that text when bash reads a plugin script command. The hook denies this for the five runner commands only, not for the other quoted script commands in `plugin/agents/github-reviewer.md`, `plugin/governance/versioning.md` and the skills. It also said the claims that such commands fail in the shell and that nothing runs that was not asked for were false. It recommended an argv launch or one trusted launcher that takes the root and the script as data.

- **Introduced or inherited.** The exposure is inherited: main writes `bash ${CLAUDE_PLUGIN_ROOT}/...` unquoted, and bash expands `$(...)` and backticks in that word the same way. The false claims were introduced on this branch, in the residual of finding 6bc3a379 above, its extension for finding 27d328fd, and `plugin/governance/security-policy.md` (Synapse Runner Gate).
- **Root cause.** Claude Code pastes the plugin path into skill, agent and governance command text as it is, so the path is shell source in every plugin script command.
- **Threat model.** The plugin path is trusted input. Whoever names the plugin folder can already run code as the user: the user names the home folder, the user's config or environment names the config folder, and the plugin's own marketplace, plugin and version names come from the same publisher whose hooks and scripts already run. A path holding `$(...)` gives none of them anything they lack.
- **Bounded impact.** The hook denies the five runner commands under such a path for every agent, so the hook never allows them. Other plugin script commands may run the text the path holds, inside the trusted path boundary. Main has the same exposure.
- **Corrected claims.** The "Bounded impact" bullet of the 6bc3a379 residual, the 27d328fd extension and the Synapse Runner Gate residual now say what is true: the five runner commands are denied by the hook, and other plugin script commands may run such text, which is inside the trusted path boundary.
- **Why the recommended fix was rejected.** An argv launch or one trusted launcher would rebuild how every plugin script is launched, across the engine, the skills, the agents and the grants, to guard against an input whose author can already run code.
- **Ground.** Outside the threat model: the plugin path is trusted input. Decided 2026-10-30, user call: option A. Keep pasting the plugin path into commands, record the trusted path, and correct the docs. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings" (ADR-0038 decision 4).

Links: https://github.com/brenpike/hivemind/issues/467, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

Links: https://github.com/brenpike/hivemind/issues/467, `~/code/hivemind-workflow-spikes/results-467.md` (the spike), `docs/adr/0010-permission-allowlist-posture.md` (Amendment 2026-10-29), `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-30: the pull request title is a plan field (issue 469)

This amendment covers https://github.com/brenpike/hivemind/issues/469. Two brood strains in a consumer repository set a pull request title in their strain text, and both pull requests ignored it. Main there now carries these squash titles, which cannot be fixed without rewriting main:

- `feat: Issue #166 is slice 2 of epic #162 (PRD N7, S9 to S11) (#177)`
- `feat: Strain tank-layout of brood-6c0bad3e (issue #148; PRD C7, X5, new (#178)`

The second one names the brood, an internal detail, and is cut inside a parenthesis.

**The user's decisions.**

- **Q1, title length: option A.** Decided by the autonomy table during the run and shown to the user. The code cap goes from 72 to 256 code points, so a title the request sets stays whole. A title the planner writes stays within 72 code points by the field rule.
- **Q2, type source: option A.** Decided by the autonomy table during the run and shown to the user. The workflow writes the type from the plan's classification and breaking judgment, the same source as the commits and the branch. The `title` field holds only the text after the type, and the plan check refuses a title that starts with a commit type, in any letter case, so a title never carries two types.
- **Light path.** The run's commit step was blocked by the synapse agent refusing the commit grant, so the user chose (2026-10-30, answer A) to finish #469 on the light path. That refusal is a separate bug, fixed next. (amended 2026-10-30, issue 480: fixed by issue 480.)

**First-finding triage, per ADR-0038.**

First finding: the pull request title ignores a title the request sets, and is built from the planner's description of the work.

- **Introduced or inherited.** Inherited from the PR8 fix for F3 (see PR8 live smoke), which took the title from the summary's first sentence. It is fixed at its source in this pull request.
- **Root class.** A description field used as the title source. `buildPullRequestTitle` (SD-44) built the title from the commit type plus the first sentence of `plan.summary`. The summary describes the work for the pull request body, so a title the request or strain text sets never reached the title, the planner's wording ("Strain tank-layout of brood-...") became the title, and `cutTitleText` cut at a word with no bracket check.
- **Removed instead of hardened.** `readFirstSentence`, and the summary as the title source. No prompt rule about how to word the summary was added. The title has one source: the required plan `title` field.
- **The new rule.** The planner copies a title the request sets word for word, without its type. Otherwise it writes a short title of its own that names no brood id, strain id or strain name unless the request asks. `cutTitleText` never ends inside an open `(`, `[` or `{`. A title wholly inside a bracket over the cap drops its unclosed opener instead of cutting to nothing. A blank title already fails the schema.
- **Surface account.** Added: the `title` field in `plugin/references/plan-schema.json` and one plan check clause that refuses a title starting with a commit type. Removed: `readFirstSentence`. Changed: the code cap in `maxTitleLength()` goes from 72 to 256 code points, and 72 stays as the field rule for titles the planner writes.
- **Rows.** SD-44 (the title source, the cap and the bracket rule) and SD-08 (the plan check clause) are updated.

**Recorded residuals.**

- **Planner adherence.** Root cause: the brood and strain id rule, and matching the classification to the type of a title the request sets, are planner rules. Bounded impact: code has no ground truth for either, since the child session holds no brood ids, so a planner miss shows only in the title text. The type still comes from the classification, so a title never carries two types.
- **Request title types outside the classifications.** Root cause: the type comes from the eight classifications. Bounded impact: a request title whose type is outside them (`perf:`, `build:`) or that carries a scope (`fix(ui):`) cannot be reproduced exactly; the text after the type is kept and the type is the classification's. Amended 2026-11-07: a title that starts with the plan's own matching type is cleaned in code, not refused (see Amendment 2026-11-07: a planner check slip goes back to the planner, not to the user).
- **Titles over 256 code points are cut.** Bounded impact: only a request title longer than 256 code points is cut, at a word and never inside an open bracket.
- **`hivemind:spawn-brood` is unchanged.** A strain description is the child's request, so the plan `title` field covers a title it sets. No brood-specific title path is added (ADR-0007).

**Local review finding.** A title over the cut room made only of opening brackets, with or without trimmed punctuation, or only of characters the cleaner strips, built a type-only title such as `feat:`. Fixed at the plan check: `buildTitleText(plan)` in `pr.js` is the one source of the text after the type, and `describePlanProblem` refuses a plan whose text is empty with a fixed message that names no title text (SD-08, SD-44).

Links: https://github.com/brenpike/hivemind/issues/469, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-30: synapse holds a standing commit and push grant (issue 480)

This amendment covers https://github.com/brenpike/hivemind/issues/480. Run wf_20505fbb-879 (#469, 7.5.0) stopped at its first commit. Synapse returned this (quoted as data): "Blocked, nothing run. The commit grant is not from the user. The user request is only \"Merged\". The commit authority text sits in the computed task, which the harness says carries no user authority."

**The user's decision (2026-10-30, answer A).**

- Synapse gets a standing commit and push grant. It is limited to the exact runner commands the hook allows. The hook stays the only gate, which means the only enforcing check, not a guarantee when the hook does not run or cannot decide: then the normal permission flow applies (recorded residual "A hook failure falls back to prompts").
- The user also approved, with the same answer, deleting the SD-43 test and rewriting the SD-15, SD-34 and SD-42 assertions.

**First-finding triage, per ADR-0038.**

First finding: the synapse agent refused a commit because the grant sat in the prompt text.

- **Introduced or inherited.** Introduced by issue 467 (7.5.0).
- **Root class.** Commit and push authority carried as prompt text and judged by the agent.
- **Removed instead of hardened.** Synapse leaves the delegated-implementer class. The per-prompt grant check in `plugin/agents/synapse.md` is removed. The engine functions `commitGrantSentence` and `pushGrantSentence` are removed. SD-43 is removed.

**Surface account.**

- Removed: 2 engine functions, 1 contract row and its test, 1 agent clause, 1 grantee.
- Added: 1 grant line, 1 fixture set member, 3 fixture pins, 1 SD-74 test.
- The runtime surface shrinks.

**Rows.** SD-15, SD-42 and SD-74 are updated. SD-43 is removed.

**Fixtures.** `tests/policy/safety-reviewer-fix-commits.json` gains the synapse member and its pins. `tests/policy/safety-synapse-gate.json` gains a `plugin/governance/safety-rails.md` consumer.

**Recorded residuals.**

- **Cross-script use is widened.** Root cause: no prompt narrows the grant, so every synapse call holds it. What reaches synapse: the prompt the engine builds carries no request text (SD-18), but the harness relays the user's message to every agent a workflow run starts, a resume reply included (the request relay limit of the issue 463 amendment, and decision 24), and the commit and pull request inputs_file blocks carry text derived from the plan, such as the commit subject and the pull request title and body. A runner that obeyed text from any of these could run any of the five exact commands the hook allows, molt and open-plan-pr included, on any synapse call, with values it chose inside their classes and an inputs file it wrote. Exposure: the whole surface of the five exact commands, run with any values that pass the hook's checks, on any synapse call. That surface is exactly what each script's header says the script changes and refuses, and this residual does not restate it. The headers are those the Q2 residual of the issue 467 amendment lists.

  Each trunk refusal compares the current branch with the trunk or base name the call passes, and the hook checks only that name's class. A call that passes another name gets no trunk refusal from the scripts or the hook, so when the hook allows the call, server-side branch protection is the remaining bound on a commit or push to trunk through these commands, as for the raw push of decision 6. Issue 480 widens only the molt and open-plan-pr commands to every synapse call: the other three need no commit or push grant, so their exposure, gather-facts' included, was already present since issue 467. Cross-script use is accepted, by the Q2 residual of the issue 467 amendment and the user's answer A on issue 480. The hook is the enforcing gate; when it cannot decide, the normal permission flow applies (recorded residual "A hook failure falls back to prompts"). Why binding each call to its step was rejected: it needs five agent types or a hook that reads the prompt, which adds surface, the same surface the Q2 residual rejected.

  User decision 2026-10-30 (answer A): recorded as a known residual of this change and fixed next in https://github.com/brenpike/hivemind/issues/482, where the committing and pushing runner scripts derive trunk from the remote's default branch instead of the name the caller passes. Server-side bound at that time: the main-ruleset blocks deletion and non-fast-forward pushes and requires a pull request, but a RepositoryRole bypass exists and agents run as the repo owner. (amended 2026-10-30, issue 482: this residual is closed. Each committing and pushing runner script now also refuses the default branch of every remote `git remote` lists, whatever name the call passes, so the trunk-name gap this paragraph and the one above describe is the state before issue 482. What is left is only the residuals the issue 482 amendment records.)
- **Haiku adherence.** Root cause: the harness label "no user authority" still reaches the agent. Bounded impact: the new wording lowers the misfire risk and does not remove it.

**Local review findings 7bb98fa0, b19165c9, 5f0964b4 and c9a450ec.** The first two found that the cross-script residuals were bounded by a refusal list the runner scripts were said to share, and the list was false for `gather-facts.sh`. The first fix replaced the list with one clause per script. 5f0964b4 found those clauses narrower than the script headers. The fix removed the restatement: the cross-script residuals here, in the Q2 residual of the issue 467 amendment and in `plugin/governance/security-policy.md` (Synapse Runner Gate) cite each runner script's header as the only source of its surface. This is closed by construction: no copy is left to drift. c9a450ec found the synapse grant line, the silence paragraph and the gate's grant sentence calling the gate the grant's only bound, while the gate says the hook fails open; the fix states the bound once, in `plugin/governance/security-policy.md` (Synapse Runner Gate), and the others cite it.

**Local review finding 10328811.** The finding: the synapse grant line said the grant is available whenever a workflow script starts synapse, and the gate said only workflow scripts start it, but nothing enforces where synapse is started. Root cause: the prose claimed an origin the hook does not check. The hook keys only on the agent type and the exact command. Bounded impact: only the main session starts agents (ADR-0005), and the main session already holds the commit and push grant for the same scripts, so a synapse started some other way gains no new kind of git write. User decision 2026-10-30 (answer A): the grant line drops the origin condition, and `plugin/governance/security-policy.md` (Synapse Runner Gate) records "Who starts synapse" as a gap the gate does not guard. No hook check is added. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "Recorded Decisions and Repeat Findings" (ADR-0038 decision 4).

**Landing.** This landed on the light path. The first engine run after merge is the live check: an engine run must commit through synapse with no user grant in the session.

**Prose budget.** The standard-delivery prose measured 43203 against a budget of 43800. The budget is unchanged.

Links: https://github.com/brenpike/hivemind/issues/480, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-30: the runner scripts refuse the remote's default branch (issue 482)

This amendment covers https://github.com/brenpike/hivemind/issues/482. It fixes the trunk-name residual of the issue 480 amendment.

**Root cause.** The trunk name is chosen by the caller. `molt.sh`, `push-branch.sh` (which `open-plan-pr.sh` runs) and `create-working-branch.sh` took trunk from the `--trunk` or `--base` value the call passes. The hook checks only that the value is a valid name. So a call that passed some other name got no trunk refusal.

**The change.**

- `plugin/skills/_shared/git-refusals.sh` gains one function, `hivemind_branch_is_remote_default`. For each remote `git remote` lists, it reads the local `refs/remotes/<remote>/HEAD` symbolic ref. The branch that ref names is that remote's default branch. A remote name that holds `/` is used whole. A dangling HEAD ref still counts.
- Each of the three scripts calls it in a new refusal, `refuse_remote_default_branch`. `molt.sh` and `push-branch.sh` check the current branch. `create-working-branch.sh` checks the target branch, so a run that starts on trunk still moves off it.
- Each refusal reuses its script's existing blocker texts for a default branch, an unreadable remote HEAD and a failed compare. A listed remote with no default branch record (its HEAD ref is absent or not symbolic) is code 4 of the function. All three scripts map it to one new blocker: `a remote has no default branch record: run git remote set-head <remote> --auto`. The blocker names no remote. No engine routing, SKILL.md text or hook changes.
- The existing trunk-name refusals stay. A call that names trunk is still refused by them.

**Q1, the source of the default branch.** The default branch is read from each remote's local HEAD ref. The autonomy table first took option A during the run (decision D1, the recommended answer): a remote with no such ref passed. User decision 2026-10-30 (option B) supersedes D1: a listed remote with no default branch record is refused, and the blocker tells the user to run `git remote set-head <remote> --auto`. `git clone` writes the record, so a cloned checkout passes with no extra step. With no listed remote at all, nothing is refused.

**Surface account.**

- Added: 1 shared function, 3 refusal calls, 1 blocker text shared by the three scripts, and the fixture pins.
- Removed: the trunk-name residual of the issue 480 amendment.
- No hook, engine or `tools/validate.sh` change. `git-refusals.sh` already routes to every affected suite.

**Fixtures.** `tests/policy/safety-no-trunk-commit.json` gains, for each script, one pin on the new refusal, its code-4 arm included, and one on its call site. The pinned `refuse_trunk_branch` span in `molt.sh` and the spans in `tests/policy/safety-working-branch-no-track.json` are unchanged. The pins do not prove what the shared function computes. The script suites assert that: `tools/test_molt.sh`, `tools/test_push_branch.sh`, `tools/test_open_plan_pr.sh` and `tools/test_create_working_branch.sh`.

**Recorded residuals.** Each bullet states what is not covered, its bounded impact and its ground, per `plugin/governance/remediation-doctrine.md` "Recorded Residual". What each script checks is in its header: `plugin/skills/molt/scripts/molt.sh`, `plugin/skills/push-branch/scripts/push-branch.sh`, `plugin/skills/create-working-branch/scripts/create-working-branch.sh`, and `hivemind_branch_is_remote_default` and R1 in `plugin/skills/_shared/git-refusals.sh`.

Gaps. These two bullets let a remote's default branch through. Each states its own ground. They share one bound. The name-based trunk refusals still stop a call that passes the real trunk name. Only a call that passes another name reaches a gap. A commit made there stays on the local trunk until a push. A push to a server then meets that server's branch protection. In this repository that is the main ruleset: it blocks deletion and non-fast-forward pushes and requires a pull request. The exception is the one the issue 480 amendment records: a RepositoryRole bypass exists, and agents run as the repo owner. A consumer repository with no branch protection has no server bound.

- **A push remote that `git remote` does not list.** Not covered: that remote's default branch, because its HEAD ref is not read. Such a remote can only be a local path, because every URL form fails the identifier gate (see the `push-branch.sh` header). Bounded impact: the name-based trunk refusals still apply, and the push lands in a local repository, not on a server. Ground: outside the threat model. The refusal guards a write to trunk on a server, and this push reaches no server. The local repository is trusted state under `plugin/governance/security-policy.md` (Shell Identifier Discipline).
- **A stale local HEAD ref.** Not covered: a remote's new default branch after the remote renames its default. The local ref names the old default until `git remote set-head <remote> --auto` sets it again. The old name is still refused. Bounded impact: the shared bound above. Ground: outside the threat model. Local refs are trusted state under `plugin/governance/security-policy.md` (Shell Identifier Discipline), and the user decision (option B, 2026-10-30) keeps the local HEAD ref as the source.

Over-refusals. These three bullets refuse a branch that may be a valid working branch. All three fail safe: each one only refuses, and none lets a branch through. The ground of each is outside the threat model: that model is a write to trunk, and a refusal writes nothing.

- **Case variants of a default branch.** `Main` is refused when a listed remote's default is `main`. Bounded impact: a refusal only, and only on a case-sensitive file system, where the two are distinct branches. Ground: outside the threat model, as recorded in residual R1 in `git-refusals.sh`, which the new function shares.
- **A fork's default branch.** The default branch of every listed remote is refused, a fork parent's included. Bounded impact: a refusal only, of a branch with that default's name. Ground: outside the threat model. The user decision (option B, 2026-10-30) reads every listed remote.
- **A trunk that is not the remote default.** A consumer whose trunk is not the remote default, such as gitflow `develop` with `main` as the default, can no longer deliver on `main`. Bounded impact: a refusal only. Ground: outside the threat model, under the user decision (option B, 2026-10-30).

A listed remote with no default branch record is no longer a residual. Under the user decision (option B, 2026-10-30) it is refused. The cost is one refusal on a checkout whose remote has no HEAD ref, such as one made with `git init` and `git remote add`. The blocker names the remedy.

Unchanged by this amendment.

- **The raw push of decision 6.** Not covered: a drone's raw `git push`, which runs no script. Bounded impact: server-side branch protection only, with the RepositoryRole bypass exception above. Ground: decision 6 and its recorded residual "Raw push to trunk (decision 6)".

**Local review finding d5a5ff74.** Its main claim: a missing, non-symbolic or stale remote HEAD ref passes, so that default branch is not refused. The user decision (option B, 2026-10-30) fixes the main claim for a missing or non-symbolic ref. Such a remote is now refused, so the gap is closed by construction. The stale-ref part stays a recorded residual, with its ground above. Its write-up gap was also valid: the residual bullets lacked a bounded impact and a ground, and "All of these fail safe" read as covering every bullet. That gap is fixed here. The fix applied the "Recorded Residual" template to every bullet in one pass, not one bullet at a time.

**Amendment 2026-11-27 (issue 698).** This amends Q1 (option B, 2026-10-30) of this section. The local `refs/remotes/<remote>/HEAD` record stays the first source. When it is absent or not symbolic, `hivemind_branch_is_remote_default` now runs one `GIT_TERMINAL_PROMPT=0 git ls-remote --symref -- <remote> HEAD` through the internal helper `hivemind__read_remote_default_end`. The default branch that read names is compared the same way as the local record: ASCII case folded, against the same branch refs. Code 4 now means the local record is missing and the remote read does not clear the branch. Which replies clear it, and which parties the read trusts, are stated only in the `hivemind_branch_is_remote_default` API in `plugin/skills/_shared/git-refusals.sh`. The blocker text, `a remote has no default branch record: run git remote set-head <remote> --auto`, is unchanged. So a clone of an initially empty repository, or a `git init` plus `git remote add` checkout, whose remote is reachable and has a default branch now works without `git remote set-head`: the default branch is refused and another branch passes. This replaces the cost the paragraph "A listed remote with no default branch record is no longer a residual" states, and the Q1 rule that such a remote is refused. It is refused now only when the remote read does not clear the branch.

Residuals of the remote read. Each fails safe or is bounded by the ground below.

- **Latency or a hang.** Not covered: network latency, or a hang on an unreachable host. Bounded impact: a slow or stuck runner call, no write. Ground: outside the threat model, which is a write to trunk. Each runner makes this refusal before any change, so a slow or stuck read only delays the run. The network is a party the read trusts, per the `hivemind_branch_is_remote_default` API in `plugin/skills/_shared/git-refusals.sh`.
- **Prompts outside `GIT_TERMINAL_PROMPT`.** Not covered: an ssh host-key or passphrase prompt. Bounded impact: with no tty the read fails and gives 4, a refusal. Ground: a refusal writes nothing.
- **A remote HEAD that names no branch.** An unborn, dangling or detached remote HEAD prints no `ref: refs/heads/<name>` line, so the read gives 4. Bounded impact: a refusal only, failing safe. Ground: a refusal writes nothing.
- **The remote's answer is untrusted text.** It is held in a variable and only compared, never printed, never passed to a git command and never written to a ref or config. Bounded impact: a dishonest remote can name another branch as its default. That refuses the branch it names and clears its real default, so a call that passes a name other than trunk may commit, create or push that real default. The name-based trunk refusals still stop a call that passes the real trunk name, and a push then meets the server bound the Gaps paragraph above states. Ground: the remote is the authority for its own default. The local record the first source reads is written from that same remote, by `git clone` or `git remote set-head <remote> --auto`, and the push goes to that remote. Which parties the read trusts is stated only in the TRUST paragraph of the `hivemind_branch_is_remote_default` API in `plugin/skills/_shared/git-refusals.sh`.

Tests: `tools/test_create_working_branch.sh`, `tools/test_push_branch.sh` and `tools/test_molt.sh` each gain the empty-clone case (the default branch is refused, another branch passes, no ref or config is written), plus a fallback case that reads the remote when the local record is absent or not symbolic, and a code-4 case for a failed read or a read that names no branch. `tools/test_push_branch.sh` also gains the ambiguous-reply case `test_remote_default_ambiguous_reply` (local review finding 79571b7f, fix 0b442e20).

**Local review finding e726b9f4.** Root cause: the code-4 rule was copied at caller sites, and those copies drifted when fix 0b442e20 changed the rule in the library. Fix: the runner script headers and refusal comments, `plugin/governance/security-policy.md` (Synapse Runner Gate), this note and the 14.9.4 changelog entry cite the `hivemind_branch_is_remote_default` API instead of restating the rule. This is closed by construction: no copy is left to drift, as with finding 5f0964b4. Rejected alternative: restating the exactly-one-line rule at each site only completes the known set. Surface account: prose removed, no code, check or test change.

**Local review finding 1ef7eb4e.** Its claim: a remote whose real default is `main` can name another branch, so `main` passes, and the residual "The remote's answer is untrusted text" said a hostile remote could at worst refuse a branch. Decision 2026-11-27 (option A), taken by the run under `plugin/governance/decision-autonomy.md` (Review Calls) as a reversible, non-architectural call the overlord agreed with: the remote is the authority for its own default, and that residual now states the trunk-write case with its bound and ground. Rejected alternative: refusing whenever the local record is missing, which would bring back the issue 482 cost this note removes. No code, check or test change. A later finding that contests this trust in the remote's reply is a repeat of this decision.

**Local review finding fc255af9.** Its claim: `git ls-remote` runs the transport that git config selects (such as a remote helper or `core.sshCommand`), which can run commands and change local files, so the unqualified claims that the read writes no ref and no config, or writes nothing, were false; the finding asked to constrain the transport and add tests. Root cause: no single place stated what the remote read trusts. Each site wrote its own effect claims, such as "writes no ref and no config", "read-only" and "writes nothing", and each review round found a new party: the reply's shape (finding 79571b7f), the reply's honesty (finding 1ef7eb4e), the network (finding 0cb17950) and the transport that git config selects (this finding). Fix: the TRUST paragraph of the `hivemind_branch_is_remote_default` API in `plugin/skills/_shared/git-refusals.sh` defines the read's trust as what a fetch from or push to that remote already trusts. The library header and the helper, this section, `plugin/governance/security-policy.md` (Synapse Runner Gate), the `tools/test_create_working_branch.sh` header and the 14.9.4 changelog entry cite it instead of stating their own effect claims. Rejected alternatives: transport hardening, because git config is trusted state under `plugin/governance/security-policy.md` (Shell Identifier Discipline) and hardening would break authentication to private remotes; and the ask to add tests, because such a test would test git itself or assert the overclaim. This is closed by construction: trust is defined by equivalence to an operation already on record, in one statement, with no copy left to drift. Surface account: prose only, no code, check or test change. User decision 2026-11-27 (option A) accepted this plan. A later finding that the read trusts the remote, the network or what git config selects is a repeat of this note.

**Local review findings 1752a039 and f1fa9f7b.** Their claims: the `plugin/skills/_shared/git-refusals.sh` header still calls its checks read-only, and the residuals of this section still say a hang is no write and only delays the run, that a refusal writes nothing, and that the tests write no ref or config, while the TRUST paragraph lets the transport or its helpers run commands and change files. Both are rejected as wording only, by user decision 2026-11-27 (option B, stop and ship). Ground: review rounds on this prose have reached diminishing returns since the one behavior fix, 0b442e20. Those sentences describe the runner's own writes before a refusal. Side effects of the transport that git config selects are covered by the TRUST paragraph of the `hivemind_branch_is_remote_default` API in `plugin/skills/_shared/git-refusals.sh`. Bounded impact: wording only, no behavior. No code, check, test or other prose change. A later finding that an effect claim at any site omits transport or helper side effects is a repeat of this decision.

Links: https://github.com/brenpike/hivemind/issues/482, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-30: a relay is read for its routing lines only (issue 447)

This amendment covers https://github.com/brenpike/hivemind/issues/447 and its comment https://github.com/brenpike/hivemind/issues/447#issuecomment-6458911202. On the #445 run (2026-10-24), `open-plan-pr.sh` pushed the branch, opened PR #446 and exited 0, but the run stopped blocked with "The pull request step returned malformed routing lines". GitHub's `remote:` hint for a new branch sat ahead of the routing lines in the relay. The run never returned `pr`, so the post-PR watch never started. The comment adds the same class at the bump step of run wf_398dc0ff-c29 (#464, installed 7.2.1): the bump runner relayed correct routing lines, then added a line of its own prose, and the run ended blocked before validation.

**First-finding triage, per ADR-0038.**

First finding: a relay that holds lines the script did not print on stdout stops a run whose script succeeded.

- **Introduced or inherited.** Inherited from main. Both owning layers were on main before this branch.
- **Root class.** Two layers own it.
  - The parser, `parseRoutingLines` in `plugin/workflow-src/lib/routing.js`. It rejected every line that was not a spec line, with the codes `unknown` (a key not in the spec), `malformed` (a blank or off-grammar line) and `duplicate` (a repeated key). But a relay is an agent's copy of what its Bash call showed. Lines the script never printed on stdout are to be expected there: the stderr of a command the script ran, agent notes, code fences, blank lines and repeats.
  - The pull request script, `plugin/skills/open-plan-pr/scripts/open-plan-pr.sh`. It wrote the stderr of `push-branch.sh` (git push output, GitHub's `remote:` hints included) and of `gh pr create` and `gh pr comment` to its own stderr, even on exit 0. `RELAY_SCHEMA` allows no stderr on a ran relay, so that text had no valid home. In the relay's stdout it gave malformed routing lines, as in the #445 run. In a stderr field it gave an unusable result.
- **Removed instead of hardened.** The line rejections and the success-path stderr are removed. No prompt rule about how to copy a relay was added.

**Why the issue's first fix was already in place.** The issue proposed sending the push output to stderr, so that stdout carries only routing lines. It already went there. `push-branch.sh` passes git's stderr through to its own stderr, and `open-plan-pr.sh` parses the stdout of `push-branch.sh` strictly, so it would have blocked on a `remote:` line there. The hint lines reached the runner through the stderr of `open-plan-pr.sh`, and the runner put them in its stdout relay. Moving the push output to stderr again would change nothing.

**Leak recheck of each runner step.** Each relay was checked for the two sources of extra lines: script stderr on exit 0, and lines the agent adds.

- Facts (`gather-facts.sh`), branch (`create-working-branch.sh`), and commit and head check (`molt.sh`): no stderr on exit 0. These relays are exposed only to lines the agent adds.
- Pull request (`open-plan-pr.sh`): exposed to both, script stderr and lines the agent adds.
- Version check: the bump step is gone since #477 (issue 457), and its relay moved into the validate drone's version check. `bump-type.sh` writes nothing to stderr, but the drone can add prose after the routing lines, as in the #464 case.
- analysis-only's facts runner: it copies four named fields and parses no lines, so it is not exposed.

**The change.**

- The parser reads only the first line of each spec key, at its level, and ignores every other line: blank lines, prose, code fences, lines whose key is not in the spec, indented lines with no open block, and every later line of a key already read. A repeated block key opens no block. A block opens at the first line of its block key and closes only at the next top-level routing line that is read, so a line that is not read changes nothing: a run gives the same result with or without it. A missing required key, or a first line off its pattern, a CR in it included, still pauses as malformed routing lines.
- `open-plan-pr.sh` relays child stderr only when it blocks. One helper, `relay_child_stderr`, writes the kept stderr of `push-branch.sh`, `gh pr comment` and `gh pr create`, in call order, before the `blocker:` line. On exit 0 the script's stderr is empty.
- The version moves to 7.5.4.

**Removed surfaces and what replaces them.**

- Removed: the `unknown` and `duplicate` problem codes. `routingProblems()` now returns `missing` and `malformed` only.
- Removed: the line rejections. A blank line, a line with leading whitespace outside a block, an off-grammar line, a repeated key, and a CR in a line that is not read no longer stop the run.
- Removed: the block close at a line that is not read. A blank line, prose, a code fence or a line whose key is not in the spec inside the `counts` block no longer closes it, so the block's later lines are still read.
- Removed: the success-path stderr of `open-plan-pr.sh`, its three relays of child stderr that ran whatever the exit code.
- Replaced by: the first-line rule above, and contract row SD-75 with its test in `tests/workflow-scripts/standard-delivery.test.mjs`. SD-75 pins that the stdout of every runner relay (facts, branch, commit and head check, and pull request) and of the validation version relay is read through `readRelayedLines` with `parseRoutingLines`, and that the parser reads only the first line of each spec key, at its level. A block opens at the first line of its block key and closes only at the next top-level routing line read, so a line that is not read changes nothing. A missing required key, or a first line off its pattern, still pauses as malformed routing lines. What an added line can still do is recorded in the residual "A first spec-key line an agent adds". Its tests replay the #445 and #464 shapes, and an SD-75 test puts a blank line inside the version relay's `counts` block and expects the run to go on. `tests/workflow-scripts/routing.test.mjs` covers the parser, with a property test that a line the parser does not read, put anywhere in a relay, leaves the result unchanged, and `tools/test_open_plan_pr.sh` asserts empty stderr on every success case.

**The user's decision in this run.** Q1, how the relay is read: option A, answered by the user. The parser reads only the first line of each known routing key and ignores all other lines. The tests that expected an extra line to stop the run are rewritten to expect the run to go on, and the user approved those rewrites with the same answer.

**Options ruled out.**

- **A routing file the script writes.** The comment's second candidate. A workflow script cannot read a file, so an agent would still copy the file's text, and that copy is the relay this amendment already reads.
- **A stronger prompt rule.** It hardens the runner prompt instead of removing the surface. A model that copies script output can still add a line, as the comment found.
- **Stderr allowed on a ran relay.** It grows `RELAY_SCHEMA` and adds a field for the workflow to read and route that no step needs.
- **Option B.** Read the first line of each key, but stop the run when a later line of a known key conflicts with it. A repeat or a miscopy by the agent can still stop a run whose script succeeded, so the class stays open.
- **Option C.** Keep the strict check. Every line an agent adds, the #464 case included, could still stop the run.
- **Narrowing the claims to the block close.** Keep the block close at a line that is not read, and narrow SD-75, the changelog and this amendment to except lines inside a block. It records an exception that the Q1 answer A rules out, since a line inside a block that is not a routing line is still not a routing line, and a fix on this engine closes it.

**Surface account.**

- Removed: 2 problem codes, the parser's line rejections, the block close at a line that is not read, 3 success-path stderr relays in `open-plan-pr.sh`, and the withdrawn residual "A non-routing line inside a block".
- Added: 1 helper in `open-plan-pr.sh`, 1 contract row (SD-75) and its tests, the rewritten parser tests, and this text.
- No schema, hook or agent change. The runtime surface shrinks.

**Rows.** SD-75 is added.

**Recorded residuals.** Each bullet states what is not covered, its bounded impact and its ground, per `plugin/governance/remediation-doctrine.md` "Recorded Residual".

- **A first spec-key line an agent adds.** Not covered: a line an agent adds is read when it is the first line of a spec key, either before the script's own line of that key or for an optional key the script did not print. Bounded impact: off its pattern it pauses as malformed routing lines. Read at top level inside an open block, it closes the block, so a later line of that block goes unread and the run pauses on the missing block key, as malformed routing lines. On its pattern it is taken, as a forged relay already is (see Risks, and the recorded residual "Scan coverage relies on the facts runner's count"). Git writes still go only through the committed scripts, whose refusals never read the relay (decision 5), and the code checks on relayed values, such as the facts consistency check in `plugin/workflow-src/lib/facts.js`, still apply. Ground: unclosable on this engine. A workflow script cannot run a shell or read a file, so it sees only what agents report, and no check on the relay text can tell a script's line from an agent's line with the same key and a valid value. The user decided so with option A on Q1.
- **Drift between script keys and spec keys.** Not covered: a routing key a script starts to print, and that its spec in the workflow lacks, is no longer caught at run time. The line is ignored like any other. Bounded impact: the per-script OUTPUT-header key tests catch it before merge. They compare the keys in each script's `# OUTPUT on success` header with its spec, for `gather-facts.sh`, `create-working-branch.sh`, `molt.sh`, `bump-type.sh` and `open-plan-pr.sh`, so the drift reaches a run only when a script prints a key its header does not list. A required key the spec has and the script drops still pauses as missing. Ground: unclosable on this engine. In a relay, an unknown key from the script and one an agent adds look the same, so rejecting it is the strict check the user turned down (option C). The user decided so with option A on Q1.

**Local review finding 8d8b65c0.** Its claim: SD-75, the changelog and this amendment said that lines in a relay that are not routing lines never stop a run, but a line that is not a routing line inside the `counts` block closed the block, so the version check paused on a missing count. The claim is valid. Triage per ADR-0038: introduced on this branch by the parser rewrite, in the parser layer, `parseRoutingLines`. The first fix round (commit 5fc56f8) narrowed the SD-75 wording only, so it did not close the class: the next exception in the same claims would have been the same finding. The fix is in the parser. Parser state changes only on a line it reads, so a line that is not read changes nothing, by construction, and a property test pins it. The recorded residual "A non-routing line inside a block" is withdrawn, because its ground, unclosable on this engine, failed: this fix closes it.

Links: https://github.com/brenpike/hivemind/issues/447, https://github.com/brenpike/hivemind/issues/447#issuecomment-6458911202, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-31: the engine names each inputs file (issue 487)

This amendment covers https://github.com/brenpike/hivemind/issues/487. In run wf_d31b893c-54e, the commit runner, a haiku `hivemind:synapse`, picked the inputs token `molt-7f3a9c2e`, which the #447 run had already used. The file already existed, and Write refused it with "File has not been read yet. Read it first before writing to it.", because synapse has no Read. The commit relay was blocked, a blocked commit relay is terminal (SD-15), and the run ended.

**First-finding triage, per ADR-0038.**

First finding: the runner model picks the inputs-file key, so a key that an earlier run used ends the run.

- **Introduced or inherited.** Inherited from main. The issue 467 amendment gave the token to synapse because the engine could not make one (see Amendment 2026-10-29: script runners are hivemind:synapse behind a plugin hook (issue 467)).
- **Root class.** One owning layer: the engine. A value that must be unique per call is a model choice, and no prompt rule makes a model's choice unique. The engine already holds two values that are unique: the facts file name of each pass and the call label.
- **Removed instead of hardened.** The `{token}` placeholder and the model's choice are removed. No prompt rule about how to pick a token was added.

**The change.**

- The workflow builds each inputs path whole: `.hivemind/<molt|pr>-inputs-<stem>-<label>.json`.
- `<stem>` is the pass's checked `facts_file` name between `facts-` and `.json`. `gather-facts.sh` names that file from the UTC second and 6 bytes of `/dev/urandom`, so the stem is unique per run, given a faithful facts relay (see the recorded residual "A facts relay that names another run's facts file" below).
- `<label>` is the `agent()` call label, unique per run (SD-28).
- `runFactsStep` sets the new `run.factsStem` from each checked facts relay. One path helper builds the path from `run.factsStem` and the label. A pass with no stem has no path, and its `--inputs` word is a terminal command stop (SD-74).
- `runRunnerRelay` builds the retry prompt for the label `<label>-retry`, so a transient retry writes its own file (SD-71). The facts and branch prompts are the same for both labels, since they carry no inputs file.
- The `--inputs` value class of the runner word check becomes the hook's: a token of 1 to 64 characters of `[A-Za-z0-9-]`. The hook is unchanged.
- `plugin/agents/synapse.md` drops `{token}`. `{plugin-root}` is its only placeholder.
- The version moves to 7.5.6.

**Re-entry analysis.** Each way a call can run again, and what its Write meets.

- **A transient retry.** It runs under `<label>-retry`, so its path is new. Fixed.
- **A step run again after a reply.** The rerun gets a new label, such as `pr-P-N` (SD-42), so its path is new. Fixed.
- **A resume.** The runtime replays the cached call result, so no Write runs. The facts replay gives the same stem, so the engine rebuilds the same path for the same label. Fixed.
- **A call the runtime runs again after it wrote its file but never completed**, such as after a crash or an interrupt. It has the same prompt and the same path, so Write refuses the existing file and the runner stops before the script runs. No second commit or push is made. Recorded as a residual below.

**Removed surfaces and what replaces them.**

- Removed: the `{token}` placeholder, in the runner prompts and in `plugin/agents/synapse.md`.
- Removed: the same-prompt retry for the commit and pull request runners. The retry prompt is built for its own label.
- Removed: the recorded residual "Made-up inputs-file tokens, extended to synapse (smoke-603 N4)" on the script engine. It is closed. The current-engine residual "Made-up inputs-file tokens (smoke-603 N4)" stays until slice 5.
- Replaced by: the path the engine builds, `run.factsStem`, the path helper, and the rewritten rows below with their tests in `tests/workflow-scripts/`.

**The user's decision in this run.** Q1, decided by the user on 2026-10-31: option A. Change only the key. Deleting inputs files after use is split to https://github.com/brenpike/hivemind/issues/488. The local review question on finding 14d90a08, decided by the user on 2026-10-31: option A. Keep the relayed facts file name as the stem source, and record the trust in the relay as a threat model (see the recorded residual "A facts relay that names another run's facts file" below).

**Options ruled out.**

- **A prompt rule.** It tells the model how to pick a token instead of removing the choice. The model still picks the key.
- **`Date.now()`, `new Date()` or `Math.random()`.** The workflow runtime throws on them.
- **`BUILD_ID`.** It is fixed per build, so every run of one build would share it.
- **The head commit.** It repeats across reruns on the same commit.
- **A run id the overlord supplies.** The workflow script has no run id, and a value the overlord makes up is still a model choice.
- **Narrowing the hook to the engine form.** It would copy the label grammar into bash and adds no control: the engine already builds every path, and the hook's class already holds it.
- **Deleting inputs files in the scripts.** Split to #488 by the user decision on Q1.

**Surface account.**

- Removed: the `{token}` placeholder, the same-prompt retry for the commit and pull request runners, and the script-engine residual N4.
- Added: `run.factsStem`, 1 path helper, the tests, the residuals below, and this text.
- No hook or schema change.

**Rows.** SD-15, SD-42, SD-71 and SD-74 are rewritten. None is added.

**Recorded residuals.** Each bullet states what is not covered, its bounded impact and its ground, per `plugin/governance/remediation-doctrine.md` "Recorded Residual".

- **A runner call rerun after it wrote its inputs file.** Not covered: the runtime runs a commit or pull request runner call again after the call wrote its inputs file but never completed, such as after a crash or an interrupt. The rerun has the same prompt and path, and Write refuses the existing file that synapse has not read. Bounded impact: the runner stops before the script runs, so no git write is made, and the blocked relay stops the run at that step. A new run gets a new stem, so its paths are new. Ground: a workflow script cannot read or delete a file, and the user split deleting inputs files to #488 (Q1, option A). #488 closes this residual. Amended 2026-10-31 (issue 488): the sentence "#488 closes this residual." no longer stands as written. #488 narrows it. The scripts now delete the inputs file right after they read it, so a rerun after the script read the file meets no file and its Write runs. Still not covered: a call that stopped after its Write and before its script read the file, such as a crash or an interrupt in between. Its file stays, and the rerun's Write refuses it. Bounded impact: unchanged, as stated above (see Amendment 2026-10-31: the commit and PR scripts delete their inputs files (issue 488)).
- **A facts relay that names another run's facts file.** Not covered: the stem comes from the `facts_file` name the facts runner relays. The workflow checks the form of that name, not that this pass's `gather-facts` call made it, so a relay that names another run's valid facts file gives this run that run's stem, and both runs then build the same inputs paths for the same labels. Threat model: the facts runner's relay is trusted as the stem source. A runner that forges its relay can already write any commit the committed scripts allow, since it writes the commit's inputs file, so a forged stem gives it nothing more. Bounded impact: Write refuses an inputs file that already exists and that synapse has not read, so a name clash stops the runner before the script runs. No git write is made, and the blocked relay stops the run at that step (SD-15). Ground: outside the threat model, per `plugin/governance/remediation-doctrine.md` "Recorded Decisions and Repeat Findings". The user decided so on 2026-10-31 with option A on the local review question for finding 14d90a08. A later finding that a relayed `facts_file` can pick the stem, or that two runs can then share an inputs path, is a repeat of this record.

It updates these places in place, each with a dated note: the recorded residual "Made-up inputs-file tokens (smoke-603 N4)", the prompt bullet of the issue 467 amendment, and that amendment's residual "Made-up inputs-file tokens, extended to synapse (smoke-603 N4)".

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/487, https://github.com/brenpike/hivemind/issues/488, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-10-31: the commit and PR scripts delete their inputs files (issue 488)

This amendment covers https://github.com/brenpike/hivemind/issues/488. `molt.sh` and `open-plan-pr.sh` read `.hivemind/<molt|pr>-inputs-<token>.json` and never deleted it. Every commit and pull request call left its file behind, and this checkout held 376 such files when the issue was planned.

**The change.**

- `plugin/skills/_shared/containment.sh` gains one function, `hivemind_remove_inputs_file`. It deletes only a leaf named `<kind>-inputs-<token>.json`, where `<kind>` is `molt` or `pr` and `<token>` is 1 to 64 characters of `[A-Za-z0-9-]`, the hook's class. The leaf must sit directly under a real `<top>/.hivemind` folder, where `<top>` is the checkout's top, so a linked worktree uses its own top. Amended 2026-11-13 (issue 561): the leaf must now sit directly under the `.hivemind` of the folder the script was started in, checked with the shared rule `hivemind_inputs_path_problem`, and that folder must be the top or a folder under it (see Amendment 2026-11-13: the synapse inputs Write is anchored on the working directory (issue 561)). It refuses a symlink or a file that is not a regular file. It deletes from inside the canonical folder, so a symlink or a swapped ancestor already in place when it checks cannot redirect the delete. A same-user race during the delete is outside the threat model (see the recorded decision below). The function adds no top-level statement, and the existing functions are unchanged.
- Each script calls it on the exact leaf it read, right after its `jq` read into the private copy, whether or not that read succeeded, and before any later check. A file that holds invalid JSON is still deleted.
- The delete is best effort. A failed delete leaves the file and is not a stop, under the stop-calibration rule.
- A refusal before the read keeps the file: a usage error, a bad identifier, a delay, a missing `gh`, a file not found, and a file outside the checkout.
- No other file is touched, outside the same-user race recorded below. Another run's inputs file, an older sibling file and every other file under `.hivemind` stay as they are.
- The version moves to 7.5.7.

**The stop it removes.** The delete runs before the dirty checks. So when `.hivemind/` is not ignored, the inputs file no longer trips the outside-path refusal of `molt.sh` or the untracked refusal of `open-plan-pr.sh`.

**Re-entry analysis.** Each way a call can meet an inputs file that is already there, and what its Write meets now.

- **A sequential token reuse.** A token used again after the earlier call's script ran. That script deleted the file, so the Write meets no file. Fixed. On the script engine the engine already names each file (issue 487 amendment). On the current engine this applies to the `hivemind:molt` and `hivemind:open-plan-pr` tokens the overlord makes.
- **A rerun after the script read the file.** The runtime runs a commit or pull request runner call again after its script read the file, such as after a crash or an interrupt later in the call. The file is gone, so the rerun's Write runs and the runner reaches the script again. The script's own refusals then decide, as on any call. Fixed.
- **A call stopped between its Write and the script's read.** Its file stays, so the rerun's Write still refuses it, and the runner stops before the script runs. Not fixed: the recorded residual "A runner call rerun after it wrote its inputs file" of the issue 487 amendment is narrowed to this case, with its bounded impact unchanged.

**The one-time cleanup.** By the user's decision on Q1 (option A), after this change merges and the installed plugin is 7.5.7, the overlord deletes once the leftover `molt-inputs-*.json` and `pr-inputs-*.json` files directly under the checkout's `.hivemind` folder. It deletes nothing else there: no facts file, handoff, brood or other file, and no file of a delivery still running. This runs outside the repository, with no committed script, and is not a commit.

**Surface account.**

- Added: 1 shared function, header text, and tests.
- Removed: the class of leftover inputs files, and the stop an inputs file in a not-ignored `.hivemind` caused.
- No hook, schema, contract row or prompt change.

**Options ruled out.**

- **A sweep of old sibling files.** A script that deletes other inputs files could delete the file of a concurrent run before that run's script reads it. Each script deletes only the leaf it read, by name.
- **An EXIT-trap delete.** It moves the delete to the end of the script, after the dirty checks, so the not-ignored stop stays. A trap also runs on paths that never read the file.
- **A new stop on a failed delete.** A run whose script succeeded would stop over a file it no longer needs. The stop-calibration rule rules it out.
- **A committed cleanup script under `tools/`.** The Q1 decision (option A) makes the cleanup a one-time overlord action instead.

**Recorded decision.**

- **A same-user program racing the inputs-file delete is outside the threat model (local review finding d9bfac93).** The finding, severity high, titled "Deletion is not bound to the file the caller read", said the helper checks the inputs path and later runs `rm` on it by name, after the script's `jq` read. A program that swaps the leaf, or renames and recreates `.hivemind`, between those checks and the `rm` can get a different file of the same name deleted, so the claim that only the exact inputs file is touched does not hold. It recommended renaming the leaf to a unique quarantine name inside `.hivemind` before the read, reading and deleting only that name, and adding race tests. Root cause: the read, the checks and the `rm` each go by pathname, and bash has no portable way to bind them to one open file. Bounded impact: the race needs a program running as the same user in the checkout at the moment of the delete. Such a program can already delete any file the user can, so the race gives it nothing it lacks. A symlink or a swapped `.hivemind` that is already in place, committed on the branch or checked out by git, cannot race: the helper refuses it at check time. Ground: the same attacker and threat model as the recorded decision "A same-user program racing the inputs-file Write is outside the threat model (local review finding 149210d3)" of the issue 467 amendment, and the build's (local review finding 916ad92b). The quarantine rename was rejected: it adds a rename step and race tests to both scripts and still goes by pathname, so it cannot stop a same-user program either (`plugin/governance/remediation-doctrine.md` "## Surface-Growth Escalation"). Decided 2026-10-31 by the run, not the user, under `plugin/governance/decision-autonomy.md` "### Review Calls": option A, the reviewer's strong recommendation. Keep the code, record the race as outside the threat model here and in the helper header, and soften the "only the exact file" wording. The user can veto this call before merge. This is a recorded decision under `plugin/governance/remediation-doctrine.md` "## Recorded Decisions and Repeat Findings". A later finding that the inputs-file delete can be raced by a same-user program between its checks and its `rm` is a repeat of this record.

**The user's decisions in this run.** Q1, how the leftover files are cleaned up: option A, answered by the user. The overlord deletes them once, after merge, with no committed script. The local review question on finding d9bfac93 was taken by the run, as recorded above.

It updates these places in place, each with a dated note: the recorded residual "Made-up inputs-file tokens (smoke-603 N4)", and the issue 487 amendment's residual "A runner call rerun after it wrote its inputs file".

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/488, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-11-01: the pull request closes the issues the run fixes (issue 491)

This amendment covers https://github.com/brenpike/hivemind/issues/491. PR 490, the run for issue 488, merged and left issue 488 open: GitHub listed no closing issue for it. `buildPullRequestBody` (`pr.js`) puts `plan.summary` in a literal fenced block on purpose, so external text in it stays inert, and the only issue reference sat in that block. GitHub ignores closing keywords inside a code block.

**The user's decision.** Q1, option B (2026-11-01): "The planner names which listed issues the run fixes, the code checks those are in the list, and the PR body gets a plain `Closes #n` line for each one, outside the code block."

**The change.**

- `plugin/references/plan-schema.json` gains an optional field, `closes`: a list of issue numbers. Empty or absent means none. The planner lists only a reference the run fixes, never one the request names for context.
- `describePlanProblem` (`plan.js`) refuses a plan whose `closes` holds a number that is not the number of one of the launch `references` (`run.references`), with a fixed message naming its index. It goes through `stopDelivery` with isReplan true, as every other plan problem does. Amended 2026-11-07: a plan problem now goes back to the planner first (see Amendment 2026-11-07: a planner check slip goes back to the planner, not to the user).
- `buildPullRequestBody` opens with one code-built plain line `Closes #<n>` per distinct number, in plan order, outside any fence and ahead of the fenced summary. The fence around planner text is unchanged. The pull request comment gets no closing line. Amended 2026-11-06 (issues 506 and 501): the body holds no fence and no summary, and the closing lines open it ahead of the digest paragraph (see Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501)).
- Row SD-76 is added, and SD-08 and SD-45 name the new clause.

**Why the check is membership only.** The planner judges which reference the run fixes; code has no ground truth for that. Code could check that a number names an issue rather than a pull request only by reading the facts file, which the engine never reads: it reads the facts relay lines only. A `Closes #<n>` line that names a pull request closes nothing on GitHub, so that miss is harmless. The check therefore keeps the one property code can prove: every closing line names a number the launch gave, so the planner cannot close an issue the user did not name.

**Options ruled out.**

- **A closing line for every launch reference (the issue's first direction).** A reference the request names only for context would be closed on merge.
- **An issue-vs-pull-request check in code.** It needs the facts file in the engine, which widens the facts step for a miss that closes nothing.

**Recorded residuals.**

- **Planner adherence.** Root cause: which reference the run fixes is the planner's judgment. Bounded impact: a miss closes or leaves open only an issue the user named at launch, and the pull request body shows the line before merge.
- **A launch reference in another digit form.** The check compares decimal text: the number as written against each launch reference with its leading zeros cut. So a launch reference `007` admits `closes` 7, and the line reads `Closes #7`. It never turns a reference into a JavaScript number, so a reference past the safe integer range matches only its own digits, and a reference of zeros alone matches no number.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/491.

## Amendment 2026-11-01: the push and PR scripts require the expected commit (issue 494)

This amendment covers https://github.com/brenpike/hivemind/issues/494. `push-branch.sh` and `open-plan-pr.sh` took `--expect-commit <sha>` as an optional flag. standard-delivery passed it on every push, but a current-engine call without it pushed whatever HEAD was, so the push was not bound to the commit the caller's gates held for. The Deferred items row kept it optional until the post-PR watch moved to the engine.

**The change.**

- Both scripts require `--expect-commit <sha>`. A call without it stops with each script's existing usage blocker, before any git command, the same way both scripts already treat a missing required flag.
- The format check stays at a full 40- or 64-digit lowercase hex object id. The issue names 40 hex, but the commit SHA classes of the identifier gate in `plugin/governance/security-policy.md` (Shell Identifier Discipline) allow SHA-256, so narrowing to 40 would refuse every push in a SHA-256 repository.
- Both scripts run the format check and the HEAD-equality check on every call, not only when the flag is given. `open-plan-pr.sh` always passes the flag to `push-branch.sh` and always requires the commit that `push-branch.sh` reports to equal it.
- The origin-mode deferred push, with no upstream and no origin remote, still checks the commit before it reports the push as deferred. A refusal before the inputs read of `open-plan-pr.sh` keeps the inputs file, as the issue 488 amendment records.
- The synapse gate hook, `plugin/hooks/synapse-gate.sh`, adds `--expect-commit` to the required flags of the open-plan-pr exact form, so the hook's grammar keeps matching the script's.
- `hivemind:push-branch` and `hivemind:open-plan-pr` take `expect_commit` as a required input, checked as a commit SHA against the identifier gate before any Bash call.
- The overlord passes the commit on every current-engine push: at `open_pr`, the branch head the `pr_confirm` gate showed the user; in the Reflex tail, the checkpoint molt commit that validation ran on; at `push_remediation`, the last checkpoint molt commit before validation passed. Amended 2026-11-06 (issue 541): at `open_pr`, the branch head `gate_check` found held.
- The github-reviewer passes the fix commit it just made, checked as a commit SHA. That commit is also its `$FIX_SHA`.
- The standard-delivery engine already passes the flag on every push (`plugin/workflow-src/standard-delivery/pr.js`), so no workflow source or build changes.
- The version moves to 7.5.10.

**Surface account.**

- Added: 1 required flag in each script, 1 required flag in the hook's open-plan-pr form, 1 required skill input in each of the two skills, the overlord's commit rule, the github-reviewer's commit value, and this text.
- Removed: the optional form of `--expect-commit` in both scripts, the hook and both skills, and the conditionals around its two checks.
- Changed: the tests of both scripts and the hook pass the flag on every call, and the three policy fixtures whose pins covered the removed conditionals pin the unconditional checks.
- No workflow source, generated workflow script, schema or contract row change.

**Recorded residuals.** Each bullet states what is not covered, its bounded impact and its ground, per `plugin/governance/remediation-doctrine.md` "Recorded Residual".

- **Which commit the caller names, on the current engine.** Not covered: the scripts check that HEAD is the commit the call names, not that it is the commit the caller's gates held for. On the current engine, which commit is passed is the caller's judgment: the overlord and the github-reviewer read it from a gate or a commit output, and a caller that re-reads HEAD after a gate passes a commit no gate held for. Bounded impact: the script binds the push to the commit named, so a push never lands a commit other than the one the call names, and a HEAD that moved after the call was built is refused. Ground: on the current engine the caller is a model, and no code holds the gated commit between the gate and the call. On the script engine the workflow passes the commit from its own gate result.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/494.

## Amendment 2026-11-02: the skill file-tool grant rule moves to the authoring doc

The issue 428 amendment above names the Skill File-Tool Grants section of `plugin/governance/security-policy.md` as the canonical rule for skill `allowed-tools` file grants. That rule is authoring material: only skill authors and CI read it, and no agent applies it at run time. It now lives in `docs/skill-authoring.md`, a file no agent loads, so agents that load `plugin/governance/security-policy.md` no longer read it.

**The change.**

- The canonical rule for skill `allowed-tools` file grants is the Skill File-Tool Grants section of `docs/skill-authoring.md`.
- CHECK 16 in `tools/policy_check.sh` cites that section, and reads the navigator `Edit(...)` globs from the Covered Navigators section of `docs/skill-authoring.md`.
- `tools/validate.sh` routes `docs/skill-authoring.md` to the policy suite, so an edit to it runs CHECK 14 and CHECK 16.
- ADR-0010 still records the posture. The decision of the issue 428 amendment, its allowlist and its exemptions are unchanged. Only the place the rule is written moves.

The issue 428 amendment's text is unchanged. Its pointer to `plugin/governance/security-policy.md` is read through this amendment.

The rest of ADR-0037 is unchanged. Status remains accepted.

## Amendment 2026-11-03: runner commands carry the plugin root the facts script reports (issue 509)

This amendment covers https://github.com/brenpike/hivemind/issues/509. In run `wf_b8b4e8b0-4ac`, the run R1 that became PR 510, the pull request runner sent its command with `{plugin-root}` still in place. The synapse gate denied the command twice, and the pull request was opened by hand.

**Root cause.** `buildRunnerCommand` (`plugin/workflow-src/lib/facts.js`) writes every runner command as `bash "{plugin-root}/skills/<s>/scripts/<s>.sh" ...`, and `plugin/agents/synapse.md` has the haiku runner replace `{plugin-root}` with the root by hand. So each command depends on a model swapping one byte-exact value into the text. The gate matches that value byte for byte, so any miss is a deny.

**The user's decision.** Q2, option A (2026-11-03): the facts script reports the root, and the engine writes it into the commands it builds after the facts step.

**The change.**

- `gather-facts.sh` prints a new last routing line, `plugin_root`. Its value is the literal path bash ran the script from, minus `/skills/gather-facts/scripts/gather-facts.sh`. The value is `none` when that path is not absolute, lacks that suffix, holds a double quote, a dollar sign, a backtick, a backslash or a control byte, or ends in a space. `plugin/skills/gather-facts/SKILL.md` documents the line, and `tools/test_gather_facts.sh` covers it.
- The engine checks the line along with the other facts lines and keeps it per pass as `run.pluginRoot`. It writes that root into the branch command, the commit commands (wave, fix, review and head check) and the pull request command. When the value is `none`, it keeps the `{plugin-root}` placeholder, as before.
- The facts command, and the one command in analysis-only, keep `{plugin-root}`, because the engine knows no root before the first script runs. That remainder is the residual below.
- The synapse gate hook and its tests, `plugin/agents/synapse.md` and `plugin/governance/security-policy.md` (Synapse Runner Gate) are unchanged. The policy stays accurate because the reported root is the same text the hook already matches.

**Why the literal BASH_SOURCE text is not the BASH_SOURCE that finding 27d328fd rejected.** That section rejected BASH_SOURCE as a second source of the root for the hook. The bootstrap form in `tools/test_script_bootstrap.sh` resolves it with `pwd -P`, and a resolved path can differ from the text Claude Code substitutes. This change resolves nothing: it takes the literal text bash ran, which is the path written in the facts command. The gate allows the facts command only when that path is `CLAUDE_PLUGIN_ROOT` byte for byte, so the root the script reports is the root the gate matches. The hook still reads only `CLAUDE_PLUGIN_ROOT` and gains no second source.

**Options ruled out.**

- **A hook `updatedInput` rewrite.** Rejected by the user decision of 2026-10-30 (Q2 of local review finding 6bc3a379): it adds rewrite logic to a security gate and turns a hook failure from a prompt into a failed runner.
- **Rewording `plugin/agents/synapse.md`.** The swap stays a model task, so a miss stays possible.
- **A retry with the same prompt.** The same model gets the same prompt and the same swap. R1 was denied twice.
- **A launch-argument root.** The launching model would type the root into the launch arguments, which moves the same byte-exact swap to another model. No check ties that value to the root the gate matches. Launch text can also reach the engine changed (the issue 500 pattern).

**Edge cases.**

- A plugin path with a space stays one double-quoted word, as now.
- A root holding a byte with no exact form reports `none`. The gate already denies every runner command in that case (the residuals of findings 6bc3a379 and 27d328fd).
- A root ending in a space reports `none`, so its later runner commands keep `{plugin-root}`, as before this change. This is the user's decision of 2026-11-03 on local review finding 96a6a97b, option B: the facts script reports `none`, and the consumer's `plugin_root` pattern and its tests stay unchanged. Loosening the consumer pattern to accept a trailing space (option A) was rejected.
- A relay that changes `plugin_root` fails as malformed facts or as a gate deny at the branch step, both before any wave (the faithful-relay residual of the issue 447 amendment).
- A resumed run gets `run.pluginRoot` from each pass's own facts relay.
- Analysis-only parses only four facts values, so the new line does not affect it, and its prompts stay byte-identical.

**Surface account.**

- Added: 1 routing line in `gather-facts.sh`, with its skill text and tests; 1 checked facts value and `run.pluginRoot` in the engine, with its tests; this amendment and 1 changelog entry.
- Changed: the branch, commit and pull request commands carry the reported root in place of the placeholder when the root is known.
- Unchanged: the hook, its tests, `plugin/agents/synapse.md`, `plugin/governance/security-policy.md`, the facts command and the analysis-only command.
- Net: one routing line and one run field remove the model swap from every runner command after the facts step.

**Recorded residual: the facts command still relies on synapse's swap.**

- **Not covered.** The facts command of standard-delivery and the one command of analysis-only still carry `{plugin-root}`, and synapse still replaces it by hand.
- **Bounded impact.** A miss there is a gate deny on the run's first step, before any branch, wave or commit. Before this change, a miss could land at the pull request step, after review.
- **Ground.** The engine cannot know the root before the first script runs, and the hook `updatedInput` route was rejected (2026-10-30).

The rest of ADR-0037 is unchanged. Status remains accepted.

Links: https://github.com/brenpike/hivemind/issues/509, https://github.com/brenpike/hivemind/pull/510.

## Amendment 2026-11-04: the build's dynamic-access refusal keeps its names (local review finding 4840d918)

**The finding.** Local review finding 4840d918, on the branch for issue 508, said `UNRESOLVABLE_READS` in `tools/build_workflows.mjs` refuses only `eval`, `globalThis`, `Function`, `this` and `with`. It said code that reaches the Function constructor as `({}).constructor.constructor`, or reads a global alias such as `window`, `self` or `global`, could read a declaration the build prunes while the build passes. It asked for an allowlisted syntax subset, or no pruning when such code occurs.

**Decided 2026-11-04, run call: rejected.** The run took this call under `plugin/governance/decision-autonomy.md` (Review Calls), option A: keep the refusal as it is. The user can veto it before merge. This is a recorded decision under `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings). It is not a recorded residual, because no defect is left unfixed.

**Reasons.**

- A built script runs as the body of one async function. Its sources parse with top-level return and await, and `tests/workflow-scripts/harness.mjs` runs it the same way. So each top-level declaration it carries is local to that function, never a property of the global object.
- Code the Function constructor builds, by any path to it, and code an indirect eval runs, run in global scope and cannot see that function's locals. A global alias reaches only global properties. None of them can read a declaration the build prunes.
- Only a direct eval and a `with` statement resolve names in the enclosing scope. A direct eval is a call of the identifier `eval` itself. The build refuses `eval` and `with`, and also `this` and `globalThis`.
- Probe, 2026-11-04, in a Node `vm` context: inside an async function that declares `helper`, `({}).constructor.constructor("return typeof helper")()`, `(0, eval)("typeof helper")` and `typeof globalThis.helper` each gave `undefined`, and `eval("typeof helper")` gave `function`.
- The asked allowlist adds a syntax checker and removes nothing (doctrine Surface-Growth Escalation), and closes no class the scope rule above leaves open.

**Scope.** A finding is a REPEAT of this decision when it says code built at run time (the Function constructor by any path, or an indirect eval) or a global alias can read a declaration the build prunes, or asks the refusal to cover more names for that reason. A finding is NEW, and gets First-Finding Triage, when it shows any of these:

- a built script that runs other than as one function body, so its top-level declarations become global properties;
- a direct eval or a `with` statement the build does not refuse;
- a read of a pruned declaration through a path that resolves names in the script's own scope;
- a declaration the built script reads by name that the build prunes.

**The key.** This record is matched by the scope above, not by the finding id, since finding ids change from run to run.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/508.

## Amendment 2026-11-05: typed stop causes and plain run messages (issues 481 and 498)

This amendment covers https://github.com/brenpike/hivemind/issues/481 and https://github.com/brenpike/hivemind/issues/498. Stop messages told the user to fix a cause or run again in cases where neither helps, stop briefs carried one generic recommendation, and a few messages guessed state the run had not seen.

**The change.**

- **Five next actions.** `fix_cause`, `run_again` and `answer` stay. `approve` and `report` are new, and only code sets them. The Next line comes from the first match in this stop order: `approve`, `fix_cause` (or absent), `answer`, `report`, `run_again`. The agent-facing `next_action` enum stays `[fix_cause, run_again]`. Routing is unchanged: pause or end, rerun or replan, and `agentFailure`.
- **A schema failure is a report.** A non-null result that is unusable, meaning it fails its schema, is typed `report` on both engines. This reverses the rule "A non-null result that fails its schema or its routing keeps the fix line" in the "Only a null result says to run again" paragraph of Amendment 2026-10-28: one message shape (issue 460). A null result keeps `run_again` plus `agentFailure`. A planner's valid blocked outcome stays `fix_cause`.
- **One `step_stop` brief per type.** Each has a real recommendation and is resolved through `decide()`. `fix_cause`: option A, strong. `run_again`: option A, strong. `report`: option A, weak. If the same stop returns, it is a workflow defect: report it, do not retry. `approve`: strength none, because only the user can approve what the destructive-fix gate holds back.
Amended 2026-11-07 (issue 549): only the `fix_cause` brief and the `approve` asks remain. A `report`, `run_again` or `answer` stop ends the run blocked and builds no brief (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **`decide()` takes an ask reason.** The caller passes a reason from the closed list `['outside_limits']`. It replaces the strength rewrite in `markOutsideLimits`. Brief fields never name an ask reason. The undecided asks (`step_stop`, `version_bump_indeterminable`, the fix limit and the gate-rerun limit) resolve through `decide()`. The irreversible external-effect brief (`briefs.js`) keeps strength none: code wrote it, and only the user can authorize an outside effect.
Amended 2026-11-07 (issue 549): the caller no longer passes an ask reason. It passes `listed`, names from `listReasons()` that ride on a take, and no listed name makes `decide()` ask (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **Worker report `stage`.** The worker report gains an optional `stage`, valid on blocked only. Stage `destructive-fix-gate`, or a blocker starting `proposed fix requires human confirmation`, types the stop `approve`. Approve and refuse options, and labeled stop replies, are deferred to issue 499.
- **Routine kinds leave the decision record.** The rendered decision record drops `plan_acceptance`, `remediation_plan_acceptance` and `gate_rerun`. `run.taken` keeps them.
- **Cut quotes.** A cut quote ends with the words `, shortened` in place of ` (cut)`. Terminal punctuation is not doubled.
- **PR-step stops no longer guess push state.** "may be" is removed. A refusal known to precede the push says the step pushed nothing. Otherwise the message says the run did not see whether this step pushed, and that taking the step again pushes the same commit and reuses its open PR. Observed push and PR state on a blocked exit is deferred to the PR-body and transport slice (issues 506 and 501).

**Recorded residual: refusals typed as report read relayed text.**

- **Not covered.** Typing a hook refusal (a synapse-gate deny) or an `open-plan-pr` inputs refusal as `report` reads runner-relayed text. Forged text can change only the wording and the recommendation.
- **Bounded impact.** It never changes routing: pause or end, rerun or replan and `agentFailure` do not read the type.
- **Ground.** Code has no other signal for these refusals. Parity tests pin the matched texts, so a drift in either source fails a test.

The rest of ADR-0037 is unchanged. Status remains accepted.

Links: https://github.com/brenpike/hivemind/issues/481, https://github.com/brenpike/hivemind/issues/498.

## Amendment 2026-11-05: destructive approvals reach the run, and decisions settled before launch (issues 499 and 500)

This amendment covers https://github.com/brenpike/hivemind/issues/499 and https://github.com/brenpike/hivemind/issues/500. A user who chose a plan option that deletes tests was asked again at the destructive-fix gate, three times, because no reply reached a worker as approval. Decisions the user settled in chat before launch could not reach a run at all.

**The change.**

- **Options name destructive changes.** A brief option carries an optional `destructive` list. Each entry is `{category, item}`: category an integer 1 to 10, a Destructive Fix Gate category of `plugin/governance/security-policy.md`, and item a string of at most 160 code points. `decide()` asks `gate_safety` when the recommended option lists an entry, for every kind, review calls included, even when `gate.safety` is false. Each option line shows each item whole, with its category. A question block that cannot show whole ends with `exact_text_size`, so no item is ever cut.
- **A strict letter reply approves.** `readReplyChoices` (`lib/brief.js`) reads choices in code, and only from a reply that is nothing but choices: one option letter for one question, or label and letter pairs for more. `applyApprovalChoices` (`approvals.js`) then adds exactly the chosen option's items, and withdraws each item that only sibling options list. An approval is keyed by its category and item text and lives on `run.approvals`. A decision the run took never reaches the list. Workers and fix rounds get the list as an `approvals` data block, and local review as `inputs.approvals`, only when it is not empty, so a run with no approval prompts as before.
- **Gate holds list their items.** A worker or fix round blocked at the destructive-fix gate (by its stage or its blocker text, as the typed-stops amendment above defines) lists the items it holds back. The stop asks one approve-or-keep question per held item not yet approved: option A approves that item, option B keeps it as it is and the reply plans again or takes the stopped step again without it, strength none. A hold that lists no item, or only approved items, is a `report` stop, since it holds back no change the run can ask about. This reverses the `approve` typing the typed-stops amendment gave a hold that lists no item.
- **Review calls.** Review options carry a `destructive` list too. A destructive review call is asked, never taken. When the review run right after a call the run took returns a gate hold, that call leaves `run.taken` and its original question is asked of the user.
- **Labeled tail and stop replies.** Tail and stop questions show their Q labels. A letter reply settles its label through `buildAnswerEntry` (`round.chosen`). A reply in the user's own words settles none.
- **The `decisions` launch arg.** It is absent, or a list of 1 to 10 non-blank strings of at most 2000 code points each: the user's replies settled before launch, word for word. Any other value stops the run before any agent call. Each decision becomes one settled answer entry ahead of the answer log in the scope, plan and revise prompts. It never approves a destructive change, and never changes the answer log, its rounds or the resume args. analysis-only does not read it. Amended 2026-11-09 (issue 531): the decisions also reach the local review prompt, in its `answers` input (see Amendment 2026-11-09: local review gets the settled answers (issue 531)).
- The JSON state machine is unchanged.

**User decisions.**

- **2026-11-04.** Explicit approval is the user's own reply choosing an option that names the items, or a per-item approve. A call the run took is never approval. Clause 3 is still not read (Amendment 2026-10-29): a destructive pick is the Tier A gate, not clause 3.
- **2026-11-05, Q1.** Each option of a review `user_question` carries its own destructive list. The review gate stays `{irreversible, architectural}`.
- **2026-11-05, Q3.** No separate stop option. A cancelling reply ends the run, and TaskStop stops a running one.
- **2026-11-05, prose budgets.** No raise. The user chose to measure before approving any raise, so every step paid for its text with cuts.

**Keys.** Here "keyed" means the per-item approval keys, category and item text. Tail questions have no question key. A keyed `step_stop` would be skipped once its label settled, so a stop that came back would rerun the stopped step without asking, in a loop.

**Recorded residual: approval keys are exact item text.**

- **Not covered.** An approval matches only the same category and the same item text. A worker that describes an approved change in other words is held again.
- **Bounded impact.** It costs one more question. It never approves a change the user did not approve.
- **Ground.** Code cannot tell that two wordings name one change. An exact key holds by construction; a fuzzy match would let a judgment approve.

**Recorded residual: free-text replies approve nothing.**

- **Not covered.** A reply in the user's own words, such as "A, and delete those tests", approves no item, even when it means to.
- **Bounded impact.** The gate holds again and asks one question per item. No unapproved change goes through.
- **Ground.** Only a strict reply that code reads is the user's own choice. Reading approval from free text would make an agent the judge of approval.

**Recorded residual: a producer can under-list items.**

- **Not covered.** A planner, reviewer or worker that leaves a destructive change out of its `destructive` list gets no per-item question for it. A plan option that deletes tests and lists nothing can be chosen or taken without approval of that change.
- **Bounded impact.** The change still meets the destructive-fix gate at the worker. Three backstops apply: a hold that lists no item types `report`, never a silent pass; local-reviewer's rule returns `user-input-required` with the fix listed in `destructive`, never `blocked`; and a hold right after a taken review call asks that call again.
- **Ground.** Only the producer knows what its option would do. The schema accepts the list but cannot force it.

**Recorded residual: changed decisions on resume.**

- **Not covered.** A resume that passes a different `decisions` launch arg changes the scope, plan and revise prompts.
- **Bounded impact.** Those agent calls miss the cache and run again. The answer log, its rounds and the resume args are unchanged, so the resume stays valid.
- **Ground.** The decisions are the user's own launch input, and the resume contract replays the reply rounds, which the arg never touches. Amended 2026-11-09 (issue 531): a different `decisions` arg now also changes the local review prompt, so that call misses the cache and local review runs again (see Amendment 2026-11-09: local review gets the settled answers (issue 531)).

**Recorded residual: approvals are not yet listed in the PR body.**

- **Not covered.** The pull request body does not list the changes the user's replies approved.
- **Bounded impact.** The approved changes are in the diff, and the replies are in chat. A reviewer of the PR sees no list of them.
- **Ground.** The PR body belongs to the PR-body slice, https://github.com/brenpike/hivemind/issues/506. Amended 2026-11-06 (issues 506 and 501): the body and the reuse comment list each approval under "Destructive changes you approved:" (see Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501)).

**Recorded residual: local review does not see settled decisions.**

- **Not covered.** Local review gets neither the `decisions` launch arg nor the answers settled during the run. It gets only `user_answer` for its own question, and `approvals`.
- **Bounded impact.** Local review may raise or fix a finding against a decision the user settled. A destructive fix still holds at the gate, and every change is in the PR for the user to veto before merge.
- **Ground.** Tracked as https://github.com/brenpike/hivemind/issues/531. Amended 2026-11-09 (issue 531): closed. Local review gets the launch decisions and the answer log as its `answers` input (see Amendment 2026-11-09: local review gets the settled answers (issue 531)).

The rest of ADR-0037 is unchanged. Status remains accepted.

Links: https://github.com/brenpike/hivemind/issues/499, https://github.com/brenpike/hivemind/issues/500, https://github.com/brenpike/hivemind/issues/506, https://github.com/brenpike/hivemind/issues/531.

## Amendment 2026-11-06: scope questions name only limits the user stated, and an option beyond the request is never taken (issues 504 and 497)

This amendment covers https://github.com/brenpike/hivemind/issues/504 and https://github.com/brenpike/hivemind/issues/497. A scope question called limits the user never set "the limits you set", counted the version and changelog files as outside them, and gave no reason for any file outside them. An option that went beyond the request could be taken without asking.

**The change.**

- **Options say when they go beyond the request.** Each decision-brief option requires a boolean `beyond_request`. `decide()` asks with reason `beyond_request`, checked after `gate_safety`, when the recommended option has it. A brief with no option inside the request is `malformed_brief`. The option line shows "This goes beyond what you asked for." Code-built options and review options carry `beyond_request: false`.
Amended 2026-11-07 (issue 549): `beyond_request` no longer asks. A recommended option that goes beyond the request is taken and listed when its strength is strong and its effort is trivial or small; otherwise the brief is `malformed_brief` and the planner fixes it (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **Plan schema.** `versioning.changelog_files` is required. `steps[].limits_reason` is optional, at most 160 code points.
- **Changelog entries.** `changelog_files` carries no repository path mark and no length cap: an entry only exempts a step file that is itself path-checked and bounded, so a bad entry matches nothing. Marking it would add built prose and a plan file count for no closed case.
- **Limits carry their origin.** A scope limit is `{path, origin}`, origin `request` or `answer`. An inferred limit has no value to record, so "the limits you set" holds by construction.
- **Files outside the limits.** `listOutsidePaths` never counts `artifact_files` or `changelog_files`. The planning pause lists one line per file outside the limits, with its `limits_reason` or "the plan gives no reason".
Amended 2026-11-07 (issue 549): the planning pause no longer asks for files outside the limits alone. The acceptance is taken and listed for veto before merge. The lead names no outside path; the acceptance problem gives their count when it fits (see Amendment 2026-11-07: the closed Ask Set (issue 549)).
- **Prose.** `plugin/governance/decision-autonomy.md` Tier A gains "an option that goes beyond the request". `plugin/agents/cerebrate.md` Scope Mode keeps only stated limits, each with its origin. `CLAUDE.md` Versioning names `CHANGELOG.md`.
- JSON state machine: the Tier A bullet and the schema fields reach it; no agent prose change beyond `plugin/agents/cerebrate.md` Scope Mode.
- Patch, 7.6.1.

**User decisions.**

- **2026-11-04.** The Tier A bullet: an option that goes beyond the request is always asked.
  Amended 2026-11-07 (issue 549): reversed by the user. See Amendment 2026-11-07: the closed Ask Set (issue 549).
- **2026-11-05, "Take recs".** The PR4 scope.
- **Prose budgets.** No raise. Each step paid for its text with cuts.

**Not folded.** Moving `PROSE_BUDGETS` into `tests/policy/prose-byte-budget.json`. CHECK 18's file is one flat object keyed by covered plugin Markdown files, and the build test rewrites the `PROSE_BUDGETS` literal by regex, so the move needs its own tools PR. Amended 2026-11-06: done in that tools PR (see Amendment 2026-11-06: the workflow prose budgets move into the CHECK 18 budget file).

**Follow-ups, beyond scope.**

- Reviewer `user_question` options setting `beyond_request`.
- A `tests/policy` pin for the Tier A bullet.
- CHANGELOG backfill, 7.5.21 to 7.6.0.

**Recorded residual: a declared changelog file is exempt on the planner's word.**

- **Not covered.** A file the plan lists in `changelog_files` is never counted outside the limits, whatever it is.
- **Bounded impact.** Limits only trigger a question; they are not access control. The file still shows in the PR and at every gate.
- **Ground.** Only the planner knows the project's changelog files. The schema takes the list but cannot check it.

**Recorded residual: the limit origin is the scope model's attribution.**

- **Not covered.** The scope model, not code, says whether a limit came from the request or an answer.
- **Bounded impact.** A guess labelled as stated only adds a question. It never widens the work.
- **Ground.** Code cannot tell which words of the request set a limit.

**Recorded residual: `beyond_request` is the brief writer's own flag.**

- **Not covered.** An option beyond the request that the writer does not flag can be taken.
- **Bounded impact.** It falls back to the existing autonomy table, and the Tier A rule still binds the overlord.
- **Ground.** Only the brief writer knows what its option would do. The schema requires the flag but cannot check its value.

**Recorded residual: a limit matches the paths under it, file or directory.**

- **Not covered.** A limit is a path with no kind. `listOutsidePaths` counts a plan file inside a limit when it equals the limit or sits under the limit plus `/`, so a limit naming a file would also cover paths under that name. Code cannot tell a file limit from a directory limit.
- **Bounded impact.** A plan path can sit under a limit only when that limit names a directory at the commit the plan writes, since git holds one path as a file or a directory, never both. A plan that turns a file limit into a directory changes the limit path itself, which the limit covers. Limits only trigger a question; they are not access control. Every file still shows in the PR and at every gate.
- **Ground.** Outside the threat model: the limit paths come from the user's own words through the scope model, and a wrong match only drops a question, never widens the work. A required file-or-directory kind on each limit would add a schema field, a check and a scope-model duty to remove no reachable failure.
- **Decided by the run.** Local review finding 7b533a7f39fdba8f8b9925d29222f51d97b1e62244ca05e6ae6f9952a7bfe2c5 asked whether to keep the descendant match or add a required kind. The run, not the user, kept the match on 2026-11-05, per `plugin/governance/decision-autonomy.md` (Review Calls). The user can veto it before merge.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/504, https://github.com/brenpike/hivemind/issues/497.

## Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501)

This amendment covers https://github.com/brenpike/hivemind/issues/506 and https://github.com/brenpike/hivemind/issues/501. The pull request body showed the plan summary in a code fence and listed review calls with fixed texts, so a reviewer who never saw the chat could not read what the run did. The runner wrote the PR inputs JSON by hand, which could make it invalid, and a blocked pull request step did not say whether it pushed.

**The change.**

- **The body.** `buildPullRequestBody` (`pr.js`) builds, in order: the `Closes #<n>` lines of `renderClosingLines`; the digest paragraph of `renderDigestParagraph`, `plan.digest.problem` then `plan.digest.change`, a blank one left out; a `Steps:` line and one line per step from `renderStepLines`, its id, files and outcome; then the run record of `buildRunRecordParts` (`record.js`). The record holds the reversible effects, the gates, the rejected findings by short id in the block of `buildRejectedFindingsBlock`, each `run.approvals` entry on its own line through `renderDestructiveChange` under "Destructive changes you approved:", and every shown decision as its `renderDecisionsCompact` line. `plan.summary` reaches no pull request text, and no pull request text holds a code fence. `renderLiteralBlock` is removed.
- **One neutralizer.** Every external part goes through `neutralizePullRequestText`: each at-mention, issue reference, owner/repo reference, GH-N reference and URL sits in a single-backtick code span, and each backslash, backtick, `[`, `]`, `<`, `>` and `&` elsewhere is backslash-escaped. The closing lines, the gates, the labels and the comment lead stay plain. The attribution check reads the neutralized texts.
- **Review decision lines.** A taken local review call shows as its compact decision line: the short finding id, the encoded ask and the encoded chosen summary, never the why. This reverses, for the pull request texts, the fixed-texts rule of the review-call amendment above. `reviewCallTexts()` is removed, and `removeReviewerText` fills the brief only `decide()` reads with `unshownBriefText()`.
- **The reuse comment** carries the same run record after its fixed lead, and no closing line.
- **Size.** A body or comment over `maxPullRequestTextLength()` is a terminal stop naming its size, before any push. The compact fallback is removed, since every decision line is already compact.
- **Transport.** `open-plan-pr.sh` requires `--body-file`: the PR body as raw Markdown, read once with `jq -R -s`. Its inputs file keeps only `title`, `draft` and `comment`, and a `body` field is refused. The body file path is `.hivemind/pr-inputs-<token>-body.json`, the pr-inputs form, so the skill `allowed-tools` glob, the hook Write rule, the script's delete rule and the `plugin/governance/security-policy.md` text stay unchanged. A `.json` name holds Markdown. The script deletes the body file after its read, as it does the inputs file, when `<token>` is at most 59 characters.
- **The workflow.** `buildPullRequestPrompt` passes the `inputs_file` content as a JSON string built by `JSON.stringify`, and a `body_file` block (`formatBodyFileBlock`, `lib/facts.js`) holding the body. `buildInputsPath` builds both paths, the body path for the call label plus `-body`, so a retry writes neither file of the first call. A body path whose token passes 64 characters is a `--body-file` terminal command stop. `plugin/agents/synapse.md` writes `inputs_file`, then `body_file`: a string content as is, an object as JSON. The commit step still passes an object, and molt is unchanged.
- **The hook.** The exact `open-plan-pr` form in `plugin/hooks/synapse-gate.sh` requires `--body-file`, in the pr-inputs value class.
- **Push report.** Once the push script's output passes its check, every later blocker of `open-plan-pr.sh` is preceded by `pushed: yes` or `pushed: no`. `describeBlockedPush` (`pr.js`) names the observed push: `pushed: no` says this step pushed nothing, and `pushed: yes` says the run stopped after this step pushed commit H. The next action stays the one `readRelayAction` gives.
- **The skill path.** On the JSON state machine, `plugin/skills/open-plan-pr/SKILL.md` writes the body file, then the inputs file, with the Write tool, and passes both paths.
- Rows SD-42, SD-45, SD-46, SD-71, SD-74 and SD-76 name the new rules. `plugin/references/plan-schema.json` describes `digest` and step `outcome` for a reviewer who never saw the chat.
- Patch, 7.6.2.

**User decisions.**

- **2026-11-04.** The no-reviewer-text boundary of SD-45 is reversed for the pull request texts, and the open-plan-pr contract may change to take the body from its own file.
- **2026-11-05, "Take recs".** The PR5 scope.
- **Q1, option A.** The `inputs_file` content is a string for the pull request step only.
- **Q2, option A.** The body file takes the pr-inputs path form.
- **Q3, option A.** The reuse comment carries the same run record as the body.
- **Q4, option B.** The record lists the rejected findings by short id.
- **Q5, option A.** Every decision line is compact.
- **Q6, option A.** No digest check of the copied files now.

**Prose budgets.** No raise. The standard-delivery built prose went from 43586 to 43271 characters. analysis-only went from 15346 to 15359, under its budget of 16050: the +13 is the shared `--body-file` key of `runnerValuePatterns()` (`lib/facts.js`), which it bundles, so it is irreducible. `plugin/skills/open-plan-pr/SKILL.md` went from 8167 to 8142 bytes, and `plugin/agents/synapse.md` from 1727 to 1724.

**Follow-ups, beyond scope.**

- https://github.com/brenpike/hivemind/issues/537: measure the numbers the request asked for on the final commit.
- https://github.com/brenpike/hivemind/issues/538: a digest check of the copied files.
- https://github.com/brenpike/hivemind/issues/501 is narrowed to the transport, with a comment posted on it.

**Recorded residual: the runner's copy has no digest check.**

- **Not covered.** The runner copies the `inputs_file` and `body_file` contents into their files, and nothing compares a copy with what the code built.
- **Bounded impact.** A bad inputs file breaks a field rule and is refused before the push. A bad body ships, but into pull request text the user sees and can edit before merge.
- **Ground.** The script has no expected digest to check against. Tracked as https://github.com/brenpike/hivemind/issues/538, after the user chose no digest now (Q6).
- **Narrowed 2026-11-18 (issue 592).** The inputs file no longer holds free text, only a title with no double quote or backslash and the draft flag, so its validity no longer rests on copying free text. A copy mistake in the raw body or comment file changes only its text. Still tracked as https://github.com/brenpike/hivemind/issues/538 (see Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592)).

**Recorded residual: the relayed `pushed:` line is the runner's copy.**

- **Not covered.** The stop reads `pushed: yes` or `pushed: no` from the relayed stderr.
- **Bounded impact.** A changed line changes only the stop's wording. The next action comes from the blocker line, and taking the step again pushes the same commit and reuses the pull request open on it.
- **Ground.** Every relay is the runner's copy (ADR-0037 Risks), and `--expect-commit` binds the push itself.

**Recorded residual: Markdown forms outside the neutralizer render.**

- **Not covered.** Headings and emphasis in planner text render as Markdown.
- **Bounded impact.** Neither pings a user, or links or closes an issue: mentions, issue references and URLs sit in code spans, HTML characters are escaped, and `[` and `]` are escaped, so no link, image or reference definition forms, whatever its destination.
- **Ground.** Escaping every Markdown form would make the body hard to read for the reviewer it is written for. The neutralizer covers each form whose effect reaches beyond the pull request.
- **Narrowed 2026-11-06.** GitHub review finding https://github.com/brenpike/hivemind/pull/539#discussion_r4489032333 showed that `[x](/o/r/issues/7)` and a protocol-relative destination linked an issue, since the neutralizer keyed links on a URL scheme. The fix escapes the link syntax itself rather than listing destination forms, and tests pin relative, protocol-relative, image and reference-style links.

**Recorded residual: the comment stays in the JSON inputs file.**

- **Not covered.** The reuse comment still travels as a JSON field, and on the skill path the agent writes that JSON itself.
- **Bounded impact.** An invalid inputs file is refused (`inputs file is not valid JSON`) before any change. On the workflow, code serializes it and the runner writes the string as is.
- **Ground.** The comment posts only on a reused pull request. Moving it out would add a third file, flag and hook form for a failure the script already refuses.
- **Closed 2026-11-18 (issue 592).** A runner copy of the comment JSON did break the inputs file, and the refusal still stopped the run. The comment now goes in its own raw file, passed with `--comment-file` (see Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592)).

**Recorded residual: a first file is left when the second Write fails.**

- **Not covered.** When the second Write fails, the runner or the skill runs no command, so the file written first stays.
- **Bounded impact.** It sits under `.hivemind/` and holds only text built for the pull request. A retry or rerun writes both files at new paths. A checkout that does not ignore `.hivemind/` sees it as untracked, and the next dirty check refuses until it is removed.
- **Ground.** Only the script deletes the files, and it must not run after a failed Write. The runner holds Write and the exact runner commands, and no delete.
- **Extended 2026-11-19 (issue 595).** The molt files have the same residual. The commit runner writes up to three files and the skill up to four, so a failed later Write leaves each file written before it. They sit under `.hivemind/` and hold only the fixed type, scope and breaking values, the commit subject, the file list or the body, and a retry or rerun writes every file at a new path (see Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595)).

**Recorded residual: invalid UTF-8 in the body becomes U+FFFD.**

- **Not covered.** `jq -R` replaces each invalid UTF-8 sequence of the body file with U+FFFD, so such a body is changed, not refused.
- **Bounded impact.** The workflow body is a JavaScript string and the Write tool writes text, so neither path produces invalid UTF-8. A replaced sequence shows as a visible character in editable pull request text and adds no control character.
- **Ground.** That is how jq reads raw input. A separate byte check would guard a case the Write tool does not produce.
- **Closed 2026-11-19 (local review finding da9b2eac).** The body, and every other caller-written file of `molt.sh` and `open-plan-pr.sh`, is now read back byte for byte, and a file that is not valid UTF-8 is refused with a fixed blocker (see Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595), "Local review finding da9b2eac").

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-06: a local review fix that fails its check is undone (issue 496)

This amendment covers https://github.com/brenpike/hivemind/issues/496. The local reviewer's contract did not say whether a fix that fails its check is undone or left in the tree. Under invariant 1 a leftover edit stopped the run at the commit script after local review, which named the paths but not the finding.

**The change.**

- **The undo.** Step 7 of `plugin/agents/local-reviewer.md` undoes a fix that fails its check. The reviewer restores only the files that fix touched to `HEAD`, and removes any file it created. The fix goes `regressed`, never resolved. So does any earlier fix of the same iteration that this restore undid. Amended 2026-11-06 (GitHub review thread https://github.com/brenpike/hivemind/pull/540#discussion_r4493063020): an earlier fix of the iteration in a restored file is undone whole, all its files restored and any it created removed, and so on for each file that restores, so no `regressed` fix keeps part of its edit in the tree. Root cause: the restore worked per file while `regressed` named a whole fix, so an earlier fix of files A and B lost its A part to a later failing fix of A, kept its B part, and went to the step-8 checkpoint half applied while `undone_fixes` called it undone. Eliminated class: the undo unit is the fix, never the file, so a fix is either whole in the tree or wholly gone.
- **The report.** The Output Contract gains a required `undone_fixes` list: the `regressed` findings, each with `finding_id` and `title`, copied as data, at most 50, empty when none. `REVIEW_SCHEMA` (`review-schema.js`) requires it too, beside `rejected_findings`.
- **The run.** A held local review gate's note gives the code-built count of undone fixes after the rejected findings (`describeHeldCounts`, `review.js`). The final complete message and the pull request record list each undone fix by its short id under "The findings whose fix it undid:", in the block of `buildRejectedFindingsBlock`. The planner never receives `undone_fixes`, as it never receives `rejected_findings`. Amended 2026-11-06 (local review finding 0f6d3394): the run keeps both lists across every review of the run (see "Local review finding 0f6d3394" below).
- Rows SD-33, SD-39, SD-45 and SD-55 name the new rules.
- Patch, 7.6.3.

**User decision.**

- **2026-11-05.** The user chose this change as item 7 of the initiative plan.

**Why undo, not leave or commit.**

- **Leave.** A failing edit left in the tree is swept into the next commit, or the next commit refuses it.
- **Commit.** The caller validates every commit the loop leaves. A failed fix that is committed fails there.
- **Each validated fix is still committed.** The loop cannot reach `clean` without its fix commit, because step 3 reviews only the committed HEAD.
- **The no-progress guard.** It returns `clean` instead of re-running the same review.
- **The step-9 early exit.** It is advisory, never a forced stop.

These rationales were cut from `plugin/agents/local-reviewer.md` to pay for the new text. They live here now.

**Scope of the undo.** The undo restores only the files of the fixes it undoes, and touches no other path. This is consistent with `plugin/governance/safety-rails.md` (Git Safety). The destructive fix gate is unaffected, because an undo is not a fix.

**Prose budgets.** No raise. `plugin/agents/local-reviewer.md` went from 18265 to 18252 bytes, under its budget of 18267. The standard-delivery built prose went from 43271 to 43255 characters, under its budget of 43800. analysis-only stays at 15359. The offset: `buildReviewSchema` derives the `REVIEW_SCHEMA` required list from its always-present property keys, instead of listing them again.

**Recorded residual: one restore can undo an earlier fix of the same iteration.**

- **Not covered.** An earlier fix of the same iteration in the same file passed its check. Restoring that file to `HEAD` undoes it too, whole, its other files included.
- **Bounded impact.** That fix goes `regressed` and is named in `undone_fixes`, and none of its edit stays in the tree, so the user sees it in the gate note, the final message and the pull request record. No failing edit is committed.
- **Ground.** Restoring whole files to `HEAD` is the undo that leaves no failing edit. Keeping the earlier fix would need the loop to track each fix's edits apart.

**Recorded residual: a failure the fix did not cause still undoes it.**

- **Not covered.** With `caller_validates` false or absent, the check is the project-wide Validation Procedure. A failure there that the fix did not cause still undoes the fix.
- **Bounded impact.** The fix is named as undone, and its finding stays for the next review. The tree is left as it was at `HEAD`.
- **Ground.** A project-wide result does not show which failure a fix caused.

**Recorded residual: a regressed finding gets no second fix.**

- **Not covered.** The loop does not try a second fix for a `regressed` finding.
- **Bounded impact.** The finding is named in `undone_fixes`, so it reaches the user and the pull request record.
- **Ground.** The ledger's status transitions have no edge out of `regressed`. Adding one would grow the fix ledger contract.

**Recorded residual: stop exits do not name rejected findings or undone fixes.**

- **Not covered.** Only a held gate's note, the final complete message and the pull request record name rejected findings or undone fixes. A stop exit's message does not.
- **Bounded impact.** The undo still ran, so no failing edit is left. The fix ledger at `ledger_path` records each `regressed` entry. A stop the run goes on from keeps both lists for the final message and the pull request record.
- **Ground.** Each stop message names its own cause and next action. Adding the list to every stop exit would grow each message for a case the ledger already records.

**Recorded residual: the github-reviewer has the same gap after the pull request.**

- **Not covered.** `plugin/agents/github-reviewer.md` does not say whether a post-PR fix that fails its check is undone. It is not changed here.
- **Bounded impact.** Post-PR remediation is not on the script engine yet (see Deferred items), and the user sees every pushed commit on the pull request.
- **Ground.** Issue 496 names the local reviewer only.

**Recorded residual: the undo assumes no one else edits a fixed file during its fix.**

- **Not covered.** The undo restores the fix's files to `HEAD` with no snapshot taken before the fix. If the operator, or another program run as the same user, edits one of those files between the fix and its check, the restore discards that edit too. Output the check itself creates is not removed by the undo.
- **Bounded impact.** The run goes one step at a time on a clean tree (invariant 1), and no wave worker runs during the local review gate, so no other step of the run edits these files. Output the check creates is left in the tree, and the commit script after local review refuses it and stops the run, naming the paths. No failing edit is committed.
- **Ground.** Outside the threat model: an edit by anyone else to a file during its local review fix is not a failure this loop defends against. Hardening it would need a per-fix snapshot and ownership check, which grows the loop's surface.
- **Decision.** Taken by the run, not the user, under `plugin/governance/decision-autonomy.md` (Review Calls), on 2026-11-06, for local review finding 47411cae ("Undo has no ownership-safe path snapshot"). The pick kept the undo as it is and recorded this residual. The run lists it for the user to veto before merge.

### Local review finding 0f6d3394: the run keeps the lists of every review (2026-11-06)

**The finding.** The final message and the pull request record listed the rejected findings and undone fixes of one review only. A run with a replan or a rerun lost the lists of the earlier reviews.

**Root cause.** The lists lived in the per-pass gate loop state (`runGates`). The loop wrote them only when a review held the gate. A replan, a root cluster, `stop_replan`, the `maxReplans()` stop, `stop_rerun`, a diminishing ask, a question or take rerun, and a review rerun after a review commit all dropped or overwrote them. `rejected_findings` inherited this from trunk (see the issue 448 amendment). `undone_fixes` copied it on this branch.

**The change.**

- **Where the lists live.** `createRunState` holds `run.rejected` and `run.undone`.
- **When they are kept.** `keepReviewLists(run, review)` runs in `runReviewGate` whenever `describeReviewProblem` returns undefined. It runs before `runCommitStep` and before routing.
- **How they merge.** Each list is a first-seen union by `finding_id`.
- **Who reads them.** The held note (`describeHeldCounts`) and the run record (`hasListedFindings`, `buildRunRecordParts`, `finishDeliveryComplete`) read the run lists.

**Class eliminated.** No `exit_reason`, route, pass boundary or later review can drop the lists of a usable review. There is no conditional write and no per-pass reset.

**Resume.** The lists are rebuilt by replay of cached results. Nothing new is persisted. The planner boundary is unchanged: `projectReplanReview` still drops both lists.

**Finding f3ae254e.** The word "every" is dropped from both list texts, in `plugin/agents/local-reviewer.md` and the `REVIEW_SCHEMA` descriptions. A review lists at most 50, and its ledger holds the rest. The run lists have no cap beyond the union. The chat fit and the pull request size stop bound them. A finding raised again at moved lines gets a new id and is listed again.

**Prose budgets.** No raise. `plugin/agents/local-reviewer.md` went from 18252 to 18250 bytes, under its budget of 18267. The built standard-delivery prose went from 43255 to 43253 characters, under its budget of 43800. analysis-only stays at 15359. Rows SD-45 and SD-55 are updated.

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-06: a worker deletes only its own paths (issue 502)

This amendment covers https://github.com/brenpike/hivemind/issues/502. In run `wf_e6edca82-34c` the `work-4-STEP-006` drone deleted the shared session scratchpad folder while a sibling worker's bite test was writing `bite.out` under it. The harness flagged it as "Interfere With Workloads". The wave rules kept in-repo scopes disjoint and forbade tree-mutating git and repo-global mutations, but they said nothing about deleting outside the repo.

**The change.**

- `plugin/governance/definitions.md` (Bash Command Discipline) gains one rule: "A worker deletes only files and empty folders in its assigned scope or created by its own task, in or out of the repo, each by name."
- `plugin/agents/drone.md` already follows that section. `plugin/agents/changeling.md` now follows it too, in its Design Rules.
- The wave worker prompt (`buildWorkerPrompt`, `waves.js`) is data only, and row SD-14 points at the agent files. So the built scripts are unchanged.

**The cuts that pay for it.**

- **The Bash Command Discipline lead-in.** It said that Claude Code prompts on a write outside the working directory and matches each subcommand of a chain on its own. The rationale lives in the ADR-0010 Findings.
- **": it forces a prompt for the whole chain".** Cut from the same section. Its rationale also lives in the ADR-0010 Findings.
- **The changeling.md Review Remediation sentence.** It restated the External Content Boundary and the Destructive Fix Confirmation Gate, which the agent loads from `plugin/governance/security-policy.md`. The rules live there.

**Prose budgets.** No raise. `plugin/governance/definitions.md` went from 7084 to 6980 bytes, under its budget of 7084. `plugin/agents/changeling.md` went from 4460 to 4434 bytes, under its budget of 4460. `plugin/agents/drone.md` stays at 6063 bytes. The built standard-delivery prose stays at 43253 characters.

**Options ruled out.**

- **A per-worker scratch directory named in the wave prompt.** It adds built prose, and the harness owns the scratchpad path.
- **A bullet in the overlord.md wave and parallel safety rules.** It reaches only the overlord's own wave delegations.
- **A new governance heading.** It adds more surface than one bullet.

**Recorded residuals.**

- **A tool that wipes a fixed shared path.** A tool the worker runs that itself deletes a fixed shared path is not checked.
- **A move or an overwrite.** Moving or overwriting a sibling's file is not covered by the delete rule.
- **Lazy loading.** Workers load a cited section only when the task reaches the rule citing it, so a worker may run `rm` without reading the section. This is the same exposure as the other Bash Command Discipline rules.

**Pin.** `tests/policy/safety-worker-deletion-scope.json`, and a section-scoped check in `tests/workflow-scripts/agent-loads.test.mjs`.

**User decision.** The user agreed the direction: the rule lives in Bash Command Discipline, and the worker agent files cite it.

### Local review finding 72b906b8: a folder is deleted only once empty (2026-11-06)

**The finding.** The first rule keyed on who created a path. So a worker could delete a folder it created after a sibling wrote into it. For example, two workers given the same prompt can pick the same scratch folder name.

**Root cause.** It came in on this branch. The rule checked the delete target, and owning a folder says nothing about the files a sibling later put in it.

**The change.** Each removed item is checked: a file by name, and a folder only when it is empty. So `rmdir` refuses a folder a sibling wrote into, at any depth and at any time. There is no recursive or pattern delete. This is the same key as "by name" in the issue 488 amendment.

**Class eliminated.** No delete removes a file the worker did not create or was not assigned, through any folder that holds it. The key is the worker's own record of what it created, not a listing of a shared folder.

**Bound.** An empty folder the worker created can be removed just before a sibling's first write into it. That write then fails, and no file is lost. A file of the same name stays under the residual "A move or an overwrite".

**Options ruled out.**

- **A folder only when everything in it is the worker's own.** A check and then a recursive delete races a sibling's write.
- **A descendant clause on the old rule.** It completes a known set and keeps the path as the key.
- **Unique scratch folder names set by a rule.** It adds prose, and the user chose to accept the bound instead.

**The cut that pays for it.** Bash Command Discipline drops the wait-loop sentence "Agents enforce this at runtime; no static lint can see a runtime tool call." The bullet already binds agents.

**Prose budgets.** No raise. `plugin/governance/definitions.md` went from 7045 to 6980 bytes, under its budget of 7084. `plugin/agents/drone.md` stays at 6063 bytes and `plugin/agents/changeling.md` at 4434. The built standard-delivery prose stays at 43253 characters.

**Pin.** The pattern in `tests/policy/safety-worker-deletion-scope.json` and `DELETION_SCOPE_CLAIM` in `tests/workflow-scripts/agent-loads.test.mjs` carry the new rule. Both were proven to bite, red then green: dropping "empty " and dropping ", each by name" each fail both checks.

**User decision.** The user chose option A: accept the re-key, and record the empty-folder race as the rule's bound.

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-06: no user stop before the pull request (issue 541)

This amendment covers https://github.com/brenpike/hivemind/issues/541. A session in another project stopped before the pull request and asked the user to open it. It printed "... In the test run, 24,949 of 24,950 tests passed. The one failure was a timeout ... This branch doesn't touch that file, and run on its own it passes ... Open the PR? (Yes / No)".

**Where the stop came from.** The message is first person and ends "(Yes / No)". That is not the shape of the script engine's code-built brief, which ends "Reply with an option, like A, or in your own words." (`plugin/workflow-src/lib/brief.js`). It was the overlord's own judgment, almost certainly on Instinct. Three rules met there: the Instinct rule "PR only on a commit validation passed on", the Validation Procedure running each command once, and Tier-B validation remediation surfacing when unresolved. A resumed state-machine run at `pr_confirm` could print the same.

**Root causes.**

- **The state machine.** The `pr_confirm` user gate in `plugin/workflows/standard-delivery.json` stood in for a gate rerun the state machine never had.
- **The slow case.** `plugin/governance/definitions.md` (Validation Procedure) had no rule for a test case that hits its own time limit under full-suite load, in a file the branch does not change.

**Decision 1: a gate check replaces the user gate.**

- **The state.** The state machine gains the `gate_check` decision state, owner overlord. Its outcomes: `held` goes to `open_pr`, `rerun` to `validate`, and `blocked` to `blocked`. The definition version goes from 6 to 7.
- **The routes.** `local_review` `clean`, `diminishing_returns_decision` `taken`, and `local_review_decision` `skipped` and `held` route to `gate_check`. `pr_confirm` is removed.
- **The check.** `validate` records `event.outputs.commit`. `gate_check` sends the run back through `validate` when a commit moved the head after validation passed.
- **Local review is not rerun.** It held on the fix commit. This matches the script's row SD-41.
- **Closed by construction.** A test asserts that no path from `plan` reaches `open_pr` without `gate_check`, and that the only user gates are `brood_confirm` and `question`.
- **No loop.** On the state machine only the local reviewer commits after validation. So there is at most one rerun.

**Decision 2: the slow-case rule.**

- **Home.** `plugin/governance/definitions.md` (Validation Procedure): a test case that hits its own time limit in a file the branch does not change runs once more alone. If it passes, it counts as passed, and the PR body lists the case as slow.
- **Script copy.** `slowCaseSentence()` in `relay.js`. A git block of `plan.base` in the validate prompt. A `slow` field allowed only on `passed`, at most 20 cases of at most 200 characters each. `gates.slow`. A neutralized `slow_tests` part after the gates in the pull request body and comment.
- Rows SD-19, SD-25 and SD-45 name the new rules.

**Options ruled out for decision 2.** Rerunning the whole command, a per-runner output parser, and treating a case timeout as a Transient Failure.

**The stop inventory.** Each engine's stops before the pull request, after this change:

- **Script engine.** It has no pull request confirmation. Its pre-PR stops are the `external_effect`, destructive and injection hard stops; `version_bump_indeterminable`; the fix-limit and gate-rerun-limit asks; `step_stop`; and auto decision kinds at level high. Amended 2026-11-07 (issue 549, PR 2): the gate-rerun limit opens a draft PR and asks nothing. The validation fix limit and the version fix limit still ask.
- **Instinct.** The start-of-run engine-or-Instinct ask (ADR-0039 D6) is not a PR stop.
- **Reflex.** It takes the same validation path, fixed by decision 2.
- **State machine.** `pr_confirm` is removed. `question` and `brood_confirm` stay.

**Brood.** Unchanged. Children run the script (slice 4), and a state-machine child arises only on resume (ADR-0039). ADR-0007 children run through the pull request.

**Decisions taken by the overlord.**

- **After a local review commit only validation reruns.** `version_bump_decision` does not rerun, because a rerun could bump twice.
- **No new rule in `plugin/governance/workflow.md`.** It gains no "never ask before a PR" rule. Continuous Execution already forbids pausing.
- **The stale refused-launch paragraph.** The paragraph in `web/functionality.html` is tracked as issue 544.

**Version.** Patch, 7.6.6. It is a fix: it removes a stop the user never asked for. Resumed version-6 runs meet the version-skew doors. Precedent: the 7.0.5 and 7.1.2 definition-version patch bumps.

**Prose budgets.** No raise. `plugin/governance/definitions.md` went from 6980 to 6969 bytes, under its budget of 7084. `plugin/agents/overlord.md` went from 38977 to 38788 bytes, under its budget of 39056. The built standard-delivery prose went from 43253 to 43594 characters, under its budget of 43800. analysis-only stays at 15359.

**Recorded residual: the slow-case call is judgment.**

- **Not covered.** Whether a failure is the case's own limit, and whether the branch changed its file, is the validating agent's judgment. A slowdown in code under test can pass when the case passes alone.
- **Bounded impact.** The PR lists every slow case, and a human reviews it before merge.

**Recorded residual: the version decision is not rerun after a reviewer commit.**

- **Not covered.** The state machine does not rerun `version_bump_decision` after a local reviewer commit.
- **Bounded impact.** That state decides whether to bump, not whether the branch holds the right version. The local reviewer escalates versioning findings, and the pull request shows the version.

**Recorded residual: post-PR validation edits no PR body.** Post-PR validation (`github-reviewer`, `validate_postpr`) applies the rerun, but edits no pull request body.

**Local review finding a729e35c.** `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings), its pin `tests/policy/safety-recorded-decision-repeat.json` and the `CONTEXT.md` entry Repeat Finding said a reviewer lists a repeat for the user before the PR. That never held for the GitHub reviewer, and after decision 1 it no longer holds for the local reviewer. All three now say before the merge, the point both reviewers meet: the local reviewer's repeats go in the PR body, the GitHub reviewer's in its thread reply. Rejected: the finding's "in the PR body, before the merge", which is wrong for the GitHub reviewer. A later finding that asks for that wording repeats this decision. The doctrine went from 19906 to 19905 bytes, under its budget of 19906: "merge" adds 3 bytes, and "naming the run as decider", the wording of `plugin/governance/decision-autonomy.md` (Review Calls), cuts 4.

**Other ADRs.** ADR-0038 gains three dated notes: its `plugin/agents/overlord.md` consumer line, where the repeat rejections go in the PR body, the residual "Matching a repeat is judgment", and decision 4, where a reviewer lists a repeat before the merge.

It updates these places in place, each with a dated note:

- Deferred items: the state-machine gates row.
- Amendment 2026-10-23: local review holds the pull request on every path, "Recorded residual: state-machine gates".
- Amendment 2026-10-24: brood children on the script engine (slice 4), the bullet "The state machine stops before the pull request (definition version 5)".
- The same amendment, the bullet "Disposition of the #409 review comments".
- Amendment 2026-11-01: the push and PR scripts require the expected commit (issue 494), the bullet on the commit the overlord passes on every current-engine push.

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-06: the workflow prose budgets move into the CHECK 18 budget file

The amendment for issues 504 and 497 left one move out: the per-workflow prose budgets lived in the `PROSE_BUDGETS` literal in `tools/build_workflows.mjs`, so raising one was a reviewed edit to that file with no recorded approval. This tools PR moves them into `tests/policy/prose-byte-budget.json`, where `tools/policy_check.sh` CHECK 18 already checks every Markdown prose budget raise against the merge-base.

**The change.**

- **The key form.** Each workflow has one key, its built script path `plugin/workflows/<id>.js`, beside the Markdown keys of the same flat object. Planner decision Q1 chose this form.
- **The CHECK 18 scope.** A key matching `CHECK18_WORKFLOW_KEY_CLASS` (`plugin/workflows/<name>.js`) is a built workflow's prose budget. Its unit is characters of the built script's string and template literals, not bytes. So CHECK 18 skips it in its size, 5% slack and covered-file rules: the build measures and enforces the count, and the workflow-scripts suite checks the 1,000 margin and the key set. No covered file is required, since a draft key names a script that is never written. The raise check covers a workflow key like any key, so a raise with no user-approved entry in `tests/policy/prose-budget-raises.json` fails against the merge-base. The merge-base has no workflow keys, so this PR adds them with no raise entry. CHECK 18 rejects a repeated key, which `JSON.parse` would silently resolve to the last one. Text: `tools/policy_check.sh` (CHECK 18 and its canaries).
- **The builder read.** `readProseBudgets` reads `PROSE_BUDGET_FILE` through `readSource`, the build's only file read, and keeps only the keys of the form `builtPathFor(id)`. Every other key is left out. A workflow id with no key fails the build, naming the id and the key to add. A workflow value that is not a non-negative safe integer fails the build, naming the file and the key. The built scripts are byte-identical. Text: `tools/build_workflows.mjs` (`PROSE_BUDGET_FILE`, `readProseBudgets`, `assertProseBudget`).
- **The test rewrite.** `tests/workflow-scripts/build.test.mjs` no longer rewrites the `PROSE_BUDGETS` literal by regex. Each scratch copy that builds copies the budget file, and a test that needs other budgets writes them into the scratch copy's file (`writeScratchBudgets`). `buildWithSurfaceKinds` in `tests/workflow-scripts/standard-delivery.test.mjs` copies the file too. New tests cover a non-integer workflow value and Markdown keys the build ignores. A draft with no budget still fails with "no prose budget".
- **The validate.sh route.** `tools/validate.sh` sends `tests/policy/prose-byte-budget.json` to the workflow-scripts suite as well, and it keeps its policy suite route by union, so a stale or missing workflow key cannot pass a `--changed` run. The `--self-test` probe list names the file.
- **The literal value pin is dropped.** The build test no longer asserts the values 16050 and 43800. It asserts one workflow key per workflow id and each budget within 1,000 of the measured count. A value now changes only in the budget file, where CHECK 18 holds a raise to a recorded approval. Planner decision Q2 chose this.

**Prose budgets.** No raise. `plugin/workflows/analysis-only.js` stays at 16050 and `plugin/workflows/standard-delivery.js` at 43800.

**Version.** No bump. Only `tools/`, `tests/` and `docs/` change, and no `plugin/` file or built byte changes.

**`plugin/agents/overlord.md` stays unedited.** Its Tier A line "raising a prose byte budget in `tests/policy/prose-byte-budget.json`" already covers a raise of any entry in that file, a workflow key included, though a workflow budget counts characters, not bytes.

It updates these places in place, each with a dated note:

- Amendment 2026-10-26: the delivery engine shrinks and splits into modules (issue 459), the bullet "The prose budget".
- Amendment 2026-11-06: scope questions name only limits the user stated, and an option beyond the request is never taken (issues 504 and 497), the paragraph "Not folded".

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-07: a planner check slip goes back to the planner, not to the user

**Root cause.** Every planner check slip went through `stopDelivery` with next action `report`: the run's own step failed, and the user was told to reply to try once more. Each earlier fix closed one check: the branch taxonomy (issue 467), the title type (issue 469), the `closes` numbers (issue 491). The latest instance: a plan title `docs: ...` tripped the typed-title check, and the user had to reply for a slip the planner could fix alone.

**Decisions.**

- **Strip the matching type.** `normalizePlanTitle` (`checks.js`) cuts the plan's own commit type from `plan.title` on a copy of a complete result that fits its schema. The agent result is never changed. A title with a different type, or with a `!` on a plan that is not breaking, stays a problem.
- **Bounded retry of 2.** A plan or revise result that fails the plan check is asked again, with its first prompt, one fix line and a `check` data block holding the exact problem and up to `maxListedItems()` schema errors. Labels: `plan-P-fix-N`, `revise-R-fix-N`. `maxCheckRetries()` is 2.
- **Terminal report on exhaustion.** A result still failing after 2 retries ends the run, terminal with next action `report`, with the cause "... It stayed after 2 retries." (`describeCheckLimit`).
- **The scope step is the same class.** `runScopeStep` (`scope.js`) retries a non-null result that fails `SCOPE_SCHEMA` the same way, label plus `-fix-N`, and ends the same way.
- **The start-branch stop comes before the planner.** A run that started on a non-trunk branch outside the Branch Taxonomy cannot deliver on any plan branch, so it stops before planning with the fix line, and no planner call is spent.
- **A blocked outcome with no reason is retried.** A planner blocked outcome that fits its schema and gives a reason is the planner's own call and pauses with the fix line, unchanged. With no reason it is a slip, so it is retried.
- **Unchanged.** A null result, an agent failure, still ends with `run_again`. A blocked outcome with a reason is unchanged.
- **A new module.** `checks.js` holds the retry code, because `plan.js` would pass the 600-line source limit. Amended 2026-11-07 (issue 549, PR 2): the shared retry code moved to `lib/retry.js`, which analysis-only also uses.
- **A bounded check block.** A schema error names only schema text, except an unexpected key, the one value an agent writes into it. `describeUnexpectedSchemaKey` (`lib/schema.js`) now names that key as is only when it is 1 to 64 letters, digits, `_` and `-`, else its first 64 code units JSON-encoded. So every error in the check block, and every retry prompt, has a bound the schema sets, whatever key the agent writes.

**Options ruled out.**

- **Normalizing other checks.** Each check differs, and a cut that guesses another field's meaning can change what the planner decided. Only the title type has exactly one safe repair.
- **A new pass per retry.** A pass reruns facts and scope, and costs far more than one planner call.
- **Unbounded retry.** A result that never fits would loop.
- **A prose budget raise.** The new strings fit by rewording three existing ones (below).

**Surface account.**

- **Added.** The `check` data block, the `-fix-N` labels, `normalizePlanTitle`, `isFixablePlanResult`, `buildCheckFixPrompt`, `describeCheckLimit`, `callCheckedPlanner` and `typedTitlePattern` in `checks.js`, `describeStartBranch` and `describeTaxonomyMiss` in `plan.js`, and `maxCheckRetries()` in `main.js`.
- **Removed.** The report pause for a planner call: a check slip no longer asks the user.

**Reworded strings, to stay in budget.**

- `plan.js` outcome description: 'blocked only when the delivery cannot be planned at all.' became 'blocked only when no plan is possible.'
- `plan.js` replan line: 'This is a new plan in a run that already started: the replan block says why.' became 'A replan of a started run: the replan block says why.'
- `waves.js` worker outcome description: 'needs_replan when the plan must change before the step can be done.' became 'needs_replan when the plan must change first.'

**Figures.** Built prose 43647 of budget 43800 (was 43594). Built length 189814 of 190000. `plan.js` is 592 lines. No budget raise.

**Recorded residuals.** Other stops that say "retry?" stay. They are not the same class:

- **Runner relays for side-effect scripts.** A retry could repeat the side effect, under the issue 457 no-retry decision.
- **The scan.** The shared `lib/facts.js` and the security step.
- **Worker and fix-round results.** The edited files and whether the commit ran.
- **Validation.**
- **Local review.** The reviewer commits.
- **A mid-run unschedulable plan.** At `waves.js`.
- **Runner blockers with no reason.**

**Bounded impact.** Each still stops with no change to the repo or user work.

Amended 2026-11-07 (issue 549): the stops that said "retry?" with a `report` or `run_again` lead (issue 548) now end the run blocked and ask nothing (see Amendment 2026-11-07: the closed Ask Set (issue 549)).

**Version.** Patch, 7.6.7. It is a fix: it removes a user stop the planner can close alone.

It updates these places in place, each with a dated note:

- Amendment 2026-10-29 (issue 457), the bullet "Q1 of this plan, option A, with one retry rule".
- The branch taxonomy bullet (issue 467).
- The bullet "Request title types outside the classifications" (issue 469).
- The `describePlanProblem` bullet on `closes` (issue 491).

The rest of ADR-0037 is unchanged.

## Amendment 2026-11-07: the closed Ask Set (issue 549)

This amendment covers https://github.com/brenpike/hivemind/issues/549. A run asked the user six times in a row about calls it could take itself. The set of reasons that could ask was open: every new caution signal added a question.

**Root cause.** `decide()` (`plugin/workflow-src/lib/decide.js`) is the one gate, but its set of ask reasons was open-ended. Each caution signal became a user question, and a signal folded into another reason asked under that reason. In run wf_d1cc3369-306 the user was asked six times:

- Asks 1, 3 and 5 were `beyond_request`. An option went beyond the request, and `decide()` asked, however small the step was.
- Asks 2, 4 and 6 were `repeats_surface`. `buildRemediationPlanBrief` (`briefs.js`) folded it into `gate.architectural`, so it asked under `gate_architectural`.
- The two kinds alternated in a loop. Each approval covered only the plan file the user was shown, so each replan could fix only that file. The next review found the next file, and the run asked again.

**Decisions.**

- **Two closed lists.** `askReasons()` is `hard_stop`, `table_surface`, `gate_irreversible`, `gate_architectural`, `gate_safety` and `no_recommendation`. `listReasons()` is `beyond_request`, `outside_limits` and `repeats_surface`. A well formed brief of a known kind asks only for a reason in `askReasons()`. Amended 2026-11-18 by issue 587: `repeats_surface` is removed from `listReasons()`, now `beyond_request` and `outside_limits`; it folds into `gate.architectural` and asks (see Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587)).
- **`decide()` takes `listed`.** `decide({kind, level, brief, listed})`, with `listed` an optional array of caller names from `listReasons()`; any other name throws. A take returns `{action: 'take', reason: 'auto', listed}`, the names that hold in `listReasons()` order. `beyond_request` is read from the recommended option, the others from the caller. A listed name never makes `decide()` ask. `callerAskReasons()`, the `askReason` input and `decisionReasons()` are removed.
- **Check order.** `hard_stop`; `malformed_brief`; `recommendation_not_an_option`; `unknown_kind`; `table_surface`; `bad_cell`; `gate_irreversible`; `gate_architectural`; `gate_safety`; `no_recommendation`. The first that fires asks.
- **Beyond the request is taken and listed.** A recommended option with `beyond_request` true is well formed only with strength strong and effort trivial or small. Then it is taken and listed. Otherwise the brief is `malformed_brief`, and so is a brief with no option inside the request. The planner recommends the in-request option, and that option's summary names the expansion it leaves out. A review-found fix of the root cause is inside the request. No issue is filed.
- **A malformed planner question goes back to the planner.** `callCheckedPlanner` (`checks.js`) treats as fixable any planner question that `decide()` (kind `planner_question`) gives a reason in neither `askReasons()` nor `auto`. The planner is asked again with one short fixed sentence, under the retry bound of 2. The user is never asked a defect in a brief.
- **Surface flags and outside paths are listed.** `repeats_surface` is no longer folded into `gate.architectural`; only `grows_surface` is. `resolvePlanAcceptance` (`plan.js`) passes `outside_limits` when a plan path is outside the limits and `repeats_surface` when `plan.remediation_gate.repeats_surface` holds. The acceptance is taken and listed for veto before merge. The planning pause lead names no outside path, so `describePlanLine` drops `outsidePaths` and `describeLimitsReason`; the acceptance problem gives their count when it fits. Amended 2026-11-18 by issue 587: `repeats_surface` is folded into `gate.architectural` again and asks, so `listReasons()` is `beyond_request` and `outside_limits`, and only `outside_limits` is listed (see Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587)).
- **Only two stops ask.** `stopDelivery` ends the run blocked when a cause is terminal or an agent failure, or when the lead action is neither `approve` nor `fix_cause`. So a `report`, `run_again` or `answer` stop ends blocked, and only `approve` and `fix_cause` ask. `buildStepStopBrief(isReplan)` builds only the `fix_cause` brief. A `step_stop` ask carries `stop`, `approve` or `fix_cause`.
- **A runtime guard.** `pauseDelivery` throws on an ask whose reason is outside `askReasons()` or a `step_stop` ask whose `stop` is outside those two.
- **Taken decisions are listed.** A take entry records `{brief, kind, listed}`. `isShownDecision` (`record.js`) shows a routine kind (`plan_acceptance`, `remediation_plan_acceptance`, `gate_rerun`) when `listed` is not empty, and `pr.js` keeps `listed` in the pull request decisions. A listed decision reaches the final message and the PR body.
- **The same rule on the state machine.** The overlord question gate asks only an Ask Set question, per `plugin/governance/decision-autonomy.md` (Decision Tiers). It takes any other question's recommendation, journals it and runs the asking state again with the answer marked `decided_by: run`. The always-ask bullet for a stale trunk is removed: a stale trunk resolves by the `trunk_stale` row.
- **The Tier A section is the Ask Set.** `plugin/governance/decision-autonomy.md` says that on the script engine `decide()` asks only for the six reasons. The beyond-request and `repeats_surface` bullets are deleted. Tier B says each taken call is journaled and listed for veto before merge, and that branch work is undone by declining the PR.

**User approvals, 2026-11-07.**

- Reverse the 2026-11-04 decision that an option beyond the request is always asked. A strong recommendation of trivial or small effort is taken and listed; any other is a defect the planner fixes.
- Files outside the limits are taken and listed, not asked. This reverses the Amendment 2026-11-06 (issues 504 and 497) rule that they ask at every level.
- The loop-cap draft PR is deferred to PR 2. At the loop cap, today's behavior stands. Amended 2026-11-07 (issue 549, PR 2): done, with the user's approval of 2026-11-07 in PR 2's amendment.
- No automatic issue filing.
- Not changed: the Engine-or-Instinct question (ADR-0039, D6).

**Options ruled out.**

- **Another narrow patch for each signal.** Each earlier fix removed one signal and left the open set, so the next signal asked.
- **A draft PR at the loop cap in this PR.** Deferred to PR 2, by the user.
- **Filing an issue for what a plan leaves out.** Ruled out, by the user.

**Enforcement.**

- **An exhaustive `decide()` test** (`tests/workflow-scripts/decide.test.mjs`). It runs every kind including a hard stop, every level, absent and unknown, every gate flag, every strength, `reversible`, `destructive` and `beyond_request` and effort of the recommended option, against every subset of caller names in `listed`. An ask's reason is in `askReasons()` unless it is a defect reason on a brief the planner check refuses, and a take is `auto` with `listed` in order.
- **A built-script scan, row SD-82.** It reads the built script and fails on a way to ask the user outside the Ask Set.
- **The runtime guard** in `pauseDelivery`.
- **A parity test**, `tests/workflow-scripts/ask-set.test.mjs`. The codes in the one line of `plugin/governance/decision-autonomy.md` Tier A that contains "`decide()` asks only for" equal `askReasons()`, in order.
- **A policy pin**, `tests/policy/safety-ask-set.json`, on the Tier A line and the overlord question gate.
- **A replay** of the run shape of wf_d1cc3369-306 in row SD-82: zero pauses, and the decisions in the PR body.

**Budget.** No prose budget raise. Figures: see CHANGELOG 7.6.8.

**Recorded residuals.**

- **analysis-only still asks `malformed_brief`.**
  - **Not covered.** That skill has no planner retry path, so a malformed brief still reaches the user.
  - **Bounded impact.** It is a question, not a change; the run writes nothing before it stops.
  - **Ground.** A retry path there is its own change.
  - Amended 2026-11-07 (issue 549, PR 2): closed. analysis-only retries a planner result that fails its check or brief (see Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2)).
- **State-machine receivers lack `decided_by`.**
  - **Not covered.** The receivers that record an answer do not read `decided_by`, so an answer the run took may be recorded as the user's.
  - **Bounded impact.** The journal and the final report still list the call, and the user can veto it before merge.
  - **Ground.** The state machine is slated for retirement in slice 5 of https://github.com/brenpike/hivemind/issues/409.
  - Amended 2026-11-07 (issue 549, PR 2): closed. `github-reviewer`, `github-review-loop` and the overlord `cerebrate` clause read `decided_by`, and `buildAnswerEntry` writes it.
- **The loop cap still asks.** Until PR 2, the loop cap keeps today's behavior.
  - Amended 2026-11-07 (issue 549, PR 2): closed. The loop caps open a draft PR; the fix limits that stay asks are named in PR 2's amendment.

**Version.** Patch, 7.6.8. It is a fix: it removes user stops the run can take alone.

It updates these places in place, each with a dated note:

- Amendment 2026-10-25 (issue 452, the remediation acceptance rule) and Amendment 2026-10-29 (issue 457, the stop path and its terminal allowlist).
- Amendment 2026-10-28: issues 472 and 460 (the outside paths in the planning pause lead).
- Amendment 2026-11-05: typed stop causes (the `step_stop` brief per type, `decide()` takes an ask reason).
- Amendment 2026-11-06: issues 504 and 497 (`beyond_request`, files outside the limits, the 2026-11-04 user decision).
- Amendment 2026-11-07: a planner check slip (its recorded residuals, issue 548).
- ADR-0039, decision 4.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/549, https://github.com/brenpike/hivemind/issues/548.

### Local review finding fd77890f: a bad listed value throws before any ask check (2026-11-07)

**The finding.** `decide()` checks the caller's `listed` value before the ask checks. So a bad value throws even where a hard stop, a table surface, a gate or a destructive option would ask. The built standard-delivery and analysis-only scripts keep the same order, and `decide.test.mjs` pins the throw for a hard stop too.

**Decision.** Keep the order. A bad caller `listed` value throws on every `decide()` call, before any check. The throw ends the run with an engine error, so it fails closed and never takes. Only engine code builds `listed`, from fixed names (`resolvePlanAcceptance` in `plan.js`), never from model or external text. A check after the ask checks would let a caller defect pass on every ask path and surface only on a take path. The order matches the throw on a missing schema.

**Repeat findings.** A later finding that contests this order is a repeat of this record, per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings). A finding where `listed` is built from model or external text is new.

**Decided by.** The run took this call, option A, per `plugin/governance/decision-autonomy.md` (Review Calls): a strong recommendation, reversible and not architectural. It is listed in the pull request body for the user's veto before merge.

**Prose budgets.** No change under `plugin/`.

### Local review finding 0c0cf284: the docs point to the Ask Set instead of copying it (2026-11-07)

**The finding.** `README.md`, `CONTEXT.md` and the site pages `web/index.html`, `web/functionality.html` and `web/benefits.html` said things about who the run asks and what it lists that disagree with governance. Some said every open question or reviewer question pauses the run. Some left out which review calls the run takes, per `plugin/governance/decision-autonomy.md` (Review Calls). Some said every taken call is listed, though some kinds of taken call are not listed; "Decisions on the PR" in `README.md` names them.

**Root cause.** Each docs surface copied the decision-autonomy rules in its own words instead of naming them, and each copy lost an exception. Earlier passes on this branch corrected one copy at a time on the same young surfaces, so the class stayed open.

**Decision.**

- **Who the run asks has one home.** It is `plugin/governance/decision-autonomy.md` (Decision Tiers, Review Calls). `README.md`, `CONTEXT.md` and the site pages name the closed Ask Set and point there. They never copy its members. An example uses "such as" and draws only on members with no exception: an irreversible call, an architectural call, a hard stop, a call with no recommendation.
- **What a script run lists has one docs home per published surface.** They are "Decisions on the PR" in `README.md` and the PR step of `web/functionality.html`. Each states which taken calls are not listed. Every other mention points there and never says every taken call is listed.
- **Only a copy of the rule is a defect.** A docs sentence outside those homes is a defect of this class only when it restates the rule itself, in one of three ways:
  - it copies Ask Set members beyond a "such as" example drawn from members with no exception;
  - it makes an every, all, any or no claim about which questions or calls ask or are taken, without naming the Ask Set;
  - it states which taken calls are listed outside the two listing homes.
- **A step fact is not a copy.** A step fact is a sentence whose subject is one named step, stop kind, decision kind, prompt or signal, and which says what it does: asks you, ends the run, or goes on without asking. It may stay without an Ask Set pointer. It is checked only against its own source: the workflow code, the agent or skill text, or the autonomy table row at the script engine's fixed default level. There are two reasons:
  - On the script engine every ask goes through `pauseDelivery`, whose guard refuses a reason outside `askReasons()`. So a script step fact cannot contradict the Ask Set.
  - Some asks the docs name are not Ask Set members, such as the engine-or-Instinct question in `plugin/agents/overlord.md` (### Stop Conditions). A pointer would mis-state them.

**Options ruled out.**

- **Another sentence-by-sentence correction.** Each earlier pass fixed one copy and left the others free to drift, so the next review found the next copy.
- **A test that scans the docs for copies.** It grows the surface, the same call ADR-0018 amendment 2026-11-06 item 3 made for the Reflex conditions.
- **An Ask Set pointer on every step fact.** It completes a known set of sites, mis-points asks outside the Ask Set, and leaves the next site for the next review.

**Repeat findings.** A later finding that asks a doc to copy the Ask Set members or the listing rule again is a repeat of this record, per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings). So is a finding that asks a step fact to point to the Ask Set, or to be removed. A finding that a step fact disagrees with its step's source, or that one of the two listing homes disagrees with governance, is new.

**Narrowed 2026-11-07.** Local review finding 6f875034 is the reason for the narrowing. It flagged accurate step facts as defects under this record's earlier bullet "A new copy is a new finding", which made any sentence outside the homes that states who is asked or what is listed a defect. That key was too broad, so the two bullets "Only a copy of the rule is a defect" and "A step fact is not a copy" replace it. The run took this call, and the call is listed in the pull request body for veto before merge.

**Version.** None. The change is docs only, outside `plugin/`.

**Prose budgets.** No change under `plugin/`.

No earlier text of this ADR changes.

## Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2)

This amendment covers https://github.com/brenpike/hivemind/issues/549, PR 2. PR 1 closed the Ask Set (see Amendment 2026-11-07: the closed Ask Set (issue 549)) and deferred four items.

**Root cause.**

- **Loop caps asked the user.** Each loop ended in a user ask at its cap: local review at max iterations, the break-fix-break stop, the replan cap, the gate rerun cap. Each ask offered the user nothing the run could not do alone: open the work as a draft and list what is open.
- **A service outage ended the run.** Local review blocked by an outside service (a usage or rate limit) stopped the run, though the service states when it is back.
- **analysis-only had no planner retry.** A malformed brief reached the user.
- **The state machine ignored `decided_by`.** A call the run took could be recorded as the user's.

**Decisions.**

- **A draft PR at the loop caps.** `review.js` returns `{draft: reason}` at `max-iterations-reached`, at break-fix-break, at the replan cap and, from `gates.js`, at the gate rerun cap. `runGates` keeps the first reason as `gates.draft`. The replan cap is checked before `decide()`.
- **Validation still must pass.** In draft mode the required gates are the configured gates minus review. Validation runs first, review never runs again, then the PR step. The rule "Open PR only when: plan complete, validation passed, version bump included if required, branch pushed" stays byte for byte. Review is waived only in draft mode.
- **The PR body.** `record.js` puts "This pull request is a draft: <reason>" first. After the gates part comes an external part "Findings local review left open:", one line per open finding (id and encoded title), only when there are any. `REVIEW_SCHEMA` gains `open_findings` (at most 50), kept in `run.open`. A gate with no hold renders "did not hold".
- **Asks that stay.** The validation fix limit, the version fix limit and the SD-17 worker `needs_replan` cap still ask. A draft must pass validation, and the run has no recommendation there, which is a real Ask Set member (`no_recommendation`).
- **injection-suspect stays terminal.** No draft.
- **analysis-only retries.** The planner is asked again, up to 2 retries, for a result that fails its check, fails its schema or holds a defect question (`hasDefectQuestion`). The code is the shared `lib/retry.js`, used by standard-delivery too. This closes the PR 1 residual.
- **Service limits are waited out.** Local review reports `retry_minutes` (an integer of 1 or more, allowed only under `blocked`). Each wait is capped at 60 minutes (`maxWaitMinutes()`), 6 waits per run (`maxServiceWaits()`). A stated time beyond the waits left, or no room to carry the resume args, opens the draft PR. The run pauses with `pauseForRetry`: `needs_user` false, `retry_minutes`, `resume_args`, a message. The overlord waits with one `sleep <retry_minutes*60>` Bash call run in the background, then resumes the same run with reply `retry` and asks nothing. The resume logs one answer entry for the run's own wait and reruns local review.
- **`decided_by` on the state machine.** `github-reviewer` and `github-review-loop` accept it in `user_answer`, the overlord `cerebrate` clause reads a `user_answer` marked `decided_by: run` as the run's decision, and `buildAnswerEntry` writes `decided_by`.

**User approvals, 2026-11-07.**

- The loop-cap draft PR, which changes the pinned PR gate: the open-plan-pr Do Not list and `plugin/governance/workflow.md` (PR Requirements) now bar a ready-for-review PR, not any PR, when local review did not hold.
- Take the recommendations of the plan.

**Options ruled out.**

- **An in-script wait.** The Workflow runtime has no wait primitive.
- **A sleeping runner agent.** It holds an agent for up to an hour and costs a runner slot.
- **A fresh relaunch.** It loses the run's state.
- **The reviewer waiting itself.** The reviewer is a bounded agent, not a scheduler.
- **Raising the built-size caps.** The user refused a raise. The built script was cut back instead, by merging duplicate code and shared literals, with no visible change.

**Enforcement.**

- **Rows SD-83 and SD-84** in `plugin/workflow-src/standard-delivery/contract.js`, with their tests in `tests/workflow-scripts/standard-delivery.test.mjs`.
- **analysis-only retry tests** in `tests/workflow-scripts/analysis-only.test.mjs`, and `tests/workflow-scripts/retry.test.mjs` for the shared code.
- **Re-pinned** `tests/policy/safety-pr-requires-local-review.json` and `tests/policy/safety-review-user-answer.json`, bite-proof per `tests/policy/README.md`.

**Budget.** Figures: see CHANGELOG 7.6.9.

**Recorded residuals.**

- **The state-machine loop cap still stops.**
  - **Not covered.** The state machine ends blocked at its loop cap and opens no draft.
  - **Bounded impact.** No change reaches the repo, and the user can resume.
  - **Ground.** The state machine is slated for retirement in slice 5 of https://github.com/brenpike/hivemind/issues/409.
- **A reused ready PR stays ready.**
  - **Not covered.** When a ready PR already exists for the branch, the run reuses it. It is not turned into a draft, and its comment carries the draft part.
  - **Bounded impact.** The PR is in front of the user before merge, with the reason and open findings in the comment.
- **Only local review reports a retry time.**
  - **Not covered.** Runner relays and validation report no `retry_minutes`, so an outage there still stops. The mechanism is generic. Tracked separately.
  - **Bounded impact.** The run stops with no change to the repo.
- **The overlord's wait is a model-followed rule.**
  - **Not covered.** The overlord follows its engine result rule for `retry_minutes` (`plugin/agents/overlord.md`). The script does not run the sleep.
  - **Bounded impact.** The script holds the bound: 60 minutes a wait, 6 waits a run. A skipped wait leaves the run paused, and the user can resume.

**Version.** Patch, 7.6.9. It is a fix: it removes user stops and an outage stop the run can handle alone.

It updates these places in place, each with a dated note:

- Amendment 2026-11-07: the closed Ask Set (issue 549), its residual bullets and its "User approvals" bullet on the draft PR.
- Amendment 2026-11-06: no user stop before the pull request (issue 541), the bullet "The stop inventory".
- Amendment 2026-10-23: local review holds the pull request on every path (issue 444), the bullet "Eliminated class".
- Amendment 2026-11-07: a planner check slip (the bullet "A new module").
- ADR-0036, decision 14.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/549.

## Amendment 2026-11-09: local review gets the settled answers (issue 531)

This amendment covers https://github.com/brenpike/hivemind/issues/531, a follow-up to https://github.com/brenpike/hivemind/issues/500. Local review could ask the user again a question the user had already settled, before launch or during the run, as `user-input-required`.

**Root cause.** `buildReviewPrompt` (`plugin/workflow-src/standard-delivery/review.js`) built its inputs block from the plan, the trunk, `approvals` and its own `user_answer` only. `listAnswerEntries(run)` (`plugin/workflow-src/standard-delivery/main.js`), the launch decisions then the answer log, reached only the scope, plan and revise prompts. So local review never saw what the user had settled.

**Root cause of the local review finding.** The first version of the local-reviewer rule let a settled answer reject a finding, and let the reviewer write a decision record for an answer it never asked. A decision made before the run is not tied to the question it settles: `listAnswerEntries` gives each launch decision only a placeholder question, such as "Q1. A decision you settled before the run started." So the reviewer could reject an unrelated finding as settled and write a lasting record for it. That broke the single key of `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings): the recorded decision, never a finding id or a question.

**Root cause of local review finding 09268ddc.** The rule then keyed what is settled on an entry's `settled` labels, as if a label named a question for the whole review. A label is a per-round display label: it means something only inside its own entry's `question` text. `listAnswerEntries` gives every launch decision the same label and the same placeholder question, and each review question the user answers is labelled by its own round. So a label match across entries could hide an unrelated question, and a launch decision never settled the question it actually decides. This is the same root as the first finding: the rule read the placeholder, not the decision.

**The user's choice.** The user chose this approach over two others: leaving such a finding open in the PR, and keeping rejection for answers to questions the run showed.

**The change.**

- **The `answers` input.** The review inputs block carries `listAnswerEntries(run)` as an optional `answers` key, only when that list is not empty. A run with no answers gets a review prompt byte for byte as before.
- **The local-reviewer rule.** `plugin/agents/local-reviewer.md` declares `answers` in its Input Contract. A `settled` label names a question only inside its own entry's `question`. A launch decision's `question` is a placeholder, and its `reply` is the whole decision. Local review matches a question it would ask against what a settled reply decides, never against a label, and never asks such a question again. Settled answers only stop local review from asking their question again: they never reject a finding or produce a record. A finding that contests a settled answer, with no record covering it, goes back to the planner as `planner-escalation`, naming the answer by what its reply decides, never by its label, and the next plan records the decision as a plan step. Later reviews reject a repeat by citing that record. A finding that the code fails what the reply settled goes through the fix step. Answers approve nothing: only `approvals` and a `user_answer` pick the user made approve a destructive change.
- **The doctrine sentence.** `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings) gains one sentence: a settled answer no reviewer asked, such as a decision the user made before the run or a reply to a planning question, is not a recorded decision. No reviewer rejects a finding or writes a record on its strength. A finding that contests it goes to the next plan, which records the decision at its source as a plan step, and from then on a finding contesting it is a repeat.
- **Edge cases.** A service-wait entry (`decided_by` run, settled empty) and a reply in the user's own words settle nothing. The current review's own question appears in both `answers` and `user_answer`, and step 1 still governs it. A review call the run took never enters the answer log. Each escalation for a contesting finding spends one of the three replans (`maxReplans()`). After the third, the run opens a draft PR that lists the finding, so a finding is never silently rejected.
- The JSON state machine is unchanged.

**Matching stays a judgment.** This is a bounded-impact note, not a recorded residual: no defect is left unfixed. Whether a fresh review question matches what a settled reply decides is the reviewer's judgment, because no code key exists for a question the reviewer composes (see Amendment 2026-10-25: a review answer needs no fingerprint of its question (local review finding abe9ef8c)). A missed match costs one extra question, the worst case of issue 531 before this fix. A mistaken match never rejects a finding: the finding is either fixed to the user's own reply or escalated to the planner, and every change stays in the PR for the user to veto.

**Enforcement.**

- **Rows SD-32 and SD-80** in `plugin/workflow-src/standard-delivery/contract.js`, with their tests in `tests/workflow-scripts/standard-delivery.test.mjs`.
- **The fixture pin** for the doctrine sentence in `tests/policy/safety-recorded-decision-repeat.json`.
- **The SD-32 test assertion** that `plugin/agents/local-reviewer.md` says an answer is not a recorded decision and never rejects a finding or writes a record, and no longer lets the reviewer record a decision itself.
- **The SD-32 test assertions** that `plugin/agents/local-reviewer.md` reads a `settled` label only in its own entry's `question`, calls a launch decision's `question` a placeholder and its `reply` the whole decision, matches what a settled reply decides and never a label, and names that decision, never its label, in a `planner-escalation`; and that the label-keyed sentences are gone.

**Recorded residuals.**

- **Local review on the state machine gets no answers.**
  - **Not covered.** On the JSON state machine, local review gets neither the launch decisions nor the answers settled during the run.
  - **Bounded impact.** Local review there may ask a settled question again. A destructive fix still holds at the gate, and every change is in the PR for the user to veto before merge.
  - **Ground.** The state machine is slated for retirement in slice 5 of https://github.com/brenpike/hivemind/issues/409.

**Version.** Patch, 7.6.10. It is a fix: local review no longer asks a settled question again.

It updates these places in place, each with a dated note, all in Amendment 2026-11-05: destructive approvals reach the run, and decisions settled before launch (issues 499 and 500):

- The bullet "The `decisions` launch arg".
- The recorded residual "changed decisions on resume": a different `decisions` arg now also changes the review prompt, so a cache miss reruns local review.
- The recorded residual "local review does not see settled decisions": closed by issue 531, following the precedent of the issue 506 note.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/531, https://github.com/brenpike/hivemind/issues/500.

## Amendment 2026-11-13: the synapse inputs Write is anchored on the working directory (issue 561)

This amendment covers https://github.com/brenpike/hivemind/issues/561. The synapse gate denied a commit runner's inputs-file Write, and the deny reason did not say which check failed.

**Triage and root cause.** The text of the original denial is lost, so the cause below is the one the code supports. The gate required `<cwd>/.hivemind` to exist, where `<cwd>` is the hook input's working directory: it canonicalized that folder with `cd -P`, which fails on an absent folder. On the script engine only `gather-facts.sh` creates `.hivemind`, and only at the checkout top. Claude Code's hooks reference gives `cwd` as the session's current working directory, which follows the session, a `cd` included. So a session whose working directory was not the top, because it started in a subfolder or ran a `cd`, met no `.hivemind` there and was denied, with a reason that named no condition. The token and the leaf class cannot cause it: before each runner call, `plugin/workflow-src/lib/runner.js` checks every runner word with `describeRunnerWordProblem` (`plugin/workflow-src/lib/facts.js`), whose `--inputs` and `--body-file` class is the gate's leaf class. A built path that fails it stops the run before synapse starts.

**The user's decision.** Q1, option A, answered by the user: when the working directory is not the checkout top, the inputs file lives in that directory's own `.hivemind`, which may be absent before the Write. Every check is anchored on the working directory, never on the top. Option B, always the checkout top, was rejected.

**The change.**

- `plugin/skills/_shared/containment.sh` gains `hivemind_inputs_path_problem <base_dir> <path> <kind>...`, the one inputs-path rule, and its leaf check `hivemind_check_inputs_leaf`. The rule passes `.hivemind/<leaf>`, or an absolute path whose folder above `.hivemind` resolves to `<base_dir>`. That `.hivemind` may be absent. When present, it must be a real folder that resolves to itself, and the leaf must not be a symlink or a file that is not a regular file. On a failure the rule prints one condition word: `control-byte`, `dir-not-absolute`, `dir-unreadable`, `path-form`, `leaf-name`, `outside-dir`, `folder-symlink`, `folder-not-directory`, `folder-elsewhere`, `leaf-symlink` or `leaf-not-file`.
- `plugin/hooks/synapse-gate.sh` sources `containment.sh` and fails open when it cannot, as it does for `allowlist.sh`. It decides each synapse Write with the rule, anchored on the hook input's `cwd`, for the kinds `molt` and `pr`. A deny reason ends `; failed condition: <word>` and never echoes the path or the working directory.
- `hivemind_remove_inputs_file` applies the same rule, anchored on the folder the script was started in. The commit and PR scripts pass that folder.
- `plugin/governance/security-policy.md` (Synapse Runner Gate) states the absent-or-real `.hivemind`, the one shared function and the named failed check.

**Condition analysis.** Each condition the Write and its script can meet, and the outcome now.

- **Working directory at the top, `.hivemind` present.** Allow, as before.
- **Working directory at the top, `.hivemind` absent.** Allow, and the Write creates the folder. Before, deny.
- **Working directory in a subfolder, its `.hivemind` absent or a real folder.** Allow. The Write lands in `<subfolder>/.hivemind`. The script, started in the same folder, reads the relative path there and deletes the leaf it read. Before, deny.
- **`.hivemind` a symlink, a file, or a folder that resolves elsewhere.** Deny, naming `folder-symlink`, `folder-not-directory` or `folder-elsewhere`. Unchanged, except for the named condition.
- **A leaf that is a symlink, live or dangling, or not a regular file.** Deny, naming `leaf-symlink` or `leaf-not-file`. Unchanged.
- **An absolute path whose folder above `.hivemind` is not the working directory.** Deny, naming `outside-dir`. Unchanged.
- **A leaf outside the class, an empty, `.` or `..` component, or a control byte.** Deny, naming `leaf-name`, `path-form` or `control-byte`. Unchanged.
- **A working directory that is not absolute, such as a native Windows drive-letter path.** Deny, naming `dir-not-absolute`. See the recorded residuals.
- **A script started in a subfolder and given `../.hivemind/<leaf>` or the top's absolute `.hivemind` path.** The script reads the file, which is inside the checkout, and keeps it, because the delete's rule is anchored on the start folder. A bare leaf given from inside `.hivemind` is read and kept too.

**Surface account.**

- Added: one shared rule function with its leaf check, the eleven condition words, the hook's load of `containment.sh`, and tests in `tools/test_shared_libs.sh`, `tools/test_synapse_gate.sh`, `tools/test_molt.sh`, `tools/test_open_plan_pr.sh` and `tests/workflow-scripts/`.
- Removed: the hook's private leaf and location rule (`check_inputs_token`, `check_inputs_leaf` and `check_inputs_write`), and the delete's private leaf rule.
- No contract row, schema, prompt or state machine change.

**Options ruled out.**

- **The top anchor (option B).** Rejected by the user on Q1. A relative Write lands under the working directory, so a top anchor needs an absolute top path from the engine, or a git call in the hook on every Write.
- **A workflow mkdir.** A workflow script cannot touch files, so a mkdir needs one more synapse command outside the five exact forms, which grows the gate's surface. It would also create the folder at the top, not where a subfolder Write lands.
- **A prompt rule.** Text telling synapse not to change folder cannot move a session started in a subfolder, and bounds nothing. The fix closes the class by construction instead. Amended 2026-11-27 by issue 692: step 1 of `plugin/agents/synapse.md` now says a relative `path` resolves against the working directory, never another folder, the plugin root included. It is guidance, not a bound: the gate still denies a path outside the working directory with `outside-dir`. The decision is unchanged: every check is anchored on the working directory, never the checkout top, and no absolute path is built from the facts `root` value (see Amendment 2026-11-27: a plan that carries out a change of approach can be accepted (issues 696 and 692)).

**Recorded residuals.**

- **A native Windows drive-letter working directory is denied.** Root cause: the rule needs an absolute POSIX path and names `dir-not-absolute` otherwise. Bounded impact: the commit or pull request runner stops before its script runs, so no git write is made. The Windows backslash plugin root residual already denies the runner commands there. Ground: decided by the run, not the user, and journaled. A separate issue will be opened.
- **Case-insensitive filesystems are untested in CI.** Root cause: CI runs only on a case-sensitive filesystem. Bounded impact: the rule allows only when two canonical paths are equal as strings, which holds only for the same folder, so a case difference can cause a deny or a kept file, never an allow elsewhere.
- **An empty `<subfolder>/.hivemind` may be left behind.** Root cause: the Write creates the folder, and the script deletes only the leaf it read. Bounded impact: git lists no empty folder, and nothing reads it.
- **A working directory change between the Write and the script.** Root cause: the Write lands under the working directory at Write time, and the script resolves the relative path against its own start folder. Bounded impact: the script stops with `inputs file not found` before any git write, and the written file stays where it landed.
- **The seeded fallback rules match only the project-root `.hivemind`.** Root cause: the `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)` rules that seed-hive adds are relative to the project root. Bounded impact: when the hook cannot decide and the working directory is a subfolder, the Write gets the normal permission flow, a prompt, never a wider allow.
- **Synapse may now create `.hivemind` in its working directory.** Root cause: the rule passes an absent `.hivemind`, and Write creates missing folders. Bounded impact: the only paths created are that folder and one leaf in the inputs-file class, inside the working directory.

It updates these places in place, each with a dated note: the issue 467 amendment's sentence on the hook's Write rule ("Second finding"), and the issue 488 amendment's bullet on the `<top>/.hivemind` leaf of `hivemind_remove_inputs_file`.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/561, `docs/adr/0038-root-cause-at-the-first-finding.md` (triage).

## Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587)

This amendment covers goals 1 and 2 of https://github.com/brenpike/hivemind/issues/587. Goal 3, recurrence across runs, is tracked in https://github.com/brenpike/hivemind/issues/593. Two runs took a remediation plan that the planner had flagged as repeating a fix that did not close its class. Neither asked the user.

**Root cause.**

- **`repeats_surface` was listed, not asked.** The issue 549 decision made `repeats_surface` a list reason (see Amendment 2026-11-07: the closed Ask Set (issue 549)). A remediation plan with the flag set was taken and listed for veto before merge.
- **The forced zoom-out had no code trigger.** `plugin/governance/remediation-doctrine.md` (Overlord Recurrence Tracking & Zoom-Out Routing Asymmetry) forces a zoom-out after the first non-closing structural fix. On the script engine nothing in code tripped it; it rested on the planner's judgment alone (ADR-0038 decision 3). A second root cluster at `maxReviewReplans()` opened a draft and asked nothing.
- **Evidence.** Run wf_436e75bb-fbf (PR 586, decision D4) and run wf_540092f4-b17 (PR 591, decision D3) each took a remediation plan flagged `repeats_surface` and only listed it.

**Decisions.**

1. **A plan that repeats a surface asks.** `buildRemediationPlanBrief` (`plugin/workflow-src/lib/briefs.js`) folds `remediation_gate.repeats_surface` into `gate.architectural` again, so `decide()` asks with `gate_architectural`. The Ask Set is unchanged: six reasons, no new code. `listReasons()` is now `beyond_request` and `outside_limits`, and `resolvePlanAcceptance` (`plugin/workflow-src/lib/plan.js`) passes only `outside_limits`. When `repeats_surface` holds, the options and recommendation come from `buildApproachChoice()`: A "Keep patching this class.", B "Change approach." and C "Stop and ship what closes.". Each is reversible and in the request, and B is recommended strong. A reply whose revise settles the question runs the shown plan. This holds in standard-delivery and in pr-feedback-remediation, which share the brief.
   Amended 2026-11-27 by issue 696: after the user picks B, a plan whose `repeats_surface` holds asks "Accept this plan" or "Stop" instead of the approach options. The run records that answer in `run.approachChanged`. No trigger changes: such a plan is still asked whenever `repeats_surface` holds, and decision 2 still keys on a cluster file of the last plan (see Amendment 2026-11-27: a plan that carries out a change of approach can be accepted (issues 696 and 692)).
2. **A repeated root cluster asks (standard-delivery).** After the run took a review replan, `requestReviewReplan` (`plugin/workflow-src/standard-delivery/review.js`) checks a `root-cluster-suspected` review against the plan the run just ran. When an entry of `cluster_files` equals a file of one of its steps, as exact text, the review is a repeated root cluster. It resolves through `decide()`, kind `root_cluster_routing`, on a brief with the same approach question and `gate.architectural` true, so it asks at every level and is never taken. It takes the place of the draft at `maxReviewReplans()`. `maxReplans()` is still checked first, so at that cap the run still opens a draft. A root cluster that names no file of that plan still opens the draft at `maxReviewReplans()`. The run keeps no new state.
3. **A reply to a review-routing ask replans with the review.** A reply to any `planner_escalation_routing` or `root_cluster_routing` ask the run surfaced starts a new pass whose replan data carries the projected review, with the reply in the answers block. It counts in `run.replans` and `run.reviewReplans`, against `maxReplans()` and `maxReviewReplans()`, as a take does. Before, such a reply started a new pass like any other tail reply, which did not count against `maxReplans()`.

The governance text follows. `plugin/governance/decision-autonomy.md` (Promotion Gate) gains `repeats_surface` as its third ask bullet, and the Tier B list set drops it. `plugin/governance/remediation-doctrine.md` (Overlord Recurrence Tracking & Zoom-Out Routing Asymmetry) says that on the script engine the user makes the forced zoom-out call. The `root_cluster_routing` and `remediation_plan_acceptance` rows of `plugin/references/decision-autonomy-table.json` and the `remediation_gate` descriptions of `plugin/references/plan-schema.json` say the same.

**The user's decisions (issue 587).**

- **Q1, option A.** The trigger key is a cluster file that equals a step file of the run's last remediation plan.
- **Q2, option A.** "Stop and ship what closes" is the user's rejection of the cluster. The planner records it per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings). Stop has no draft path.

**Options ruled out.**

- **A run-wide key.** ADR-0038 ruled it out on local review finding 65415fd0: a run-wide flag reads any second review replan as a non-closing fix, even on another surface. The chosen key is the plan in hand, so a cluster on other files is not a repeat.
- **A run record of remediated surfaces.** The user turned it down (ADR-0038, Considered Options). The plan the run just ran already names its files.
- **A new `askReasons()` code.** The Ask Set stays closed. `gate_architectural` already fits an approach question.
- **A draft at "stop".** Stop is the user's decision, which the planner records. It is not a loop cap.
- **Enforcement by a text scan.** A scan of prompts or docs bounds nothing the run does. Execution tests do.

**Enforcement.**

- **Contract rows** SD-39, SD-40, SD-57, SD-82, SD-83 and the new SD-87 in `plugin/workflow-src/standard-delivery/contract.js`, and PFR-16 in `plugin/workflow-src/pr-feedback-remediation/contract.js`. Each is tested by execution in `tests/workflow-scripts/standard-delivery.test.mjs` or `tests/workflow-scripts/pr-feedback-remediation.test.mjs`.
- **The SD-82 replay** of wf_d1cc3369-306 now pauses once, on the approach question. After reply A it reaches its pull request with no other pause.
- **`tests/workflow-scripts/decide.test.mjs`** runs against the shorter `listReasons()`, and **`tests/policy/safety-ask-set.json`** pins the new list set line.

**Budget.** No prose budget raise. Measured after the change:

- `plugin/workflows/standard-delivery.js`: prose 41,965 of 42,100; length 190,863 of 191,000.
- `plugin/workflows/pr-feedback-remediation.js`: prose 38,042 of 38,200; length 176,087.
- `plugin/workflows/analysis-only.js`: prose 15,576 of 16,050.
- `plugin/workflow-src/standard-delivery/review.js` is 595 lines, and `plugin/workflow-src/lib/plan.js` is 599 lines.

**Recorded residuals.**

- **`cluster_files` matching is exact.**
  - **Not covered.** A path spelled another way does not match a plan step file.
  - **Bounded impact.** The review falls back to the draft at `maxReviewReplans()`. It fails toward stopping, never toward another patch.
- **pr-feedback-remediation has no in-run second cluster.**
  - **Not covered.** Only decision 1 applies there. Its passes get no second root cluster in the same run, so decision 2 has nothing to key on.
  - **Bounded impact.** A plan the planner flags `repeats_surface` still asks.
- **Local reviewer in-loop iterations are unchanged.** The fix rounds inside one review run ask nothing new. The in-round class fix stays local review's judgment (ADR-0041 decision 1).
- **Surface growth stays judgment.** `grows_surface` is still the planner's judgment, per ADR-0038 decision 5.
- **Recurrence across runs.** Goal 3, tracked in https://github.com/brenpike/hivemind/issues/593.

**Version.** Patch, 10.0.4. It is a fix: the run now asks the question the doctrine already required.

It updates these places in place, each with a dated note:

- Amendment 2026-10-25: user-facing text comes from bounded fields (issues 441, 445 and 452), the issue 549 line after the bullet "The remediation acceptance rule (issue 452)".
- Amendment 2026-11-07: the closed Ask Set (issue 549), the bullet "Surface flags and outside paths are listed".
- ADR-0038, decision 3, the Considered Options rows for the run-wide flag and the run record, and the Consequences bullet "On the script engine the zoom-out is the planner's judgment".
- ADR-0025, Amendment 2026-10-24, the bullet "The forced zoom-out moves to the first fix".
- ADR-0041, the Considered Options row for a script trigger.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/587, https://github.com/brenpike/hivemind/issues/593, `docs/adr/0038-root-cause-at-the-first-finding.md`.

## Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592)

This amendment covers https://github.com/brenpike/hivemind/issues/592. A pull request step on a reused pull request wrote an inputs file that was not valid JSON.

**Evidence.** In run wf_540092f4-b17 the engine built the inputs JSON correctly: `buildPullRequestPrompt` (`plugin/workflow-src/lib/pr.js`) serialized it with `JSON.stringify`. The haiku runner then copied about 1.4 KB of escaped JSON, mostly the reuse comment with its quoted finding ids and decisions. It inserted a stray `]`, so the file ended `...run its steps."],"draft":false}`. `open-plan-pr.sh` refuses such a file (`inputs file is not valid JSON`) before any change, so the step pushed nothing and opened nothing.

**Root cause.** Free text sat inside a JSON file that a model must copy byte for byte. Every quote, backslash and line feed of the comment was an escape the runner had to keep exact. The engine's serialization was right; the copy was not.

**The user's decision.** Q1, option A: the comment goes to its own raw file. This changes the open-plan-pr script interface, its skill, the synapse runner text, and the exact `open-plan-pr` form of the synapse gate hook, which gains one optional flag. The hook change is destructive category 5, approved by the user.

**The change.**

- **The script.** `open-plan-pr.sh` takes an optional `--comment-file <path>`: the reuse comment as raw Markdown, read once with `jq -R -s` into the private `comment.md`. The path is resolved like `--body-file`. It must exist, sit inside the checkout, and not name the inputs file or the body file by any spelling or hard link, all checked before any read. The script deletes the file right after its read, as it does the other two, under the token `<token>-comment`. The text keeps the comment rule: non-blank, with no control character other than newline and tab. It is still posted only on a reused pull request. `commented:` is printed exactly when `--comment-file` was given. The new refusals start with `comment file` and come before any change.
- **The inputs file.** It allows only `title` and `draft`. A `comment` field is refused with `inputs have a field other than title and draft`.
- **The title.** `buildPullRequestTitle` (`pr.js`) maps each double quote to an apostrophe, each backslash to a slash and each lone surrogate to U+FFFD. The JSON text of the title is then the title between two quotes, and the inputs file is one short line, `{"title":...,"draft":...}`, with no escape.
- **The workflow.** When the comment hook returns a comment, the pull request step sends it raw in a `comment_file` block of `{path, content}`. The command carries `--comment-file`, the path `buildInputsPath` builds for the call label plus `-comment`. The `-retry` label gets its own path, and `describeCommandStop` checks both labels before the call. With no comment there is no block and no flag. `runnerValuePatterns()` (`plugin/workflow-src/lib/facts.js`) gives `--comment-file` the pr-inputs class of `--body-file`.
- **The runner.** `plugin/agents/synapse.md` names `comment_file` and writes it after `body_file`, as is.
- **The hook.** The exact `open-plan-pr` form in `plugin/hooks/synapse-gate.sh` accepts `--comment-file` at most once, in the pr-inputs value class. The Write rule and every other flag rule are unchanged.
- **The skill path.** `plugin/skills/open-plan-pr/SKILL.md` writes a given comment as raw Markdown to `.hivemind/pr-inputs-<token>-comment.json` and passes `--comment-file` only then. The path keeps the pr-inputs form, so the skill `allowed-tools` glob and the hook's Write rule cover it.
- Rows SD-42, SD-44, SD-74 and PFR-25 name the new rules.

**Options ruled out.**

- **The status quo.** The issue 506 amendment kept the comment in the JSON because the script refuses a bad file. This run shows the refusal still stops the step, for a fault the engine did not make.
- **Object content.** An `inputs_file` object leaves the JSON text to the runner, the model that made the fault.
- **A digest check.** The user chose no digest check on 2026-11-05 (Q6 of the issue 506 amendment). A check would also only catch a bad copy, not prevent it.
- **Dropping the comment.** The user chose on Q3 of the issue 506 amendment that the reuse comment carries the run record.
- **A retry.** A copy fault is not a transient failure. A retry copies the same long text again.
- **A stronger runner model.** It lowers the odds of a copy fault but leaves the class, and costs more on every call.

**Enforcement.** Tests by execution:

- `tools/test_open_plan_pr.sh` posts a comment file holding double quotes, backslashes, line feeds, `]`, `}`, `[`, `{` and `<` byte for byte on a reused pull request. Each new refusal comes before any push, an inputs `comment` field is refused, there is no `commented:` line without the flag, and the comment file is gone after its read.
- `tools/test_synapse_gate.sh` allows `--comment-file` in any flag position, and denies a repeated flag, a molt-kind path, a 65-character token and an absolute path.
- `tests/workflow-scripts/standard-delivery.test.mjs` opens a pull request through the real script with plan texts and a shown decision holding JSON and Markdown marks. The title is the mapped title and the body is byte for byte the built body. A runner stand-in that copies a stray `]`, a double quote and a backslash into the body and comment files still opens the pull request.
- `tests/workflow-scripts/pr-feedback-remediation.test.mjs` posts such a comment byte for byte on the real reuse path, also under the copy fault. With no shown decision there is no `comment_file` block and no `--comment-file`.
- `tests/workflow-scripts/facts.test.mjs` shows `describeRunnerWordProblem` takes a `--comment-file` value exactly when the real gate allows it.

**Budget.** No prose budget raise and no length cap raise. Measured after the change:

- `plugin/workflows/standard-delivery.js`: prose 41,966 of 42,100; length 190,851 of 191,000, from 190,863.
- `plugin/workflows/pr-feedback-remediation.js`: prose 38,043 of 38,200; length 176,075.
- `plugin/workflows/analysis-only.js`: prose 15,522 of 16,050; length 64,296.
- `plugin/agents/synapse.md`: 1,727 of 1,727 bytes.

The growth was cut inside `pr.js`, where the single-use helpers `renderPullRequestPart`, `renderDigestParagraph`, `renderStepLines`, `describePullRequestTextSize` and `describePullRequestLabel` were inlined.

**Recorded residuals.**

- **The runner's copy has no digest check, narrowed.**
  - **Not covered.** The runner still copies the body and comment contents into their files, and nothing compares a copy with what the code built.
  - **Bounded impact.** The validity of the inputs file no longer rests on copying free text. A copy mistake in a raw file changes only the body or comment text, which the user sees and can edit.
  - **Ground.** Still tracked as https://github.com/brenpike/hivemind/issues/538.
- **molt's inputs JSON is model-written.**
  - **Not covered.** The commit step passes its `inputs_file` content as an object, so the runner writes that JSON itself. The same kind of copy fault can make it invalid.
  - **Bounded impact.** `molt.sh` refuses an invalid inputs file (`inputs file is not valid JSON`) before any commit.
  - **Ground.** Beyond this fix. Tracked as https://github.com/brenpike/hivemind/issues/595.
  - **Closed 2026-11-19 (issue 595).** The subject and the file list now go in their own raw files, passed with `--subject-file` and `--files-file`, and the inputs JSON holds only the fixed values type, scope and breaking (see Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595)).
- **The skill path still writes the title JSON.**
  - **Not covered.** On the JSON state machine the agent writes the inputs file, and its title is not mapped.
  - **Bounded impact.** The file is one short title and a draft flag. An invalid file is refused before any change.
- **The runner is trusted to name only its own run's PR files.**
  - **Not covered.** The synapse-gate hook (`plugin/hooks/synapse-gate.sh`) and `runnerValuePatterns()` (`plugin/workflow-src/lib/facts.js`) accept any `.hivemind/pr-inputs-<token>.json`-class path for `--inputs`, `--body-file` and `--comment-file`. Nothing requires the three paths to share one token. A runner that changed the engine-built command could name another live run's PR files in the same checkout, and `open-plan-pr.sh` would read them and then delete them.
  - **Introduced or inherited.** Inherited. `--inputs` and `--body-file` already had this check on main; this change gives `--comment-file` the same check.
  - **Bounded impact.** It needs a runner to change the command the engine built and an exact match with a live file of another run in the same checkout. Brood strains run in separate worktrees. The worst case is that the other run's pull request step stops with a visible error and this run posts text the other run wrote. No git change.
  - **Decision.** Keep the code and add no shared-token check to the hook. The engine already treats the runner's command as trusted within the gate's path classes.
  - **Decided by.** The user, 2026-11-18, answering local review finding e3e6fa3d45aca51186e8b096e3c34a0763eddc9f8a0534f7ba053c393b00028d ("Comment and body file flags can name and delete another run's state file"). The options were: A, keep the code and record the trust here; B, require one shared token in this PR; C, keep the code and open an issue to fix it later. The user chose A.
  - **Extended 2026-11-19 (issue 595).** The same trust now covers the molt files: `--inputs`, `--subject-file`, `--files-file` and `--body-file` of the exact `molt` form take any `.hivemind/molt-inputs-<token>.json`-class path, with no shared-token check (see Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595), "The runner is trusted to name only its own run's molt files").

**Version.** Patch, 10.0.5. It is a fix: a runner copy mistake can no longer make the inputs file invalid.

It updates these places in place, each with a dated note: the residuals "the runner's copy has no digest check" and "the comment stays in the JSON inputs file" of Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501).

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/592, https://github.com/brenpike/hivemind/issues/595, https://github.com/brenpike/hivemind/issues/538.

## Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595)

This amendment covers https://github.com/brenpike/hivemind/issues/595. The commit step still sent free text inside a JSON file that a model writes, the class issue 592 closed for the pull request comment.

**Evidence.** The issue 592 amendment recorded the residual "molt's inputs JSON is model-written". `buildCommitPrompt` (`plugin/workflow-src/lib/commit.js`) passed its `inputs_file` content as an object holding the type, the breaking flag, the subject and the file list, and the haiku runner wrote that object as JSON itself. The subject is plan text and the file list holds every path of the wave, so each quote, backslash and bracket in them was an escape the runner had to make. A copy fault of the kind run wf_540092f4-b17 showed makes the file invalid, and `molt.sh` refuses it (`inputs file is not valid JSON`) before any commit, which stops the run.

**Root cause.** The same as issue 592: free text sat inside a JSON file that a model must write byte for byte. The skill path had the same shape, with the agent writing the subject, body and files into the JSON.

**The user's decision.** Q1, option A, answered by the user on 2026-11-19: the subject, the file list and the body go to their own raw files. This changes the molt script interface, its skill, the synapse runner text, and the exact `molt` form of the synapse gate hook, which gains one required and two optional flags. The hook change is destructive category 5. The rewrite of the `tools/test_molt.sh` cases tied to the removed JSON fields is destructive category 3: each case was transformed into its raw-file form, and none was dropped. The user approved both.

**The run's decisions.** Two calls were taken by the run with its recommendation and journaled, under `plugin/governance/decision-autonomy.md` (Tier B — Auto-Decide and Journal):

- **Q2, option A.** Type, scope and breaking stay in a fixed-value `--inputs` JSON. This keeps the `tests/policy/safety-git-identifier-out-of-band.json` pin of the molt SKILL.md command through `--inputs .hivemind/molt-inputs-<token>.json`, and the new flags follow it on the same line.
- **Q3, option A.** The runner-trust residual the user decided on 2026-11-18 (local review finding e3e6fa3d) is extended to the molt files. See the recorded residuals below.

**The change.**

- **The script.** `molt.sh` takes `--trunk`, `--inputs`, `--subject-file`, an optional `--files-file` and an optional `--body-file`, each at most once. The subject is the whole subject file less one final line feed. The files file is one exact path per line, with one final line feed allowed. An empty file, a lone line feed or an absent flag is an empty list, and a blank line among the paths is an empty path and is refused. A carriage return is a control character and is refused. The body file is raw text. Each path is resolved like `--inputs`. It must exist, sit inside the checkout, and not name another of the four files by any spelling or hard link, all checked before any read. Each file is read once with `jq -R -s` into a private copy and deleted right after its read, whether or not the read succeeded, under the molt leaf rule with the tokens `<token>-subj`, `<token>-files` and `<token>-body`. Every new refusal is a fixed blocker and comes before any change. The message, staging, result checks and exit contract are unchanged.
- **The inputs file.** It allows only `type`, `scope` and `breaking`. Any other field, `subject`, `body` and `files` included, is refused with `inputs have a field other than type, scope and breaking`. Its values are an enum, an identifier and a boolean, so its JSON needs no escape.
- **The leaf suffix.** The subject file ends `-subj`, not `-subject`. The longest pinned call label, `review-commit-999-999-retry`, gives a 62-character token with `-subj` and 63 with `-files`, under the limit of 64; `-subject` would pass it. On the skill path the token is at most 58 characters, so all three suffixed tokens fit.
- **The workflow.** The commit runner command carries `--trunk`, `--inputs`, `--subject-file` and, only when the file list is not empty, `--files-file`. The paths are `buildInputsPath` of the call label, of the label plus `-subj` and of the label plus `-files`. The `-retry` label gets its own paths, and `describeCommandStop` checks both labels before the call. The `inputs_file` content is `JSON.stringify({type, breaking})`; the engine passes no scope. The `subject_file` content is the code-built subject as raw text, and the `files_file` content the files joined by line feeds. The head check sends no `files_file` block and no `--files-file`. One `formatFileBlock` (`plugin/workflow-src/lib/facts.js`) builds every file block of both runners and derives the block name from its flag. `runnerValuePatterns()` gives `--subject-file` and `--files-file` the molt-inputs class alone; `--body-file` stays pr-only for the engine.
- **The runner.** `plugin/agents/synapse.md` names `subject_file` and `files_file`, and writes each `*_file` block in prompt order, its string content as is, to its path.
- **The hook.** The exact `molt` form in `plugin/hooks/synapse-gate.sh` requires `--trunk`, `--inputs` and `--subject-file` and allows `--files-file` and `--body-file`, in any order, each at most once, every path in the molt-inputs class. The deny reason gives the new form. The Write rule and every other script form are unchanged.
- **The skill path.** `plugin/skills/molt/SKILL.md` writes the inputs JSON with only the type, an optional scope and breaking, the raw subject to `.hivemind/molt-inputs-<token>-subj.json`, the files one per line to `.hivemind/molt-inputs-<token>-files.json` and, only with a body, the raw body to `.hivemind/molt-inputs-<token>-body.json`. Its command adds the new flags after `--inputs .hivemind/molt-inputs-<token>.json` on the same line, `--body-file` only with a body. Any failed Write stops blocked. Every path keeps the molt-inputs form, so the skill `allowed-tools` glob and the hook's Write rule cover it.
- Rows SD-15, SD-66, SD-71 and SD-74 name the new rules.

**Options ruled out.**

- **The status quo.** The script refuses a bad file, but as issue 592 showed for the comment, the refusal still stops the step for a fault the engine did not make.
- **Object content.** An `inputs_file` object leaves the JSON text to the runner, the model that makes the fault.
- **Moving type, scope and breaking out as well.** They are fixed values that need no escape, and keeping `--inputs` keeps the pinned skill command (Q2).
- **A digest check.** The user chose no digest check on 2026-11-05 (Q6 of the issue 506 amendment). A check would also only catch a bad copy, not prevent it.
- **A retry.** A copy fault is not a transient failure. A retry writes the same text again.
- **A stronger runner model.** It lowers the odds of a copy fault but leaves the class, and costs more on every call.
- **A shared-token check in the hook.** Not added, per the user's 2026-11-18 decision on finding e3e6fa3d, extended on Q3.

**Enforcement.** Tests by execution:

- `tools/test_molt.sh` commits a subject, body and listed path holding double quotes, backslashes, `]`, `}`, `[`, `{` and `<` byte for byte. It covers the final line feed, CRLF and the empty list. Each new refusal leaves the files and makes no change, each raw file is gone after its read, the old JSON fields are refused, and a missing or repeated new flag gives the usage blocker. Every earlier case is kept or transformed into its raw-file form. 780 checks pass.
- `tools/test_synapse_gate.sh` allows the new flags in any position, with either optional flag alone or both, and a 64-character token. It denies the old two-flag form, a missing `--subject-file`, a repeated flag, an unknown flag, a pr-kind path, a 65-character token and an absolute path, and the deny reason states the new form. 555 checks pass.
- `tests/workflow-scripts/standard-delivery.test.mjs` commits through the real `molt.sh` and the real gate hook: a subject holding `"`, `\`, brackets and braces commits byte for byte, and so does a runner stand-in that copies a fault into the subject file, and no file of the step is left. The head check sends no `files_file` block and no `--files-file`. A retry writes paths of its own. Every command the engine builds, and each of its file Writes, gets an allow from the real hook.
- `tests/workflow-scripts/pr-feedback-remediation.test.mjs` reads the inputs keys `type` and `breaking`, the raw subject and the raw files, and shows its head check sends no `files_file` block.
- `tests/workflow-scripts/facts.test.mjs` shows `describeRunnerWordProblem` takes a `--subject-file` or `--files-file` value exactly when the real gate allows it, that both classes are the molt form alone, and that no value can close its file block.

The workflow script tests pass, 3,476 in all.

**Budget.** No prose budget raise and no length cap raise. Measured after the change:

- `plugin/workflows/standard-delivery.js`: prose 41,976 of 42,100, from 41,966; length 190,864 of 191,000, from 190,851.
- `plugin/workflows/pr-feedback-remediation.js`: prose 38,053 of 38,200, from 38,043; length 176,088, from 176,075.
- `plugin/workflows/analysis-only.js`: prose 15,552 of 16,050, from 15,522; length 64,417, from 64,296.
- `plugin/agents/synapse.md`: 1,716 of 1,727 bytes.
- `plugin/skills/molt/SKILL.md`: 6,272 of 6,287 bytes.
- `plugin/workflow-src/lib/facts.js`: 589 lines of 600.

The seeded-sentence check of `tests/workflow-scripts/build.test.mjs` still fits, with 17 characters of length and 5 of prose to spare for standard-delivery and 28 of prose for pr-feedback-remediation. The growth was cut inside `commit.js`, `facts.js` and `pr.js`: `formatFileBlock` replaces `formatInputsFileBlock`, `formatBodyFileBlock` and the inline `comment_file` block, `isUsableSubject` is inlined into `toCommitSubject`, and `matchesFreshnessCounts` is one expression.

**Recorded residuals.**

- **The inputs JSON is still model-written, narrowed.**
  - **Not covered.** On the workflow the runner copies the inputs JSON the engine built, and on the skill path the agent writes it. Nothing compares the copy with what was built.
  - **Bounded impact.** The file is about 30 bytes of fixed values, an enum, an allowlisted identifier and a boolean, so it never needs an escape. A bad copy is refused (`inputs file is not valid JSON`, or a field rule) before any change.
- **The runner is trusted to name only its own run's molt files.**
  - **Not covered.** The synapse-gate hook accepts any `.hivemind/molt-inputs-<token>.json`-class path for `--inputs`, `--subject-file`, `--files-file` and `--body-file` of the `molt` form, and `runnerValuePatterns()` does the same for the flags the engine sends. Nothing requires the paths to share one token. A runner that changed the engine-built command could name another live run's molt files in the same checkout, and `molt.sh` would read them and then delete them.
  - **Introduced or inherited.** Inherited. `--inputs` already had this check on main; this change gives the new flags the same check.
  - **Bounded impact.** It needs a runner to change the command the engine built and an exact match with a live file of another run in the same checkout. Brood strains run in separate worktrees. The worst case is that the other run's commit step stops with a visible error and this run's commit carries a subject or file list the other run wrote. `molt.sh` still stages only listed dirty paths and refuses any other dirty path, and the commit step pushes nothing.
  - **Decision.** Keep the code and add no shared-token check to the hook, as for the PR files.
  - **Decided by.** The user, 2026-11-18, on local review finding e3e6fa3d for the PR files (see Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592)). Extended to the molt files by the run on Q3, option A, on 2026-11-19.
- **Failed deletes of read input files are ignored (local review finding 097102a1).**
  - **Not covered.** A failed delete of a used inputs, subject, files, body or comment file is ignored, and the run can succeed and leave that file behind.
  - **Bounded impact.** A leftover file is inert. The `molt.sh` dirty check refuses it before any change, and a retry uses paths of its own.
  - **Ground.** The issue 488 amendment (2026-10-31, "Options ruled out: A new stop on a failed delete") ruled out a new stop on a failed delete. The best-effort delete stays.
  - **Decision.** Keep the best-effort delete and record this rejection. No code change.
  - **Decided by.** The user, 2026-11-19, answering Q1 (A: keep best-effort and record; B: stop both scripts; C: issue later). The reply was "Take recs", which is A.

### Local review finding da9b2eac: a raw file must read back byte for byte (2026-11-19)

The finding: reads of a caller-written file through jq do not keep every byte. jq reads the file as UTF-8 and puts U+FFFD in place of each invalid sequence, with no error, so a file that is not valid UTF-8 was changed and then used.

**Root cause.** One read path, `jq -R -s` or `jq --rawfile`, was used at seven sites, and none compared what it read with the file. The 2026-11-06 residual "invalid UTF-8 in the body becomes U+FFFD" had judged the body alone and the Write tool as the only producer. The raw files of this amendment made the class larger, since a runner copy fault can now put a bad byte in a subject, a file list or a title.

**The seven sites.**

- `molt.sh`: the inputs file, the subject file, the files file and the body file.
- `open-plan-pr.sh`: the inputs file, which holds the title and was inherited from the issue 592 shape, the body file and the comment file.

**The change.**

- **The helper.** `hivemind_read_input_file <file> <copy>` in `plugin/skills/_shared/containment.sh` reads the file once, whole, with `jq -n -j --rawfile text <file> '$text'` into a private copy, then compares the copy with the file with `cmp -s` before the delete. It returns 0 when the copy is byte for byte the file, 2 when they differ and 1 when the read or the compare could not run. It prints nothing, never exits and sets no shell option.
- **The scripts.** Both read every one of their files through the helper, and each file is still deleted right after its own read, whether or not the read or the check passed, and before any blocker. The inputs file goes to a raw copy that the existing one-JSON-value jq step then parses. After the deletes the blockers run in order: inputs read failed gives `inputs file is not valid JSON`; inputs copy differs gives `inputs file is not valid UTF-8`; inputs parse failed gives `inputs file is not valid JSON`; then, per file in turn, a failed read gives `<kind> file cannot be read` and a differing copy gives `<kind> file is not valid UTF-8`. Any other helper return maps to the cannot-be-read text.
- **Unchanged.** Field rules, staging, commit, push, PR create and reuse, result checks, output and exit contract.

**The class eliminated.** Every caller-written file read of the two scripts goes through the one helper, so no read can change a byte without a refusal. Both scripts name the helper in their headers, and the seven sites are the whole set, so a new file added to either script has one read to copy.

**Why `cmp`, not a U+FFFD refusal.** A literal U+FFFD is valid UTF-8 and some text holds it on purpose: `pr.js` maps a lone surrogate in a title to U+FFFD (`tests/workflow-scripts/standard-delivery.test.mjs`, the issue 592 title case near line 5704). Refusing the character would refuse that title. The copy comparison refuses only a file that jq changed.

**Why refuse, not preserve.** `jq` 1.6 has no flag that keeps invalid bytes in a string, and `jq -b` is rejected by 1.6. Preserving the bytes would also put them in a commit subject or a pull request title. A fixed blocker before any change is the same contract as every other bad file.

**Surface.** Surface-Growth Escalation was approved by the user for the one shared read at all seven sites. The surface grows by one function, the blockers `inputs file is not valid UTF-8` and `<kind> file is not valid UTF-8` for each non-inputs file of both scripts, and `jq` and `cmp` become named dependencies of the helper. No prose budget raised, no hook, workflow, runner or skill text changed, and `tests/policy` fixture pins are kept.

**Native Windows.** A native Windows `jq.exe` writes CRLF for LF, so every multi-line file fails the comparison there. Native Windows is unsupported (README), so this is noted in both script headers and not worked around. A file changed between the read and the compare is refused by the same blocker.

**Enforcement.** Tests by execution, measured after the change:

- `tools/test_shared_libs.sh`: 1676 passed, 27 of them new assertions in subsection 7g (exact copy and return 0 for an empty file, a lone line feed, multi-byte text, a literal U+FFFD and one line over 9000 bytes of multi-byte characters; return 2 for a lone 0xFF byte, a truncated 3-byte sequence at end of file, `C0 80` and `ED A0 80`; return 1 for a missing file; no output; survives `set -e` in a condition).
- `tools/test_molt.sh`: 834 passed, 0 failed. Red proof: the 7 new UTF-8 cases fail on the old engine. The cases cover each of the four files holding an invalid byte, a truncated sequence at the end of the subject file, the blocker order, and a literal U+FFFD and a long multi-byte body line committed byte for byte.
- `tools/test_open_plan_pr.sh`: 1284 passed, 0 failed. A body, a comment and an inputs title each holding an invalid byte get their blocker with no push and no `gh` call; a title holding a literal U+FFFD and a long multi-byte body line reach `gh` byte for byte.
- Local `jq` is 1.6, which keeps NUL bytes under `--rawfile -j`, so the existing NUL cases still reach the control-character rules. No test pins which rule refuses NUL.

**The user's decision.** Q2, option A, 2026-11-19 (reply "Take recs"): apply one shared byte-exact read at all seven caller-file reads. The run decisions taken with the planner's recommendation: both inputs files are included, native Windows is not worked around, and no `jq -b`.

### PR 597 review finding r4636550229: a file list the line feed join cannot carry (2026-11-19)

**The finding.** Codex P1 on https://github.com/brenpike/hivemind/pull/597#discussion_r4636550229, `plugin/workflow-src/lib/commit.js`. `buildCommitPrompt` joins the files with `'\n'`, and `molt.sh` reads the list back with `rtrimstr("\n") | split("\n")`. `["a\nb"]` became two paths, an empty entry vanished, and `"src/a.js\n"` silently became `src/a.js`.

**Root cause.** A lossy encoding validated after the round trip. It was introduced on this branch (c8641e87, the join; 78faf0f5, the line-per-path read). Wave files already pass `isRepositoryPath` at plan acceptance, so the live gap was the fix round files: `buildGateEditSchema` has `items {type: 'string'}` and `validateSchema` refuses only a blank string.

**The change.** `listCommitWords` gives `--files-file` no value when any entry is empty or holds a line feed, so `describeCommandStop` makes a terminal stop before any runner call, with the existing text "its --files-file value is not one the script takes". `[]` still sends no flag. The only entries refused are ones `molt.sh` would refuse anyway, so no committable list is lost. Every other control character, CR included, survives the join, and `molt.sh` still refuses it.

**The class eliminated.** `molt.sh` always reads the list the engine built, for every current and future caller, since all go through `runCommitStep`.

**Options ruled out.**

- **NUL separation.** The runner would write U+0000 through the Write tool and a JSON prompt block, the issue 595 class again, and the bash read drops NUL.
- **A JSON array.** It brings back model-written escapes, ruled out by Q1 of the issue 595 decision.
- **A per-line escape.** It needs model-made escapes and a decoder.
- **Length prefixes or one file per path.** Fragile, and they widen the hook's path class.
- **Raising `MAX_BUILT_SCRIPT_LENGTH` or a budget, or decoupling the seeded-sentence tests of `build.test.mjs`.** Not needed.

**The skill path.** On the `hivemind:molt` skill path the agent writes the lines itself, so there is no earlier list to lose. It cannot name a path holding a line feed, and the real dirty path is then refused as outside the list. This is a format limit, not a root cause.

**Room.** Paid for by folding the command stop of `runCommitStep` into its relay check, with the same behavior. Measured:

- `plugin/workflows/standard-delivery.js`: length 190,864 to 190,836 of 191,000; prose 41,976 of 42,100, unchanged.
- `plugin/workflows/pr-feedback-remediation.js`: length 176,088 to 176,060; prose 38,053 of 38,200, unchanged.
- `plugin/workflows/analysis-only.js`: unchanged.
- The seeded-sentence build tests now have about 45 characters of length room, from 17.

The workflow script tests pass, 3,477 in all.

**Decision.** Accepted by the run (Tier B, `plugin/governance/decision-autonomy.md`): the plan tripped no promotion gate and grew no surface. The ground of the 2026-10-25 amendment (local review finding c2e0ada3) carries a dated note.

**Version.** Patch, 10.0.6. It is a fix: a runner copy mistake in the subject or the file list can no longer make the inputs file invalid. Every built workflow script changed, so a run paused on an older build cannot resume. The local review fix da9b2eac stays in 10.0.6 and `plugin.json` is unchanged.

It updates these places in place, each with a dated note: the residuals "molt's inputs JSON is model-written" and "the runner is trusted to name only its own run's PR files" of Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592), the residual "a first file is left when the second Write fails" and the residual "invalid UTF-8 in the body becomes U+FFFD" of Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501), and the Scope of Amendment 2026-10-25: fix round files are checked by molt.sh alone (local review finding c2e0ada3).

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/595, https://github.com/brenpike/hivemind/issues/592, https://github.com/brenpike/hivemind/issues/538.

## Amendment 2026-11-25: the runner scripts refuse a whole data block, and the neutralizer keeps planner code spans (issue 683)

This amendment covers https://github.com/brenpike/hivemind/issues/683. A pull request opened with a runner data block as its body.

**Evidence.** In run wf_62cb0a39-1da, PR 681 opened with the raw `{path, content}` JSON block as its body, not the body text that block carried.

**Root cause.** Step 1 of `plugin/agents/synapse.md` asked a small model to pull one field out of a JSON object, and nothing downstream checked what it wrote. A runner that wrote the whole block produced a file that every rule of `open-plan-pr.sh` and `molt.sh` accepted as text.

**The change.**

- **The PR script.** The `validate_program` of `open-plan-pr.sh` refuses, before any change or push, a body file holding a whole data block (`body file holds a whole data block, not its content`) and a comment file holding one (`comment file holds a whole data block, not its content`). A whole data block is text that parses as one JSON object holding both a `path` and a `content` key; any other JSON, and text that is not JSON, passes. The body rule runs right after the body text rule, and the comment rule right after the comment rule. Both reasons start with `body ` or `comment `, so `isInputsRefusal` (`plugin/workflow-src/lib/pr.js`) matches them unchanged.
- **The commit script.** `molt.sh` refuses `subject file holds a whole data block, not its content`, `files file holds a whole data block, not its content` and `body file holds a whole data block, not its content`, in that order, after the inputs field rules and before the subject, body, breaking marker and files rules, so the named blocker wins over a subject line, subject length or path reason. An absent files or body file reads as empty and passes.
- **The runner.** Step 1 of `plugin/agents/synapse.md` now reads: "1. In prompt order, write each `*_file` block's decoded `content`, never the whole block, to its `path`." The file is 1,721 of its 1,727 bytes.
- **The neutralizer.** `neutralizePullRequestText` keeps a planner code span verbatim when it is one backtick, non-empty content with no backtick or line break, and one backtick, with no backtick touching either end. Everything else is neutralized as before. No fallback branch is needed: kept spans cannot touch each other, and a wrapped reference touching a kept span forms a double-backtick run inside one larger code span, so every mention, reference and URL still lands inside a code span as CommonMark pairs backticks. A stricter whole-text fallback was tried and did not fit `MAX_BUILT_SCRIPT_LENGTH` (193,000) with the seeded-sentence test variants. Fuzzed with 700k random strings under a CommonMark pairing model: no leak, and text with no kept span is byte-identical to before. Row SD-45 names the kept span.
- **Escapes outside a kept span.** `[`, `<` and `>` stay escaped as `\[`, `\<` and `\>`, under the existing residual "Markdown forms outside the neutralizer render" of Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501).

**What it amends.**

- The "One neutralizer" bullet of Amendment 2026-11-06: the pull request body is built in code and sent in its own file (issues 506 and 501). A planner code span of the form above now stays as written, and each at-mention, issue reference, owner/repo reference, GH-N reference and URL outside it still sits in a code span.
- The residual "the runner's copy has no digest check" of the same amendment, narrowed 2026-11-18 by Amendment 2026-11-18: the pull request comment is sent in its own file (issue 592). It narrows again: a whole-block copy can no longer become a PR body, reuse comment or commit text, but a wrong content copy is still unchecked. Still tracked as https://github.com/brenpike/hivemind/issues/538.

**Options ruled out.**

- **Removing the extraction step.** Giving the runner the raw text with the path outside it is not in the approved approach.
- **Raising the build cap.** `MAX_BUILT_SCRIPT_LENGTH` stays 193,000.
- **Narrowing the whole-data-block test.** Keying it on string values only, or on a `path` that names the holding file, is ruled out by the recorded decision below.

**Recorded decision, with its repeat scope.** A later finding or plan that asks for the opposite of this is a repeat, rejected by citing this record per `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings).

- **The whole-data-block test keys on both keys alone.** A JSON object holding both a `path` and a `content` key is refused, whatever their values. Decided by the user in the request for issue 683 (2026-11-25) and contested by local review that day, findings 522779151ccc70a6b82f602627ed35878fdba55e64eda78ac1575fe18fc8cf78 and 3aab23fc13316cd9d1e3ceee0f82f731b0f5dc2ab98e3806a87a1191d0f81f2a. Reason: `formatFileBlock` always emits both keys, so a narrowed test would refuse only a block the runner copied exactly and miss a crossed or re-spelled copy. Bounded impact: workflow-built text never parses as one JSON object, since the PR body always holds the Steps list and the reuse comment is a code-built lead. Only a caller that writes its own text, exactly such an object, is refused, with its named blocker, before any change or push. Not a recorded residual: no defect is left unfixed. Repeat scope: a finding that asks for a value-type check, a check that `path` equals the holding file, or removing the script refusal.

**Enforcement.** Tests by execution:

- `tools/test_open_plan_pr.sh` refuses a body and a comment file holding a whole data block, with or without a final line feed, extra keys or spacing, a body `{"path":false,"content":0}`, a body `{"path":"/docs","content":"text"}` and a comment whose `path` names the body file, before any push or `gh` call, pins its order against the title, draft and body rules, and passes a path-only object, a content-only object, Markdown, an array, a JSON string, trailing text and two values byte for byte.
- `tools/test_molt.sh` refuses a whole data block in the subject, files and body files, including a long, multi-line or extra-key block, a subject `{"path":false,"content":0}` and a body `{"path":"/docs","content":"text"}`, pins the blocker order against the type, subject line and files rules, and commits a path-only object, a content-only object, an array, a JSON string, invalid JSON, trailing text and two values as plain text.
- `tests/workflow-scripts/standard-delivery.test.mjs` pins the SD-45 neutralizer: a lone code span kept as written, each GitHub reference form in a code span, the escapes elsewhere, and a kept span joined with a wrapped reference beside it in one code span. The same file asserts the synapse step 1 wording.

**Budget.** No prose budget raise and no length cap raise. Measured after the change:

- `plugin/workflows/standard-delivery.js`: prose 41,958 of 42,084; length 192,859 of 193,000.
- `plugin/workflows/pr-feedback-remediation.js`: prose 37,935 of 38,065; length 177,583.

**Version.** Patch, 14.7.1. It is a fix: a whole data block written by the runner is refused before any change, and a planner code span renders as written.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/683, https://github.com/brenpike/hivemind/issues/538.

## Amendment 2026-11-26: engine commits and pull requests carry the harness attribution (issue 676)

This amendment covers https://github.com/brenpike/hivemind/issues/676. Before it, no commit or pull request the engine made carried the attribution text the harness gives the overlord.

**The user's decisions.** On 2026-11-26 the user took all three recommendations:

- **Q1, the shape.** One launch arg, `attribution`, of the form `{"commit": "<text>", "pr": "<text>"}`. Ruled out: two flat args, and lists of lines.
- **Q2, the remediation workflow.** `pr-feedback-remediation` takes the same arg. See ADR-0040, Amendment 2026-11-26: the remediation launch takes the harness attribution (issue 676).
- **Q3, the runner word class.** The `--body-file` word class of `plugin/workflow-src/lib/facts.js` widens to take the molt form.

**The change.**

- **The launch arg.** `readAttribution` (`plugin/workflow-src/lib/args.js`) reads it. Absent gives `{}`. Else it must be a plain object whose only keys are `commit` and `pr`, each a string of at most 1,000 UTF-16 code units, with no control character but tab and line feed and no lone surrogate. Any other value stops the launch before any agent call. A missing or empty key means no attribution for that channel.
- **Its source.** Only the overlord's own harness attribution, verbatim. Never external content. The engine never invents it.
- **Resume.** It is a launch arg, so the overlord's resume rule sends it again. `resume_args` stays `{answers, build}`.
- **Commits.** When the commit text is not empty, every engine commit passes `--body-file .hivemind/molt-inputs-<stem>-<label>-body.json` and a `body_file` block holding the raw text. This covers waves, fix rounds, review commits, the head check, and each retry under its own `-retry` label. `molt.sh` writes the subject, a blank line and the body, which git reads as trailers. `toCommitSubject` and `forbiddenSubjectTexts` are unchanged: planner text holding an attribution string still stops the run (SD-45) or falls back to the fixed subject (SD-66).
- **The pull request.** `buildPullRequestTexts` appends a blank line and the pr text to the body only, raw, after the size check and the forbidden-string check. The title and the comment never carry it. A reused pull request keeps its body. The worst-case body is `maxPullRequestTextLength()` plus 2 plus 1,000 characters.
- **The runner word class.** `runnerValuePatterns()` takes the molt or the pr inputs form for `--body-file`, as `plugin/hooks/synapse-gate.sh` already does. `--comment-file` stays the pr form alone.
- **The runner text.** `plugin/agents/synapse.md` lists `body_file` with `inputs_file`, for a commit or pull request; `comment_file` stays pull request only (local review finding ec7fc19e). Row SD-74 names the commit `body_file` block. A test reads each block's runner kinds from the synapse Input section and checks every runner prompt, with and without attribution, against them. The file stays 1,721 of 1,727 bytes.
- **Unchanged.** `molt.sh`, `open-plan-pr.sh` and `synapse-gate.sh`.
- **The overlord.** The `## Engine` paragraphs of `plugin/agents/overlord.md` pass `attribution` on the `standard-delivery` launch and on the `pr-feedback-remediation` escalation launch.
- **Contract rows.** SD-01, SD-42, SD-44, SD-45, SD-66 and SD-74 changed. SD-90 (launch attribution), SD-91 (commit attribution) and SD-92 (PR attribution) are new. PFR-01 changed and PFR-33 is new.

**What it amends.** The workflow bullet of Amendment 2026-11-19: the commit subject and file list are sent in their own files (issue 595) said `--body-file` stays pr-only for the engine. The engine now also sends it in the molt form.

**Enforcement.** Tests by execution:

- `tests/workflow-scripts/args.test.mjs` pins `readAttribution`: absent, each passing value and each refusal.
- `tests/workflow-scripts/facts.test.mjs` pins the `--body-file` class as the molt or pr form and `--comment-file` as the pr form alone.
- `tests/workflow-scripts/standard-delivery.test.mjs` and `tests/workflow-scripts/pr-feedback-remediation.test.mjs` pin the launch read, the resume, each commit call with its own body path, the body end, the unchanged title and comment, and the stops a planner text or an oversized body still makes. Each commits through the real `molt.sh` and opens or reuses through the real `open-plan-pr.sh`, behind the real gate hook.
- `tests/workflow-scripts/overlord-contract.test.mjs` pins the overlord launch text.

**Budget.** No prose budget raise and no length cap raise. Measured after the change, against main:

- `plugin/workflows/standard-delivery.js`: length 192,788 of 193,000, from 192,721; prose 41,593 of 42,084, from 41,897.
- `plugin/workflows/pr-feedback-remediation.js`: length 177,634, from 176,946; prose 37,807 of 38,065, from 37,823.
- `plugin/workflows/analysis-only.js`: length 63,726, from 63,693; prose 15,187, unchanged.
- `plugin/agents/overlord.md`: 29,986 of 29,992 bytes, from 29,977.

The room came from shorter `meta.js` descriptions and phase details and from folded launch readers.

**Recorded residuals.**

- **The pr text is added raw.**
  - **Not covered.** The engine does not neutralize it. Trust rests on the overlord rule that it is only the harness's own text.
  - **Bounded impact.** It is never external content, at most 1,000 characters, with no control character but tab and line feed, and never in a title, a comment or a commit subject.
- **A blank line inside the commit text splits the trailers.** The harness gives contiguous lines. The engine does not check it.
- **A resume from another session reruns calls.** A different `Claude-Session` line changes the commit and PR prompts, so those calls rerun rather than replay from the cache.
- **Reviewer fix-pass commits carry no attribution.** The `github-reviewer` agent makes those commits, not engine code.

**Version.** Minor, 14.8.0. It adds a launch arg and new commit and pull request text. Every built workflow script changed, so a run paused on an older build cannot resume.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/676.

### Local review findings 7c55c376 and 2dc34c61: the attribution arg is trusted harness text (2026-11-26)

The findings: `readAttribution` takes any printable text, so a bad or compromised launcher could add commit trailers, split the trailer block, or put Markdown, links or mentions in a pull request body (7c55c376). `buildPullRequestTexts` appends the pr text after the size check and the forbidden-string check, so that text can hold a forbidden string and take the body past the cap (2dc34c61).

**Threat model.** The launcher is the overlord. It supplies every launch arg and already holds commit and push authority, so it can write any commit or pull request text without the engine. A launcher that sends hostile attribution is already past any boundary `readAttribution` could guard, so a format check there adds no trust boundary. The arg is the overlord's own harness attribution, verbatim, never external content (see **Its source**). The forbidden-string check keeps attribution out of planner text; the harness text is that attribution, so it is exempt by design. The body bound is the stated worst case, `maxPullRequestTextLength()` plus 2 plus 1,000 characters.

**Decision.** Keep the code. Add no trailer allowlist, no pr template and no check of the pr text against the forbidden strings or the body cap. Both findings are rejected, and a later finding that contests this threat model is a repeat.

**Decided by.** The run, 2026-11-26, per `plugin/governance/decision-autonomy.md` (Review Calls), taking option A of the call on finding 7c55c376 (A: record this threat model and keep the code; B: check the trailer format and count the pr text in the size check; C: build the text from typed fields). The overlord agreed with the strong recommendation, and the pick is reversible and not architectural.

## Amendment 2026-11-27: a plan that carries out a change of approach can be accepted (issues 696 and 692)

This amendment covers https://github.com/brenpike/hivemind/issues/696 and, in its issue 692 part below, https://github.com/brenpike/hivemind/issues/692. After the user picked B, "Change approach.", the plan that carried out that change was asked the same approach question, with no way to accept it.

**Evidence.** Found in the acceptance smoke run of https://github.com/brenpike/hivemind/issues/622.

**Root cause.** `buildRemediationPlanBrief` (`plugin/workflow-src/lib/briefs.js`) chose the approach options from `plan.remediation_gate.repeats_surface` alone. Nothing recorded that the user had already answered B, so the plan carrying out B got A, B and C again.

**The change.**

- **The run state.** `run.approachChanged` is unset at `createRunState`.
- **Where it is set.** `requestReviewReplan` (`plugin/workflow-src/standard-delivery/review.js`) sets it on a reply to a repeated root cluster: true when the reply picks B, false otherwise. The latest answer wins. `runPlanningPass` (`plugin/workflow-src/lib/plan.js`) sets it true only when the revise does not settle a shown remediation plan acceptance whose reply picked B. It is never set in the settled branch: that would rebuild a different brief and key for the restored plan and fire the issue 434 defect stop.
- **The carried brief.** When `repeats_surface` holds and `run.approachChanged` is true, the lead reads "Run the remediation plan that carries out your change of approach on the working branch, then every gate again.". Option A is "Accept this plan and run its steps." and option B is "Stop before any step runs.", with A recommended strong. The gate is still architectural, so the plan is still asked. The Promotion Gate is unchanged, and no governance text changed.
- **`describeApproachChange`.** It now matches option B by its summary, so it returns an empty string for every brief that is not the approach question.
- **Accept.** The revise planner's settled labels settle it, as the answer log of Amendment 2026-10-28: answers kept across replans, and a build check on resume (issue 472) already holds. No code reads the reply's letter. A settled reply runs the plan with no further pause.
- **Both workflows.** standard-delivery and pr-feedback-remediation share the brief and the planning pass.

**What it amends.** Decision 1 of Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587), with a dated note.

**Options ruled out.**

- **Skipping the question.** The Promotion Gate asks whenever `repeats_surface` holds.
- **A code parse of an Accept letter.** Settled stays the revise planner's call, through its settled labels.
- **A sticky flag.** The latest answer wins, so the lead never claims a change the user withdrew.
- **A new Ask Set reason.** The Ask Set stays closed.
- **Not the run-wide trigger key ADR-0038 ruled out.** The flag changes only the options of a question that is still asked. It decides no ask.

**Enforcement.** Contract rows SD-40 and SD-87 in `plugin/workflow-src/standard-delivery/contract.js` and PFR-16 in `plugin/workflow-src/pr-feedback-remediation/contract.js`, each tested by execution in `tests/workflow-scripts/standard-delivery.test.mjs` or `tests/workflow-scripts/pr-feedback-remediation.test.mjs`.

**Budget.** No prose budget raise and no length cap raise. Measured after the change:

- `plugin/workflows/standard-delivery.js`: length 192,873 of 193,000, from 192,800; prose 41,633 of 42,084, from 41,604.
- `plugin/workflows/pr-feedback-remediation.js`: length 177,979, from 177,634; prose 37,903 of 38,065, from 37,807.
- `plugin/workflows/analysis-only.js`: unchanged.

The room came from trims inside `briefs.js`, `plan.js` and `review.js` with no change of behavior.

**Recorded residuals.**

- **A B in the user's own words is not read.** The same rule as `describeApproachChange`: only option B by its summary counts.
- **A B whose revise settles the shown plan sets no flag.** The settled branch never sets it.
- **Launch decisions are not read.**
- **Recurrence across runs.** Tracked in https://github.com/brenpike/hivemind/issues/593.

**Version.** Patch, 14.9.2. It is a fix: the plan that carries out the user's change of approach can now be accepted.

It updates decision 1 of Amendment 2026-11-18: a repeated non-closing fix asks the user (issue 587) in place. The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/696, https://github.com/brenpike/hivemind/issues/622, https://github.com/brenpike/hivemind/issues/593, `docs/adr/0038-root-cause-at-the-first-finding.md`.

### Issue 692: the runner resolves a relative inputs path against its working directory (2026-11-27)

The synapse gate refused the inputs-file Writes of a pull request step, and the run blocked there.

**Evidence.** Reproduced on 2026-11-27 in a scratch clone of brenpike/hivemind-smoke, with the plugin loaded by `--plugin-dir` from a copy outside the repository and synapse on haiku. `<cwd>` is the runner's working directory.

- Run 1: the `commit-1-1` Write went to `<cwd>/.hivemind/molt-inputs-…-commit-1-1*.json`, an absolute path under the working directory. Allowed.
- Run 2 (`wf_8ddfdeb8-8ae`): `commit-1-1` wrote an absolute path under `<cwd>` and `commit-1-2` the relative `.hivemind/molt-inputs-…-commit-1-2*.json`, both allowed. The `pr-1` runner wrote `pr-inputs-…-pr-1.json`, `-pr-1-body.json` and `-pr-1-comment.json` under an absolute `.hivemind/` folder outside `<cwd>` that it made up, named like a session folder (`…-claude-worktrees-brood-…-engine-runner`). The gate denied each Write with `outside-dir`, and the run blocked at its pull request step.

**Root cause.** The runner prompt gives each file block a relative `.hivemind/` path, and the Write tool wants a file path. `plugin/agents/synapse.md` named no folder to resolve a relative path against; its only path rule was the `{plugin-root}` replacement in the command. So the runner sometimes put another folder in front of the path. The gate denied it, as it must, since its rule is anchored on the working directory (issue 561). The engine was correct: every path it builds is `.hivemind/<kind>-inputs-<stem>-<label>….json` (`buildInputsPath`, `plugin/workflow-src/lib/commit.js`).

**The change.** Step 1 of `plugin/agents/synapse.md` gains one sentence: "Resolve a relative `path` against your working directory, never another folder." The gate, the scripts and the engine are unchanged. No absolute path is built from the facts `root` value: the issue 561 decision anchors every check on the working directory, never on the checkout top.

**Why a prompt sentence.** The issue 561 amendment ruled out a prompt rule as a bound, and this sentence is no bound either: the gate still denies a path outside the working directory. It names the anchor the runner was missing, so the Write it makes is the one the gate allows.

**Test.** `tests/workflow-scripts/standard-delivery.test.mjs` asserts the sentence is in `synapse.md`, and that every file block path of every commit and pull request runner prompt, in the plain, fix-flow and attributed runs, starts `.hivemind/<kind>-inputs-`, with no leading `/`, no `{` and no further folder.

**Budget.** No raise. `plugin/agents/synapse.md` measured 1,721 bytes before and 1,726 after, against its budget of 1,727. The room came from unpinned trims: step 3's two "word for word" clauses fold into one, "after a failed Write, run nothing" becomes "then run nothing", "Never retry, change the command or run a second one." becomes "Never retry or change the command." (step 2 already allows exactly one Bash call), and the description drops "hivemind" before "runner script". Every pinned sentence is kept byte for byte.

**Recorded residual.** A runner may still ignore the sentence. Root cause: a model instruction is not a control. Bounded impact: the gate denies the Write with `outside-dir` before the script runs, so no git write is made and the run blocks, as before.

**What it amends.** Amendment 2026-11-13: the synapse inputs Write is anchored on the working directory (issue 561), with a dated note.

**Version.** Patch, in 14.9.2. It is a fix: commit and pull request steps are no longer refused by the gate for a path the runner made up.

Links: https://github.com/brenpike/hivemind/issues/692, https://github.com/brenpike/hivemind/issues/561.

## Amendment 2026-11-28: a wave commit subject is the plan title (issue 709)

This amendment covers https://github.com/brenpike/hivemind/issues/709. A wave commit subject was a step outcome, cut inside a code span.

**Evidence.** The idea-to-ready close-out run `wf_504633d2-3c3` (PR #708) committed `fbfca521` with the subject below. The squash merge carried it onto main as `d09d2a18`, with ` (#708)` appended:

```
docs: In docs/initiatives/idea-to-ready/solution-design.md, line 1 stays `#
```

The subject is a planner sentence about file layout, not what the commit does, and it ends inside an open code span.

**Root cause.** Three parts.

- **The subject source.** `buildWaveSubject` (`plugin/workflow-src/lib/workers.js`) took the outcome of a one-step wave, or the step ids then the first outcome. A step outcome describes a result, never a subject.
- **The step id prefix.** Trunk already joined a partial wave's step ids by `, `, then `: `, ahead of its text, and cut the whole once at 72 code points. Step ids are planner free text, of any count and any characters, joined ahead of one cut that cannot know what must survive. Four axes of this one construct:
  - A long id list pushes the title out of the subject.
  - A cut can leave a partial id list, ending mid-id.
  - An id holding `!:`, a BREAKING CHANGE marker or an attribution string forces the fixed fallback subject for the whole wave.
  - An id holding an unclosed bracket or backtick makes the shared cut drop everything after it.
- **The cut.** `toCommitSubject` (`plugin/workflow-src/lib/commit.js`) cut that text with `cutAtBoundary` (`plugin/workflow-src/lib/result.js`), which checks for no open bracket or code span. The bracket-safe title cut of Amendment 2026-10-30: the pull request title is a plan field (issue 469), `findUnclosedOpeners` in `plugin/workflow-src/lib/title.js`, checked brackets but not backticks, so a pull request title could end inside a code span the same way.

**The change.**

- **The subject source.** `buildWaveSubject(plan, waveNumber)` returns `toCommitSubject(plan.title, fallback)`, so every wave gets `plan.title`, the plan field the plan check already checked. No step id and no step outcome reaches a commit subject. Step ids reach only the pull request body.
- **The subject cut.** `toCommitSubject` cleans the text with `cleanTitleText` and cuts it with `cutTitleText` (`plugin/workflow-src/lib/title.js`) to `maxSubjectLength()`, 72 code points. Its fallback rules are unchanged: a blank subject, `!:`, a BREAKING CHANGE marker or an attribution string still gives the fixed subject naming the wave.
- **The shared cut.** `cutTitleText` returns a text within its room unchanged, backticks kept. A text over its room has every backtick removed, then is cleaned again. It is returned whole if it then fits. Else it is cut at a word, its end trimmed and its brackets closed as before. A cut text never holds a backtick, so it holds no code span. `findUnclosedOpeners` pairs only `(`, `[` and `{`. So neither a commit subject nor a pull request title cut ever ends inside a bracket the cut text opened or a code span.
- **Text that names it.** The doc comments of `commit.js`, `pr.js`, `title.js`, `workers.js` and `plugin/workflow-src/standard-delivery/main.js`, and the `plan.title` description in `plugin/references/plan-schema.json`, now say `plan.title` reaches the wave commit subjects as well as the pull request title.

**Local review finding: runs of more than one backtick.** The first form of the shared cut paired single backticks in `findUnclosedOpeners`. A Markdown code span opens and closes with backtick runs of equal length, so a cut like ``Add ``code`` ended inside a double-backtick span (local review finding `c8abfefd`, medium).

- **Root cause.** The cut hand-parsed code span syntax. Any rule short of the whole CommonMark rule misreads some run, and the whole rule is more than a title cut should hold.
- **Rejected: a CommonMark run-length rule in `findUnclosedOpeners`.** It leaves open backslash escapes, a run split by the cut, autolink and HTML precedence, and the fallback when an opener has no closer. It adds run state to the scan.
- **Rejected: cutting before the first backtick.** It interacts with the bracket cut and loses more text.
- **Recorded decision (user decision 2026-11-28, approach A).** A text over its room loses its code formatting: every backtick is dropped before the cut. The cut then has nothing to parse for code spans, so no run length can end inside one.
- **Bounded impact.** `plan.title` is meant to be at most 72 code points, so a wave subject is rarely cut. The pull request title room is about 250 code points. Wave subjects live only on the work branch, and a squash merge keeps the pull request title.

**Surface account.** Nothing is added. Removed: the step outcome as a subject source, the step id join, the `waveSteps` parameter of `buildWaveSubject`, the `cutAtBoundary` use in `toCommitSubject`, and the backtick as an opener in `findUnclosedOpeners`. Changed: `cutTitleText` drops every backtick from a text over its room before the cut, and both the commit subject and the pull request title use it. `cutAtBoundary` itself is unchanged for its other callers.

**Contract rows.** In `plugin/workflow-src/standard-delivery/contract.js`:

- **SD-66** now reads that every wave gives `plan.title`, cleaned by `cleanTitleText` and cut by `cutTitleText` to at most 72 code points, kept as written when it fits, else with every backtick dropped before the cut, so it holds no code span and never ends inside a bracket the cut opened, and that no step id or step outcome reaches a commit subject.
- **SD-44** now says the pull request title is kept as written when it fits, else has every backtick dropped before a cut at a word boundary, so it holds no code span, and never ends inside a bracket the cut opened.

**Enforcement.** `tests/workflow-scripts/standard-delivery.test.mjs` pins, by execution, that the subject of every wave, partial or whole, is the cut `plan.title` with no step id or step outcome, the PR #708 text cut with its backticks dropped, a cut text never holding a backtick, a text within its room keeping its backticks, a run of more than one backtick never ending a cut inside a code span, each fallback, every subject passing the real `molt.sh` subject rules, and the pull request title cut with its backticks dropped and not ending inside an open bracket.

**Budget.** No prose budget raise and no length cap raise. Measured after the change, against main:

- `plugin/workflows/standard-delivery.js`: length 192,794 of 193,000, from 192,873; prose 41,624 of 42,084, from 41,633.
- `plugin/workflows/pr-feedback-remediation.js`: length 177,900, from 177,979; prose 37,894 of 38,065, from 37,903.
- `plugin/workflows/analysis-only.js`: unchanged, length 63,726 and prose 15,187, since `result.js` is untouched.

**Recorded decision: the step id prefix is removed, not given a length budget.** A length budget on the ids was rejected: it closes only the length axes, the pushed-out title and the partial id list, not the `!:`, marker and attribution fallback or the unclosed bracket or backtick, and it adds a constant and a branch. So the waves of a multi-wave plan share one subject. Bounded impact: the subjects live only on the work branch, a squash merge keeps one, each wave commit's files tell the waves apart, and the step list in the pull request body names each step.

**Recorded residual.** A title within its room keeps what it holds. A `plan.title` that fits its room is not cut, so an unbalanced backtick or bracket the planner wrote stays as written. Bounded impact: it is the planner's own text, shown as written, and a cut text holds no backtick and never ends inside a bracket it opened.

**Version.** Patch, 14.9.8. It is a fix: a wave commit subject names the change, and a commit subject or pull request title that is cut holds no code span and does not end inside an open bracket.

The rest of ADR-0037 is unchanged.

Links: https://github.com/brenpike/hivemind/issues/709, https://github.com/brenpike/hivemind/pull/708, https://github.com/brenpike/hivemind/issues/469.

## Amendment 2026-12-04: a loop cap opens a ready PR, and one edge-case round ends local review (ADR-0049)

[ADR-0049](0049-realistic-risk-and-diminishing-returns.md) amends two parts of this ADR. The rules live in ADR-0049 and their text homes; this section only points there.

- **Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2), "A draft PR at the loop caps".** A loop cap now opens the PR ready for review, still listing the open findings. A launch that asks for a draft keeps the draft. Instinct still stops at its cap (ADR-0049 decision 6).
- **Amendment 2026-10-23: local review holds the pull request on every path (issue 444), "Diminishing returns follows the two-round rule".** The two-round gate is dropped: one round whose findings are all edge cases or wording ends local review. The fix-ledger detector keeps its 2-iteration minimum (ADR-0049 decision 5).

The rest of ADR-0037 is unchanged.
