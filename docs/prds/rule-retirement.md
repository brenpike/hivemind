# PRD: Rule retirement

**UI:** no

## Problem Statement

HIVEMIND's plugin prose can hold or grow, but it has no way to shrink by dropping a rule. Many rules were written to correct the behavior of earlier models. The models that read them today may behave that way unprompted, yet each such rule still costs context on every run and can make an agent apply an instruction rigidly where it no longer fits.

Two standing rules block the fix. The prose authoring principle (P25) says a byte saving never justifies dropping or weakening a rule, and it keeps rationale out of rules. The October 2026 prose reduction locked "no behavior change", so it removed restatement and history but no rule. A kept rule therefore reaches an agent with no hint of when it applies, and agents never read ADRs at runtime.

The maintainer has this problem, and every consumer pays for it in cost per run. It matters now because an analysis on 2026-12-09 of Anthropic's guidance on agent harnesses found these gaps, and found that the cost of the fixed specialist roster's hand-offs has never been measured.

## Solution

Three linked deliveries.

- **Rule Retirement.** One sanctioned way to drop a rule from plugin prose: the rule is classified, judged against its Reader Floor, evidenced in proportion to what a wrong retirement would cost, and entered in the Retirement Log. An audit applies it across plugin prose. A Protected Rule is never considered.
- **Reason clauses.** The prose authoring principle is amended so a kept rule may carry one short reason clause saying when it applies or what it prevents, where that changes how an agent applies it.
- **Roster measurement.** The per-agent cost of the specialist roster is measured, repeat lookups across hand-offs included, and recorded with a recommendation per split. The roster does not change in this initiative.

## User Stories

- As a maintainer, I want a sanctioned way to drop a rule its reading model no longer needs, so that plugin prose shrinks as models improve instead of only growing.
- As a maintainer, I want every retirement logged with the fault it risks and how to spot it, so that a regression traces to a cut and the rule is restored.
- As a maintainer, I want every rule that is not a model-behavior patch excluded by what it does, from safety rails and boundaries to inter-agent contracts, so that an audit can never weaken them.
- As a maintainer, I want to approve by name, before it lands, every retirement, every change that narrows a rule and every test change, so that no rule or check weakens without my say.
- As a maintainer, I want outcome-affecting retirements proven by paired replay first, so that a cut cannot silently produce wrong results.
- As a maintainer, I want kept rules to carry a short reason where it changes how an agent applies them, so that agents handle edge cases by judgment instead of rigidly.
- As a maintainer, I want the specialist roster's per-agent cost measured, repeat lookups included, so that any roster change is decided from data.
- As a consumer, I want agents to behave at least as well after retirements with no setup on my side, so that updating the plugin is safe.

## Acceptance Criteria

- **Retirement rule.** The prose authoring principle states that a rule under the plugin is dropped only through Rule Retirement. Its ban on dropping a rule for a byte saving stays for every other case.
- **Retirement Log.** One durable record in the repository, outside runtime-loaded prose, holds one entry per retired rule: the rule's text and home, the Reader Floor it was judged against, whether a wrong retirement would waste effort or change an outcome, the fault the rule prevented and how to recognise it in a session log, and the evidence.
- **Every cut is logged.** Every rule this initiative removes has a Retirement Log entry, and no rule is removed without one.
- **Protected Rules.** A rule is retired only when it is shown to be a model-behavior patch. Every other rule is a Protected Rule and is never removed or weakened. Protection is decided by what a rule does (ADR-0050 decision 4).
- **Approval.** Every rule removed or narrowed, every reason clause added and every test changed, other than lowering a budget, was named to the maintainer and approved before it landed (ADR-0050 decisions 4 and 6).
- **Waste-class evidence.** A retirement whose only risk is wasted effort names the fault and its session-log signature in its entry.
- **Outcome-class evidence.** A retirement that could change a result has paired-replay evidence in its entry: the same fixed tasks run with and without the rule on the rule's Reader Floor.
- **Audit coverage.** The audit covers every agent definition, skill, governance doc and workflow script source. Each rule it examines is classed as protected, inter-agent contract, or model-behavior patch, and the result is recorded. A rule not shown to be a patch counts as protected.
- **Reason clause.** The prose authoring principle allows one reason clause per rule, in the rule's own sentence, saying when the rule applies or what it prevents. A clause explains and never narrows a rule. History, ADR lineage and threat models stay out of rules.
- **Budgets.** No prose byte budget is raised. A file's budget is lowered where its retirements leave it under the existing floor.
- **Restoration.** A retired rule whose fault is seen again is restored and its entry is marked restored. A restored rule is retired again only after paired replay.
- **Roster record.** A dated research record gives, per agent type, tokens, tool calls and repeat lookups across hand-offs, and a keep or fold-candidate recommendation per split. No agent is added, removed or merged.
- **Consumer.** Everything works unchanged in a project with only the plugin installed; no consumer setup is added.

## Implementation Decisions

- **Reader Floor.** A rule is judged against the weakest model the plugin declares for the rule's readers, as the aliases resolve today, with a user-set model not covered. Consumers whose aliases resolve to older models are not supported for this purpose.
- **Evidence is tiered by consequence.** A wrong retirement that only wastes tokens or time goes on triage judgment with a named fault and log signature. A wrong retirement that could produce a wrong result needs paired replay first.
- **Protection is by function, not by pin.** A rule not shown to be a model-behavior patch is protected. A test pin does not protect a rule.
- **Approval is by diff, not by class.** The audit's class decides what is proposed, never what needs approval. Every rule removed or narrowed, every reason clause and every test a retiring slice changes, other than a lowered budget, is named to the maintainer and approved before it lands (ADR-0050 decisions 4 and 6).
- **Homes.** The retirement rule lives in the prose authoring principle. The Retirement Log is a durable record outside runtime-loaded prose, so it costs no runtime bytes. ADR-0050 holds the decision and its rejected alternatives.
- **Reason clauses are earned and self-funded.** A rule gets a clause only where the reason changes how an agent applies it at an edge. A file must still fit its existing byte budget, so its own retirements or tighter wording pay for its clauses.
- **Audit is a read-only judgment pass.** It depends on no external audit tooling; such tooling is optional input where it exists.
- **Paired replay is development-only.** It is not part of the plugin and is built when the first outcome-class candidate appears.
- **Traceability.** A regression traces through its Retirement Log entry, whose home names the file, the heading and the pull request that removed the rule. The removing commit is found after merge from the rule text. A pull request need not hold only one file's retirements.
- **Ordering.** The retirement rule and the Retirement Log exist before the first retirement.
- **Re-audit is by hand.** The maintainer runs it, for example after a model generation changes. Nothing triggers it automatically.
- **Roster.** A split that enforces a boundary is never a fold candidate on cost alone.

## Testing Decisions

- **Policy pins:** the retirement rule and the reason-clause rule in the prose authoring principle, and the Retirement Log's entry shape, so none can vanish silently.
- **Re-pinning:** a kept rule that is reworded is re-pinned to its key terms with bite proof. A test changes only with the maintainer's approval by name, and a pin is deleted only for a retired rule.
- **Byte budgets:** the existing budget check proves no file grew past its budget and catches a file left under the floor.
- **Paired replay:** evidence recorded in the Retirement Log, not a suite in the validation gate.
- **Model behavior:** no automated test in the validation suite asserts how a model behaves without a rule; the Retirement Log's fault signatures and session logs carry that.
- **Approval:** review compares each retiring diff with the list the maintainer approved; a removal, narrowing, reason clause or test change missing from that list fails review.

## Success Metrics

- Total bytes of runtime-loaded plugin prose, before and after, with no budget raised.
- Rules retired, and the share later restored.
- Tokens per comparable run from session logs, before and after.
- Every observed recurrence of a retired rule's fault maps to a Retirement Log entry.
- The roster record is used to decide whether a follow-on initiative is opened.

## Out of Scope

- The drone's code-style rules and the validation step's model, which are delivered separately.
- Any change to the agent roster; that is a separate initiative after the measurement.
- Protected Rules.
- An automatic re-audit trigger on a model change.
- Consumers whose model aliases resolve to older models.
- An eval suite beyond the minimal paired replay.
- Raising any prose byte budget.
- Cleanup of leftover ALL-CAPS emphasis.

## Further Notes

- **Reverses locked decisions in part.** The October 2026 prose reduction locked "no behavior change" and never deleting a pin without re-homing the rule it guards. This initiative reverses both in part, for logged retirements only. Its reason clauses also relax the prose authoring principle's rule that keeps rationale out of rules. ADR-0050 records why.
- **Protected Rules and reason clauses.** Because clauses are self-funded and a Protected Rule's file has nothing to retire, Protected Rules mostly go without reason clauses. Adding them needs a separately approved budget raise.
- **Run data.** Run ledgers are retired (ADR-0048), so session logs are the only run data for evidence and measurement.
- **Audit tooling.** The source analysis names prompt and harness audit commands. They were not confirmed to exist in the current Claude Code version, so nothing here depends on them.
- **Open question.** What makes two runs comparable for the tokens-per-run metric is left to the solution design.
- **Source.** Seed issue #728. Analysis on 2026-12-09 of https://claude.dev/blog/unhobbling-agent-harnesses/.
