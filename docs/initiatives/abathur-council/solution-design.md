# Solution design: Abathur council

This is the HOW for [docs/prds/abathur-council.md](../../prds/abathur-council.md). Epic #716, seeded from #638, tracks it; slices #618 and #624 moved here from Idea to Ready (#614), and Seam order splits three more from them. The design-stage ADR is [ADR-0047](../../adr/0047-abathur-council.md). It works in a consumer project with only the plugin installed: a second model, the local review tool, Codex, Fable and CI are each optional, detected and given a stated fallback (`docs/engineering-principles.md` P26). Terms are those of [CONTEXT.md](../../../CONTEXT.md): **Council**, **Abathur**, **Overseer** and **Synapse**. A new term this design needs is described where it is first used. #618 updates the glossary's **Synapse** entry from five exact runner commands to six (Synapse Runner Gate seam).

Council policy is the PRD's, cited by criteria label, as (PRD, Convening), and never copied here: the never-sent set, the explicit `needs_user_fact` `false` mark, the per-run cap, the outcomes, the usable member count and the second-model rule. Each mechanism below is stated once, at its section, and cited elsewhere.

The design builds on what Idea to Ready moved here: decisions D12, D13, D14, D16, D18, D21, D22, D23, D25, D26 and D30 under "Decisions moved to the council initiative" in [docs/initiatives/idea-to-ready/solution-design.md](../idea-to-ready/solution-design.md), the answers Q2 A, Q3 A, Q4 A, Q6 A, Q7 A and Q8 A under "Moved to #638 with the council" in [its review record](../idea-to-ready/review-record.md), and the deferred findings R4A4, R4B2 and R4B4 of that record. Each moved decision is recorded under Decisions with its new number and its Idea to Ready number. The council text those decisions first had, at the parent of commit `7931ea1e`, is a source, not a contract: where the code changed since, this design follows the code.

## Context and code truth

Checked at commit `b58bd949`, whose `plugin/` and `tools/` equal main at `14d90dd0`. Line numbers are at that commit. Each fact names what exists today; Components say what changes.

- **Standard-delivery pause.** A planning pass resolves every planner question in `resolvePlanAsks` (`plugin/workflow-src/lib/plan.js:447`) through `resolveDecision` (`plan.js:392`) with kind `planner_question` and the pass as scope, and keys each question through `questionKey` (`plan.js:366`) from its kind, the pass and the question as rendered. The pass puts its asks in one pause (SD-09): `pauseDelivery` (`plugin/workflow-src/lib/record.js:405`) builds it with `planPause` (`record.js:395`) and returns `pauseForUser` (`plugin/workflow-src/lib/result.js:296`). The result's keys are fixed by `resultFields()` (`result.js:163`): `needs_user`, `outcome`, `retry_minutes`, `resume_args`, `pr`, `message`. The completion notice budget is 7744 characters (`noticeBudget()`, `result.js:182`), and `canCarry` keeps `resume_args` to half of it (`result.js:291`). The one result with `needs_user` false is the service wait of `pauseForRetry` (`result.js:300`), called only in `waitForService` (SD-84, SD-82).
- **Standard-delivery resume.** `resume_args` is `{answers, build}` alone (`plugin/workflow-src/standard-delivery/main.js:67`): one reply string per round, and the build id (SD-68). A resumed run replays from cache and rebuilds its state from the replies. A planning reply goes to the revise pass, which names in `settled` the shown labels it settles (SD-09, SD-67); only those keys count as answered. Each planning reply round applies `readReplyChoices` to `run.approvals` (SD-77). An answer entry may carry `decided_by` (`plugin/workflow-src/lib/brief.js:320`); local review already logs one with `decided_by` `run` (`plugin/workflow-src/standard-delivery/review.js:350`). Taken decisions are listed under "Decided for you" on the pull request (`buildRunRecordParts`, `record.js:281`), the decision journal of ADR-0048 decision 6.
- **decide() and the Ask Set.** `decide()` (`plugin/workflow-src/lib/decide.js:91`) is the only place a decision is resolved ([ADR-0026](../../adr/0026-decision-autonomy-and-post-merge-report.md) and [ADR-0036](../../adr/0036-analysis-only-first-workflow-on-script-engine.md) decision 6). Its check order is hard_stop, malformed_brief, recommendation_not_an_option, unknown_kind, table_surface, bad_cell, gate_irreversible, gate_architectural, gate_safety, no_recommendation. The closed Ask Set is `askReasons()` (`decide.js:73`); the list reasons are `beyond_request` and `outside_limits` (`decide.js:77`). A weak recommendation is taken. The run's level is always the table's `default_level` today (`main.js:449`, "until slice 3").
- **Decision autonomy table.** `plugin/references/decision-autonomy-table.json` has levels `high`, `balanced` and `low`, default `high`, six hard stops and thirteen rows. `planner_question` is `auto` at `high` and `surface` at `balanced` and `low`, resolved at `standard-delivery.plan`, `analysis-only.analyze` and `pr-feedback-remediation.plan`. There is no unattended level and no park action yet (#607).
- **Decision brief schema.** `plugin/references/decision-brief-schema.json` has `additionalProperties` false and requires `id`, `kind`, `problem`, `criticality`, `options`, `recommendation`, `assumptions` and `gate`. `recommendation.strength` is `strong`, `weak` or `none`. It has no dissent, no member provenance and no field for a fact only the user holds. Cerebrate reads the schema file for field meanings before returning a question (`plugin/agents/cerebrate.md:87`).
- **Its bundled copies.** The build bundles the schema into each built script as `BRIEF_SCHEMA`, cut by `projectSchema` (`tools/build_workflows.mjs:248`), which drops every title and description and keeps every validation keyword. All three built scripts carry it: standard-delivery and pr-feedback-remediation build their plan result schema from it (`main.js:347`; `plugin/workflow-src/pr-feedback-remediation/main.js:121`), and analysis-only its analysis schema (`plugin/workflow-src/analysis-only/main.js:218`). A data constant is written as `JSON.stringify(data, null, 1)` with leading spaces removed (`build_workflows.mjs:451`), one key or element per line. One optional boolean field, `"needs_user_fact": {"type": "boolean"}`, costs 42 characters in each built script; its description costs none.
- **Size limits.** `tools/build_workflows.mjs` fails a built script longer than `MAX_BUILT_SCRIPT_LENGTH`, 193000 characters (`build_workflows.mjs:286`, enforced at `:863`), a 7000 margin under `WORKFLOW_APPROVAL_LIMIT`, 200000, above which the Workflow approval dialog of Claude Code 2.1.308 offers only No (`:285`). It also bounds each line to `MAX_BUILT_LINE_LENGTH` 2048 and the sum of squared line lengths to `MAX_BUILT_LINE_SQUARES` 50000000 (`:309-310`), and the characters of string and template literals, counted by `countProseCharacters`, to each script's entry in `tests/policy/prose-byte-budget.json`. Measured at `b58bd949`, as the string length of the file read as UTF-8:

  | Built script | Length | Free under 193000 | Literal characters | Literal budget | Longest line | Squared-length sum |
  |---|---|---|---|---|---|---|
  | `plugin/workflows/standard-delivery.js` | 192770 | 230 | 41624 | 42084 | 384 | 14592033 |
  | `plugin/workflows/pr-feedback-remediation.js` | 177876 | 15124 | 37894 | 38065 | 346 | 12992203 |
  | `plugin/workflows/analysis-only.js` | 63726 | 129274 | 15187 | 15772 | 247 | 3875448 |

  Two measured levers exist in the build output. Written with one compact JSON entry per line, split further only where a line would pass 2048, the three data constants of standard-delivery shrink by 884 characters, with no line over 1362. Of standard-delivery's 5219 line breaks, 4098 follow `{`, `;`, `,`, `(` or `[` or precede `}`, `]` or `)`; joining those up to a 120-character line removes an estimated 2868 characters at a squared-length sum near 19300000. That estimate reads lines, not tokens, so the slice that builds it measures on tokens.
- **Synapse Runner Gate.** `plugin/hooks/synapse-gate.sh` lets `hivemind:synapse` run five runner scripts with no prompt, only in exact form: `molt.sh`, `gather-facts.sh`, `create-working-branch.sh`, `bump-type.sh` and `open-plan-pr.sh` (`plugin/governance/security-policy.md`, Synapse Runner Gate). Synapse's Write is allowed only to `.hivemind/molt-inputs-<token>.json` and `.hivemind/pr-inputs-<token>.json`, checked by `hivemind_inputs_path_problem` in `plugin/skills/_shared/containment.sh`. `plugin/skills/_shared/settings-merge.sh:398-400` seeds `Edit(.hivemind/seed-inputs-*.json)`, `Edit(.hivemind/molt-inputs-*.json)` and `Edit(.hivemind/pr-inputs-*.json)`, which approve synapse's Write when the hook cannot decide (a recorded residual of that section). Workflow scripts start synapse; it is not in the overlord's Agent allowlist.
- **Overlord launch.** `plugin/agents/overlord.md` (`## Engine`) launches only the workflows that section names, through `hivemind:route-workflow`, with fixed args: `request`, `trunk`, `references`, and for standard-delivery `local_review`, `draft`, `attribution` and, when settled before launch, `decisions`. Its Agent allowlist (`overlord.md:14`) is general-purpose, cerebrate, drone, changeling, local-reviewer and github-reviewer. A refused or blocked launch continues on Instinct. A No at the Workflow approval prompt interrupts the turn, and nothing falls back.
- **Overlord resume.** When `needs_user` is true the overlord shows `message`, waits for the user's reply and resumes the same run by name with `resumeFromRunId`, args the launch args, each key of `resume_args` at the top level and `reply` the user's reply verbatim. "Never answer for the user." Resume args hold only those keys. A result with `retry_minutes` is shown, waited out with one background `sleep`, and resumed with `reply` set to `retry`, which is not an answer for the user.
- **ADR-0045 park.** [ADR-0045](../../adr/0045-lair-software-factory.md) decision 6 makes `unattended` a level selected only by `HIVEMIND_LAIR_STRAIN`, in which `decide()` gains a third action, park, and every place the overlord would ask becomes a park. Decision 7 parks a choice with no recommendation and a fact only the user holds as answerable `decision` and `fact` parks, and injection-suspect content as an `approval` park. None of it is built: #607 builds the level and is blocked on #604.
- **Design stages.** The guide, `hivemind:idea-to-ready`, writes every design through a standard-delivery guide run (`compose --kind design`, `plugin/skills/idea-to-ready/scripts/idea-to-ready.sh:1519`), so a design decision hivemind:solution-design returns as a question reaches the run as a planner question. The guide's own decisions follow the design-decision rule (`plugin/skills/idea-to-ready/SKILL.md:42`). That rule, in `plugin/governance/decision-autonomy.md` (Review Calls), asks a design decision with no strong recommendation, "never deferred (brenpike/hivemind#638 may change that only by its own ADR)". This is ADR-0046's interim rule ([ADR-0046](../../adr/0046-idea-to-ready-process.md) decision 8, answer Q16 A).
- **Local review tool.** `plugin/skills/adaptation-cycle/scripts/run-review.sh` reads `HIVEMIND_LOCAL_REVIEWER` once: unset gives the `codex-plugin` preset when a Codex companion script is installed, else `skipped: no-reviewer`; `codex-plugin` runs the preset through the companion task command with a prompt (ADR-0042, Amendment 2026-11-26); a JSON argv list runs with no shell; anything else is `skipped: bad-setting`. It checks the work tree before and after, never names a model, and only the local-reviewer agent calls its skill ([ADR-0042](../../adr/0042-tool-neutral-local-review.md) decisions 7 and 9).
- **Reviewer model fallback.** `HIVEMIND_DESIGN_REVIEW_MODEL` is read by `plugin/skills/design-review/scripts/design-review.sh` (`model`, `:350`): unset or malformed runs the pass on cerebrate's own model, malformed is reported as invalid, a model the call cannot reach re-runs the pass on cerebrate's own model, and the record names each pass's model (ADR-0046 decision 6).
- **Prose budgets.** Measured as CHECK 18 measures, bytes with CR stripped, against `tests/policy/prose-byte-budget.json`: `plugin/agents/overlord.md` 29947 of 29992 (45 free), `plugin/agents/synapse.md` 1726 of 1727 (1 free), `plugin/governance/security-policy.md` 23778 of 23856 (78 free), `plugin/governance/decision-autonomy.md` 8885 of 8899 (14 free), `plugin/agents/cerebrate.md` 16895 of 16895 (0 free), `plugin/skills/idea-to-ready/SKILL.md` 7427 of 7443 (16 free).
- **Scan step.** `runScanStep`, `buildScanPrompt` and `describeScanProblem` (`plugin/workflow-src/lib/facts.js:511-574`) and `runPassScan` (`plugin/workflow-src/lib/runner.js:302`) are bound to a facts file: the prompt has the scan read the facts file's external texts, one per `text_id`, and the problem text names a planning stop.
- **No council code exists.** No Abathur or Overseer agent, no council workflow and no `needs_user_fact` field exist on main.

## Components

### Council workflow

A new workflow script, `hivemind:council`, built to `plugin/workflows/council.js` from `plugin/workflow-src/council/`. It is the decision service: it takes one hand-off (Hand-off value), runs the council and returns one result (Council workflow result). It is launched only by the overlord, never routed by `hivemind:route-workflow`. It writes only the runner member's inputs file, through synapse, which `council-member.sh` deletes after reading, and it makes no git change.

For caller `design`, its code first checks eligibility and the cap: an explicit `needs_user_fact` `false`, no strong recommendation, a gate clean on Promotion Gate clause 1, and `consults` below `per_run_cap`. When any check fails, nothing convenes and it returns the not-convened form (Council workflow result). Its steps, in order:

1. **Setting.** Synapse runs `council-member.sh` in setting mode, which also prints the token of the runner member's inputs file (Runner member script).
2. **Members.** The script launches three or four members in parallel: three Overseers, on the angles `risk` (correctness and risk), `value` (effort against value) and `fit` (fit with the project's documented principles and ADRs), plus the runner member, on angle `all`, when the local review tool can run.
3. **Member scan.** One scan step, run by the council-only scan function, reads every opinion (Trust boundaries).
4. **Abathur.** The script launches Abathur with the brief and the scanned opinions as data.
5. **Abathur scan.** One scan step reads Abathur's output.
6. **Gate read.** Only when Abathur names an option other than the brief's recommended one: one fresh hivemind:cerebrate call reads that option against the Promotion Gate and returns the brief schema's gate object, all three clauses set. That read stands as the producer's gate for both callers, and its one owner is (PRD, Every gate stays the producer's). A delivery caller counts all three clauses; a design caller counts clause 1 only. The call's task is the gate-read task #618 adds to `plugin/agents/cerebrate.md`, since the agent owns its own prose and the script passes only the task and the data (`docs/engineering-principles.md` P24).
7. **Compose.** Code composes the council result (Council result contract).
8. **Resolve.** For a delivery caller, `decide()` resolves the composed brief with kind `planner_question` at the level the council derives itself: the level a script reads once #607 lets scripts read it, and the table's `default_level` until then. The script returns a council reply or a question. For a design caller it returns the council result and resolves nothing (Design-stage consult).

The caller decides to convene; the workflow's code launches the members (PRD, Council). It bundles `decide.js`, `schema.js` and `result.js` from `plugin/workflow-src/lib/`, so it holds the same `BRIEF_SCHEMA` and `AUTONOMY_TABLE` as the other scripts. Since the scan step of `lib/` is bound to a facts file (Context and code truth), it bundles a new council-only scan function from `plugin/workflow-src/council/`, which the build prunes from the other built scripts. The scan code of `lib/facts.js` and `lib/runner.js` stays byte-identical, so the scan adds nothing to built standard-delivery.

### Abathur agent

`plugin/agents/abathur.md`, read-only (Trust boundaries). It weighs the members' opinions on one brief and returns only its output (Council result contract).

### Overseer agent

`plugin/agents/overseer.md`, read-only (Trust boundaries). It gives one opinion on one brief from its assigned angle, on its assigned model (Council result contract), and can read the code a question names.

### Runner member script

`plugin/skills/council-member/scripts/council-member.sh` with `plugin/skills/council-member/SKILL.md`, the sixth script of the Synapse Runner Gate (D10). Two modes:

- **Setting mode** prints `runner=<tool>` or `runner=none`, `models=<list>`, `setting=valid` or `setting=invalid`, and `token=<token>`, a token the script makes. The inputs path `.hivemind/council-inputs-<token>.json` is built from it, so two councils in one checkout never share a file. `<tool>` is `codex-plugin` for the preset or the basename of argv[0] for a JSON argv list, read from `HIVEMIND_LOCAL_REVIEWER` exactly as `run-review.sh` reads it. `models` is read from `HIVEMIND_COUNCIL_MODELS`, a comma- or space-separated list of model names; entry `i` sets Overseer `i`'s model, and a missing entry leaves that Overseer on its own model. A value with an entry outside design-review.sh's model pattern, `^[A-Za-z0-9][A-Za-z0-9._:\[\]-]{0,63}$` (`plugin/skills/design-review/scripts/design-review.sh:352`), is invalid.
- **Opinion mode** reads the brief from its inputs file `.hivemind/council-inputs-<token>.json`, only after `hivemind_assert_inputs_contained`, runs the configured tool with a fixed opinion prompt that holds the brief as data, and prints the reply's member output JSON. A tool that cannot run prints `skipped: <reason>` and gives no opinion. Its kernel deadline and the Bash timeout synapse's prompt sets are stated together: the deadline is 570 seconds less the seconds the script has spent, below the Bash tool's `timeout` of 600000 ms, as run-review.sh's 570-second budget sits below the review call's 600000 ms (`run-review.sh:201`).

Per `docs/engineering-principles.md` P9 it shares only the runner's kernel with `run-review.sh`: the reviewer-setting read and argv check, the no-shell run under `timeout -k 5 <deadline>`, the before/after work-tree check and the reply JSON extraction. The kernel moves to `plugin/skills/_shared/runner-kernel.sh`; review mode's behavior and output do not change.

### Brief field

`plugin/references/decision-brief-schema.json` gains one optional boolean, `needs_user_fact`, whose description gives its meaning (Brief field contract). Nothing else in the shared brief changes (D3).

### Convening rule

`plugin/references/decision-autonomy-table.json` gains a top-level object `council_consult`, beside `rows` and never a row: one value per level, `consult` or `skip`, and an integer `per_run_cap` (D5, D8). `projectAutonomyTable` projects it, so every built script carries it. `rows` and `hard_stops` are unchanged, so no call site can pass it as a kind. #618 adds it, the projection and the D19 data test, so the guide (S2) and the delivery consult step (#624) both read it once they land.

### Delivery hand-off

The only council code in standard-delivery: a consult step in its planning pass, the hand-off pause, and the reading of a council reply. It lives in `plugin/workflow-src/standard-delivery/` and reaches `runPlanningPass` (`plan.js:528`) as an optional argument only standard-delivery's `main.js` passes, so pr-feedback-remediation bundles none of it.

1. **Consult step.** It runs once per checked planner result, plan or revise, before `resolvePlanAsks`. It reads each planner question in order through `resolveDecision` on a scratch resolution, as `buildUndecidedAsk` does, so `decide()` gains no call site. The first eligible question (Hand-off eligibility) is handed off; every other question stays for `resolvePlanAsks` as it came.
2. **Hand-off pause.** A result with `needs_user` false, a `council` hand-off value, the run's `resume_args` and a one-line `message` naming the label. It asks nothing, as the service wait asks nothing. It shows one question, always label `Q1`, and its reply round is a planning round.
3. **Reply.** The reply to a hand-off round goes to the revise pass as any planning reply does. Its first line is read against the forms of Council reply format; a council line is logged with `decided_by` `council` and applies no approval. The taken form settles the label, so the run plans again with the council's answer settled, and adds one taken entry listed under "Decided for you" with each member's angle and model. After a split line, the rest of the reply is the user's own answer to the council's question. A no-result form or the bare `Council: none` settles nothing, and the handed-off question then resolves as it came. `Council: suspect` ends the run with the terminal stop a suspect scan gives, reporting its branch and checkpoint commits. `Council: park`, added by S3, ends the run through its park path (Unattended outcome lifecycle). Any other reply is the user's own answer to the council's question. Every council line adds one journal entry (State and ownership, Decision journal).

### Overlord council rules

`plugin/agents/overlord.md` (`## Engine`) gains the Overlord hand-off rule in three slices: #618 adds the clauses that name `hivemind:council`, launch it and relay its result; #624 adds the clauses that act on a standard-delivery result with `council` and resume the delivery run; S2 adds the guide's launch. Its Agent allowlist and its Write grant do not change (D11).

### Design-stage consult

The guide, in `plugin/skills/idea-to-ready/SKILL.md`, and the design-decision rule in `plugin/governance/decision-autonomy.md` (Review Calls) change once the council ships. The guide's conductor is the producer of each design decision's brief, `needs_user_fact` and `gate` included. It launches `hivemind:council` with the design hand-off value (Hand-off value) for each design decision (PRD, Design stages) makes eligible, counts every launch it makes in one guide invocation, and passes that count as `consults`. For caller `design`, the council workflow's code, built by #618, checks the eligibility and the cap (Council workflow): at or past `per_run_cap`, nothing convenes. The conductor takes or asks the result under the design-decision rule (ADR-0047 decision 5), with the results of (PRD, Outcomes), counting Promotion Gate clause 1 only (PRD, Every gate stays the producer's). A taken decision is listed for veto in the review record and the docs pull request's veto comment, with each member's angle and model, and the conductor journals every consult outcome there (State and ownership, Decision journal). A design decision raised as a planner question inside a guide run takes the delivery hand-off instead, like any planner question.

## State and ownership

- **Consult count.** Delivery run state, owned and written only by the consult step: the number of hand-offs this run made. It starts at 0 on each launch and is rebuilt on replay, since the same passes reach the same hand-offs. It never enters `resume_args`, which stays `{answers, build}`.
- **Handed-off keys.** Delivery run state, owned by the consult step: the `questionKey` of each question handed off, so a question is handed off at most once per pass. Rebuilt on replay.
- **Hand-off value.** Built by the consult step and carried in the hand-off pause's `council` key, or for caller `design` built by the guide's conductor; never stored by the delivery run. The overlord passes it on verbatim and never edits it.
- **Council reply.** Built in code by the council workflow from labels, option letters, fixed reason words and its own launch records, or the overlord's bare `Council: none`. The delivery run stores it, with the user's reply after a split line, as that round's reply in `resume_args.answers`, as every reply is stored.
- **Composed brief and council result.** Built and owned by the council workflow, in memory, returned in its result. Nothing persists them except the caller: the delivery run's taken entry, a design-stage review record or, once #607 lands, a park.
- **Member model setting.** `HIVEMIND_COUNCIL_MODELS`, in the `env` block of `.claude/settings.json` or `.claude/settings.local.json`, read only by `council-member.sh` in setting mode. The runner member's tool is `HIVEMIND_LOCAL_REVIEWER`, read the same way.
- **Convening rule.** `council_consult` in the autonomy table, edited only by a pull request, read by the delivery consult step and by the guide.
- **Design-stage consult count.** The guide's own count of its launches in one invocation, passed as `consults` in the design hand-off value and checked against `per_run_cap` by the council workflow's code (Design-stage consult).
- **Council inputs file.** `.hivemind/council-inputs-<token>.json`, its `<token>` made and printed by `council-member.sh` in setting mode, written by synapse and deleted by `council-member.sh` after it reads it (`hivemind_remove_inputs_file` kind `council`).
- **Decision journal.** Every consult outcome (taken, split, no result, suspect or a failed launch) is one bounded entry: its caller, its outcome and each member's angle and model, held to the length bounds of Council result contract. For a delivery caller the delivery run writes it, from the council line of its reply (Delivery hand-off), in the run's existing decision journal: its pull request (`buildRunRecordParts`), or its final message when it ends with no pull request (ADR-0036 decision 9). For a design caller the guide's conductor writes it in the review record and the docs pull request's veto comment (Design-stage consult). There is no new store: the PRD's Success Metrics are computed from those entries and the veto lists.

## Contracts and seams

### Brief field contract

`needs_user_fact` is optional: `true` when the answer needs a fact only the user holds, `false` when it needs none. Its effect on convening is (PRD, Convening). Existing briefs stay valid, and options gain no gate.

### Hand-off eligibility

A planner question is handed off only when every one of these holds:

- the run's level has `council_consult` `consult`, and the consult count is below `per_run_cap`;
- `needs_user_fact` is `false`;
- the scratch read is a take of a `weak` recommendation, or an ask with reason `no_recommendation`;
- its key is not in `run.answeredKeys` and not among the handed-off keys;
- the hand-off value fits: with it, the pause's notice length is within half of `noticeBudget()`;
- the council result's worst-case size for this brief fits within the council run's notice budget, the `noticeBudget()` it bundles from `lib/result.js`. That size is the brief, four members and the dissent at their length bounds (Council result contract), plus the rendered question.

Every other scratch read fails a check by check order, and the step reads only standard-delivery planner questions, so no question in the never-sent set of (PRD, Convening) is handed off.

### Hand-off value

`{"caller": "delivery", "label": "Q1", "brief": <the planner's brief, unchanged>}`. It carries no level, since the council derives its own (Council workflow, Resolve), so neither ADR-0036 decision 8 nor ADR-0045 decision 6 is amended. The guide's conductor builds the design form, `{"caller": "design", "label": <the label it shows>, "consults": <its launches this invocation>, "brief": <the design decision's brief>}`, and produces that brief, `needs_user_fact` and `gate` included. The delivery caller counts its consults and checks the cap (Hand-off eligibility); for caller `design`, the council workflow checks the cap against `consults` (Council workflow).

### Council result contract

The council-only result shape (D3), returned in the council workflow's result under `council_result`. It holds the whole brief:

- `brief`: the input brief unchanged except `recommendation` and `gate`. Options, option ids, problem, criticality, assumptions and `needs_user_fact` never change.
  - Abathur `strong` on the input's recommended option: `recommendation` is that option, `strong`, with Abathur's why; `gate` is the input's.
  - Abathur `strong` on another option: `recommendation` is that option, `strong`, with Abathur's why; `gate` is the gate read's result, copied unchanged, which stands as the producer's gate (PRD, Every gate stays the producer's). With no usable gate read, `recommendation` is the input's with strength `none` and `gate` is the input's.
  - Abathur `none`: `recommendation` is the input's with strength `none`; `gate` is the input's.
- `members`: one entry per usable opinion, as many as (PRD, Council) allows. `id`, `angle` and `model` come from the workflow's own launch record; `option_id`, `strength` and `why` from that member's output. A model a member claims is ignored.
- `dissent`: one entry per member whose `option_id` differs from the composed recommendation's option: `member_id`, `option_id`, `why`.
- `second_model`: `true` when a runner member gave a usable opinion or two usable Overseer opinions ran on different models, else `false`. With `false`, the rendered question and the taken entry say the members differed by angle only.
- `setting`: `valid` or `invalid`, from setting mode.

Member output is `{option_id, strength, why}` with `option_id` an enum of the input's option ids, built per consult, and strength `strong`, `weak` or `none`; a member that fails it is dropped as off schema. Abathur output is `{option_id, strength, why}` with `option_id` among the input's option ids and strength `strong` or `none`; a split is `none`, and a `weak` strength, an unknown option id or any other shape is off schema. Each `why` has maxLength 200 and is written for the user; `id`, `angle` and `model` have maxLength 64. No member or Abathur text reaches options, problem, criticality, assumptions or gate. The schema lives with the council workflow's source and is bundled only into `council.js`.

### Council reply format

The council workflow's result carries `council_reply`, a string built in code, in one of these forms. Each holds no member or Abathur text: angles and models come from the workflow's own launch records.

- **Taken:** `Council: Q1 <letter>. <angle> on <model>; <angle> on <model>.` and so on for every usable member, `<letter>` the chosen option's shown letter, A to D. With `second_model` false the line ends `Angles only, one model.` A delivery caller gets it only when `decide()` takes the composed brief; every other usable result is a question.
- **No result:** `Council: none <reason>. <angle> on <model>; ...` for each member that ran, `<reason>` one fixed word: `opinions` for too few usable opinions, `abathur` for off-schema Abathur output, `scan` for a failed or unusable scan, `size` for a result that does not fit the notice.
- **Split:** `Council: split. <angle> on <model>; ...` for each usable member, carried with a question (Council workflow result, Asked).
- **Suspect:** `Council: suspect`, terminal.
- **Park:** `Council: park`, added by S3 (Unattended outcome lifecycle).

The overlord's own bare `Council: none`, with no reason word, sent for a refused, blocked, declined or cut launch (Overlord hand-off rule), reads as a failed launch.

### Council workflow result

The result keys of `plugin/workflow-src/lib/result.js` gain `council`, `council_reply` and `council_result`, each set only by the scripts named here. A council run returns one of:

- **Taken:** `needs_user` false, `council_reply` the taken form, `council_result`, and a one-line `message`.
- **Asked:** `needs_user` true, `council_reply` the split line, `council_result`, and `message` the composed brief rendered as one question with each side's reasoning and the dissent, each why encoded as untrusted text.
- **No result:** `needs_user` false, `council_reply` the no-result form, and a one-line `message` naming the reason: too few usable opinions (PRD, Council), off-schema Abathur output, a failed or unusable scan, or a result that does not fit the notice. The last is a guard, since Hand-off eligibility bounds the worst-case size.
- **Suspect:** the run ends blocked with the terminal stop a suspect scan gives (ADR-0037: injection-suspect stays terminal), with `council_reply` `Council: suspect` for a delivery caller.
- **Design:** for caller `design`, no result has a `council_reply`, and every result but Suspect has `needs_user` false, since the guide's conductor takes or asks (Design-stage consult). A convened council with a usable result returns `council_result` and a one-line `message` naming the label, the composed option's letter and its strength. A council that does not convene, on a failed eligibility check or at `per_run_cap`, and a council with no result return no `council_result` and a one-line `message` naming the failed check or the reason; the conductor then resolves the decision as it came.

### Overlord hand-off rule

Added to `## Engine` by #618:

- `## Engine` names `hivemind:council` among the workflows it launches. It is never routed by `hivemind:route-workflow` and is launched only by name, with args `{"handoff": <the hand-off value verbatim>}` and no other key.
- On a council result, show `message`. With `needs_user` true, wait for the user's reply.

Added to `## Engine` by #624:

- On a standard-delivery result with `council`, show `message`, then launch `hivemind:council` as above with that result's `council` value.
- On its result with `council_reply` and `needs_user` false, a suspect result included, resume the delivery run by name with `reply` set to `council_reply` verbatim. The council reply is the one reply the overlord passes that the user did not type and that answers a question, and it is built in code. `retry` after a service wait is another reply the user did not type, and it answers none.
- On its result with `needs_user` true, once the user replies, resume the delivery run, not the council run, with `reply` set to the split line of `council_reply`, then the user's reply verbatim on the next line.
- On a refused or blocked council launch, or a council run that fails or ends with a cut notice, resume the delivery run with `reply` set to the bare `Council: none`. On a No at the council's approval prompt, the delivery run stays paused; when the user asks to go on, resume it with the bare `Council: none`.

Added to `## Engine` by S2:

- The guide's design-stage hand-off launches `hivemind:council` through #618's clauses, with the design hand-off value.
- On its result, show `message` and hand `council_result`, when present, to the guide's conductor, which takes or asks under the design-decision rule (Design-stage consult). Resume no delivery run. A Suspect result is a hard stop and reaches the maintainer.

### Synapse Runner Gate seam

#618 edits `plugin/hooks/synapse-gate.sh`, `plugin/governance/security-policy.md` (Synapse Runner Gate), `tests/policy/safety-synapse-gate.json` and `tools/test_synapse_gate.sh`: the gate knows six scripts, and synapse's Write gains the kind `council`, `.hivemind/council-inputs-<token>.json`, under the same path rule. That rule is `hivemind_inputs_path_problem` in `plugin/skills/_shared/containment.sh`, whose kinds gain `council` beside `molt` and `pr`, as does `hivemind_remove_inputs_file`. `CONTEXT.md`'s **Synapse** entry goes from five exact runner commands to six. `plugin/agents/synapse.md`'s Input carries `inputs_file` for a council opinion too. `plugin/skills/_shared/settings-merge.sh` and `.claude/settings.json` seed `Edit(.hivemind/council-inputs-*.json)` as the molt and pull request rules are seeded (answer Q7 A). `plugin/skills/council-member/SKILL.md` carries that Edit entry, so `docs/skill-authoring.md` (Covered Navigators) lists `hivemind:council-member` with that fixed path and glob. Two residual bullets widen: Cross-script use to six scripts, and the broken-hook seeded-rules bullet to the council rule.

## Trust boundaries

- **Untrusted input.** The brief's text is the producer's (the planner's or the guide's) and is data. Every member opinion and Abathur's output is external content per `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (External Content Boundary), and the council workflow's code scans each before it is used: opinions before Abathur, Abathur's output before compose. A suspect scan is terminal. Every member and Abathur delegation carries `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (Delegation Data-Boundary Constraint). Both callers get the same scans in code, so the design stages hold no conductor classification of their own (R4B4).
- **What reaches a planner.** Only the council reply (Council reply format), and after a split line the user's reply. The composed question shown to the user carries the whys, encoded as untrusted text; a user's reply to it enters the run as that user's reply.
- **The reply channel.** The council reply is the one reply the overlord passes that the user did not type and that answers a question (Overlord hand-off rule). `retry` after a service wait is another reply the user did not type, and it answers none. The council reply is a trusted relay ([ADR-0036](../../adr/0036-analysis-only-first-workflow-on-script-engine.md) decision 13): a forged council reply gains nothing the overlord could not get by misquoting a reply. A user who types any council form is recorded as the council in the journal, which grants no authority the user lacks. A council reply applies no approval, so it can never approve a destructive change.
- **Gates.** The one owner is (PRD, Every gate stays the producer's): the producer's option keeps the input's gate, and the fresh hivemind:cerebrate gate read the council workflow requests (Council workflow, Gate read) stands as the producer's gate for both callers, copied unchanged by Compose. For a delivery caller `decide()` resolves every composed brief on all three clauses, so a gate trip asks; a design caller counts clause 1 only.
- **Authority of each actor.** Members and Abathur are read-only: each `tools:` list holds only Read, Glob and Grep, and a `tests/policy/safety-*.json` fixture pins both lists with no Bash, Write, Edit or agent launch. The runner member's tool runs with no shell and a work-tree check, and any change discards its opinion. Synapse runs the sixth script only in exact form. The overlord gains no Agent entry and no Write path.
- **What is never sent.** The never-sent set is (PRD, Convening), enforced by Hand-off eligibility mid-delivery and, in the design stages, by the guide and the council workflow's design check (Council workflow). The council adds no credential and does not change the merge path.

## Lifecycle

### Consult lifecycle

1. **Eligible.** The consult step finds the first eligible planner question.
2. **Handed off.** The delivery run pauses with the hand-off; the consult count rises by one, whether or not a result comes back.
3. **Convened.** The overlord launches the council workflow.
4. **Opinions.** Members run in parallel; a failed member is dropped (Failure modes).
5. **Weighed.** Abathur weighs the scanned opinions; its scanned output is composed, with a gate read for a switched option.
6. **Resolved.** Taken, asked, no result or suspect, per Council workflow result.
7. **Returned.** The overlord resumes the delivery run with the council reply (Overlord hand-off rule), and the revise pass reads it and journals the outcome (Delivery hand-off); a suspect reply ends the run.

### Design-stage consult lifecycle

The guide finds an eligible design decision, launches the council with caller `design` and acts on the result, as Design-stage consult states.

### Unattended outcome lifecycle

Built by S3 after #607. A hand-off runs as above; in a Lair strain the level the council derives itself (Council workflow, Resolve) is `unattended`, with the unattended results of (PRD, Outcomes). A result that parks carries `council_reply` `Council: park`, and the overlord resumes the delivery run with it (Overlord hand-off rule), so the run ends through its own park path and keeps its journal (ADR-0045 decision 5); #607's run-end path writes the decision park from `council_result`, with the brief and dissent. A suspect result parks the same way, as an `approval` park (ADR-0045 decision 7): the delivery run resumed with `Council: suspect` parks where an attended run stops. S3 needs the strain settings to pre-approve the `hivemind:council` workflow prompt. Without that pre-approval, an unattended run does not launch the council, and the question resolves as it came.

## Existing-path coverage

- **standard-delivery with no eligible question.** No hand-off: every prompt, pause and result is as before. The run differs only by the `needs_user_fact` field and `council_consult` in its bundled constants and by the size reduction, none of which changes behavior.
- **standard-delivery at `balanced` or `low`.** D8's values hand no question off there.
- **pr-feedback-remediation and analysis-only.** They never consult. Their bundled `BRIEF_SCHEMA` gains the field, so their planners may set it, to no effect.
- **Instinct.** A delivery on Instinct runs no script and no consult; its planner questions are asked as today. Only the script path consults.
- **decide(), resolveDecision and resolvePlanAsks.** Unchanged, with the Ask Set, list reasons, check order and `resume_args` (D12). `planner_question`'s `resolved_at` gains the council workflow's site, so SD-29's binding holds.
- **The pause and resume contract.** `pauseDelivery` and `pauseForUser` are unchanged. The hand-off pause is a second result with `needs_user` false, beside the service wait, and SD-82 names it. The resume rule is unchanged except the overlord rule above. The hand-off pause, the three result keys, the code-built council reply and its `decided_by` `council` change ADR-0037's standard-delivery result and resume contract; ADR-0047's Status records them as ADR-0037 amendments.
- **run-review.sh.** Its kernel moves to `plugin/skills/_shared/runner-kernel.sh` with no change to review mode's behavior or output, and `tools/test_run_review.sh` stays green. It still runs every local review (ADR-0042 decision 9 is not amended).
- **The five runner scripts.** Unchanged; the gate adds a sixth.
- **The guide and design review.** Until S2 merges, a design decision with no strong recommendation goes to the maintainer (ADR-0046's interim rule). After it, Design-stage consult applies; hivemind:design-review is unchanged, and the confirming pass checks each council-taken decision's strength like any taken decision.
- **Existing review records.** No record is written by this design. Adding ADR-0047 changes no stamp of an existing record: the Idea to Ready record stamps only ADR-0046 among ADRs, and its design is delivered.
- **The Lair.** Unchanged until #607; S3 then adds the unattended outcome.

## Failure modes

- **A member fails, times out or returns off schema.** Detected by the workflow's schema check of each result. It is dropped and Abathur weighs the rest; too few usable opinions is no result (Council workflow result).
- **Synapse fails in setting mode.** No runner member, and every Overseer runs on its own model; the result says so.
- **An Overseer on a configured model returns null.** It re-runs once on Overseer's own model, and `members` names the model it ran on; a second null drops it as a failed member.
- **The member model setting is malformed.** Setting mode prints `setting=invalid`; every Overseer runs on its own model, and the result names the setting as invalid.
- **No second model is configured.** `second_model` is false (Council result contract). Neither Codex nor Fable is needed.
- **The runner member's tool cannot run, or changes the work tree.** `skipped: <reason>` or a discarded opinion: the member is dropped as a failed member.
- **Abathur fails or returns off schema.** No result (Council workflow result).
- **A scan fails, times out or is unusable.** No result (Council workflow result); the attempt counts toward the cap.
- **A scan flags a suspect.** Terminal: Suspect (Council workflow result). The overlord resumes the delivery run with `Council: suspect` (Overlord hand-off rule), and the run ends with the terminal stop a suspect scan gives, reporting its branch and checkpoint commits (Delivery hand-off). Unattended, an `approval` park.
- **The gate read fails or trips.** No usable read: the composed brief keeps strength `none` (Council result contract) and is asked. A tripped read: for a delivery caller `decide()` asks the gate reason; for a design caller, a read with clause 1 set is asked by the guide's conductor.
- **The hand-off does not fit the notice.** It is not handed off and not counted; the question resolves as it came.
- **The council result does not fit the notice.** No result (Council workflow result): a guard, since Hand-off eligibility hands off only a brief whose worst-case result fits.
- **The council launch is refused, blocked, declined or cut.** The overlord resumes with the bare `Council: none` (Overlord hand-off rule), journaled as a failed launch. A delivery run never waits on a council that cannot run.
- **A revise pass does not settle the council's label.** The question is asked again in the next pause, now outside the hand-off since its key was handed off: the same bounded residual a user's reply has (`plan.js` header).
- **A slice does not fit a size or prose budget.** A raise the slice's named cuts cannot avoid is asked of the maintainer at slicing, before the slice is labeled ready (Prose budget check). A slice that still measures over a budget at its validate state fails the build or CHECK 18, and stops and asks the maintainer with the measured size, the budget and the size needed. No silent fallback raises a limit.

## Decisions

Each decision is resolved per `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls) and its design-decision rule. "Touches" names any of scope, an ADR amendment, a trust boundary, a credential or the merge path. A decision that names ADR-0047 has its rationale there; one that writes No ADR holds its own.

### D1: Mid-delivery council runs as its own council workflow

Taken and listed for veto; strong recommendation. Touches scope and a trust boundary. The mid-delivery council runs as the `hivemind:council` workflow (Council workflow), which the overlord launches between a delivery run's hand-off pause and its resume; the design stages launch it too (D4). The delivery script grows only by the delivery hand-off. The trust change is the reply channel of D16. ADR-0047 decision 1.

### D2: Council and interactive callers before #607

Taken and listed for veto; strong recommendation. Touches scope. #618, S1, S2 and #624 build the council, the design-stage caller and the mid-delivery caller and land while #607 is blocked. Only the unattended outcome (PRD, Outcomes) waits for #607, in its own slice, S3. No ADR: fails hard to reverse, because slice order is a docs edit before any slice lands.

### D3: Council-only result shape; the shared brief gains only needs_user_fact

Taken and listed for veto; strong recommendation. Touches none of the five. The dissent and each member's angle and model live in the council result shape (Council result contract), bundled only into the council workflow. The shared decision brief gains only `needs_user_fact` (Brief field). ADR-0047 decision 4.

### D4: One decision service with two callers

Idea to Ready D12. Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. One service called from the design stages (Design-stage consult) and mid-delivery (Delivery hand-off), each on the questions (PRD, Convening) makes eligible. The caller decides to convene; the council workflow does the rest (Council workflow). ADR-0047 decision 2.

### D5: Convening rule as data with a per-run cap

Idea to Ready D13. Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. The convening rule is the `council_consult` data of Convening rule, with the cap and never-sent set of (PRD, Convening). ADR-0047 decision 7.

### D6: Council member named Overseer

Idea to Ready D14. Taken and listed for veto; strong recommendation. Touches none of the five. Synapse is the runner agent and keeps its name; the member is `overseer` and the judge `abathur`. ADR-0047 decision 12.

### D7: Separate ADR for the council

Idea to Ready D16. Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0046 records the process and ADR-0047 the council, so the council can be amended alone. ADR-0047.

### D8: Initial convening values

Idea to Ready D18. Taken and listed for veto; strong recommendation. Touches none of the five. `consult` at `high`, `skip` at `balanced` and `low`, `per_run_cap` 2. At `balanced` and `low` the `planner_question` cell is `surface`, so `decide()` asks `table_surface` and no question is eligible. S3 adds `consult` at `unattended` after #607 adds that level. Each consult costs at least seven agent runs (three Overseers, setting-mode synapse, Abathur and two scans), eight with the runner member and nine with a gate read, plus the council's approval prompt and the delivery revise pass. No ADR: fails hard to reverse, because the values are table data.

### D9: Accepted-ADR amendments recorded in ADR-0047 only

Idea to Ready D21. Asked, answer Q2 A, narrowed by D14. Touches four ADR amendments. ADR-0047's Status records the amendments of ADR-0026 decision 2, ADR-0036 decision 6, ADR-0037 (the standard-delivery result and resume changes, D12) and ADR-0045 decision 7 and edits none of the four files. It also ends ADR-0046 decision 8's interim rule when S2 merges. Only ADR-0042 decision 9 is not amended (D10). ADR-0047.

### D10: Runner member through a sixth runner-gate script

Idea to Ready D22. Asked, answer Q3 A. Touches a trust boundary. The runner member runs as `council-member.sh`, the sixth Synapse Runner Gate script (Runner member script, Synapse Runner Gate seam), with its inputs rule seeded (answer Q7 A). It runs whenever `run-review.sh` could run a reviewer: the `codex-plugin` preset now takes a prompt (ADR-0042, Amendment 2026-11-26), so the preset counts, not only a JSON argv list. Its `model` value is `runner:` plus the tool name, never a model (ADR-0042 decision 7). ADR-0047 decision 9.

### D11: Overlord may launch the council agents

Idea to Ready D23. Asked, answer Q4 A, which allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Taken and listed for veto, strong recommendation, touching a trust boundary by narrowing it: under D1 the overlord launches the council workflow, whose script launches the agents, as workflow scripts launch synapse today. The allowlist and the Write grant are unchanged. ADR-0047 decision 11.

### D12: Consult step with decide unchanged

Idea to Ready D25. Taken and listed for veto; strong recommendation. Touches none of the five. The consult step reads planner questions on a scratch resolution (Delivery hand-off), and the council workflow resolves a delivery caller's composed brief through `decide()` (Council workflow). `decide()` and its callers stay unchanged (Existing-path coverage). The hand-off pause, the result keys and the code-built reply change ADR-0037's result and resume contract; those are the ADR-0037 amendments ADR-0047's Status records. ADR-0047 decision 5.

### D13: Council workflow composes the brief

Idea to Ready D26. Taken and listed for veto; strong recommendation. Touches a trust boundary. The council workflow's code, not Abathur, composes the brief (Council result contract) from Abathur's output, its own launch records and the gate of (PRD, Every gate stays the producer's): the input's gate, or for a switched option the fresh hivemind:cerebrate gate read it requests, which stands as the producer's gate for both callers. ADR-0047 decisions 3 and 4.

### D14: Council settles unmarked weak or unanswered questions

Idea to Ready D30. Asked in Idea to Ready design review round 2, answers Q6 A, Q7 A and Q8 A, and in this design's review round 1, answer A. Touches scope. In both callers the council weighs every question with no strong recommendation that (PRD, Convening) makes eligible, with the results of (PRD, Outcomes). Q6 A set the explicit `needs_user_fact` `false` mark (Brief field contract). The rule that an absent `needs_user_fact` is never sent comes from finding R2B1 of the Idea to Ready review and the maintainer's answer A in this design review round 1. Q7 A seeds the inputs rule (D10). Q8 A accepted that round's remediation plan. ADR-0047 decision 2.

### D15: Size reduction before the hand-off

Taken and listed for veto; strong recommendation. Touches scope: S1 splits from #624. S1 changes `tools/build_workflows.mjs` to apply both levers Context and code truth measures: each data constant with one compact JSON entry per line, and each listed line break joined onto one line up to 120 characters. The output is the same program, so behavior does not change. Its cost is a denser approval preview. Raising `MAX_BUILT_SCRIPT_LENGTH` was rejected: its 7000 margin protects the approval limit. No ADR: fails hard to reverse, because the build format is one tool's output and reverts with it.

### D16: Council answer re-enters as a code-built reply

Taken and listed for veto; strong recommendation. Touches a trust boundary. The council's answer reaches the delivery run as the `reply` of its hand-off round (Council reply format, Delivery hand-off), so the existing revise pass plans again with it settled and `resume_args` stays `{answers, build}`. ADR-0047 decision 6.

### D17: Second model optional, angles alone with a note

Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. The second-model and member-model rules of (PRD, Council) are built by `HIVEMIND_COUNCIL_MODELS` (Runner member script) and `second_model` (Council result contract). This replaces Idea to Ready's rule that a result needs two members on different models. ADR-0047 decision 8.

### D18: One question per hand-off

Taken and listed for veto; strong recommendation. Touches none of the five. Each hand-off carries one question, so each consult counts once toward the cap, its result fits the notice, and a split is one question. A pass with two eligible questions hands off the first; the second is read again on the next pass. No ADR: fails hard to reverse, because a later slice can widen the hand-off.

### D19: A consulting level keeps planner_question auto

Taken and listed for veto; strong recommendation. Touches none of the five. Closes R4A4 and R4B2 by construction: a data test fails any level whose `council_consult` is `consult` while its `planner_question` cell is not `auto`, since there `table_surface` would ask, or park, before any consult and the council would never convene. S3 sets `unattended` only with #607's cell in view. No ADR: fails surprising without context, because it is a test of the table.

### D20: Scans in code for both callers

Taken and listed for veto; strong recommendation. Touches a trust boundary. Closes R4B4: the design stages no longer classify opinions by the conductor's judgment, because both callers get the council workflow's coded scans. No ADR: fails a real trade-off, because no option that keeps a judged classification remains once the council is a workflow.

## Verification strategy

Each slice runs this repository's gate, `bash tools/validate.sh --changed`, at its validate state. The suites below are this repository's; a consumer project needs none of them, and the council runs there with only the plugin installed. Each slice proves every clause of the sections it names; the cases listed are only those no section implies.

- **#618:** `tests/workflow-scripts/` contract and trust tests prove Council workflow, Council result contract, Council reply format, Council workflow result, Trust boundaries, Failure modes and (PRD, Council). `tests/workflow-scripts/data.test.mjs` proves Brief field contract, the council result schema bounds, Convening rule with `council_consult` projected into every built script, and D19's data test. `tests/workflow-scripts/overlord-contract.test.mjs` pins #618's clauses of Overlord hand-off rule. `tools/test_run_review.sh` proves Runner member script and stays green with the kernel moved; `tools/test_synapse_gate.sh`, `tests/policy/safety-synapse-gate.json`, `tools/test_shared_libs.sh` (kind `council`), `tools/test_seed_hive.sh` and `tests/policy/safety-navigator-transport-rules.json` prove Synapse Runner Gate seam. A `tests/policy/safety-*.json` fixture pins the Abathur and Overseer `tools:` lists. The council workflow tests also prove, in place of S2's skill checks, the design eligibility check and cap of Council workflow: a design decision with `needs_user_fact` true or absent, a strong recommendation, a gate with clause 1 set, or `consults` at and past `per_run_cap` convenes nothing, and one with only clause 2 or 3 set convenes. #618 also adds a slow-tool runner test, in which opinion mode's deadline ends the tool before synapse's Bash timeout; two councils run at once in one checkout, each on its own token and inputs file; and both null-member paths: a member on a configured model that returns null re-runs once on Overseer's own model and is dropped on a second null, and a member on Overseer's own model that returns null is dropped.
- **S1:** `tests/workflow-scripts/build.test.mjs` proves D15: each compacted data constant parses to the same value, no joined line passes 2048 or holds a token split, the squared-length sum stays under its budget, and the regenerated scripts pass every existing workflow test unchanged. `node tools/build_workflows.mjs --check` passes.
- **#624:** engine tests in `tests/workflow-scripts/standard-delivery.test.mjs` prove Delivery hand-off, Hand-off eligibility with each check on and off, State and ownership, and (PRD, Convening) and (PRD, Outcomes) mid-delivery, including a switched option planned again. `tests/workflow-scripts/overlord-contract.test.mjs` pins #624's clauses of Overlord hand-off rule. pr-feedback-remediation and analysis-only tests prove they never consult. SD-82 and SD-09 rows name the hand-off pause.
- **S2:** the guide's skill checks prove Design-stage consult and each (PRD, Outcomes) criterion as the guide applies it: the design hand-off value with its brief and `consults`, a switched option with a clean and a tripped gate read, a split asked with the dissent, and Promotion Gate clause 1 only, in the eligibility check and the switched-option read, including a design decision with only clause 2 or 3 set, which does not trip. The existing `tests/policy/safety-design-decision-rule.json`, which pins the design-decision rule today, is updated with the rule's edit to pin the changed rule in `plugin/governance/decision-autonomy.md` and each consumer that names it (P3).
- **S3:** once #607 lands, engine tests prove Unattended outcome lifecycle and the unattended criterion of (PRD, Outcomes). The D19 data test runs on every table edit from #618 on.
- **Live smoke:** the PRD's live smoke, run after S2 and #624.

### Prose budget check

Every slice that edits a budgeted file measures it as its check measures: bytes with CR stripped for CHECK 18 of `tools/policy_check.sh`, and for each built script `countProseCharacters` against its literal budget and the length against `MAX_BUILT_SCRIPT_LENGTH`. It fits by cutting per P25. If it cannot, it stops and asks the maintainer, showing the measured size, the budget and the size needed. No raise is pre-approved, and a raise lands only with a user-approved entry in `tests/policy/prose-budget-raises.json`. A new file, such as `plugin/workflows/council.js` or the two agents, takes a new budget entry, which needs no raise. Each tight file, measured under Prose budgets in Context and code truth, has its slices' estimated byte growth and the passage of that file each slice cuts per P25, read from the file. A raise the cuts leave needed is asked of the maintainer at slicing, before the slice is labeled ready:

- `plugin/agents/overlord.md`, 45 free. #618 adds about 300 bytes (its clauses of Overlord hand-off rule) and cuts, in `## Engine`, the sentence "Resume args hold only the launch args, the keys of `resume_args` and `reply`.", which restates the resume rule (78 bytes), and "(today `answers` and `build`)" in that rule (30 bytes). #624 adds about 650 bytes and cuts ", the only levels today," in the Instinct fallback paragraph of `## Engine` (24 bytes). S2 adds about 150 bytes and cuts ", and returns to the guide, which re-derives its stage" in `## Review Remediation Posture` (Default post-PR watch), a copy of the guide-run paragraph of `## Engine` (54 bytes). Each of the three asks a raise for the rest.
- `plugin/agents/synapse.md`, 1 free. #618 adds about 40 bytes (`inputs_file` for a council opinion) and cuts the separate `comment_file` bullet of `## Input` into the bullet before it, dropping its repeated `{path, content}` (about 20 bytes). It asks a raise of about 20.
- `plugin/governance/security-policy.md`, 78 free. #618 adds about 250 bytes (the sixth script, the `council` Write kind, the seeded rule and the two widened residual bullets) and cuts, in Synapse Runner Gate, the single-source sentence "This subsection is the one canonical statement of the synapse runner gate." (75 bytes) and ", not restated here" in the Cross-script use residual (19 bytes). It asks a raise of about 80.
- `plugin/agents/cerebrate.md`, 0 free. #618 adds about 200 bytes (the gate-read task, which cites Scope Mode's closing restriction sentence instead of writing its own) and cuts the rationale sentence opening the Accuracy Note under `## Output`, "The implement loop runs independent steps as parallel waves, scheduled from `depends_on` and `files`." (101 bytes). It asks a raise of about 100.
- `plugin/governance/decision-autonomy.md`, 14 free. S2 adds about 150 bytes (the design-decision rule's council path in Review Calls) and cuts "(brenpike/hivemind#638 may change that only by its own ADR)" from that rule (60 bytes), the history S2 ends. It asks a raise of about 80.
- `plugin/skills/idea-to-ready/SKILL.md`, 16 free. S2 adds about 250 bytes (the guide's council launch) and cuts, in `## Guide runs`, the copy of the design-decision rule after its citation, ": a strong recommendation is taken and listed for veto; a weak or absent one, or an action irreversible now, is asked" (117 bytes). It asks a raise of about 120.

## Seam order

Slices start in this order; a slice waits on its blockers. Standard-delivery lengths are measured from the length in Context and code truth; a slice that adds code measures its own result and holds it under 193000.

| Slice | Blocked by | standard-delivery length after it | Headings it implements |
|---|---|---|---|
| #618 Council workflow and contract | none | 192907 (93 free): `needs_user_fact` 42 characters and the `council_consult` data 95, plus each `lib/result.js` key it adds that the build keeps in the script; pr-feedback-remediation 178013, analysis-only 63863 | Council workflow; Abathur agent; Overseer agent; Runner member script; Brief field; Convening rule; Overlord council rules; Brief field contract; Council result contract; Council reply format; Council workflow result; Overlord hand-off rule; Synapse Runner Gate seam; Consult lifecycle; Trust boundaries; Failure modes; Prose budget check; D3: Council-only result shape; the shared brief gains only needs_user_fact; D4: One decision service with two callers; D5: Convening rule as data with a per-run cap; D6: Council member named Overseer; D7: Separate ADR for the council; D8: Initial convening values; D10: Runner member through a sixth runner-gate script; D11: Overlord may launch the council agents; D13: Council workflow composes the brief; D17: Second model optional, angles alone with a note; D19: A consulting level keeps planner_question auto; D20: Scans in code for both callers |
| S1 Built-script size reduction (split from #624) | none | about 189000: 884 measured and about 2868 estimated freed | D15: Size reduction before the hand-off; Prose budget check |
| S2 Design-stage consult (split from #618) | #618 | unchanged: it edits no workflow source | Design-stage consult; Design-stage consult lifecycle; Overlord hand-off rule; Prose budget check; D9: Accepted-ADR amendments recorded in ADR-0047 only; D14: Council settles unmarked weak or unanswered questions |
| #624 Council consulted mid-delivery | #618, S1, S2 | about 190500, about 2500 free | Delivery hand-off; Overlord council rules; Hand-off eligibility; Hand-off value; Overlord hand-off rule; Consult lifecycle; State and ownership; Failure modes; Prose budget check; D1: Mid-delivery council runs as its own council workflow; D12: Consult step with decide unchanged; D14: Council settles unmarked weak or unanswered questions; D16: Council answer re-enters as a code-built reply; D18: One question per hand-off; D19: A consulting level keeps planner_question auto |
| S3 Unattended council outcome (split from #618 and #624) | #607, #624 | #624's length plus the `unattended` value, about 24 characters | Unattended outcome lifecycle; D2: Council and interactive callers before #607; D9: Accepted-ADR amendments recorded in ADR-0047 only; D19: A consulting level keeps planner_question auto |

How the hand-off fits: #618 adds to standard-delivery the `needs_user_fact` field, the `council_consult` data and each `lib/result.js` key the build keeps there, which fit in the room Context and code truth measures; #618 measures its own result and holds it under 193000. The hand-off itself (the consult step, the hand-off pause, the reply reading and the taken entry) is estimated at no more than 1400 characters, so #624 waits on S1. If S1 frees less than #624 measures it needs, #624 stops and asks the maintainer before any edit to `plugin/workflows/standard-delivery.js`, with the measured lengths.

S2 lands before #624 so that ADR-0046's interim rule ends in one place: once the council ships for the design stages, a design decision raised as a guide run's planner question can reach the council too. S3 is the only slice that relies on the unattended level.

## Open questions

None

## Amendments

None yet.
