# Reason clauses on kept rules

**Status:** accepted, 2026-12-10. Amends the prose authoring principle, [P25](../engineering-principles.md#p25--prose-authoring), for one clause shape. Amends no accepted ADR. Reverses in part two locked decisions of the [October 2026 prose-reduction handoff](../research/2026-10-prose-reduction-handoff.md) (decision 8). Seed issue #730; the [PRD](../prds/reason-clauses.md) states what is delivered.

## Context

P25 says: "Keep rationale, history and threat models out of rules. They go in an ADR, or in `docs/` when no ADR holds them." Agents never read ADRs or `docs/` at runtime. A rule stripped of its reason is applied rigidly at edge cases, because the agent has nothing beside the rule that says when it applies or what it prevents.

An analysis on 2026-12-09 of Anthropic's agent-harness guidance found that current models apply a rule better when told why it exists. Source: https://claude.dev/blog/unhobbling-agent-harnesses/ — "Unhobbling agent harnesses": the guidance that analysis read.

Two facts from the code shaped the decision. The ban has no mechanical check: the prose byte budgets, `tools/policy_check.sh` CHECK 18, are the only hard bound on prose size. And reason clauses already exist in plugin prose, for example in `plugin/governance/security-policy.md`; P25 itself has one ("never copies its text, because copies drift").

## Decision

1. **The deliverable is the amendment only.** P25 is reworded to allow a Reason Clause. This initiative adds a reason clause to no rule and changes no file under `plugin/`. Clauses are added later, in ordinary work: when a file is edited for another reason, or when a run shows a rule misapplied at an edge.
2. **The shape of a Reason Clause.** A rule has at most one. It sits in the rule's own sentence. It says when the rule applies or what it prevents. It is allowed only where that changes how an agent applies the rule at an edge. A clause is earned, not given to every rule.
3. **A Reason Clause explains and never narrows.** It never changes what a rule requires, when it applies or to whom. A rule binds even when its reason seems not to apply. This holds for every rule, safety rules included; no list of rules is barred from clauses.
4. **The binding sentence lives in P25 only.** P25 binds authors and reviewers; agents do not read it at runtime. No runtime sentence is added under `plugin/governance/`.
5. **History and threat models stay out of rules.** They stay in ADRs or `docs/`. ADR lineage is history, which P25 already keeps out, so P25 gains no new term. That part of P25 is unchanged.
6. **Budgets are unchanged.** No new budget rule, check or test is added. A clause must fit its file's existing prose byte budget. It is paid for by tighter wording in the same file, or through the existing maintainer-approved raise path, `tests/policy/prose-budget-raises.json`.
7. **Later clauses ride ordinary pull request review.** No by-name maintainer sign-off is needed per clause.
8. **The October 2026 prose-reduction lock is reversed in part.** The handoff's locked decisions include "Rationale goes to ADRs or `docs/`, not into deletion", and "No behavior change", which required every cut to be prose-only, a dedupe to a single home, or a move to a lazily loaded home, and kept binding rules while "only WHY, history and restatement go". A Reason Clause keeps one piece of the why in the rule, so the rationale lock no longer covers that shape. A clause may change how an agent applies a rule at an edge, so the "No behavior change" lock is reversed to that extent and no further. Every other locked decision of the handoff stands.

## Considered options

- **A first pass that adds clauses to a fixed set of rules.** Rejected: nothing on record names which rules are misapplied, so the set would be guessed.
- **An audit of session logs for rigidly applied rules.** Rejected: it is a new measurement project.
- **Ban clauses on hard stops.** Rejected: it needs a list of which rules are hard stops, a line the rule-retirement design review could not settle in three rounds, and it contradicts existing prose in `plugin/governance/security-policy.md`.
- **Allow clauses with no binding sentence.** Rejected: it leaves the edge-case reading to each author, with nothing in the principle to cite.
- **A runtime sentence under `plugin/governance/` that a rule binds even when its reason seems not to apply.** Rejected: no run on record shows an agent skipping a rule because of its reason. It would make this a plugin change with a version bump, and every agent loading the section would pay for it. If a run ever shows the fault, the sentence can be added then.
- **Reason clauses with no cap.** Rejected: it reopens the growth the October reduction removed.

## Consequences

- P25's rationale rule changes for one clause shape only. History, ADR lineage and threat models stay out of rules.
- The reason clauses already in plugin prose are neither audited nor reworded by this ADR.
- The guard is review plus the existing byte budgets. No test checks a clause's shape.

### Residuals

- **An agent may read a reason as a condition.** An agent that never reads P25 may skip a rule at an edge where its reason seems not to apply. This fault is accepted as unobserved: no run on record shows it. If a run shows it, decision 4 is revisited and a runtime sentence is added.
- **ADR number collision.** This initiative was split from the rule-retirement initiative (seed #728, docs pull request #729) after that design review reached its 3-round cap. Pull request #729 carries an unmerged ADR also numbered 0050. Whichever pull request merges second renumbers its own ADR. This ADR is renumbered only before its review record passes or after the design is delivered. The duplicate number is checked when either pull request is readied to merge. Rule retirement continues as #731 and the roster measurement as #732; neither depends on this ADR.

References: [docs/engineering-principles.md](../engineering-principles.md) P25, [docs/research/2026-10-prose-reduction-handoff.md](../research/2026-10-prose-reduction-handoff.md), [docs/prds/reason-clauses.md](../prds/reason-clauses.md), issues #728, #730, #731 and #732, pull request #729.
