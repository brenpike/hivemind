# Solution design: Abathur council

This is the HOW for [docs/prds/abathur-council.md](../../prds/abathur-council.md). Epic #716, seeded from #638, tracks it; slices #618 and #624 moved here from Idea to Ready (#614), and Seam order splits three more from them. The design-stage ADR is [ADR-0047](../../adr/0047-abathur-council.md). It works in a consumer project with only the plugin installed: a second model, the local review tool, Codex, Fable and CI are each optional, detected and given a stated fallback (`docs/engineering-principles.md` P26). Terms are those of [CONTEXT.md](../../../CONTEXT.md): **Council**, **Abathur**, **Overseer** and **Synapse**. A new term this design needs is described where it is first used, and the glossary is not edited.

The design builds on what Idea to Ready moved here: decisions D12, D13, D14, D16, D18, D21, D22, D23, D25, D26 and D30 under "Decisions moved to the council initiative" in [docs/initiatives/idea-to-ready/solution-design.md](../idea-to-ready/solution-design.md), the answers Q2 A, Q3 A, Q4 A, Q6 A, Q7 A and Q8 A under "Moved to #638 with the council" in [its review record](../idea-to-ready/review-record.md), and the deferred findings R4A4, R4B2 and R4B4 of that record. Each moved decision is restated under Decisions with its new number and its Idea to Ready number. The council text those decisions first had, at the parent of commit `7931ea1e`, is a source, not a contract: where the code changed since, this design follows the code.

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
- **Design stages.** The guide, `hivemind:idea-to-ready`, writes every design through a standard-delivery guide run (`compose --kind design`, `plugin/skills/idea-to-ready/scripts/idea-to-ready.sh:1519`), so a design decision hivemind:solution-design returns as a question reaches the run as a planner question. The guide's own decisions follow the design-decision rule (`plugin/skills/idea-to-ready/SKILL.md:42`). That rule, in `plugin/governance/decision-autonomy.md` (Review Calls), asks a weak or absent design decision, "never deferred (brenpike/hivemind#638 may change that only by its own ADR)". This is ADR-0046's interim rule ([ADR-0046](../../adr/0046-idea-to-ready-process.md) decision 8, answer Q16 A).
- **Local review tool.** `plugin/skills/adaptation-cycle/scripts/run-review.sh` reads `HIVEMIND_LOCAL_REVIEWER` once: unset gives the `codex-plugin` preset when a Codex companion script is installed, else `skipped: no-reviewer`; `codex-plugin` runs the preset through the companion task command with a prompt (ADR-0042, Amendment 2026-11-26); a JSON argv list runs with no shell; anything else is `skipped: bad-setting`. It checks the work tree before and after, never names a model, and only the local-reviewer agent calls its skill ([ADR-0042](../../adr/0042-tool-neutral-local-review.md) decisions 7 and 9).
- **Reviewer model fallback.** `HIVEMIND_DESIGN_REVIEW_MODEL` is read by `plugin/skills/design-review/scripts/design-review.sh` (`model`, `:350`): unset or malformed runs the pass on cerebrate's own model, malformed is reported as invalid, a model the call cannot reach re-runs the pass on cerebrate's own model, and the record names each pass's model (ADR-0046 decision 6).
- **Prose budgets.** Measured as CHECK 18 measures, bytes with CR stripped, against `tests/policy/prose-byte-budget.json`: `plugin/agents/overlord.md` 29947 of 29992 (45 free), `plugin/agents/synapse.md` 1726 of 1727 (1 free), `plugin/governance/security-policy.md` 23778 of 23856 (78 free), `plugin/governance/decision-autonomy.md` 8885 of 8899 (14 free), `plugin/agents/cerebrate.md` 16895 of 16895 (0 free), `plugin/skills/idea-to-ready/SKILL.md` 7427 of 7443 (16 free).
- **No council code exists.** No Abathur or Overseer agent, no council workflow and no `needs_user_fact` field exist on main.

## Components

### Council workflow

A new workflow script, `hivemind:council`, built to `plugin/workflows/council.js` from `plugin/workflow-src/council/`. It is the decision service: it takes one hand-off (a decision brief, its shown label, the run's level, the consult count and the caller), runs the council and returns one council result. It is launched only by the overlord, never routed by `hivemind:route-workflow`, and it writes no file and makes no git change. Its steps, in order:

1. **Setting.** Synapse runs `council-member.sh` in setting mode, which prints the member model setting and whether a runner member can run. A synapse failure here leaves no runner member and every Overseer on its own model, and the result says so.
2. **Members.** The script launches two to four members in parallel, the runner member counted: three Overseers, on the angles `risk` (correctness and risk), `value` (effort against value) and `fit` (fit with the project's documented principles and ADRs), plus the runner member, on angle `all`, when the local review tool can run. Each Overseer runs on its configured model; an unreachable model re-runs that member on Overseer's own model.
3. **Member scan.** One scan step reads every opinion as external content.
4. **Abathur.** The script launches Abathur with the brief and the scanned opinions as data.
5. **Abathur scan.** One scan step reads Abathur's output.
6. **Gate read.** Only when Abathur names an option other than the brief's recommended one: one fresh hivemind:cerebrate call reads that option against the Promotion Gate and returns the brief schema's gate object.
7. **Compose.** Code composes the council result (Council result contract).
8. **Resolve.** For a delivery caller, `decide()` resolves the composed brief with kind `planner_question` at the hand-off's level, and the script returns a council reply or a question. For a design caller it returns the council result and resolves nothing: take or ask stays the conductor's (Design-stage consult).

The workflow is the caller's agent for convening: the caller decides to convene, and the workflow's code, never Abathur, picks and launches the members. It bundles `decide.js`, `schema.js`, `result.js` and the scan step from `plugin/workflow-src/lib/`, so it holds the same `BRIEF_SCHEMA` and `AUTONOMY_TABLE` as the other scripts.

### Abathur agent

`plugin/agents/abathur.md`, read-only. It weighs the members' opinions on one brief and returns only `{option_id, strength, why}`. Its `tools:` list holds only Read, Glob and Grep: no Bash, Write, Edit or agent launch.

### Overseer agent

`plugin/agents/overseer.md`, read-only. It gives one opinion on one brief from its assigned angle, on its assigned model, as `{option_id, strength, why}`. Its `tools:` list holds only Read, Glob and Grep, so it can read the code a question names.

### Runner member script

`plugin/skills/council-member/scripts/council-member.sh` with `plugin/skills/council-member/SKILL.md`, the sixth script of the Synapse Runner Gate (D10). Two modes:

- **Setting mode** prints `runner=<tool>` or `runner=none`, `models=<list>` and `setting=valid` or `setting=invalid`. `<tool>` is `codex-plugin` for the preset or the basename of argv[0] for a JSON argv list, read from `HIVEMIND_LOCAL_REVIEWER` exactly as `run-review.sh` reads it. `models` is read from `HIVEMIND_COUNCIL_MODELS`, a comma- or space-separated list of model names; entry `i` sets Overseer `i`'s model, and a missing entry leaves that Overseer on its own model. A value with an entry outside `^[A-Za-z0-9._:-]{1,64}$` is invalid: every Overseer then runs on its own model.
- **Opinion mode** reads the brief from its inputs file `.hivemind/council-inputs-<token>.json`, only after `hivemind_assert_inputs_contained`, runs the configured tool with a fixed opinion prompt that holds the brief as data, and prints the reply's `{option_id, strength, why}` JSON. A tool that cannot run prints `skipped: <reason>` and gives no opinion.

Per `docs/engineering-principles.md` P9 it shares only the runner's kernel with `run-review.sh`: the reviewer-setting read and argv check, the no-shell run under `timeout -k 5 <deadline>`, the before/after work-tree check, where any change discards the opinion, and the reply JSON extraction. The kernel moves to `plugin/skills/_shared/runner-kernel.sh`; review mode's behavior and output do not change.

### Brief field

`plugin/references/decision-brief-schema.json` gains one optional boolean, `needs_user_fact`. Its description tells every producer to set it true when the answer needs a fact only the user holds and false otherwise. Nothing else in the shared brief changes (D3).

### Convening rule

`plugin/references/decision-autonomy-table.json` gains a top-level object `council_consult`, beside `rows` and never a row: one value per level, `consult` or `skip`, and an integer `per_run_cap` (D5, D8). `projectAutonomyTable` projects it, so every built script carries it. `rows` and `hard_stops` are unchanged, so no call site can pass it as a kind.

### Delivery hand-off

The only council code in standard-delivery: a consult step in its planning pass, the hand-off pause, and the reading of a council reply. It lives in `plugin/workflow-src/standard-delivery/` and reaches `runPlanningPass` (`plan.js:528`) as an optional argument only standard-delivery's `main.js` passes, so pr-feedback-remediation bundles none of it and never consults. analysis-only never consults. Only standard-delivery planner questions are consulted mid-delivery (D14).

1. **Consult step.** It runs once per checked planner result, plan or revise, before `resolvePlanAsks`. It reads each planner question in order through `resolveDecision` on a scratch resolution, as `buildUndecidedAsk` does, so `decide()` gains no call site. The first question that is eligible (Contracts and seams, Hand-off eligibility) is handed off; every other question stays for `resolvePlanAsks` as it came.
2. **Hand-off pause.** A result with `needs_user` false, a `council` hand-off value, the run's `resume_args` and a one-line `message` naming the label. It asks nothing, as the service wait asks nothing. It shows one question, always label `Q1`, and its reply round is a planning round.
3. **Reply.** The reply to a hand-off round goes to the revise pass as any planning reply does, so the run plans again with the council's answer settled, whether the council kept the planner's option or switched. A reply in the council reply form (Council reply format) is logged with `decided_by` `council`, applies no approval, and adds one taken entry listed under "Decided for you" with each member's angle and model. `Council: none` settles nothing, and the handed-off question then resolves as it came. Any other reply is the user's own answer to the council's question.

### Overlord council rules

`plugin/agents/overlord.md` (`## Engine`) gains the hand-off rule (Contracts and seams, Overlord hand-off rule). The overlord launches `hivemind:council` with the hand-off verbatim, relays a council reply as the delivery run's `reply`, and shows a council question to the user. Its Agent allowlist and its Write grant do not change (D11).

### Design-stage consult

The guide, in `plugin/skills/idea-to-ready/SKILL.md`, and the design-decision rule in `plugin/governance/decision-autonomy.md` (Review Calls) change once the council ships. A design decision with a weak or absent recommendation that does not need a fact only the maintainer holds goes to `hivemind:council` with caller `design` before the maintainer. A strong council result is taken and listed for veto in the review record and the docs pull request's veto comment, with each member's angle and model. Any other result is asked with the dissent. A design decision raised as a planner question inside a guide run takes the delivery hand-off instead, like any planner question.

## State and ownership

- **Consult count.** Delivery run state, owned and written only by the consult step: the number of hand-offs this run made. It starts at 0 on each launch and is rebuilt on replay, since the same passes reach the same hand-offs. It never enters `resume_args`, which stays `{answers, build}`.
- **Handed-off keys.** Delivery run state, owned by the consult step: the `questionKey` of each question handed off, so a question is handed off at most once per pass. Rebuilt on replay.
- **Hand-off value.** Built by the consult step, carried in the hand-off pause's `council` key, never stored by the delivery run. The overlord passes it on verbatim and never edits it.
- **Council reply.** Built in code by the council workflow from labels, option letters and its own launch records. The delivery run stores it as that round's reply in `resume_args.answers`, as every reply is stored.
- **Composed brief and council result.** Built and owned by the council workflow, in memory, returned in its result. Nothing persists them except the caller: the delivery run's taken entry, a design-stage review record or, once #607 lands, a park.
- **Member model setting.** `HIVEMIND_COUNCIL_MODELS`, in the `env` block of `.claude/settings.json` or `.claude/settings.local.json`, read only by `council-member.sh` in setting mode. The runner member's tool is `HIVEMIND_LOCAL_REVIEWER`, read the same way.
- **Convening rule.** `council_consult` in the autonomy table, edited only by a pull request, read by the delivery consult step and by the guide.
- **Design-stage consult count.** The guide's, per guide invocation, against the same `per_run_cap`.
- **Council inputs file.** `.hivemind/council-inputs-<token>.json`, written by synapse and deleted by `council-member.sh` after it reads it (`hivemind_remove_inputs_file` kind `council`).
- **Decision journal.** The delivery run's pull request lists a council-taken decision; a design-stage one is listed in the review record and the docs pull request's veto comment.

## Contracts and seams

### Brief field contract

`needs_user_fact` is optional. Only `false` makes a brief eligible; `true` or absent never does, so a producer that leaves the field out never lets the council answer a fact only the user holds. Existing briefs stay valid, and options gain no gate.

### Hand-off eligibility

A planner question is handed off only when every one of these holds:

- the run's level has `council_consult` `consult`, and the consult count is below `per_run_cap`;
- `needs_user_fact` is `false`;
- the scratch read is a take of a `weak` recommendation, or an ask with reason `no_recommendation`;
- its key is not in `run.answeredKeys` and not among the handed-off keys;
- the hand-off value fits: with it, the pause's notice length is within half of `noticeBudget()`.

So hard stops, malformed briefs, `table_surface`, `bad_cell`, gate trips and strong takes are never handed off, by check order. So are code-built briefs, every `buildUndecidedAsk` site (the validation fix limit among them), `review_question` and `high_severity_rejection` calls, and every pr-feedback-remediation and analysis-only question, since the step reads only standard-delivery planner questions.

### Hand-off value

`{"caller": "delivery", "level": <level>, "label": "Q1", "brief": <the planner's brief, unchanged>}`. The guide builds the same shape with caller `design` and the label it shows. The callers count consults; the council workflow enforces no cap.

### Council result contract

The council-only result shape (D3), returned in the council workflow's result under `council_result`. It holds the whole brief:

- `brief`: the input brief unchanged except `recommendation` and `gate`. Options, option ids, problem, criticality, assumptions and `needs_user_fact` never change.
  - Abathur `strong` on the input's recommended option: `recommendation` is that option, `strong`, with Abathur's why; `gate` is the input's.
  - Abathur `strong` on another option: `recommendation` is that option, `strong`, with Abathur's why; `gate` is the gate read's result. With no usable gate read, `recommendation` is the input's with strength `none` and `gate` is the input's.
  - Abathur `none`: `recommendation` is the input's with strength `none`; `gate` is the input's.
- `members`: one entry per usable opinion, 2 to 4 items. `id`, `angle` and `model` come from the workflow's own launch record; `option_id`, `strength` and `why` from that member's output. A model a member claims is ignored.
- `dissent`: one entry per member whose `option_id` differs from the composed recommendation's option, at most 4: `member_id`, `option_id`, `why`.
- `second_model`: `true` when a runner member gave a usable opinion or two usable Overseer opinions ran on different models, else `false`. With `false`, the rendered question and the taken entry say the members differed by angle only.
- `setting`: `valid` or `invalid`, from setting mode.

Member output is `{option_id, strength, why}` with strength `strong`, `weak` or `none`. Abathur output is `{option_id, strength, why}` with `option_id` among the input's option ids and strength `strong` or `none`; a split is `none`, and a `weak` strength, an unknown option id or any other shape is no council result. Each `why` has maxLength 200 and is written for the user; `id`, `angle` and `model` have maxLength 64. No member or Abathur text reaches options, problem, criticality, assumptions or gate. The schema lives with the council workflow's source and is bundled only into `council.js`.

### Council reply format

The council workflow's result carries `council_reply`, a string built in code, in one of two forms:

- `Council: Q1 <letter>. <angle> on <model>; <angle> on <model>.` and so on for every usable member, `<letter>` the chosen option's shown letter, A to D. With `second_model` false the line ends `Angles only, one model.`
- `Council: none`.

It holds no member or Abathur text. A delivery caller gets `Council: Q1 <letter>` only when `decide()` takes the composed brief; every other usable result is a question.

### Council workflow result

The result keys of `plugin/workflow-src/lib/result.js` gain `council`, `council_reply` and `council_result`, each set only by the scripts named here. A council run returns one of:

- **Taken:** `needs_user` false, `council_reply` the taken form, `council_result`, and a one-line `message`.
- **Asked:** `needs_user` true, `council_result`, and `message` the composed brief rendered as one question with each side's reasoning and the dissent, each why encoded as untrusted text.
- **No result:** `needs_user` false, `council_reply` `Council: none`, and a one-line `message` naming the reason: fewer than two usable opinions, off-schema Abathur output, a failed or unusable scan, or a result that does not fit the notice.
- **Suspect:** the run ends blocked with the terminal stop a suspect scan gives (ADR-0037: injection-suspect stays terminal), with no `council_reply`.

### Overlord hand-off rule

Added to `## Engine` by #624:

- On a standard-delivery result with `council`, show `message`, then launch `hivemind:council` by name with args `{"handoff": <the council value verbatim>}` and no other key.
- On its result with `council_reply`, show `message`, then resume the delivery run by name with `reply` set to `council_reply` verbatim. It is the one reply the overlord passes that the user did not type, and it is built in code.
- On its result with `needs_user` true, show `message`, wait for the user's reply, then resume the delivery run, not the council run, with the user's reply verbatim.
- On a refused or blocked council launch, or a council run that fails or ends with a cut notice, resume the delivery run with `reply` set to `Council: none`. On a No at the council's approval prompt, the delivery run stays paused; when the user asks to go on, resume it with `Council: none`.
- On a suspect council result, show `message` and do not resume the delivery run: the run ends there, as a suspect scan ends it.

S2 adds the guide's launch to the same section: the guide's design-stage hand-off launches `hivemind:council` the same way.

### Synapse Runner Gate seam

#618 edits `plugin/hooks/synapse-gate.sh`, `plugin/governance/security-policy.md` (Synapse Runner Gate), `tests/policy/safety-synapse-gate.json` and `tools/test_synapse_gate.sh`: the gate knows six scripts, and synapse's Write gains the kind `council`, `.hivemind/council-inputs-<token>.json`, under the same path rule. `plugin/agents/synapse.md`'s Input carries `inputs_file` for a council opinion too. `plugin/skills/_shared/settings-merge.sh` and `.claude/settings.json` seed `Edit(.hivemind/council-inputs-*.json)` as the molt and pull request rules are seeded (answer Q7 A). `plugin/skills/council-member/SKILL.md` carries that Edit entry, so `docs/skill-authoring.md` (Covered Navigators) lists `hivemind:council-member` with that fixed path and glob. Two residual bullets widen: Cross-script use to six scripts, and the broken-hook seeded-rules bullet to the council rule.

## Trust boundaries

- **Untrusted input.** The brief's text is the producer's (the planner's or the guide's) and is data. Every member opinion and Abathur's output is external content per `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (External Content Boundary), and the council workflow's code scans each before it is used: opinions before Abathur, Abathur's output before compose. A suspect scan is terminal. Every member and Abathur delegation carries `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (Delegation Data-Boundary Constraint). Both callers get the same scans in code, so the design stages hold no conductor classification of their own (R4B4).
- **What reaches a planner.** Only the council reply: labels, an option letter, fixed angle names and model names from the workflow's own launch record and setting. No member or Abathur text reaches a planner prompt. The composed question shown to the user carries the whys, at most 200 characters each, encoded as untrusted text; a user's reply to it enters the run as that user's reply.
- **The reply channel.** The overlord relays a council reply as `reply`, the one reply it passes that the user did not type. It is a trusted relay ([ADR-0036](../../adr/0036-analysis-only-first-workflow-on-script-engine.md) decision 13): a forged council reply gains nothing the overlord could not get by misquoting a reply. A user who types the council form is recorded as the council in the journal, which grants no authority the user lacks. A council reply applies no approval, so it can never approve a destructive change.
- **Gates.** Every gate is the producer's own read: the input's for the producer's option, and a fresh hivemind:cerebrate read for a switched one. The council workflow requests the switched option's read and copies its gate object unchanged; it never writes, edits or relaxes a gate itself, and `decide()` resolves every composed brief of a delivery caller, so a gate trip asks.
- **Authority of each actor.** Members and Abathur are read-only; a `tests/policy/safety-*.json` fixture pins both `tools:` lists with no Bash, Write, Edit or agent launch. Abathur never picks the members it judges. The runner member's tool runs with no shell and a work-tree check, and any change discards its opinion. Synapse runs the sixth script only in exact form. The overlord gains no Agent entry and no Write path.
- **What is never sent.** Hard stops, Promotion Gate trips, and every question whose `needs_user_fact` is true or absent. The council adds no credential and does not change the merge path.

## Lifecycle

### Consult lifecycle

1. **Eligible.** The consult step finds the first eligible planner question.
2. **Handed off.** The delivery run pauses with the hand-off; the consult count rises by one, whether or not a result comes back.
3. **Convened.** The overlord launches the council workflow.
4. **Opinions.** Members run in parallel; a failed, timed-out or off-schema member is dropped. Fewer than two usable opinions ends the consult with no result.
5. **Weighed.** Abathur weighs the scanned opinions; its scanned output is composed, with a gate read for a switched option.
6. **Resolved.** Taken, asked or no result, per Council workflow result.
7. **Returned.** The overlord resumes the delivery run with the council reply, the user's reply or `Council: none`. The revise pass plans again; a settled question is not asked again, and a `Council: none` question resolves as it came.

### Design-stage consult lifecycle

The guide finds a design decision it would ask, launches the council with caller `design`, and acts on the result: a strong one is taken and listed for veto, anything else is asked with the dissent. Past `per_run_cap` consults in one guide invocation, the decision is asked as it came.

### Unattended outcome lifecycle

Built by S3 after #607. A hand-off runs as above at level `unattended`. A taken result resumes the run. A split, or a composed brief that `decide()` does not take, ends the run with a typed `decision` park carrying the composed brief and the dissent from `council_result`, through #607's run-end path; the delivery run is not resumed. A suspect result is an `approval` park (ADR-0045 decision 7).

## Existing-path coverage

- **standard-delivery with no eligible question.** No hand-off: every prompt, pause and result is as before. The run differs only by the `needs_user_fact` field and `council_consult` in its bundled constants and by the size reduction, none of which changes behavior.
- **standard-delivery at `balanced` or `low`.** `council_consult` is `skip` and `planner_question` is `surface`, so no question is handed off.
- **pr-feedback-remediation and analysis-only.** They never consult. Their bundled `BRIEF_SCHEMA` gains the field, so their planners may set it, to no effect.
- **Instinct.** A delivery on Instinct runs no script and no consult; its planner questions are asked as today. Only the script path consults.
- **decide(), resolveDecision and resolvePlanAsks.** Unchanged, with the Ask Set, list reasons, check order and `resume_args` (D12). `planner_question`'s `resolved_at` gains the council workflow's site, so SD-29's binding holds.
- **The pause and resume contract.** `pauseDelivery` and `pauseForUser` are unchanged. The hand-off pause is a second result with `needs_user` false, beside the service wait, and SD-82 names it. The resume rule is unchanged except the overlord rule above.
- **run-review.sh.** Its kernel moves to `plugin/skills/_shared/runner-kernel.sh` with no change to review mode's behavior or output, and `tools/test_run_review.sh` stays green. It still runs every local review (ADR-0042 decision 9 is not amended).
- **The five runner scripts.** Unchanged; the gate adds a sixth.
- **The guide and design review.** Until S2 merges, a design decision with no strong recommendation goes to the maintainer (ADR-0046's interim rule). After it, the design-decision rule sends it to the council first; hivemind:design-review is unchanged, and the confirming pass checks each council-taken decision's strength like any taken decision.
- **Existing review records.** No record is written by this design. Adding ADR-0047 changes no stamp of an existing record: the Idea to Ready record stamps only ADR-0046 among ADRs, and its design is delivered.
- **The Lair.** Unchanged until #607; S3 then adds the unattended outcome.

## Failure modes

- **A member fails, times out or returns off schema.** Detected by the workflow's schema check of each result. It is dropped and Abathur weighs the rest. With fewer than two usable opinions, no council result: `Council: none`, and the question resolves as it came.
- **An Overseer's model is unreachable.** The member re-runs on Overseer's own model, and `members` names the model it ran on.
- **The member model setting is malformed.** Setting mode prints `setting=invalid`; every Overseer runs on its own model, and the result names the setting as invalid.
- **No second model is configured.** Members differ by angle only, `second_model` is false, and the question or taken entry says so. Neither Codex nor Fable is needed.
- **The runner member's tool cannot run, or changes the work tree.** `skipped: <reason>` or a discarded opinion: the member is dropped as a failed member.
- **Abathur fails or returns off schema.** No council result.
- **A scan fails, times out or is unusable.** No council result; the attempt counts toward the cap.
- **A scan flags a suspect.** Terminal: the council run ends blocked and the delivery run is not resumed (ADR-0037). Unattended, an `approval` park.
- **The gate read fails or trips.** No usable read: the composed brief keeps the input's recommendation at strength `none` and is asked. A tripped read: `decide()` asks the gate reason, and the question is asked with the dissent.
- **The hand-off does not fit the notice.** It is not handed off and not counted; the question resolves as it came.
- **The council result does not fit the notice.** No council result.
- **The council launch is refused, blocked, declined or cut.** The overlord resumes with `Council: none` (Overlord hand-off rule). A delivery run never waits on a council that cannot run.
- **The cap is reached.** Later questions resolve as they came.
- **A revise pass does not settle the council's label.** The question is asked again in the next pause, now outside the hand-off since its key was handed off: the same bounded residual a user's reply has (`plan.js` header).
- **A slice does not fit a size or prose budget.** The build or CHECK 18 fails, and the slice stops and asks the maintainer with the measured size, the budget and the size needed (Prose budget check). No silent fallback raises a limit.

## Decisions

Each decision is resolved per `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls) and its design-decision rule. "Touches" names any of scope, an ADR amendment, a trust boundary, a credential or the merge path.

### D1: Mid-delivery council runs as its own council workflow

Taken and listed for veto; strong recommendation. Touches scope and a trust boundary. The mid-delivery council runs as the `hivemind:council` workflow, which the overlord launches between a delivery run's hand-off pause and its resume; the design stages launch it too (D4). The delivery script grows only by the delivery hand-off. The built standard-delivery script has 230 characters free, so the council cannot run inside it, and a skill or agent the run calls cannot launch the members a council needs. The trust change is the reply channel of D16. ADR-0047.

### D2: Council and interactive callers before #607

Taken and listed for veto; strong recommendation. Touches scope. #618, S1, S2 and #624 build the council, the design-stage caller and the mid-delivery caller and land while #607 is blocked. Only the unattended outcome, a split or always-ask call that parks with the brief and the dissent, waits for #607, in its own slice, S3. An always-ask call is a composed brief that `decide()` does not take. No ADR: fails hard to reverse, because slice order is a docs edit before any slice lands.

### D3: Council-only result shape; the shared brief gains only needs_user_fact

Taken and listed for veto; strong recommendation. Touches none of the five. The dissent and each member's angle and model live in the council result shape, which holds the whole composed brief and is bundled only into the council workflow. The shared decision brief gains only `needs_user_fact`, 42 characters in each built script. The Idea to Ready `council` object inside the brief would have grown every bundled copy and every planner's output schema. ADR-0047.

### D4: One decision service with two callers

Idea to Ready D12. Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. One service called from the design stages, for a design decision with no strong recommendation, and mid-delivery, for a weak or unanswered planner question. The caller decides to convene; the council workflow's code launches two to four members and then Abathur and composes the result. ADR-0047.

### D5: Convening rule as data with a per-run cap

Idea to Ready D13. Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. `council_consult` is a top-level object of the autonomy table, beside `rows` and never a row, with one value per level and `per_run_cap`. Past the cap a question resolves as it came. Hard stops, gate trips, `table_surface` asks and questions not marked `needs_user_fact` false are never consulted. ADR-0047.

### D6: Council member named Overseer

Idea to Ready D14. Taken and listed for veto; strong recommendation. Touches none of the five. Synapse is the runner agent and keeps its name; the member is `overseer` and the judge `abathur`. ADR-0047.

### D7: Separate ADR for the council

Idea to Ready D16. Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0046 records the process and ADR-0047 the council, so the council can be amended alone. ADR-0047.

### D8: Initial convening values

Idea to Ready D18. Taken and listed for veto; strong recommendation. Touches none of the five. `consult` at `high`, `skip` at `balanced` and `low`, `per_run_cap` 2. At `balanced` and `low` the `planner_question` cell is `surface`, so `decide()` asks `table_surface` and no question is eligible. S3 adds `consult` at `unattended` after #607 adds that level. Each consult costs at least five agent runs (members, Abathur, two scans) and a revise pass, and a switch adds a gate read. No ADR: fails hard to reverse, because the values are table data.

### D9: Accepted-ADR amendments recorded in ADR-0047 only

Idea to Ready D21. Asked, answer Q2 A, narrowed by D14. Touches three ADR amendments. ADR-0047 records three amendments and edits none of the three files:

- ADR-0026 decision 2: for design-stage decisions, a weak or absent recommendation with a clean gate goes to the council before it is deferred, recorded, taken or asked, unless its `needs_user_fact` is true or absent. ADR-0036 decision 9 keeps ADR-0026 on the current engine, so this amendment does not reach the script engine.
- ADR-0036 decision 6: an eligible standard-delivery planner question whose recommendation is weak or absent goes to the council before it is taken or asked. `decide()` stays the only place a decision is resolved.
- ADR-0045 decision 7: an eligible planner question with no recommendation goes to the council before it parks; a split or always-ask result parks as a `decision` park with the brief and the dissent.

It also records that ADR-0046's interim rule, ADR-0046 decision 8's "A decision with a weak recommendation or none is asked, never deferred; #638 may change this only by its own ADR", ends when S2 merges; until then such a design decision goes to the maintainer. ADR-0037 and ADR-0042 decision 9 are not amended (D12, D10). ADR-0047.

### D10: Runner member through a sixth runner-gate script

Idea to Ready D22. Asked, answer Q3 A. Touches a trust boundary. The runner member runs as `council-member.sh`, the sixth Synapse Runner Gate script, and its brief reaches the script only through `.hivemind/council-inputs-<token>.json`, with `Edit(.hivemind/council-inputs-*.json)` seeded through `settings-merge.sh` (answer Q7 A). It runs whenever `run-review.sh` could run a reviewer: the `codex-plugin` preset now takes a prompt (ADR-0042, Amendment 2026-11-26), so the preset counts, not only a JSON argv list. Its `model` value is `runner:` plus the tool name, never a model (ADR-0042 decision 7). It shares only the runner kernel with `run-review.sh`, which still runs every local review. ADR-0047.

### D11: Overlord may launch the council agents

Idea to Ready D23. Asked, answer Q4 A, which allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Taken and listed for veto, strong recommendation, touching a trust boundary by narrowing it: under D1 the overlord launches the council workflow, whose script launches the agents, as workflow scripts launch synapse today. The allowlist and the Write grant are unchanged. ADR-0047.

### D12: Consult step with decide unchanged

Idea to Ready D25. Taken and listed for veto; strong recommendation. Touches none of the five. The consult step reads each planner question through `resolveDecision` on a scratch resolution before `resolvePlanAsks`. The council workflow resolves a delivery caller's composed brief through `decide()`. `decide()`, `resolveDecision`, `resolvePlanAsks`, the Ask Set, the list reasons, the check order and `resume_args` are unchanged, so ADR-0037 is not amended. ADR-0047.

### D13: Council workflow composes the brief

Idea to Ready D26. Taken and listed for veto; strong recommendation. Touches a trust boundary. Abathur writes only an option id among the input's, a strength and a why. Member provenance comes from the workflow's launch records. Options, option ids, problem, criticality and assumptions never change, and every gate is a producer read. Abathur never picks the members it judges. ADR-0047.

### D14: Council settles unmarked weak or unanswered questions

Idea to Ready D30. Asked in Idea to Ready design review round 2; answers Q6 A, Q7 A and Q8 A. Touches scope. The council weighs every weak or unanswered planner question, and in the design stages every such design decision, that its producer did not mark as needing a fact only the user holds. A strong result with a clean gate is taken; a strong result on another option is taken only with a clean producer gate read, and the work is planned again with it settled; a split is asked with each side's reasoning, or parks once S3 lands. Planners mark through `needs_user_fact`; true or absent is never convened. Q7 A seeds the inputs rule (D10). Q8 A accepted that round's remediation plan. Mid-delivery, only standard-delivery planner questions are consulted: pr-feedback-remediation planner questions, the validation fix limit, reviewer questions, review calls and approval or destructive-fix gates are not. ADR-0047.

### D15: Size reduction before the hand-off

Taken and listed for veto; strong recommendation. Touches scope: S1 splits from #624. S1 changes `tools/build_workflows.mjs` to write each data constant with one compact JSON entry per line, measured at 884 characters freed in standard-delivery, and to join a line break that follows `{`, `;`, `,`, `(` or `[` or precedes `}`, `]` or `)` onto one line up to 120 characters, estimated at 2868 characters. The output is the same program, so behavior does not change. Its cost is a denser approval preview. Raising `MAX_BUILT_SCRIPT_LENGTH` was rejected: its 7000 margin protects the approval limit. No ADR: fails hard to reverse, because the build format is one tool's output and reverts with it.

### D16: Council answer re-enters as a code-built reply

Taken and listed for veto; strong recommendation. Touches a trust boundary. The council's answer reaches the delivery run as the `reply` of its hand-off round, in the council reply form, built in code with no model text. So the existing revise pass plans again with it settled, `resume_args` stays `{answers, build}`, and the delivery script needs no new resume key. The overlord relays it as the one reply the user did not type. A council reply applies no approval. Rejected: a new resume key, which changes `resume_args` and costs the delivery script more characters, and a reply carrying Abathur's why, which puts model text in a planner prompt. ADR-0047.

### D17: Second model optional, angles alone with a note

Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. A runner member, or an Overseer whose configured model differs, gives a second model; with none, members differ by angle only and the result says so. `HIVEMIND_COUNCIL_MODELS` sets each Overseer's model with the design reviewer's fallback: an unreachable model falls back to Overseer's own, a malformed setting is reported, and the result names each member's model. This replaces Idea to Ready's rule that a result needs two members on different models. ADR-0047.

### D18: One question per hand-off

Taken and listed for veto; strong recommendation. Touches none of the five. Each hand-off carries one question, so each consult counts once toward the cap, its result fits the notice, and a split is one question. A pass with two eligible questions hands off the first; the second is read again on the next pass. No ADR: fails hard to reverse, because a later slice can widen the hand-off.

### D19: A consulting level keeps planner_question auto

Taken and listed for veto; strong recommendation. Touches none of the five. Closes R4A4 and R4B2 by construction: a data test fails any level whose `council_consult` is `consult` while its `planner_question` cell is not `auto`, since there `table_surface` would ask, or park, before any consult and the council would never convene. S3 sets `unattended` only with #607's cell in view. No ADR: fails surprising without context, because it is a test of the table.

### D20: Scans in code for both callers

Taken and listed for veto; strong recommendation. Touches a trust boundary. Closes R4B4: the design stages no longer classify opinions by the conductor's judgment, because both callers get the council workflow's coded scans. No ADR: fails a real trade-off, because no option that keeps a judged classification remains once the council is a workflow.

## Verification strategy

Each slice runs this repository's gate, `bash tools/validate.sh --changed`, at its validate state. The suites below are this repository's; a consumer project needs none of them, and the council runs there with only the plugin installed.

- **#618:** `tests/workflow-scripts/` contract tests for the council workflow: the brief in and out, 2 to 4 members with the runner member counted, the provenance from launch records, a claimed model ignored, `second_model` false with the angles-only note, model fallback on an unreachable model, a malformed setting reported, a dropped member, fewer than two opinions, off-schema Abathur, a weak Abathur strength, an unknown option id, a switch with a clean, tripped and failed gate read, `decide()` taking or asking the composed brief, and the reply forms. Trust tests: a suspect opinion and a suspect Abathur output each end the run blocked; a failed scan gives `Council: none`. `tests/workflow-scripts/data.test.mjs` covers `needs_user_fact` and the council result schema bounds. `tools/test_run_review.sh` stays green with the kernel moved and gains the opinion-mode and setting-mode cases; `tools/test_synapse_gate.sh`, `tests/policy/safety-synapse-gate.json`, `tools/test_shared_libs.sh` (kind `council`), `tools/test_seed_hive.sh` and `tests/policy/safety-navigator-transport-rules.json` cover the sixth script and the seeded rule. A `tests/policy/safety-*.json` fixture pins the Abathur and Overseer `tools:` lists. With no local review tool, the opinion mode prints `skipped: no-reviewer` and the council runs on Overseers alone.
- **S1:** `tests/workflow-scripts/build.test.mjs` cases prove each compacted data constant parses to the same value, no joined line passes 2048 or holds a token split, the squared-length sum stays under its budget, and the regenerated scripts pass every existing workflow test unchanged. `node tools/build_workflows.mjs --check` passes.
- **#624:** engine tests in `tests/workflow-scripts/standard-delivery.test.mjs`: each eligibility clause on and off, a hard stop, a gate trip, a strong take, `needs_user_fact` true and absent never handed off, the cap, the notice-fit skip, a taken reply settling the question with `decided_by` `council` and listed with each member's angle and model, a switched option planned again, `Council: none` resolving a weak question as taken and a no-recommendation question as asked, a user reply to a council question, a council reply applying no approval, and replay rebuilding the count and handed-off keys. `tests/workflow-scripts/overlord-contract.test.mjs` pins the hand-off rule. pr-feedback-remediation and analysis-only tests prove they never consult. SD-82 and SD-09 rows name the hand-off pause.
- **S2:** the guide's skill checks prove a weak design decision goes to the council first, a strong result is listed for veto with its members, a split is asked with the dissent, and the cap holds per guide invocation. A `tests/policy/safety-*.json` consumer-assertion fixture pins the changed design-decision rule in `plugin/governance/decision-autonomy.md` and each consumer that names it (P3).
- **S3:** once #607 lands, engine tests where a split and an always-ask call each end the run with a `decision` park carrying the brief and the dissent, a suspect result is an `approval` park, and a strong result is taken and journaled. The D19 data test runs on every table edit from #618 on.
- **Live smoke:** one design-stage decision and one delivery run where the council resolves a weak-recommendation question, run after S2 and #624.

### Prose budget check

Every slice that edits a budgeted file measures it as its check measures: bytes with CR stripped for CHECK 18 of `tools/policy_check.sh`, and for each built script `countProseCharacters` against its literal budget and the length against `MAX_BUILT_SCRIPT_LENGTH`. It fits by cutting per P25. If it cannot, it stops and asks the maintainer, showing the measured size, the budget and the size needed. No raise is pre-approved, and a raise lands only with a user-approved entry in `tests/policy/prose-budget-raises.json`. A new file, such as `plugin/workflows/council.js` or the two agents, takes a new budget entry, which needs no raise. The tight files are `plugin/agents/synapse.md` (1 byte free, #618), `plugin/governance/security-policy.md` (78, #618), `plugin/agents/overlord.md` (45, #624 and S2), `plugin/governance/decision-autonomy.md` (14, S2) and `plugin/skills/idea-to-ready/SKILL.md` (16, S2).

## Seam order

Slices start in this order; a slice waits on its blockers. Standard-delivery lengths are measured from 192770; a slice that adds code measures its own result and holds it under 193000.

| Slice | Blocked by | standard-delivery length after it | Headings it implements |
|---|---|---|---|
| #618 Council workflow and contract | none | 192812 (188 free): only `needs_user_fact`, 42 characters; pr-feedback-remediation 177918, analysis-only 63768 | Council workflow; Abathur agent; Overseer agent; Runner member script; Brief field; Brief field contract; Council result contract; Council reply format; Council workflow result; Synapse Runner Gate seam; Consult lifecycle; Trust boundaries; Failure modes; Prose budget check; D3: Council-only result shape; the shared brief gains only needs_user_fact; D4: One decision service with two callers; D6: Council member named Overseer; D7: Separate ADR for the council; D10: Runner member through a sixth runner-gate script; D11: Overlord may launch the council agents; D13: Council workflow composes the brief; D17: Second model optional, angles alone with a note; D20: Scans in code for both callers |
| S1 Built-script size reduction (split from #624) | none | about 189000: 884 measured and about 2868 estimated freed | D15: Size reduction before the hand-off; Prose budget check |
| S2 Design-stage consult (split from #618) | #618 | unchanged: it edits no workflow source | Design-stage consult; Design-stage consult lifecycle; Overlord hand-off rule; Prose budget check; D9: Accepted-ADR amendments recorded in ADR-0047 only; D14: Council settles unmarked weak or unanswered questions |
| #624 Council consulted mid-delivery | #618, S1, S2 | about 190500, about 2500 free | Delivery hand-off; Convening rule; Overlord council rules; Hand-off eligibility; Hand-off value; Overlord hand-off rule; Consult lifecycle; State and ownership; Failure modes; Prose budget check; D1: Mid-delivery council runs as its own council workflow; D5: Convening rule as data with a per-run cap; D8: Initial convening values; D12: Consult step with decide unchanged; D14: Council settles unmarked weak or unanswered questions; D16: Council answer re-enters as a code-built reply; D18: One question per hand-off; D19: A consulting level keeps planner_question auto |
| S3 Unattended council outcome (split from #618 and #624) | #607, #624 | #624's length plus the `unattended` value, about 24 characters | Unattended outcome lifecycle; D2: Council and interactive callers before #607; D9: Accepted-ADR amendments recorded in ADR-0047 only; D19: A consulting level keeps planner_question auto |

How the hand-off fits: #618 adds only the 42-character field, so it fits in today's 230 free. The hand-off itself (the consult step, the hand-off pause, the reply reading, the taken entry, the three result keys and `council_consult`, about 95 characters as data) is estimated at no more than 1500 characters, so #624 waits on S1. If S1 frees less than #624 measures it needs, #624 stops and asks the maintainer before any edit to `plugin/workflows/standard-delivery.js`, with the measured lengths.

S2 lands before #624 so that ADR-0046's interim rule ends in one place: once the council ships for the design stages, a design decision raised as a guide run's planner question can reach the council too. S3 is the only slice that relies on the unattended level.

## Open questions

None

## Amendments

None yet.
