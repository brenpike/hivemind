# Rule retirement and reason clauses

**Status:** accepted, 2026-12-09.

## Context

Plugin prose could hold or grow but had no way to shrink by dropping a rule. Many rules were written to correct earlier models; the models reading them today may need them no longer, yet each costs context every run and can be applied rigidly where it no longer fits.

[docs/engineering-principles.md](../engineering-principles.md) P25 says a byte saving never justifies dropping or weakening a rule, and keeps rationale, history and threat models out of rules. The October 2026 prose reduction ([docs/research/2026-10-prose-reduction-handoff.md](../research/2026-10-prose-reduction-handoff.md), Locked decisions) locked "No behavior change", so it cut restatement and history but no rule.

Agents never read ADRs at runtime, so a rule stripped of its reason reaches an agent with no hint of when it applies.

An analysis on 2026-12-09 of https://claude.dev/blog/unhobbling-agent-harnesses/ found these gaps and that the fixed specialist roster's hand-off cost had never been measured. [ADR-0006](0006-intent-based-governance.md) already moved governance toward intent and kept mechanical only inter-agent interfaces, safety rails, exact commands and version and bump rules; this continues it and keeps them.

Today:
- No eval suite exists. Run ledgers are retired ([ADR-0048](0048-retire-json-state-machine.md)), so session logs are the only run data.
- Agents name model aliases, not versions (opus, sonnet, haiku), and several agents on different models read the same governance docs.

## Decision

1. **Rule Retirement is the only way to drop a rule under `plugin/`.** P25 gains that rule; its ban on dropping a rule for a byte saving stays for every other case.
2. **Reader Floor.** A rule is judged against the weakest model the plugin declares for the rule's readers, as the aliases resolve today. A model the user sets per call or per setting (`HIVEMIND_COUNCIL_MODELS`, `HIVEMIND_DESIGN_REVIEW_MODEL`) is not covered. Consumers whose aliases resolve to older models are not supported for this purpose.
3. **Evidence is tiered by what a wrong retirement costs, and is what is put to the maintainer, never the approval.** Every retirement, of either class, names the fault the rule prevented and the signature that fault would show in a session log; that signature is the trigger for restoring the rule, and a rule whose fault no session log shows is kept. A rule's class is outcome by default, and waste only when the fault's whole effect is extra tokens, time or steps. Waste: a triage judgment. Outcome: paired replay first, the same fixed tasks with and without the rule on the rule's Reader Floor.
4. **Protected Rules are decided by what a rule does, not by whether a test pins it, and the set fails closed.** Only a model-behavior patch is retirable: a rule that only steers how a model reasons, sequences, judges or phrases, where the audit can name the fault it prevented. Every other rule is a Protected Rule, and a rule the audit cannot show to be a patch is protected. Protected functions include, as examples that need no closed list: a safety rail, a security or trust boundary, an always-ask decision, commit authority, an exact command (git, GitHub API, version bump), a version or bump-trigger rule, text a script parses, and a report, schema, delegation, invocation or output contract between agents. These are ADR-0006's Where mechanical survived. A function missing from the list protects nothing less. In a slice that retires rules, no rule under `plugin/` is removed or narrowed, in whole or in part, and no file under `tests/` is changed, other than lowering a prose byte budget, unless the maintainer approved that exact change by name before it was made. Classification decides what the audit proposes, never what needs approval. The tests asked about are those the diff changes, not those a text search matches; a changed test is Destructive Fix category 3.
5. **The Retirement Log is one durable record under `docs/`, outside runtime-loaded prose.** It holds one entry per retirement, in the shape of the solution design's Retirement Log entry. A retired rule is restored when its entry's log signature is seen again, and the entry is marked; a restored rule is retired again only after paired replay.
6. **Reason clauses are earned and self-funded.** P25 allows one clause per rule, in the rule's own sentence, saying when the rule applies or what it prevents, only where that changes how an agent applies it. History, ADR lineage and threat models stay out of rules. A clause explains and never narrows what a rule requires, when it applies or to whom; a reason clause or a rewording that narrows a rule is a Rule Retirement in part, allowed only for a model-behavior patch and never for a Protected Rule. Each reason clause a slice that retires rules adds is named to the maintainer and approved before it lands, since whether it narrows is not its author's call. A file's retirements and tighter wording lower its budget and pay for its clauses. No retiring or restoring slice leaves a prose byte budget above its value at the initiative's start. For those slices a restoration is the only raise, back to at most the budget's value before that retirement, through the existing approved raise entry, and a reason clause has none. The existing maintainer-approved raise path stays for all other work.
7. **Re-audit is run by hand**, for example after a model generation changes. Nothing triggers it automatically.
8. **The audit is a read-only judgment pass and depends on no external audit tooling.** Paired replay is development-only, outside `plugin/`, and is built when the first outcome-class candidate appears.
9. **The specialist roster is measured, not changed.** Per agent type: tokens, tool calls and repeat lookups across hand-offs, recorded with a keep or fold-candidate recommendation per split. A split that enforces a boundary is never a fold candidate on cost alone. Any roster change is a separate initiative.

## Considered options

- **Judge every rule against opus.** Rejected: sonnet-run steps could regress silently.
- **Judge every rule against the weakest alias anywhere.** Rejected: it retires almost nothing.
- **Observational before/after from session logs only.** Rejected: slow, small sample, and a changing task mix rarely pins a result on one rule.
- **Paired replay for every retirement.** Rejected: most candidates are efficiency rules where a wrong cut is cheap and visible, so a harness for all is cost without benefit (P23, P27).
- **Retire an outcome rule on paired replay alone when no session log shows its fault.** Rejected: a wrong retirement then has no restoration trigger, so its fault returns unseen.
- **A test pin protects a rule.** Rejected: pins also cover efficiency rules, so the first candidates would be excluded.
- **Nothing protected up front.** Rejected: it puts safety rails on the table.
- **Protect a closed list of functions and retire the rest.** Rejected: it fails open on any mechanical category the list omits.
- **Protect by the audit's class and let the maintainer veto after the fact.** Rejected: a rule misjudged as a patch, a clause that narrows a rule and a test no text search finds each weaken a rule with no named approval.
- **An automated check that compares a retiring diff with the approvals.** Rejected: review checks that every rule removed or narrowed, every reason clause and every changed test in a retiring pull request was approved by name first, and that each retired rule has its Retirement Log entry. No check can tell when a reworded sentence narrows a rule, which is the gap such a check would exist to close. A missing or misattributed approval needs an agent that is not trusted, which the default threat model in `plugin/governance/remediation-doctrine.md` (Default Threat Model) excludes. Every prose edit on `main` already relies on review, and a checker would add surface for a gap it cannot close. Local review finding 9bba5e8c raised this. The run decided it on 2026-12-09, not the user, under `plugin/governance/decision-autonomy.md` (Review Calls), and it is listed for veto before merge. This is a recorded decision under `plugin/governance/remediation-doctrine.md` (Recorded Decisions and Repeat Findings): a later finding that asks for an automated check of a retiring diff against the approvals repeats it.
- **A one-time sweep recorded in pull requests and the changelog only.** Rejected: a later regression has no lookup, and the next model generation starts from nothing (P19).
- **An automatic re-audit trigger on a model change.** Rejected: the plugin cannot reliably see what an alias resolves to, and nothing needs it yet (P23).
- **A reason on every kept rule.** Rejected: most rules are unambiguous without one, and it needs budget raises across the board.
- **Reason clauses with no cap.** Rejected: it reopens the growth the October reduction removed.
- **Raise a budget for a reason clause on a Protected Rule in a retiring or restoring slice.** Rejected: it lets those slices leave prose above its size at the initiative's start, and a second raise path beside restoration makes the budget rule for those slices both forbid and permit raises.

## Consequences

- Plugin prose can shrink as models improve, and byte budgets are lowered as retirements land.
- The October 2026 locks "No behavior change" and "Pins move with text in the same PR" (never delete a pin without re-homing the rule it guards) are reversed for logged retirements only, through the Retirement Log.
- In the initiative's retiring and restoring slices, Protected Rules mostly go without reason clauses, because their files have nothing to retire and a reason clause has no raise path there.
- A consumer on an older Claude Code version, whose aliases resolve to older models, may see a retired rule's fault.
- A model the user sets per call or per setting is outside the Reader Floor and may see a retired rule's fault.
- Outcome-class retirements cost tokens and a development-only harness before they land.
- Each retirement, added clause and changed test costs one maintainer decision.
- A rule the audit cannot class, or whose fault no session log shows, is kept, so a gap costs a missed retirement, never a wrong one.

References: [docs/prds/rule-retirement.md](../prds/rule-retirement.md), [docs/initiatives/rule-retirement/solution-design.md](../initiatives/rule-retirement/solution-design.md), [docs/engineering-principles.md](../engineering-principles.md) P19, P23, P25 and P27, [docs/research/2026-10-prose-reduction-handoff.md](../research/2026-10-prose-reduction-handoff.md), [ADR-0006](0006-intent-based-governance.md), [ADR-0048](0048-retire-json-state-machine.md), seed issue #728.
