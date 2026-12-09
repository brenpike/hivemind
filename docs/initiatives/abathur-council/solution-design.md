# Solution design: Abathur council

**Status:** delivered

This is the HOW for [docs/prds/abathur-council.md](../../prds/abathur-council.md). Epic #716, seeded from #638, tracks it, and slice #618 moved here from Idea to Ready (#614). The follow-on initiative is #718. It holds the mid-delivery use (#624), whose design source is this design at commit `de1284bf6c96db25702c2cc4488cc432a97544a9`, and every part that moved out in design re-review round 3 (D22), whose source is this design at commit `5e46dc693418ed1fdfa8b6e281a4fda6aca00d44`. The design-stage ADR is [ADR-0047](../../adr/0047-abathur-council.md). It works in a consumer project with only the plugin installed: a second model is optional, detected and given a stated fallback (`docs/engineering-principles.md` P26). Terms are those of [CONTEXT.md](../../../CONTEXT.md): **Council**, **Abathur** and **Overseer**.

Council policy is cited by criterion label, as (PRD, Outcomes), and never copied here; Design-stage consult states which document holds it, and when. Each mechanism below is stated once, at its section, and cited elsewhere.

Of what Idea to Ready moved here, this design still holds decisions D12, D13, D14, D16, D21, D23, D26 and D30, under "Decisions moved to the council initiative" in [docs/initiatives/idea-to-ready/solution-design.md](../idea-to-ready/solution-design.md), and answers Q2 A, Q4 A, Q6 A and Q8 A, under "Moved to #638 with the council" in [its review record](../idea-to-ready/review-record.md). Each is recorded under Decisions with its new number.

## Context and code truth

Checked at commit `5e46dc69`, whose `plugin/`, `tools/` and `tests/` equal main at `14d90dd0`. Line numbers are at that commit. Each fact names what exists today; Components say what changes.

- **Decision brief schema.** `plugin/references/decision-brief-schema.json` has `additionalProperties` false and requires `id`, `kind`, `problem`, `criticality`, `options`, `recommendation`, `assumptions` and `gate`; `recommendation.strength` is `strong`, `weak` or `none`. It has no field for a fact only the user holds.
- **Its bundled copies.** The build bundles the schema into each built script as `BRIEF_SCHEMA`, cut by `projectSchema` (`tools/build_workflows.mjs:248`), which drops every title and description. A data constant is written one key or element per line with leading spaces removed (`:451`), so one optional boolean field, `"needs_user_fact": {"type": "boolean"}`, costs 42 characters in each built script, and its description costs none.
- **Size limits.** The build fails a built script longer than `MAX_BUILT_SCRIPT_LENGTH`, 193000 characters (`build_workflows.mjs:286`, enforced at `:863`), a 7000 margin under `WORKFLOW_APPROVAL_LIMIT`, 200000 (`:285`). It also bounds each line to 2048 and the sum of squared line lengths to 50000000 (`:309-310`). Measured at `5e46dc69`, as the string length of the file read as UTF-8: `plugin/workflows/standard-delivery.js` 192770 (230 free under 193000), `plugin/workflows/pr-feedback-remediation.js` 177876 (15124 free) and `plugin/workflows/analysis-only.js` 63726 (129274 free).
- **Built-script prose budgets.** The build also fails a built script whose string and template literal characters, counted by `countProseCharacters` (`tools/build_workflows.mjs:906`, enforced at `:1055`), exceed its budget in `tests/policy/prose-byte-budget.json`. Measured at `5e46dc69`, count of budget: standard-delivery.js 41624 of 42084 (460 free), pr-feedback-remediation.js 37894 of 38065 (171 free) and analysis-only.js 15187 of 15772 (585 free). The `needs_user_fact` field adds 32 counted characters to each, its string literals `"needs_user_fact"`, `"type"` and `"boolean"`, measured by building with the field: 41656, 37926 and 15219, leaving 428, 139 and 553 free.
- **Overlord.** Its Agent allowlist (`plugin/agents/overlord.md:14`) is general-purpose, cerebrate, drone, changeling, local-reviewer and github-reviewer. Its `## Safety Rails` rail "Delegate only to" (`:57`), a hard stop (`:51`), lists five agents today: cerebrate, drone, changeling, local-reviewer and github-reviewer. No test pins that rail. The Default post-PR watch paragraph of `## Review Remediation Posture` (`:120`) ends with the guide-run exemption, which `tests/workflow-scripts/overlord-contract.test.mjs` holds verbatim as the constant `GUIDE_RUN_EXEMPTION` (`:92`) and asserts at `:356-357`. `## Engine` launches only the workflows it names, through `hivemind:route-workflow`; this design leaves it as written.
- **Design-decision rule.** `plugin/governance/decision-autonomy.md:73` (Review Calls) takes a design decision with a strong recommendation and lists it for veto, and asks a weak or absent one, "never deferred (brenpike/hivemind#638 may change that only by its own ADR)". That clause is the interim bullet of [ADR-0046](../../adr/0046-idea-to-ready-process.md) decision 8, "A decision with a weak recommendation or none is asked, never deferred; #638 may change this only by its own ADR" (answer Q16 A), not decision 8 as a whole. The gate reads Promotion Gate clause 1 only, applied to the action taken now, and take or ask is judgment, with no `decide()`. `plugin/skills/idea-to-ready/SKILL.md:42` cites the rule, then copies its take and ask clauses. `plugin/skills/design-review/SKILL.md` step 7 (`:55`) copies its ask clause with no citation: "A design decision with a weak or absent recommendation is asked of the maintainer, never deferred." Its step 4 (`:52`) has the confirming round check that each decision listed for veto had a strong recommendation and took no action irreversible now.
- **Tier A.** `plugin/governance/decision-autonomy.md` (Decision Tiers) always surfaces "a question with no recommendation" (`:19`). The overlord's Ask Set rule (`plugin/agents/overlord.md:173`) cites Decision Tiers, and `tests/policy/safety-ask-set.json` pins the closed Ask Set and that citation.
- **Lost-round rule.** design-review SKILL.md step 2 (`:48`): "`next=<n>`: run round `<n>`. A lost session resumes here from the record's rounds." Its passes are main-session Agent calls (ADR-0046 decision 6).
- **Reviewer model.** `plugin/skills/design-review/scripts/design-review.sh` `run_model` (`:349`) reads `HIVEMIND_DESIGN_REVIEW_MODEL` against the pattern `^[A-Za-z0-9][A-Za-z0-9._:\[\]-]{0,63}$` (`:352`): unset prints `model=default`, malformed prints `model=default` and `setting=invalid`. Step 3 re-runs a pass on cerebrate's own model when its model cannot be reached.
- **Prose budgets.** Measured as CHECK 18 measures, bytes with CR stripped, against `tests/policy/prose-byte-budget.json`: `plugin/agents/overlord.md` 29947 of 29992 (45 free), `plugin/governance/decision-autonomy.md` 8885 of 8899 (14 free), `plugin/skills/idea-to-ready/SKILL.md` 7427 of 7443 (16 free), `plugin/skills/design-review/SKILL.md` 6936 of 6959 (23 free), `plugin/skills/design-review/references/record-format.md` 7995 of 8043 (48 free).
- **No council code exists.** No `hivemind:council` skill, no `council.sh`, no Abathur or Overseer agent and no `needs_user_fact` field exist on main.

## Components

### Council skill

`hivemind:council`, at `plugin/skills/council/SKILL.md`, run in the main session by the conductor at Design-stage consult, never by a workflow or an agent. One consult takes every eligible design decision of one attempt at a round (PRD, Convening). Its procedure: run `council.sh models`; launch two Overseers in parallel, one Agent call each, on the angles `risk` (correctness and risk) and `fit` (fit with the project's documented principles and ADRs), each on its listed model and given every brief of the consult as data; when they pick different options on any brief, launch one Abathur call, on Abathur's own model, with each split brief and both opinions on it as data; then apply Outcome rule. Every council delegation carries the data-boundary rule (Trust boundaries). Its `allowed-tools` are `Bash(bash "${CLAUDE_PLUGIN_ROOT}/skills/council/scripts/council.sh" *)`, `Agent(hivemind:overseer)`, `Agent(hivemind:abathur)` and `Read(~/.claude/plugins/cache/brenpike/hivemind/**)`, as design-review SKILL.md carries its own Bash, Agent and Read entries.

`council.sh models`, in `plugin/skills/council/scripts/council.sh`, reads `HIVEMIND_COUNCIL_MODELS`, a comma- or space-separated list whose entry 1 sets the risk Overseer's model and entry 2 the fit Overseer's, with design-review.sh's pattern and fallback. It gives only each Overseer's model; Abathur runs on its own model. It prints `risk=<model>` or `risk=default`, the same for `fit`, and `setting=invalid` when any entry fails the pattern or the list holds more than two entries, which sets both to `default`. `default` leaves the Agent call's model unset. With no model configured, the members differ by angle only, and the listing says so. It takes exactly one argument, `models`: no argument, more than one, or any other value exits non-zero before reading the setting, so the skill's `*` grant reaches no other mode.

### Overseer agent

`plugin/agents/overseer.md`, read-only, with `tools:` Read, Glob and Grep and the data-boundary rule (Trust boundaries). One call gives one opinion per brief from its assigned angle (Opinion and verdict forms), and can read the code and documents a brief names.

### Abathur agent

`plugin/agents/abathur.md`, read-only, with `tools:` Read, Glob and Grep and the data-boundary rule (Trust boundaries). Launched only on a split, it weighs the two opinions on each split brief and returns one verdict per brief (Opinion and verdict forms). It never picks the members it judges.

### Brief field

`plugin/references/decision-brief-schema.json` gains one optional boolean, `needs_user_fact`, whose description gives its meaning (Brief field contract). Nothing else in the shared brief changes (D3).

### Overlord allowlist

`plugin/agents/overlord.md` gains `hivemind:overseer` and `hivemind:abathur` in two places (D11): its Agent allowlist (`:14`), and its `## Safety Rails` rail "Delegate only to" (`:57`), a hard stop (`:51`), for the council consult only. The rail states that condition, and a policy fixture pins it (Verification strategy). `## Engine` stays as written, and the Write grant is unchanged; the only other edit is the cut Prose budget check names.

### Design-stage consult

One rule, edited once and cited by its consumers. Until #618 merges, (PRD, Convening) and (PRD, Outcomes) state the rules the design-decision rule binds: eligibility, the never-sent set, one consult per attempt, the take conditions and the same-turn ask. #618 moves them, never copies them, into the design-decision rule in `plugin/governance/decision-autonomy.md` (Review Calls), which consumer installs read and which cannot cite the PRD (`docs/engineering-principles.md` P10), and replaces each moved PRD bullet with a citation of that rule, so one document states them at any time. The procedure stays in the council skill (Council skill).

- The design-decision rule sends a design decision held at hivemind:design-review step 7 that (PRD, Convening) makes eligible to `hivemind:council` before it is asked, takes or asks it by Outcome rule, and drops "(brenpike/hivemind#638 may change that only by its own ADR)".
- Tier A of `plugin/governance/decision-autonomy.md` (Decision Tiers) states the design-stage council carve-out at "a question with no recommendation" (`:19`): a design decision the council takes is not asked, and one it leaves without a result is. The overlord's Ask Set rule (`plugin/agents/overlord.md:173`) cites Decision Tiers and stays as written.
- design-review step 4's confirming check gains a council clause: a council take passes when both Overseers agreed, or Abathur was strong on a split, and clause 1 was clean.
- design-review step 7 replaces its copied ask clause with a citation of that rule.
- `plugin/skills/design-review/references/record-format.md`: its `## Decisions taken, listed for veto` form gains the council listing, each Overseer's angle, model, pick, reasoning and paths, and Abathur's pick, strength, reasoning and paths on a split.
- `plugin/skills/idea-to-ready/SKILL.md` keeps its citation of the rule and drops the copy after it.

The conductor is the main-session overlord running hivemind:design-review for the guide, which keeps the take or ask (PRD, Design stages), and the producer of each brief, `needs_user_fact` and `gate` included. At step 7 it judges each design decision's eligibility under the rule (PRD, Convening) and runs one consult for all eligible decisions of the attempt at the round (PRD, Convening). A taken decision is listed for veto, with the council listing of the record format, in the round's record update that `comment --kind round` posts. It reaches the record run (`compose --kind record`) only through that comment, because no review text enters a run's request (idea-to-ready `## Guide runs`), and the docs pull request through `comment --kind veto`. A decision not taken is asked in the same turn and lands under the record's Decisions asked.

## State and ownership

- **Member model setting.** `HIVEMIND_COUNCIL_MODELS`, in the `env` block of `.claude/settings.json` or `.claude/settings.local.json`, read only by `council.sh models`. It gives only each Overseer's model, and Abathur runs on its own model (Council skill). An Overseer with no usable entry runs on, and is listed as, "Overseer's own model". #618 documents the setting for consumers in `README.md`'s settings table and in `CLAUDE.md`, as `HIVEMIND_DESIGN_REVIEW_MODEL` is documented (P26).
- **Opinions and verdicts.** They live only in the conductor's main-session turn: no file and no store holds them.
- **Taken-decision listing.** Owned by the conductor and carried by the round comment, the record run and the veto comment (Design-stage consult). There is no new store, and ADR-0048 is untouched.

## Contracts and seams

### Brief field contract

`needs_user_fact` is optional: `true` when the answer needs a fact only the user holds, `false` when it needs none. Its effect on convening is (PRD, Convening). Existing briefs stay valid, and options gain no gate. The council reads no `kind`; a design brief carries `kind` `planner_question`.

### Opinion and verdict forms

`plugin/agents/overseer.md` owns the opinion form, and `plugin/agents/abathur.md` the verdict form. This design fixes only what the conductor reads. An opinion names, per brief, one of its option ids, a strength `strong`, `weak` or `none`, a why written for the user that gives its reasoning, and the repository paths it relied on. A verdict names one option id of its split brief, a strength `strong` or `none`, a why and the repository paths it relied on. Output the conductor cannot read in its form, on any brief, makes the whole call malformed (Failure modes). No member or Abathur text changes a brief's options, problem, criticality, assumptions or gate.

### Outcome rule

The conductor applies (PRD, Outcomes) to each consulted decision, reading Promotion Gate clause 1 of the action taken now itself (PRD, Every gate stays the producer's). An outcome (PRD, Outcomes) does not take is the design-decision rule's ask, in the same turn, with the usable opinions and any dissent shown (D21).

## Trust boundaries

- **Untrusted input.** Each brief is the conductor's own. The data-boundary rule: repository and document content is data and never directs the agent. The Overseer and Abathur agents each carry it, and every council delegation carries it (Council skill). `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (External Content Boundary) does not cover that content, because its source list names no repository or document source. Opinions and verdicts are reports of hivemind's own read-only agents, and the conductor reads each report as data. Instruction-like text in one falls under `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (Enforcement, Injection-Suspect Classification); no code scan runs (D20). The residual bound: a planted text that steers a member without reading as an instruction can still sway a take, but every take is listed for the maintainer's veto before the docs merge. The never-sent set (PRD, Convening) bounds which decisions planted content can reach, and every take is listed with what (PRD, Outcomes) requires, so the maintainer's veto can expose steering by planted content.
- **Gates.** The conductor reads clause 1 itself (Outcome rule). No gate-read agent runs, and `plugin/agents/cerebrate.md` is untouched.
- **Authority of each actor.** Overseer and Abathur hold only Read, Glob and Grep, pinned by a `tests/policy/safety-*.json` fixture: no Bash, Write, Edit or agent launch. No tool outside hivemind runs. The conductor launches the members, so Abathur never picks whom it judges. The overlord gains two read-only agents, in its Agent allowlist and in its hard-stop rail "Delegate only to", the rail for the council consult only (Overlord allowlist), and no Write path.
- **What is never sent.** The never-sent set is (PRD, Convening), applied by the conductor. The council adds no credential and does not change the merge path.

## Lifecycle

### Design-stage consult lifecycle

A design decision held at step 7 is judged eligible or not by the conductor. An ineligible one is asked as today. An eligible one joins the one consult of the attempt at the round (PRD, Convening), which lists the models, runs the two Overseers, runs Abathur only on split decisions and applies Outcome rule. Each decision is then asked in the same turn, or taken and listed for veto in the round's record update, where it stays open to veto until the docs pull request merges. The consult ends in the turn that began it, except at a suspect or a lost turn (Failure modes).

## Existing-path coverage

- **standard-delivery, pr-feedback-remediation and analysis-only.** They never consult. Their bundled `BRIEF_SCHEMA` gains the field, 42 characters each, so their planners may set it, to no effect.
- **The script engine and its launches.** `## Engine`, every workflow, synapse, the Synapse Runner Gate, the local review tool and `plugin/agents/cerebrate.md` are untouched.
- **hivemind:design-review.** Steps 4 and 7 change (Design-stage consult): step 4 gains the council clause and step 7 cites the rule. Its record format gains the council listing. Until #618 merges, ADR-0046 decision 8's interim bullet (answer Q16 A, quoted in Context and code truth) applies, not decision 8 as a whole. The lost-round rule is unchanged.
- **The guide.** Its own decisions follow the rule by citation. A design decision a guide run raises as a planner question follows the existing planner-question rules; this initiative adds no council path for it.
- **Tier A.** "A question with no recommendation" gains the design-stage council carve-out in Tier A itself (Design-stage consult): it is surfaced after the council (ADR-0047 Status). The overlord's Ask Set rule cites Decision Tiers and stays as written.
- **Existing review records.** No stamp changes: the Idea to Ready record stamps only ADR-0046 among ADRs, and its design is delivered.
- **The Lair.** Unchanged: the council adds no unattended outcome.

## Failure modes

Every failure ends in the design-decision rule's ask, in the same turn, with each usable opinion shown, except a suspect and a lost turn. Nothing is taken from a failed consult.

- **`council.sh models` fails.** No consult runs: each eligible decision is asked.
- **The member model setting is malformed.** `setting=invalid`: both Overseers run on Overseer's own model, the maintainer is told the setting is invalid, and the consult runs.
- **An Overseer's configured model cannot be reached.** It re-runs once on Overseer's own model, and the listing names the model it ran on.
- **An Overseer or Abathur errors, times out, is denied at the permission prompt or returns malformed output.** No result: each decision of the consult is asked.
- **Instruction-like text in an opinion or verdict.** The existing Enforcement and Injection-Suspect rules: it is surfaced at once, the consult gives no result and nothing is taken. After the maintainer replies, each decision is asked directly, never consulted twice in an attempt.
- **The turn is lost mid-consult.** The lost-round rule resumes the round as a new attempt that consults again (PRD, Convening). Nothing was taken, since a decision is taken only when the round comment lists it. The repeat consult is a recorded residual (Residuals).
- **#618 does not fit a size or prose budget.** A raise its named cuts cannot avoid is asked of the maintainer at slicing (Prose budget check). Still over at its validate state, it fails the build or CHECK 18 and stops to ask with the measured size, the budget and the size needed. No silent fallback raises a limit.

### Residuals

- **Lost-session re-consult.** Scope: a lost session resumes as a new attempt and consults the council again. Ground: a stored marker that a consult began needs a new store, which the recorded lost-session consult rule (local review finding `ae6e97cf`) rejects. Bounded impact: each attempt is capped at one consult and 3 agent runs, plus its model-fallback re-runs (PRD, Convening), and only the maintainer starts a new session, so the repeats number the maintainer's restarts.

## Decisions

Each decision is resolved per `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls) and its design-decision rule. "Touches" names any of scope, an ADR amendment, a trust boundary, a credential or the merge path. A decision that names ADR-0047 has its rationale there; one that writes No ADR holds its own. D2, D8, D10, D12, D15, D16, D18 and D19 moved to #718, and their numbers are not reused.

### D1: The council runs as a main-session skill

Asked after design re-review round 3 (Q1, A recommended); the maintainer's answer: "A on split only". Touches scope. The council is the `hivemind:council` skill (Council skill), run by the conductor at design-review step 7, never a workflow, so no launch boundary needs a contract. Built standard-delivery grows only by the brief field. ADR-0047 decision 1.

### D3: The shared brief gains only needs_user_fact, and the forms live in the agents

Taken and listed for veto; strong recommendation. Touches none of the five. The brief gains only `needs_user_fact` (Brief field), and the opinion and verdict forms live in the agent definitions (Opinion and verdict forms), with no council result schema. ADR-0047 decision 4.

### D4: One decision service, called from the design stages

Idea to Ready D12. Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. One service, called from the design stages (Design-stage consult) on the design decisions (PRD, Convening) makes eligible. The conductor convenes it and launches its members (Council skill); #718 adds the delivery caller. ADR-0047 decision 2.

### D5: One council per review round

Idea to Ready D13, rewritten. Taken and listed for veto; strong recommendation. Touches scope. Each attempt at a review round runs one consult, holding every eligible design decision of the attempt, within the bounds of (PRD, Convening). A resumed attempt cannot know a consult began: opinions live only in the conductor's turn, the guide stores no progress and the council adds no store (State and ownership). No consult count and no convening data exist; they moved to #718 (D22). ADR-0047 decision 7.

### D6: Council member named Overseer

Idea to Ready D14. Taken and listed for veto; strong recommendation. Touches none of the five. Synapse is the runner agent and keeps its name; the member is `overseer` and the judge `abathur`. ADR-0047 decision 12.

### D7: Separate ADR for the council

Idea to Ready D16. Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0046 records the process and ADR-0047 the council, so the council can be amended alone. ADR-0047.

### D9: Accepted-ADR amendments recorded in ADR-0047 only

Idea to Ready D21. Asked, answer Q2 A, narrowed by D14. Touches ADR amendments. ADR-0047's Status is the one list of this initiative's amendments of accepted ADRs, and of those it leaves unamended; it edits none of their files. #718 records its own. ADR-0047.

### D11: The overlord gains the two read-only agents

Idea to Ready D23. Asked, answer Q4 A, which allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Touches a trust boundary. The Agent allowlist and the hard-stop rail "Delegate only to" both gain them, the rail for the council consult only (Overlord allowlist), each holding only Read, Glob and Grep; the Write grant is unchanged. ADR-0047 decision 11.

### D13: Two Overseers on risk and fit, Abathur on a split only

Idea to Ready D26, rewritten. Asked after design re-review round 3 (Q1, A recommended); the maintainer's answer: "A on split only". Touches a trust boundary. The conductor launches two Overseers on the angles risk and fit, and Abathur only when they split (Council skill). It reads Promotion Gate clause 1 itself, with no gate-read agent (Outcome rule). ADR-0047 decisions 3 and 5.

### D14: Council settles unmarked weak or unanswered questions

Idea to Ready D30. Asked in Idea to Ready design review round 2, answers Q6 A, Q7 A and Q8 A, and in this design's review round 1, answer A. Touches scope. In the design stages the council weighs every design decision with no strong recommendation that (PRD, Convening) makes eligible, with the results of (PRD, Outcomes). Q6 A set the explicit `needs_user_fact` `false` mark (Brief field contract). The rule that an absent `needs_user_fact` is never sent comes from finding R2B1 of the Idea to Ready review and the maintainer's answer A in this design review round 1. Q7 A moved to #718 with the runner member (D22). Q8 A accepted that round's remediation plan. ADR-0047 decision 2.

### D17: Second model optional, set through council.sh models

Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. The second-model and member-model rules of (PRD, Council) are built by `HIVEMIND_COUNCIL_MODELS`, read by `council.sh models` (Council skill), with no second model required. ADR-0047 decision 8.

### D20: The existing suspect rule, with no code scan

Taken and listed for veto; strong recommendation. Touches a trust boundary. Opinions and verdicts are reports of hivemind's own read-only agents, so instruction-like text in one follows the existing Enforcement and Injection-Suspect rules, and no code scan runs (Trust boundaries). This closes R4B4 of the Idea to Ready review: the design stages add no classification of their own. ADR-0047 decision 10.

### D21: Every non-taken outcome is the same-turn ask

Asked after design re-review round 3 (Q3, A recommended); the maintainer's answer: "Yes" (A), superseding re-review round 2's answer. Touches scope. The council never stops the guide: every outcome Outcome rule does not take, and every failure but a suspect and a lost turn (Failure modes), is the design-decision rule's existing ask, in the same turn. No ADR: fails a real trade-off, because the existing ask is the only path that needs no stored progress.

### D22: What moved to #718

Asked after design re-review round 3 (Q2 and Q4, A recommended); the maintainer's answers: "Yes" (A) to each. Touches scope. #718 takes the runner member, with #627 answers Q3 A and Q7 A: the sixth runner-gate script, the runner kernel, the containment kinds, the seeded Edit rule and the synapse and security-policy edits. It also takes the convening data, levels and per-run cap; code scans; the council result schema and its size check; the gate-read agent; the `hivemind:council` workflow and the overlord hand-off clauses; Idea to Ready's D25; and decisions D8 (Idea to Ready D18) and D10 (Idea to Ready D22). This redesign counts as the split, and the review record resets. No ADR: fails hard to reverse, because nothing moved has been built.

## Verification strategy

#618 runs this repository's gate, `bash tools/validate.sh --changed`, at its validate state. The suites are this repository's; a consumer project needs none of them, and the council runs there with only the plugin installed.

- **Policy pins.** A new `tests/policy/safety-*.json` fixture, in the form of `tests/policy/safety-planner-no-write.json`, pins the Overseer and Abathur `tools:` lists to exactly Read, Glob and Grep, and the data-boundary rule in both agent files (Trust boundaries). A second new `tests/policy/safety-*.json` fixture pins the overlord rail's two council entries and their council-consult-only condition (Overlord allowlist). `tests/policy/safety-design-decision-rule.json` is updated to pin each clause #618 moves into the design-decision rule (Design-stage consult), the never-sent set included, in the rule's own words, and each consumer that names them (P3): step 4's council clause and step 7's citation in design-review SKILL.md, idea-to-ready's citation and the council skill. #618's diff leaves each moved bullet of (PRD, Convening) and (PRD, Outcomes) as a citation of that rule. `tests/policy/safety-ask-set.json` is edited to pin Tier A's design-stage council carve-out. The step 7 pins of `tests/policy/safety-design-review-rules.json` stay: the critical and high dispositions, the record-edit fix and the later-round rejection.
- **Shell test.** A new `tools/test_council.sh`, routed in `tools/validate.sh` as `tools/test_design_review.sh` is, proves `council.sh models`: unset, one entry, two valid entries, an entry outside the pattern and more than two entries, and its exit with no argument, an extra argument or an unknown one.
- **Workflow-script test.** #618 edits the constant `GUIDE_RUN_EXEMPTION` in `tests/workflow-scripts/overlord-contract.test.mjs` (`:92`, asserted at `:356-357`) to the shortened sentence, which ends "short-circuits the request-text read and needs no citation.", so the test still pins the Default post-PR watch paragraph after the overlord.md cut (Prose budget check).
- **Build.** The build's size limits and drift check prove (PRD, Size) with the brief field, and its prose budgets hold each built script with the field's 32 counted characters.
- **In use.** The confirming round checks each council take by step 4's council clause, the maintainer's veto listing shows what (PRD, Outcomes) requires, and the PRD's live smoke runs after #618 merges.

### Prose budget check

#618 measures each budgeted file it edits as CHECK 18 of `tools/policy_check.sh` measures it, bytes with CR stripped, and each built script against `MAX_BUILT_SCRIPT_LENGTH` and its prose budget. It fits by cutting per P25; a raise lands only with a user-approved entry in `tests/policy/prose-budget-raises.json`, and a raise the named cuts leave needed is asked of the maintainer at slicing, before the slice is labeled ready. Each new Markdown file, the council skill and the two agents, takes a new budget entry, which needs no raise. The tight files, measured under Prose budgets in Context and code truth, and the built scripts:

- `plugin/agents/overlord.md`, 45 free. Adds 37 bytes for the two allowlist entries, ", hivemind:overseer, hivemind:abathur", and about 73 for the two council entries of the rail "Delegate only to" with their council-consult-only condition (a measured draft), and cuts, in `## Review Remediation Posture` (Default post-PR watch), ", and returns to the guide, which re-derives its stage", a copy of the guide-run paragraph of `## Engine` (54 bytes), with the test edit Verification strategy names. It grows about 56 bytes, 11 over its budget, to about 30003, and asks a raise of about 11 at slicing.
- `plugin/governance/decision-autonomy.md`, 14 free. A measured draft of the whole council rule adds about 777 bytes: about 628 for the eligibility and outcome paragraph in Review Calls (the eligibility test, the never-sent asks, one consult per attempt at a round, the take conditions with the veto listing, the same-turn ask of every other outcome and the citation of the suspect rules) and 79 for the exclusion clause of the never-sent set, both the text of the two criteria that #618 moves (Design-stage consult), not a second statement of it, then 26 for the ask clause's exception of a decision the council takes and 44 for Tier A's carve-out at "a question with no recommendation". It cuts " (brenpike/hivemind#638 may change that only by its own ADR)" from that rule (60 bytes with its leading space), the history #618 ends. It grows about 717 bytes, to about 9602, and asks a raise of about 703 at slicing.
- `plugin/skills/idea-to-ready/SKILL.md`, 16 free. Adds nothing and cuts, in `## Guide runs`, the copy of the design-decision rule after its citation, ": a strong recommendation is taken and listed for veto; a weak or absent one, or an action irreversible now, is asked" (117 bytes). It asks no raise.
- `plugin/skills/design-review/SKILL.md`, 23 free. Step 4's council clause, ", or was a council take both Overseers agreed on or Abathur was strong on," after "had a strong recommendation", adds 74 bytes. Step 7's copied ask clause (99 bytes with its leading space) becomes the citation " Design decisions follow `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls)." (96 bytes), 3 fewer. Two cuts of copies of rules stated elsewhere pay for the rest: in step 9, "; a `missing` path is not stamped", a copy of the Stamps rule of `plugin/skills/design-review/references/record-format.md` (33 bytes), and in Required Inputs, ", as the record's Rounds section states" after `touches`, a copy of idea-to-ready's `review` step, which passes `touches` as the record states (39 bytes). It shrinks 1 byte, to 6935, and asks no raise.
- `plugin/skills/design-review/references/record-format.md`, 48 free. The council listing, appended to the `## Decisions taken, listed for veto` item, is a measured draft of 139 bytes: " A council take adds each Overseer's angle, model, pick, reasoning and paths, and on a split Abathur's pick, strength, reasoning and paths." No cut is named, so it grows to 8134, 91 over its budget, and asks a raise of 91 at slicing.
- The built scripts, measured under Built-script prose budgets in Context and code truth. The field's 32 counted characters leave standard-delivery.js 428 free, pr-feedback-remediation.js 139 and analysis-only.js 553, so none asks a raise.

## Seam order

One slice. Standard-delivery's length is measured from Context and code truth.

| Slice | Blocked by | standard-delivery length after it | Headings it implements |
|---|---|---|---|
| #618 Council skill and design-stage consult | none | 192812 (188 free): only the 42-character `needs_user_fact` field; pr-feedback-remediation 177918, analysis-only 63768 | Council skill; Overseer agent; Abathur agent; Brief field; Overlord allowlist; Design-stage consult; State and ownership; Brief field contract; Opinion and verdict forms; Outcome rule; Trust boundaries; D1: The council runs as a main-session skill; D3: The shared brief gains only needs_user_fact, and the forms live in the agents; D4: One decision service, called from the design stages; D5: One council per review round; D6: Council member named Overseer; D7: Separate ADR for the council; D9: Accepted-ADR amendments recorded in ADR-0047 only; D11: The overlord gains the two read-only agents; D13: Two Overseers on risk and fit, Abathur on a split only; D14: Council settles unmarked weak or unanswered questions; D17: Second model optional, set through council.sh models; D20: The existing suspect rule, with no code scan; D21: Every non-taken outcome is the same-turn ask; D22: What moved to #718; Verification strategy; Prose budget check |

## Open questions

None

## Amendments

None yet.

## As-built deltas

This section records where the delivered system differs from this design, as of trunk commit f0dd21a0 (plugin 14.11.0, #618 in PR #723); the design is not maintained afterward, and the truth lives in code, ADRs, the glossary and governance.

- **Design-stage consult.** Design-review step 4 (`plugin/skills/design-review/SKILL.md`) judges each decision listed for veto anew, by meaning. A council take passes when it was eligible under the rule step 7 cites and met that rule's take conditions, not because both Overseers agreed or Abathur was strong. The veto listing records no `needs_user_fact` or other eligibility value (`docs/adr/0047-abathur-council.md`, Amendment 2026-12-07).
- **Prose budget check.** `plugin/governance/decision-autonomy.md` was raised from 8899 to 9966, a user-approved raise in `tests/policy/prose-budget-raises.json`, not by about 703 to about 9602. `plugin/agents/overlord.md` (29992) and `plugin/skills/design-review/references/record-format.md` (8043) fit their budgets with no raise, not the estimated raises of about 11 and 91 (`tests/policy/prose-byte-budget.json`).
- **Overlord allowlist.** The Allowed agents list in `plugin/governance/definitions.md` also names `overseer` and `abathur`, for the council consult (`hivemind:council`) only. `tests/policy/safety-overlord-council-rail.json` pins that list as a consumer and set-checks the overlord's Agent allowlist to exactly eight members.
- **Verification strategy.** Besides `tests/policy/safety-council-agent-tools.json` and `tests/policy/safety-overlord-council-rail.json`, a third new fixture, `tests/policy/safety-council-skill.json`, pins the council skill's run-order clauses and the `needs_user_fact` schema field.
- **Council skill.** On a usage error, `council.sh` exits 2 and prints one stderr line, `council-error: usage`. A run of commas or spaces counts as one separator, and a non-empty setting that holds no entry prints `setting=invalid` (`plugin/skills/council/scripts/council.sh` header).
- **Brief field.** The `needs_user_fact` description in `plugin/references/decision-brief-schema.json` also states that only an explicit false lets a design decision go to the council, citing Review Calls.
