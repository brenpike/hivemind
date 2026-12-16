# Solution design: Reason clauses on kept rules

**Status:** delivered

This is the HOW for [docs/prds/reason-clauses.md](../../prds/reason-clauses.md), seed issue #730. The PRD says `**UI:** no`, so there is no UI prototype. The decision record is [ADR-0050](../../adr/0050-reason-clauses-on-kept-rules.md); this design writes no new ADR and changes neither the PRD nor ADR-0050. It works in a consumer project with only the plugin installed, because nothing under `plugin/` changes (`docs/engineering-principles.md` P26). Terms are those of [CONTEXT.md](../../../CONTEXT.md), chiefly **Reason Clause**.

## Context and code truth

Checked at commit `0d71d106` on `docs/reason-clauses`, one commit ahead of main at `c193e0f6`; that commit adds only `CONTEXT.md`, ADR-0050 and the PRD. Line numbers are at `0d71d106`. Each fact names what exists today; Components say what changes.

- **P25's rationale bullet.** `docs/engineering-principles.md` `## P25 — Prose Authoring` (`:110`) holds the bullet "Keep rationale, history and threat models out of rules. They go in an ADR, or in `docs/` when no ADR holds them." (`:119`). P25 binds new and edited prose under `plugin/`. Its own bullet at `:117` already carries a reason clause, "because copies drift".
- **Prose byte budgets.** `tools/policy_check.sh` CHECK 18 (`:4154`) fails a covered file over its budget in `tests/policy/prose-byte-budget.json`. A raise needs a user-approved entry in `tests/policy/prose-budget-raises.json`, which CHECK 18 checks against the merge-base. P25's last bullet states that rule. The budgets are the only hard bound on prose size; no check reads a rule for rationale.
- **The October 2026 locks.** `docs/research/2026-10-prose-reduction-handoff.md` `## Locked decisions (DO NOT RELITIGATE)` (`:143`) holds "No behavior change" (`:146`) and "Rationale goes to ADRs or `docs/`, not into deletion" (`:149`), with three other locks. ADR-0050 decision 8 reverses the first two in part.
- **The glossary term.** `CONTEXT.md` defines **Reason Clause** (`:119`), with _Avoid_ rationale and justification, and the relationship that a rule carries at most one and binds even when its reason seems not to apply (`:469`).
- **Reason clauses already in plugin prose.** For example `plugin/governance/security-policy.md:162`, "It never exits 2, because exit 2 would block the call". P25's own reason clause at `:117` is separate: P25 lives outside `plugin/`. ADR-0050 neither audits nor rewords them.
- **Who reads P25.** `CLAUDE.md:15` cites "P25 (Prose Authoring)" by number and name, and a comment in `tools/policy_check.sh` (`:4189-4190`) cites "(P25 — Prose Authoring)". No test or tool reads P25's text.
- **Gate routing.** `tools/validate.sh` routes `docs/**` outside `docs/adr/**`, `docs/initiatives/**`, `docs/prds/**` and `docs/skill-authoring.md` to no code suite (`:470`), so an edit to `docs/engineering-principles.md` selects none. `docs/initiatives/**`, `docs/prds/**` and `docs/adr/**` select the record verify suite (`:573`).

## Components

### P25 rewording

`docs/engineering-principles.md`, `## P25 — Prose Authoring`. Its one responsibility: allow a Reason Clause of the PRD's shape and bind how authors and reviewers write one. The bullet at `:119` becomes two bullets, worded as D9 states:

- Keep rationale beyond one Reason Clause, history and threat models out of rules. They go in an ADR, or in `docs/` when no ADR holds them.
- A rule may carry one short Reason Clause, in the rule's own sentence, saying when the rule applies or what it prevents, only where that changes how an agent applies the rule at an edge. A Reason Clause explains and never narrows a rule. The test: with the clause deleted, the rule still requires the same thing of the same actors in every case its text covers. A clause on when the rule applies names a case the rule's text already covers, never a new condition. A rule binds even when its reason seems not to apply. A Reason Clause of this shape is part of the meaning the fewest-words rule keeps.

Every other P25 bullet, the `## P25 — Prose Authoring` heading and every other principle stay as written.

## State and ownership

- **P25's text.** Lives in `docs/engineering-principles.md`; the P25 rewording owns and writes it, once, in the later slice.
- **The Reason Clause term.** Lives in `CONTEXT.md`, already on this branch; the glossary owns it. The slice does not write it.
- **Prose byte budgets and raises.** Live in `tests/policy/prose-byte-budget.json` and `tests/policy/prose-budget-raises.json`; CHECK 18 reads them, and only a maintainer-approved raise writes a budget. This initiative writes neither.
- **The decision and its residuals.** Live in ADR-0050, accepted and unchanged.

No runtime state is added.

## Contracts and seams

- **P25 to authors and reviewers.** After the slice, P25 guarantees six statements a reviewer can cite: the clause shape; that a clause explains and never narrows, with the deletion test as the review check; that a clause on when the rule applies names a case the rule's text already covers, never a new condition; that a rule binds even when its reason seems not to apply; that a Reason Clause of this shape is part of the meaning the fewest-words rule keeps; and that rationale beyond one Reason Clause, history and threat models stay out of rules.
- **P25 to its citers.** The heading text `P25 — Prose Authoring` is unchanged, so `CLAUDE.md:15` and the `tools/policy_check.sh` comment still resolve.
- **P25 to the glossary.** P25 uses the canonical term **Reason Clause**, and its shape matches the `CONTEXT.md` definition.
- **A later clause to CHECK 18.** A clause added later fits its file's existing budget, or goes through the raise path. The seam is unchanged; CHECK 18 is not edited.

## Trust boundaries

No untrusted input enters. The slice edits one maintainer-authored doc that no agent reads at runtime, and grants no agent, tool or script new authority. A later Reason Clause in `plugin/` prose is read by agents as part of the rule it sits in. P25 binds its shape at review, and the fault of a reason read as a condition is under Failure modes.

## Lifecycle

1. This design, the PRD and ADR-0050 merge to trunk in one docs pull request.
2. The slice (Seam order) rewords P25 and merges after review and the gate.
3. Later pull requests edited for another reason, or prompted by a run showing a rule misapplied at an edge, may add a Reason Clause and cite P25, under ordinary review.
4. When the slice merges, this design's status may be set to `**Status:** delivered`, and from then it is history.

## Existing-path coverage

- `docs/engineering-principles.md` P25: changed on purpose, the bullet at `:119` only (P25 rewording). The bullet at `:117`, with its reason clause, is unchanged. The fewest-words bullet at `:115` is unchanged and keeps a Reason Clause of this shape as part of its meaning, as the second new bullet states.
- Every file under `plugin/`, the reason clauses in `plugin/governance/security-policy.md` included: unchanged.
- `tests/policy/prose-byte-budget.json`, `tests/policy/prose-budget-raises.json`, `tools/policy_check.sh` CHECK 18, and every other check and test: unchanged.
- `CLAUDE.md`: unchanged; it cites P25 by number and name, and both stay.
- `docs/research/2026-10-prose-reduction-handoff.md`: unchanged (D11); ADR-0050 records the partial reversal.
- `CONTEXT.md`, the PRD and ADR-0050: unchanged by the slice.
- `plugin/.claude-plugin/plugin.json` version and `CHANGELOG.md`: unchanged; no bump.

## Failure modes

- **An agent reads a reason as a condition.** An agent that never reads P25 skips a rule at an edge where its reason seems not to apply. ADR-0050 Residuals accepts it as unobserved. Detected only by a run that shows it; then ADR-0050 decision 4 is revisited and a runtime sentence is added.
- **ADR number collision.** Unmerged pull request #729 carries another ADR numbered 0050. Whichever pull request merges second renumbers its own ADR. ADR-0050 is renumbered only before its review record passes or after the design is delivered. The duplicate number is checked when either pull request is readied to merge. (ADR-0050 Residuals).
- **A later clause narrows its rule.** Caught in pull request review against P25's deletion test; the clause is rejected or reworded.
- **A later clause overruns its file's budget.** CHECK 18 fails the gate; the author tightens wording in the same file or asks for a raise.
- **The rewording drops part of P25.** Detected in review of the slice against the PRD's acceptance criteria; the slice is fixed before merge.

## Decisions

Each decision is resolved per `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls). "Touches" names any of scope, an ADR amendment, a trust boundary, a credential or the merge path. A decision that cites ADR-0050 has its rationale there; one that writes No ADR holds its own.

### D1: The amendment only

Taken and listed for veto; strong recommendation, set by the PRD. Touches scope. ADR-0050 decision 1.

### D2: The clause shape

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 2.

### D3: A clause explains and never narrows

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 3.

### D4: The binding sentence lives in P25 only

Taken and listed for veto; strong recommendation, set by the PRD. Touches scope: no runtime sentence under `plugin/governance/`. ADR-0050 decision 4.

### D5: History and threat models stay out of rules

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 5.

### D6: Budgets unchanged

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 6.

### D7: Later clauses ride ordinary review

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 7.

### D8: The October lock reversed in part

Taken and listed for veto; strong recommendation, set by the PRD. Touches none of the five. ADR-0050 decision 8.

### D9: P25 wording

Taken and listed for veto; strong recommendation. Touches none of the five. The bullet at `:119` splits into the two bullets of P25 rewording, in place, worded as written there. The first keeps P25's present words and adds no new term. The second states the clause shape, that a clause explains and never narrows with the deletion test, that a clause on when the rule applies names a case the rule's text already covers, that a rule binds even when its reason seems not to apply, and that a Reason Clause of this shape is part of the meaning the fewest-words rule keeps. So the rationale rule and its one exception sit together and no other bullet moves. No ADR: fails hard to reverse.

### D10: One slice

Taken and listed for veto; strong recommendation. Touches scope. One edit to one file has no seam to split. No ADR: fails hard to reverse.

### D11: The October handoff stays as written

Taken and listed for veto; strong recommendation. Touches none of the five. The handoff is a dated research record; ADR-0050 states the reversal, and editing the record would rewrite its history. No ADR: fails hard to reverse.

## Verification strategy

Every criterion is proved by review and by `bash tools/validate.sh --changed`, run once before the slice's pull request opens. No optional capability is needed: local review, CI and Codex are not part of any proof, and the plugin works in a consumer project with nothing added (P26), because nothing under `plugin/` changes. P25's wording is guarded by review, with no new test (PRD, Testing Decisions).

- **P25 allows the clause shape; it explains and never narrows; a clause on when the rule applies names a case the rule's text already covers; a rule binds even when its reason seems not to apply; a Reason Clause is part of the meaning the fewest-words rule keeps; rationale beyond one Reason Clause, history and threat models stay out.** Review of the slice's diff of P25 against each criterion, with P25's deletion test as the review check.
- **ADR-0050 exists and records the partial reversal.** Review: ADR-0050 decision 8 on trunk. The gate runs record verify when a pull request edits `docs/adr/**`.
- **No file under `plugin/` changes; no budget, check or test changes; the version is unchanged.** Review of the pull request's file list: it holds only `docs/engineering-principles.md`. The gate selects no code suite for that path.

## Seam order

One later slice. No issue is cut by this design.

| Slice | Blocked by | Headings it implements |
|---|---|---|
| S1 P25 amendment: edits `docs/engineering-principles.md` P25 only; no file under `plugin/`, no budget, check or test, no version | this design, the PRD and ADR-0050 on trunk | P25 rewording; Contracts and seams; D9: P25 wording; Verification strategy |

## Open questions

None

## Amendments

None yet.

## As-built deltas

This section records where the delivered system differs from this design, as of trunk commit a39cba93 (plugin 14.11.2, S1 as #734 in PR #735); the design is not maintained afterward, and the truth lives in code, ADRs, the glossary and governance.

- **Seam order.** Slice S1 was cut as issue #734 at slicing and delivered in PR #735; this design cut no issue.
- **No other delta.** No other part of the delivered system differs from this design: `docs/engineering-principles.md` P25 lines 119 and 120 hold the two bullets of P25 rewording word for word, and PR #735 changed only `docs/engineering-principles.md`.
