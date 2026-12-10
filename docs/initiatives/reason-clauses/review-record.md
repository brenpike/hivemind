---
stamps:
  - path: docs/prds/reason-clauses.md
    blob: ff4287f5f45c125a7e73863afdaf49fc7ab4d0fb
  - path: docs/initiatives/reason-clauses/solution-design.md
    blob: 4cab0a13669019bebd2667ab34fe30a81ada0582
  - path: docs/adr/0050-reason-clauses-on-kept-rules.md
    blob: 554836575b2a7be97abbf40f2543cde9e2451bdd
verdict: fail
open:
  critical: 0
  high: 0
  medium: 0
  low: 0
rounds: 1
clean_round: false
---

# Design review record: Reason clauses on kept rules

This is the initiative's first design review record. The stamps are the blobs at the commit round 1 reviewed, `e5ce500b23afa34beda30e476e8d650f4aa18236`, merge-base `c193e0f6b7d266d248b98862075e42c927fcec17`, read with `git ls-tree --full-tree <commit> -- <path>`. A record with `verdict` `fail` keeps its stamps; only the record that sets `verdict` `pass` re-stamps, to the commit its clean pass reviewed.

## Reviewed documents

- [PRD: Reason clauses on kept rules](../../prds/reason-clauses.md)
- [Solution design: Reason clauses on kept rules](solution-design.md)
- [ADR-0050](../../adr/0050-reason-clauses-on-kept-rules.md): reason clauses on kept rules

This initiative's PRD says `**UI:** no`, so it has no UI prototype to review or stamp.

## Rounds

### Round 1

Reviewed commit `e5ce500b23afa34beda30e476e8d650f4aa18236`, the whole documents (no record of the initiative has passed).

- Reviewer `hivemind:cerebrate`, on cerebrate's own model, opus (`HIVEMIND_DESIGN_REVIEW_MODEL` unset). It covered the whole PRD, the solution design and ADR-0050.
- No tool pass ran: the design touches no trust boundary, credentials or merge path.

The round was not clean: 7 new findings (2 medium and 5 low), all fixed in this fix run.

## Findings

| ID | Round | Angle | Severity | Disposition | Note |
| --- | --- | --- | --- | --- | --- |
| R1-01 | 1 | B | medium | fixed | The P25 wording gave a reviewer no test for a clause that narrows; the second bullet now carries the deletion test and says a when-clause names a case the rule's text already covers. |
| R1-02 | 1 | A | medium | fixed | "In its own sentence" read as a separate sentence and "short" was dropped; the bullet now says one short Reason Clause, in the rule's own sentence. |
| R1-03 | 1 | A | low | fixed | "ADR lineage" was a new P25 term that could bar existing ADR pointers; P25 keeps its present words, and ADR-0050 decision 5 and PRD criterion 4 say ADR lineage is history. |
| R1-04 | 1 | A | low | fixed | The fewest-words rule could be cited to cut an earned clause; the second bullet says a Reason Clause of this shape is part of the meaning that rule keeps. |
| R1-05 | 1 | B | low | fixed | The ADR number collision named no renumbering owner or safe window; the design, ADR-0050 Residuals and the PRD now state who renumbers, when, and when the duplicate is checked. |
| R1-06 | 1 | A | low | fixed | The PRD and the design placed P25 in plugin prose; both now keep plugin prose and P25's own text apart. |
| R1-07 | 1 | A | low | fixed | The outside guidance was cited without a source; ADR-0050 Context and the PRD now cite it by title and URL. |

## Decisions taken, listed for veto

- D5, history and threat models stay out of rules. Option taken: that part of P25 is unchanged. Recommendation: strong. Touches: none.
- D6, budgets unchanged. Option taken: no new budget rule, check or test; a clause fits its file's existing budget or uses the existing maintainer-approved raise path. Recommendation: strong. Touches: none.
- D7, later clauses ride ordinary review. Option taken: no by-name maintainer sign-off per clause. Recommendation: strong. Touches: scope. Stated to the maintainer during interrogation as following from the amendment-only answer; no objection was raised.
- D8, the October lock reversed in part. Option taken: ADR-0050 decision 8 records the reversal, only to the extent a clause may change how an agent applies a rule at an edge. Recommendation: strong. Touches: none.
- D9, P25 wording. Option taken: the rationale bullet splits into two bullets in place. Recommendation: strong. Touches: none.
- D10, one slice. Option taken: one later slice edits P25 only. Recommendation: strong. Touches: scope.
- D11, the October handoff stays as written. Option taken: the dated research record is not edited; ADR-0050 states the reversal. Recommendation: strong. Touches: none.
- Design ADR. Option taken: the design writes no new ADR; each design decision cites its ADR-0050 decision or says why no ADR is due. Recommendation: strong. Touches: none.
- Reviewer test (R1-01). Option taken: the deletion test and the when-clause sentence are added to the second P25 bullet. Recommendation: strong. Touches: scope (the P25 wording the PRD's acceptance criteria are reviewed against).
- ADR lineage (R1-03). Option taken: P25 gains no new term; ADR lineage is read as history. Recommendation: strong. Touches: scope (PRD acceptance criterion 4), ADR-0050 decision 5 (new in this pull request).
- Fewest-words interplay (R1-04). Option taken: the second P25 bullet says a Reason Clause is part of the meaning the fewest-words rule keeps. Recommendation: strong. Touches: none.
- ADR renumbering (R1-05). Option taken: whichever pull request merges second renumbers its own ADR, and this ADR only before its record passes or after the design is delivered. Recommendation: strong. Touches: none.

## Decisions asked

- What the initiative delivers (D1). Options: the amendment only; the amendment plus a first pass over a fixed set of rules; the amendment plus an audit of session logs. The maintainer's answer: the amendment only.
- Whether a safety rule may carry a Reason Clause (D2, D3). Options: allowed on every rule with one binding sentence in P25; banned on hard stops; allowed on every rule with nothing added. The maintainer's answer: allowed on every rule, with one binding sentence in P25.
- Where the binding sentence lives (D4). Options: P25 only; P25 plus one runtime sentence under `plugin/governance/`. The maintainer's answer: P25 only.
