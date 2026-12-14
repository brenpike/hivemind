# PRD: Reason clauses on kept rules

**UI:** no

## Problem Statement

The prose authoring principle (P25) keeps rationale, history and threat models out of rules and sends them to an ADR or `docs/`. Agents never read ADRs or `docs/` at runtime. A rule stripped of its reason is applied rigidly at edge cases, because nothing beside the rule says when it applies or what it prevents.

An analysis on 2026-12-09 of Anthropic's agent-harness guidance found that current models apply a rule better when told why it exists. Source: https://claude.dev/blog/unhobbling-agent-harnesses/ — "Unhobbling agent harnesses": the guidance that analysis read. The ban has no mechanical check; the prose byte budgets are the only hard bound on prose size. Reason clauses already exist in plugin prose (`plugin/governance/security-policy.md:162`) and, separately, in P25's own text.

## Solution

P25 allows one short Reason Clause in a rule's own sentence, where that changes how an agent applies the rule at an edge. P25 states that a clause explains and never narrows, and that a rule binds even when its reason seems not to apply. History, ADR lineage and threat models stay out of rules. Byte budgets and their raise path are unchanged. ADR-0050 records the decision and the partial reversal of the October 2026 prose-reduction lock.

This initiative delivers the amendment only. Clauses are added to rules later, in ordinary work.

## User Stories

- As a plugin author, I want P25 to allow one short reason clause in a rule's own sentence, so that I can say when the rule applies or what it prevents where that changes how an agent applies it at an edge.
- As an agent reading a rule at runtime, I want the reason beside the rule, so that I apply it correctly at an edge without an ADR I never read.
- As a reviewer, I want P25 to state that a clause explains and never narrows, and that a rule binds even when its reason seems not to apply, so that I can reject a clause that reads as a condition.
- As the maintainer, I want history, ADR lineage and threat models kept out of rules and every byte budget unchanged, so that the October 2026 reduction is not undone.
- As a later reader, I want an ADR recording why the October lock was partly reversed, so that the change is not a surprise.

## Acceptance Criteria

- P25 allows a Reason Clause of exactly this shape: at most one per rule; in the rule's own sentence; it says when the rule applies or what it prevents; allowed only where that changes how an agent applies the rule at an edge.
- P25 states that a Reason Clause explains and never narrows a rule.
- P25 states that a rule binds even when its reason seems not to apply.
- P25 still keeps history and threat models out of rules. ADR lineage is history, which P25 already keeps out, so P25 gains no new term.
- ADR-0050 exists and records the partial reversal of the October 2026 prose-reduction lock.
- No file under `plugin/` changes.
- No prose byte budget, check or test changes.
- The plugin version is unchanged.

## Implementation Decisions

- **The amendment only.** P25 is reworded to allow a Reason Clause. No rule gains a clause here. Clauses are added later, when a file is edited for another reason or when a run shows a rule misapplied at an edge (ADR-0050 decision 1).
- **Clause shape.** At most one per rule, in the rule's own sentence, saying when the rule applies or what it prevents, and only where that changes how an agent applies the rule at an edge. A clause is earned, not given to every rule (ADR-0050 decision 2).
- **Explains, never narrows.** A clause never changes what a rule requires, when it applies or to whom. A rule binds even when its reason seems not to apply. This holds for every rule, safety rules included, with no list of rules barred from clauses (ADR-0050 decision 3).
- **Authors and reviewers only.** The binding sentence lives in P25 only. No runtime sentence is added for agents (ADR-0050 decision 4).
- **What stays out.** History, ADR lineage and threat models stay in ADRs or `docs/` (ADR-0050 decision 5).
- **Budgets.** A clause fits its file's existing prose byte budget, paid for by tighter wording in the same file or by the existing maintainer-approved raise path. No new budget rule, check or test (ADR-0050 decision 6).
- **Approval.** Later clauses ride ordinary pull request review, with no by-name maintainer sign-off per clause (ADR-0050 decision 7).

## Testing Decisions

- No new test. The principle is guarded by review.
- Prose size stays guarded by the existing byte budgets.
- The delivering change passes the project's existing validation gate.

## Success Metrics

- The amended P25 is on trunk.
- The next pull request that adds a Reason Clause can cite it.
- No budget raise is attributed to this initiative.

## Out of Scope

- Adding a reason clause to any rule. No file under `plugin/` changes.
- An audit for rules misapplied at edges.
- A runtime sentence under `plugin/governance/`.
- Any new budget rule, check or test. Budgets and the raise path stay as they are.
- By-name maintainer approval of each clause.
- A list of hard-stop rules barred from clauses.
- Rewording or auditing the reason clauses already in plugin prose.
- Rule retirement and the Retirement Log (#731); roster measurement (#732).

## Further Notes

- **Lineage.** This initiative was split from the rule-retirement initiative (seed #728, docs pull request #729) after its design review reached the 3-round cap. Pull request #729 carries an unmerged ADR also numbered 0050. Whichever pull request merges second renumbers its own ADR. ADR-0050 is renumbered only before its review record passes or after the design is delivered. The duplicate number is checked when either pull request is readied to merge. Rule retirement continues as #731 and the roster measurement as #732; neither depends on this initiative.
- **Partial reversal.** The October 2026 prose-reduction handoff locked that rationale goes to ADRs or `docs/`, and that its cuts made no behavior change. A Reason Clause keeps one piece of the why in the rule and may change how an agent applies it at an edge, so both locks are reversed to that extent only (ADR-0050 decision 8).
- **Unobserved fault.** An agent that never reads P25 may read a reason as a condition and skip a rule at an edge. No run on record shows this. If a run shows it, a runtime sentence is reconsidered (ADR-0050, Residuals).
- **Open questions.** None.
