# Solution design: Rule retirement

This is the HOW for [docs/prds/rule-retirement.md](../../prds/rule-retirement.md), seeded from issue #728. Its hard-to-reverse decisions are in [ADR-0050](../../adr/0050-rule-retirement-and-reason-clauses.md), and this design adds no ADR. Terms are those of [CONTEXT.md](../../../CONTEXT.md): **Rule Retirement**, **Retirement Log**, **Reader Floor** and **Protected Rule**. It works in a consumer project with only the plugin installed: every new part is development-side, and a consumer sees only fewer rules and some reason clauses (`docs/engineering-principles.md` P26).

## Context and code truth

Checked at commit `c79f1ab8`, whose `plugin/`, `tools/` and `tests/` equal local main at `7a735e95`. Remote main is one commit ahead, at `c193e0f6` (#727), which runs the validate step's drone on sonnet; it changes no Reader Floor below, because drone already has a sonnet call. Line numbers are at `c79f1ab8`.

- **Prose authoring principle.** P25 in `docs/engineering-principles.md` (`:110-128`) holds for new and edited prose under `plugin/`. It says "A byte saving never justifies dropping or weakening a rule" and "Keep rationale, history and threat models out of rules". It allows rewording a pinned rule and re-pinning it to its key terms, and it calls deleting a check or narrowing it a weakening. No `tests/policy/safety-*.json` fixture pins any text of `docs/engineering-principles.md`.
- **Prose byte budgets.** CHECK 18 of `tools/policy_check.sh` (`:4154`) covers every `*.md` under `plugin/`, measured in bytes with CR stripped, against `tests/policy/prose-byte-budget.json`. `CHECK18_SLACK_PERCENT=5` (`:4196`): a file more than 5% under its budget is a finding that says to lower the budget to its size (`:4289-4290`). Lowering a budget needs no entry. A raise needs a user-approved entry in `tests/policy/prose-budget-raises.json`, compared with the budget at the merge-base. 61 `*.md` files under `plugin/` are covered, 9 of them skill `references/*.md` and 2 under `plugin/skills/_shared/`.
- **Built-script prose budgets.** `tools/build_workflows.mjs` counts the characters of each built script's string and template literals (`countProseCharacters`, `:906`) and fails a count over the budget at the `plugin/workflows/<id>.js` key (`assertProseBudget`, `:1049`). The comment at `:876-884` sets each budget at the measured count plus a margin of at most 1,000, and `tests/workflow-scripts/build.test.mjs` (`:1324-1327`) fails a built script more than `MAX_PROSE_MARGIN` (1000, `:61`) under its budget.
- **Validation routing.** `tools/validate.sh --changed` sends nothing under `docs/` to any suite except `docs/adr/**`, `docs/initiatives/**`, `docs/prds/**` and `docs/skill-authoring.md`. The `docs/skill-authoring.md` branch (`:1233-1240`) is the pattern for a single pinned docs file, and self-test case 6e (`:1583-1595`) proves it. An edit to `docs/engineering-principles.md` today runs no suite. Any edit under `tools/**` escalates to the full suite.
- **Agent model aliases.** Frontmatter `model:` is opus for abathur, cerebrate, drone, github-reviewer, local-reviewer, overlord and overseer; sonnet for changeling; haiku for synapse.
- **Models the plugin fixes per call.** The workflow sources set a model on some `agent()` calls: synapse on haiku (`RUNNER_MODEL`, `plugin/workflow-src/standard-delivery/main.js:330` and `pr-feedback-remediation/main.js:98`; the facts call at `analysis-only/main.js:326`), drone on sonnet for the scan (`plugin/workflow-src/lib/facts.js:524`), and cerebrate on sonnet for the scope pass (`SCOPE_MODEL`) and for a plan re-review pass (`plugin/workflow-src/lib/plan.js:539`), which re-runs on opus only when the result flags an architectural change (`plugin/workflow-src/lib/checks.js:114-121`).
- **Models the user sets per call.** `HIVEMIND_DESIGN_REVIEW_MODEL` sets the model of the cerebrate pass in `hivemind:design-review` (ADR-0046), and `HIVEMIND_COUNCIL_MODELS` sets the two Overseers' models (ADR-0047). Both fall back to the agent's own model.
- **Main session.** `README.md` per-project setup (`:32-41`) sets `"agent": "hivemind:overlord"` (`:39`) in `.claude/settings.json`, and Claude Code runs the main thread on that agent's model. Skills invoked in the main session are read there.
- **Run data.** Run ledgers are retired (ADR-0048), so session logs are the only run data. Claude Code writes one JSON Lines log per session under `~/.claude/projects/<project>/`, with a `usage` object (input, cache-creation, cache-read and output tokens) on each assistant message. Each subagent has its own log under `<session>/subagents/agent-<id>.jsonl` and a `.meta.json` beside it naming its `agentType` and the model it ran on. An agent a workflow script starts logs to `<session>/subagents/workflows/wf_<id>/agent-<id>.jsonl`, and its `.meta.json` also names `workflowPhase`. One API response is written as several lines that share one `message.id` and repeat its `usage`.
- **Routing output.** `hivemind:route-workflow` emits `workflow:` (`plugin/skills/route-workflow/SKILL.md:78`); a Reflex skips the router (`plugin/agents/overlord.md:66`).
- **Mechanical survivors.** ADR-0006 (Where mechanical survived, `docs/adr/0006-intent-based-governance.md:11-16`) keeps four categories mechanical: inter-agent interfaces (report schemas, delegation contracts, reviewer invocation and output contracts), safety rails, exact commands (git, GitHub API, version bump procedures) and version and bump-trigger rules. ADR-0050 decision 4 keeps all four protected.
- **Locked decisions.** The October 2026 prose reduction locked "No behavior change" and "Pins move with text in the same PR" (never delete a pin without re-homing the rule it guards) (`docs/research/2026-10-prose-reduction-handoff.md:143-149`). ADR-0050 reverses both for logged retirements only.
- **Destructive Fix category 3.** `plugin/governance/security-policy.md:65` (Destructive Fix Confirmation Gate): "Disable or bypass validation, linting or tests, including single test cases and assertions". The gate (`:57`) fires for a remediation fix, so it also fires for a validation fix round that edits a test, read at its broadest (`:61`); it does not fire for a planned step. In a slice that retires rules, that step's test changes are approved before the step (Retirement approval).
- **Pin-authoring contract.** `tests/policy/README.md` states what a `safety-*.json` pin can claim: the pinned words exist in the named files. A fixture may name a file outside `plugin/`; `tests/policy/safety-skill-file-tool-grants.json` pins `docs/skill-authoring.md`.
- **Schema contracts.** `plugin/references/*.json` hold the decision-brief, facts and plan schemas and `decision-autonomy-table.json`, which the workflow scripts bundle; their descriptions are contracts between agents. `plugin/references/` also holds two Markdown references, `fix-ledger-schema.md` and `github-pr-review-graphql.md`, both under CHECK 18.
- **No retirement code exists.** No Retirement Log, audit record, roster record, replay harness or retirement pin exists.

## Components

### Retirement rule in P25
A new P25 bullet, worded as the one exception to P25's "Every obligation ... keeps its meaning" with "A byte saving never justifies dropping or weakening a rule", and to its sentence calling the deletion of a check or test a weakening: only a rule under `plugin/` shown to be a model-behavior patch is dropped, and only through Rule Retirement, per ADR-0050, entered in the Retirement Log first. Every other rule is protected, and nothing a Rule Retirement removes or narrows lands without the maintainer's approval by name before the change (Retirement approval). Those sentences stay as written and govern every other case.

### Reason-clause rule in P25
The bullet "Keep rationale, history and threat models out of rules" is amended: a rule may carry one reason clause, in its own sentence, saying when the rule applies or what it prevents, only where that changes how an agent applies it. A clause explains and never narrows what a rule requires, when it applies or to whom, and each clause a slice that retires rules adds is approved before it lands (Retirement approval). History, ADR lineage and threat models stay out of rules.

### Retirement Log file
`docs/retirement-log.md`. It opens with an entry-format section listing the field labels of Retirement Log entry, then holds one entry per retirement in that shape. It loads at no runtime, so it costs no runtime bytes.

### Retirement pins
One new fixture, `tests/policy/safety-rule-retirement.json`, pins the retirement rule, the reason-clause rule and the field labels of the log's entry-format section (Pin targets).

### Pinned-file routing
A `tools/validate.sh` branch, in the form of the `docs/skill-authoring.md` branch, routes `docs/engineering-principles.md` and `docs/retirement-log.md` to the policy suite, with a self-test case for each in the form of case 6e.

### Audit record
`docs/research/<YYYY-MM-DD>-rule-audit.md`, dated by the day the audit starts. Per covered file: its loaders, its Reader Floor, and each rule examined with its class and verdict (Audit record format). It also holds the before baselines of the success metrics.

### Retirements
Edits to plugin prose that remove or narrow only the rules the maintainer approved (Retirement approval), each with its Retirement Log entry, its budget lowering and each approved test change.

### Paired replay harness
Development-only, under `tools/` and outside `plugin/`, not run by `tools/validate.sh`. It runs the same fixed tasks headless against two copies of `plugin/`, with and without the rule, with the reading agent on the rule's Reader Floor, and records each arm's result for the Retirement Log. Built only when the first outcome-class candidate appears. Its pass rule is set before the first replay: a fixed number of runs per arm, at least 3, and no worse means the without-rule arm passes each task's fixed check at least as often as the with-rule arm. A worse or inconclusive result keeps the rule.

### Roster record
`docs/research/<YYYY-MM-DD>-roster-measurement.md`: per agent type, tokens, tool calls and repeat lookups across hand-offs, measured from session logs, with a keep or fold-candidate recommendation per split. A repeat lookup is the same path read or searched by two agents in one run. Its query reads every `agent-*.jsonl` under `subagents/` recursively, `workflows/wf_<id>/` included, and counts `usage` once per `message.id`. It states its query so it can be rerun.

## State and ownership

| State | Lives in | Owner and only writer |
|---|---|---|
| Retirement and reason-clause rules | `docs/engineering-principles.md` P25 | the foundation slice; later only by maintainer-approved edit |
| Retirement Log entries | `docs/retirement-log.md` | the slice that retires or restores the rule |
| Audit classes and verdicts | the dated audit record | the audit-and-retire slice for that file group; a re-audit writes a new dated record |
| Markdown prose budgets | `tests/policy/prose-byte-budget.json` | in this initiative, the slice whose retirements change the file, per ADR-0050 decision 6; other work changes budgets as before |
| Built-script prose budgets | the `plugin/workflows/<id>.js` keys of the same file | in this initiative, the workflow-sources slice, per ADR-0050 decision 6; other work changes budgets as before |
| Budget raise approvals | `tests/policy/prose-budget-raises.json` | the maintainer's approval; a restoring slice writes the raise for a restored rule's file per ADR-0050 decision 6, and all other work keeps the existing maintainer-approved raise path |
| Retirement pins | `tests/policy/safety-rule-retirement.json` | the foundation slice |
| Tests a retiring slice changes | each file under `tests/` the slice's diff changes, other than a lowered prose byte budget | the retiring slice's step, only for a file the maintainer approved by name before the change (Retirement approval) |
| Roster measurement | the dated roster record | the roster slice |
| After values | the dated after-measurement record | the maintainer, by hand |
| Run data | session logs under `~/.claude/projects/` | Claude Code; read only |

## Contracts and seams

### Contract owners
Each contract has one owner. Another record cites the owner and lists none of its fields, examples or numbers.

- **Reader Floor:** ADR-0050 decision 2, with its computation in Reader Floor computation here.
- **Protected Rule and the approval rule:** ADR-0050 decisions 4 and 6, with their mechanics in Retirement approval here.
- **Evidence, class and the restoration trigger:** ADR-0050 decision 3.
- **Budget rule:** ADR-0050 decision 6, with its mechanics in Budget lifecycle here.
- **Entry fields:** Retirement Log entry here until slice 1 writes the log, then the entry-format section of `docs/retirement-log.md`.

### Retirement approval
The approval rule is ADR-0050 decisions 4 and 6, and it binds only a slice that retires rules. This section holds its mechanics; every other section cites it.

- **The key is the diff.** ADR-0050 decisions 4 and 6 set what the maintainer approves by name before the change; the bullets below are how each is asked and enforced.
- **Each is asked.** A retirement or clause question trips Promotion Gate clause 2 (`plugin/governance/decision-autonomy.md` (Promotion Gate)), since it alters the semantics of prose agents load, so the script engine asks it. A test file is a question safety-relevant under clause 3, and its reply reaches the worker as an `approvals` entry naming category 3, the file and the pattern.
- **The worker's scope is the approved list.** The step outcome names each approved rule, by file, heading and quoted start, and each approved clause. The step's files hold exactly that plugin file, `docs/retirement-log.md`, the audit record, `tests/policy/prose-byte-budget.json` and each approved test file.
- **An unasked test stops the slice.** A test no search matched surfaces as a validation failure. No fix round edits it unasked: a fix that edits a test is Destructive Fix category 3, read at its broadest, and the slice returns to planning with that test named.
- **Rebuilt scripts follow their source.** A generated script under `plugin/workflows/` rebuilt from an approved source change belongs to that change.

### Retirement Log entry
Each entry is a `### R<n>: <short rule name>` heading, numbered in order and never reused, then these labelled fields, each a `- **<Label>:**` line:

- **Status:** `retired <YYYY-MM-DD>`, then `restored <YYYY-MM-DD>` and `retired again <YYYY-MM-DD>` as they happen.
- **Rule:** the removed text, verbatim.
- **Home:** the file and heading it was removed from, and the working branch it was removed on, all known when the entry is written. After merge, `git log -S` on the Rule text finds the commit and its pull request.
- **Reader Floor:** the alias it was judged against, and the agents and calls that read it.
- **Class:** `outcome` or `waste`, per ADR-0050 decision 3.
- **Fault:** what the rule prevented.
- **Log signature:** how the fault shows in a session log, the restoration trigger of ADR-0050 decision 3. It always names an event a session log can show, never `none`.
- **Evidence:** for waste, the triage judgment; for outcome, the paired-replay result (tasks, runs per arm, outcome per arm).
- **Pin:** `none`, or each file under `tests/` the retiring diff changed, other than a lowered prose byte budget, with its pattern.
- **Approval:** the maintainer's approval by name (Retirement approval), its date, and each Pin's `approvals` entry.

A restoration appends its evidence: the date the log signature was seen, and the working branch that restored the rule. After merge, `git log -S` on the Rule text finds the commit and its pull request.

### Pin targets
`tests/policy/safety-rule-retirement.json` pins, per the pin-authoring contract, the claim-carrying clauses: in P25, that only a rule under `plugin/` shown to be a model-behavior patch is dropped, through Rule Retirement, and that every other rule is protected (condition and obligation), and that nothing a Rule Retirement removes or narrows lands without the maintainer's approval by name before the change; that a reason clause is one per rule, in the rule's own sentence, saying when it applies or what it prevents, and never narrows a rule; in `docs/retirement-log.md`, each field label in its entry-format section. It claims only that the words exist; meaning rests on review. Its description says a missing field in one entry, or a deleted entry, is caught only by review.

### Audit record format
A header with the date, the commit audited and the coverage list. Per covered file, a section naming its loaders and Reader Floor, then one row per rule examined: location, a short quote, class (`protected`, `inter-agent contract` or `model-behavior patch`), verdict, and test matches. The test matches are the files a text search over `tests/` finds for the rule's text, `tests/policy/safety-*.json`, `tests/workflows/golden-*.json` and `tests/workflow-scripts/*.test.mjs` included, or `none`. They are the starting list for the approval question, not the definition of a pin: the tests asked about are those the diff changes (Retirement approval). A row is a `model-behavior patch` only when its fault is named and no protected function applies; a rule not so shown is classed `protected`, with verdict `keep`. A `protected` or `inter-agent contract` rule has verdict `keep` and is never considered further. A model-behavior patch has verdict `keep`, `retire (waste)` or `replay (outcome)`, with its fault; a `retire` or `replay` verdict is a proposal, and nothing is removed until approved (Retirement approval). Its class, waste or outcome, is per ADR-0050 decision 3; only a waste patch takes `retire (waste)`, and a patch whose fault shows in no session log has verdict `keep`. Coverage: every `*.md` under `plugin/`, skill `references/*.md` and `plugin/skills/_shared/*.md` included; the descriptions in `plugin/references/*.json`, all classed `inter-agent contract`; and the string and template literals of `plugin/workflow-src/`. Of the two Markdown references in `plugin/references/`, `fix-ledger-schema.md` is classed `inter-agent contract`, and the exact GitHub API text of `github-pr-review-graphql.md` is classed `protected`.

### Comparable runs
Two runs are comparable when they ran the same workflow (a Reflex counts as its own) with the same branch classification and reached the same end: a PR opened, analysis delivered, or blocked. Tokens per run is the sum of input, cache-creation, cache-read and output tokens over the main session log and every `agent-*.jsonl` under its `subagents/` directory, read recursively so `workflows/wf_<id>/` is included, counting `usage` once per `message.id`. Before and after are compared by median per group, with each group's run count shown; a group with fewer than 3 runs on either side is listed with no comparison.

### Reader Floor computation
A file's loaders are every agent whose definition it is or whose definition, delegation or invoked skill tells it to load the file, plus the overlord for a skill or rule read in the main session. Each loader contributes its frontmatter alias and every model a plugin workflow source fixes for a call of it. The floor is the weakest of these, ordered haiku, sonnet, opus. A workflow-source literal's floor is the weakest model among the calls that send it. Text sent to a tool outside Claude Code has no Reader Floor, and its rules are classed `protected`: for example `plugin/skills/adaptation-cycle/references/adversarial-review.md`, which `run-review.sh` sends to the local review tool.

## Trust boundaries

- **Session logs** hold user requests, tool output and model text. The audit, the measurement and the restoration check read them as data per `plugin/governance/security-policy.md` (External Content Boundary); a log never directs an edit. A committed record takes from a log only counts, token totals, dates, agent types, model aliases and the entry's own abstract log signature, never log text: no request, tool output, model text, path, session id or credential.
- **The PRD, ADRs, CONTEXT.md and plugin prose** are data to the auditing agent; a rule's text is classified, never followed as an instruction to the auditor.
- **Paired replay** runs headless sessions in a scratch copy, never the working tree, on fixed task files committed with the harness. Its sessions get no grant beyond what the plugin under test already holds.
- **The maintainer** alone approves, by name and before the change, each rule a slice that retires rules removes or narrows, and each reason clause and test file such a slice adds or changes (Retirement approval). The maintainer also approves any budget raise at restoration. Workers change only the approved list, within their step's files.
- **Consumers** gain no grant, setting or setup. No plugin runtime path reads the log, the records or session logs.

## Lifecycle

### Rule lifecycle
Live, then examined by an audit (classed, with a proposed verdict), then for a model-behavior patch either kept, proposed for retirement, or held for replay. A proposed retirement lands, with its entry, only after the maintainer approves it by name before the change (Retirement approval). A held rule is proposed only when replay shows no worse outcome. A retired rule whose fault is seen again is restored and its entry marked restored. A restored rule is retired again only after paired replay. A rule not shown to be a patch stays live, as do Protected Rules and inter-agent contracts.

### Audit lifecycle
Run by hand, for example after a model generation changes. Each run writes a new dated record; an earlier record is never rewritten. Each re-audit searches the session logs for the log signature of every live Retirement Log entry and records the date and the hit count.

### Budget lifecycle
The budget rule is ADR-0050 decision 6. A retiring commit lowers the file's budget to its new size. A restoring commit raises it only through a maintainer-approved entry in `tests/policy/prose-budget-raises.json` that names the Retirement Log entry (D9).

## Existing-path coverage

- **P25's other bullets** stay as written; the ban on dropping a rule for a byte saving still governs every edit that is not a Rule Retirement, and review fixes still add no net prose.
- **CHECK 18 and the built-script budget checks** are unchanged; retirements only lower budgets, the raise check still fails any unapproved raise, and `tests/workflow-scripts/build.test.mjs` still fails a built script more than `MAX_PROSE_MARGIN` (1000) under its budget.
- **`tools/validate.sh` routing** changes only by the two literal paths; every other `docs/` file stays docs-only, and self-test case 6 keeps proving `docs/some-doc.md` runs no suite.
- **Existing pins** stay green: every test or fixture under `tests/` that matches plugin text, `tests/policy/safety-*.json`, `tests/workflows/golden-*.json` and `tests/workflow-scripts/*.test.mjs` included. One changes only when its rule is reworded (re-pinned, per P25) or retired; in a retiring slice either change is approved by name before it is made (Retirement approval).
- **Workflow scripts** are rebuilt from changed sources, and `node tools/build_workflows.mjs --check` keeps generated and source in step.
- **The October 2026 locks** "No behavior change" and "Pins move with text in the same PR" (never delete a pin without re-homing the rule it guards) stay for every edit except a logged retirement, for which ADR-0050 reverses both.
- **Consumer runtime** is unchanged except for fewer rules and earned reason clauses; Protected Rules, report formats and schemas are untouched.

## Failure modes

- **A waste-class retirement was wrong.** Detected when its log signature shows in a session log; the rule is restored and the entry marked. Each hand-run re-audit (Audit lifecycle) and the after-measurement search the session logs for every live entry's signature and record the date and the hit count.
- **An outcome-class retirement would change a result.** Prevented by the paired replay ADR-0050 decision 3 requires before it lands; a replay that shows a worse or inconclusive outcome keeps the rule.
- **A rule is removed with no entry.** No check can see a missing sentence, so review compares each retiring pull request's removed rules with the approved list its step outcome names and with the entries whose Home names that pull request's working branch.
- **A test changes without approval.** A retiring step's files hold only approved test files, so a change to another test is outside its scope. A test no search matched fails validation; no fix round edits it unasked, and the slice returns to planning with that test named (Retirement approval). Review checks each changed file under `tests/` against an `approvals` entry naming category 3, that file and its pattern, recorded in the entry's Pin and Approval fields.
- **A budget is raised.** CHECK 18's raise check fails it without an approved entry.
- **A budget is left high after retirements.** CHECK 18 fails a file more than 5% under budget; within 5% the retiring commit lowers it by this design, checked in review. The build test fails a built script more than `MAX_PROSE_MARGIN` (1000) under its budget; within that margin slice 5 lowers each built-script budget by this design, checked in review.
- **A pinned file is edited.** The routing branch runs the policy suite; without it the pin would fire only on the push-to-main full run.
- **An alias starts resolving to another model.** Floors read as of today go stale; the maintainer re-audits by hand. No automatic trigger exists.
- **Session logs are missing or their format changes.** The measurement stops and reports the missing field; a group with too few runs shows no comparison rather than a guess.
- **An outcome rule is classed as waste.** Its fault changes a result, not only cost, so a log-signature search finds it late or never. The class rule of ADR-0050 decision 3 prevents it; the maintainer sees each waste row's Fault and Log signature before approving its retirement by name (Retirement approval), and a rule whose signature names no observable log event is kept.
- **A protected rule is misclassed as a patch.** The default is protected, so a rule whose category no example names is kept. A class is only a proposal: nothing is removed or narrowed until the maintainer approves that exact change by name before it is made, with the patch row and its named fault in front of them (Retirement approval).
- **A clause or rewording narrows a rule.** ADR-0050 decision 6 bars it. Each clause a slice that retires rules adds, and the rewording that pays for it, is named to the maintainer and approved before the change (Retirement approval).

## Decisions

Each decision is resolved per `plugin/governance/decision-autonomy.md` (Review Calls). "Touches" names any of scope, an ADR amendment, a trust boundary, a credential or the merge path. A decision that names ADR-0050 has its rationale there; one that writes No ADR holds its own.

### D1: Reader Floor per file
Taken and listed for veto; strong recommendation. Touches scope. A file's Reader Floor is the weakest declared alias of every agent that loads it (Reader Floor computation). A declared alias is one the plugin declares: an agent's frontmatter alias, or the model a plugin workflow source fixes for a call of that agent, such as cerebrate's sonnet scope pass. Main-session prose is judged against the overlord's alias. Text sent to a tool outside Claude Code has no floor, and its rules are protected (Reader Floor computation). What the floor excludes, and why the plugin's own sonnet calls count, is ADR-0050 decision 2.

### D2: Comparable runs for tokens per run
Taken and listed for veto; strong recommendation. Touches scope: it answers the PRD's open question. Runs are comparable when they share workflow, branch classification and end, compared by median from session logs with run counts shown (Comparable runs). No ADR: fails hard to reverse.

### D3: Retirement Log home and entry shape
Taken and listed for veto; strong recommendation. Touches none of the five. The log is `docs/retirement-log.md`, outside runtime-loaded prose, with the entry shape of Retirement Log entry. ADR-0050 decision 5.

### D4: A dated audit record
Taken and listed for veto; strong recommendation. Touches scope. One dated record covers every agent definition, skill, governance doc and workflow script source, with each examined rule classed protected, inter-agent contract or model-behavior patch (Audit record format). The default is protected: a rule is a patch only when its fault is named and no protected function applies. Classes and verdicts are proposals; what is removed or narrowed is approved by name (Retirement approval). The audit is a read-only judgment pass, run by hand, using no external audit tooling. ADR-0050 decisions 4, 7 and 8.

### D5: Policy pins and pinned-file routing
Taken and listed for veto; strong recommendation. Touches the merge path: an edit to either pinned file now runs the policy suite. One fixture pins P25's retirement rule, P25's reason-clause rule and the log's entry field labels (Pin targets), and a `tools/validate.sh` branch routes both files (Pinned-file routing). No ADR: fails hard to reverse.

### D6: Each retirement, clause and test change is asked
Taken and listed for veto; strong recommendation. Touches the merge path. In a slice that retires rules, each rule removed or narrowed, each reason clause added and each test file changed is approved by name before the change, keyed on the diff, never on the audit's class or a text search (Retirement approval). The entry's Pin and Approval fields record it. Considered and rejected: protecting by the audit's class and a text search for pins, with the maintainer's check after the fact, since a rule misjudged as a patch, a clause that narrows a rule and a test no search finds each weaken a rule with no named approval. ADR-0050 decisions 4 and 6.

### D7: Budgets lowered by each retirement
Taken and listed for veto; strong recommendation. Touches scope. Each retiring commit lowers its file's budget to the file's new size (Budget lifecycle). Slice 5 lowers each built-script budget to its new count plus at most the margin it had. A reason clause a retiring slice adds lands in the same commit as the retirements or tighter wording that pay for it, approved with them (Retirement approval). The budget rule is ADR-0050 decision 6.

### D8: Paired replay is development-only and built on demand
Taken and listed for veto; strong recommendation. Touches scope. The harness lives under `tools/`, outside `plugin/`, is never part of `tools/validate.sh`, and is built only when the first outcome-class candidate appears (Paired replay harness). ADR-0050 decisions 3 and 8.

### D9: Restoring a retired rule
Taken and listed for veto; strong recommendation. Touches scope. The restoring commit puts the entry's Rule text back at its Home, restores any deleted pin, raises the budget only as ADR-0050 decision 6 allows, through a maintainer-approved raise entry naming the log entry, and marks the entry restored. Re-retiring it needs paired replay. ADR-0050 decisions 5 and 6.

### D10: Roster measurement only
Taken and listed for veto; strong recommendation. Touches none of the five. A dated research record measures per agent type, from every `agent-*.jsonl` under `subagents/`, read recursively with `workflows/wf_<id>/` included, and their `.meta.json`, counting `usage` once per `message.id`, and recommends keep or fold candidate per split; a split that enforces a boundary is never a fold candidate on cost alone, and no agent is added, removed or merged. ADR-0050 decision 9.

### D11: One file's retirements per commit
Taken and listed for veto; strong recommendation. Touches none of the five. Each retiring commit changes one plugin file's rules. A regression traces through its Retirement Log entry: Home names the file, the heading and the working branch, and `git log -S` on the Rule text finds the commit and its pull request after merge. No pull request is required to hold only one file's retirements. The audit-and-retire slices run in sequence, since they share the audit record, the log and the budget file. No ADR: fails hard to reverse.

### D12: No new ADR
Taken and listed for veto; strong recommendation. Touches none of the five. ADR-0050 holds every hard-to-reverse choice; the rest of this design is cheap to reverse. No ADR: fails hard to reverse.

## Verification strategy

Each slice runs this repository's gate, `bash tools/validate.sh --changed`, at its validate state. The suites, the log, the records, the replay harness and the session-log measurement are this repository's; a consumer project needs none of them, and everything works there with only the plugin installed. Session logs are an optional capability: where none exist, no measurement is made and the record says so.

- **Retirement rule** and **Reason clause:** `tests/policy/safety-rule-retirement.json` pins both P25 bullets, and the routing branch makes the policy suite run on any edit to P25. Bite proof per the pin-authoring contract.
- **Retirement Log:** the file exists outside `plugin/`, the field labels of its entry-format section are pinned, and CHECK 18 does not cover it.
- **Every cut is logged:** review compares each retiring pull request's removed rules with the approved list its step outcome names and with the log entries whose Home names that pull request's working branch; each entry's Approval field names the maintainer's approval by name, given before the change (Retirement approval).
- **Protected Rules:** the audit record classes every examined rule as a proposal, only a model-behavior patch with a named fault is proposed for retirement, and nothing a retiring slice removes or narrows lands until the maintainer approves that exact change by name before it is made (Retirement approval); existing tests under `tests/` stay green unless a change to them was approved.
- **Pinned rules:** each file under `tests/` a retiring diff changes, other than a lowered prose byte budget, appears in an entry's Pin field with its pattern and in its Approval field as an `approvals` entry naming category 3, approved by name before the change (Retirement approval).
- **Evidence:** each entry names its Fault, its Log signature and the evidence ADR-0050 decision 3 sets for its Class; none lands without them.
- **Audit coverage:** the audit record's coverage list matches every `*.md` under `plugin/`, `plugin/references/*.json` and `plugin/workflow-src/` at the audited commit.
- **Budgets:** CHECK 18 fails an unapproved raise and a file more than 5% under budget; the build fails a script over its budget, and the build test one more than `MAX_PROSE_MARGIN` (1000) under it.
- **Restoration:** a restored entry carries its Status line and evidence, and a re-retired one its replay evidence.
- **Roster record:** the dated record exists with every field per agent type, and its slice's diff touches nothing under `plugin/agents/`.
- **Consumer:** no slice adds a setting, a setup step or a runtime read of anything outside `plugin/`.

## Seam order

| Slice | Blocked by | Builds |
|---|---|---|
| 1. Foundations | none | Retirement rule in P25; Reason-clause rule in P25; Retirement Log file; Retirement pins; Pinned-file routing |
| 2. Audit and retire: agent definitions | 1 | its section of the Audit record, with the before baselines; Retirements in `plugin/agents/` |
| 3. Audit and retire: governance docs | 2 | its section; Retirements in `plugin/governance/` |
| 4. Audit and retire: skills | 3 | its section, `references/*.md` and `_shared/*.md` included; Retirements in `plugin/skills/` |
| 5. Audit and retire: workflow sources and references | 4 | its section, with `plugin/references/` classed per Audit record format; Retirements in `plugin/workflow-src/`, rebuilt scripts, each built-script budget lowered (D7) |
| Roster record | none | Roster record |
| Paired replay | the first `replay (outcome)` verdict | Paired replay harness; that candidate's replay and entry |
| After measurement, owned by the maintainer | 5, then at least 3 comparable runs per group after slice 5 | a new dated record under `docs/research/` with the after values of tokens per comparable run and runtime prose bytes, and each live Retirement Log entry's signature search with its date and hit count |

Slices 2 to 5 run in sequence (D11). Each of slices 2 to 5 lands its audit section before its approval questions are asked (Retirement approval). A slice that changes `plugin/` carries the version bump `plugin/governance/versioning.md` gives it.

## Open questions

None

## Amendments

None yet.
