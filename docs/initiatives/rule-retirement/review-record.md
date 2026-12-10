---
stamps:
  - path: docs/prds/rule-retirement.md
    blob: 3fc69fc1e10b9227a96e59203fa5dddf24357a3b
  - path: docs/initiatives/rule-retirement/solution-design.md
    blob: 2f0a73f2caa55c18dc1f5e6965d58a912b1818bf
  - path: docs/adr/0050-rule-retirement-and-reason-clauses.md
    blob: 3fbf090c75141191f21d9b3d080b5a8713bb776b
verdict: fail
open:
  critical: 0
  high: 0
  medium: 0
  low: 0
rounds: 1
clean_round: false
---

# Design review record: Rule retirement

This is the initiative's first design review record. The stamps are the blobs at the commit round 1 reviewed, `fc30d4ec5215bb71da7f933b99092ba445e762d6`, read with `git ls-tree --full-tree <commit> -- <path>`. A record with `verdict` `fail` keeps its stamps; only the record that sets `verdict` `pass` re-stamps, to the commit its clean pass reviewed.

## Reviewed documents

- [PRD: Rule retirement](../../prds/rule-retirement.md)
- [Solution design: Rule retirement](solution-design.md)
- [ADR-0050](../../adr/0050-rule-retirement-and-reason-clauses.md): rule retirement and reason clauses

The [glossary](../../../CONTEXT.md) is not stamped. This initiative's PRD says `**UI:** no`, so it has no UI prototype to review or stamp.

## Rounds

### Round 1

Reviewed commit `fc30d4ec5215bb71da7f933b99092ba445e762d6`, the whole documents (no record of the initiative has passed).

- Reviewer `hivemind:cerebrate`, on cerebrate's own model, opus (`HIVEMIND_DESIGN_REVIEW_MODEL` unset). It covered the whole PRD, the solution design and ADR-0050 at the reviewed commit, and raised 11 findings.
- No tool pass ran: the design touches no trust boundary, credentials or merge path.

The round was not clean: 11 new findings (6 medium and 5 low), all fixed in this fix run.

## Findings

| ID | Round | Angle | Severity | Disposition | Note |
| --- | --- | --- | --- | --- | --- |
| R1-01 | 1 | A | medium | fixed | Session-log query missed workflow agents and double-counted usage; it now reads every agent log under subagents recursively and counts usage once per message id. |
| R1-02 | 1 | A | medium | fixed | Pin approval covered only safety fixtures and relied on a gate that does not fire for a planned step; a pin is now any test or fixture matching the retired text, and each deletion is asked in the slice plan and reaches the worker as an approvals entry. |
| R1-03 | 1 | B | medium | fixed | Waste or outcome class had no default; it now defaults to outcome, and waste needs a fault that only costs effort. Every retirement, of either class, names its fault's session-log signature as its restoration trigger, and a rule whose fault no session log shows is kept (ADR-0050 decision 3). |
| R1-04 | 1 | A | medium | fixed | Reader Floor ignored models set by settings; ADR-0050 decision 2, its one owner, now says the weakest model the plugin declares, and a user-set model is not covered. The PRD, the design and the glossary cite that decision and do not restate it. |
| R1-05 | 1 | A | medium | fixed | No reader was found for text sent to an outside tool or for workflow-source literals; outside-tool text is protected and a literal's floor is the weakest model among the calls that send it. |
| R1-06 | 1 | A | medium | fixed | Per-commit tracing did not survive a squash merge and Home named its own commit; Home now names the file, the heading and the pull request, and the commit is found after merge. |
| R1-07 | 1 | B | low | fixed | Entry-shape pins had nothing to match in an empty log; the log opens with an entry-format section and the fixture says what only review catches. |
| R1-08 | 1 | A | low | fixed | Built scripts do have a lower budget bound and two Markdown references were left out; both bullets are corrected and slice 5 lowers the budget. |
| R1-09 | 1 | B | low | fixed | No one searched session logs for live signatures; each re-audit and the after-measurement now do and record the date and hit count. |
| R1-10 | 1 | B | low | fixed | After values, repeat lookups and the replay pass rule were undefined; each now has an owner, a definition or a rule set before the first replay. |
| R1-11 | 1 | A | low | fixed | Only one of the two October locks was named as reversed; both are named, for logged retirements only, and the new P25 bullet is worded as the exception. |

## Decisions taken, listed for veto

- Protected Rules fail closed. Option taken: only a rule shown to be a model-behavior patch is retirable; every other rule, and any rule the audit cannot class, is protected. Recommendation: strong. Touches: scope (PRD acceptance criteria and a user story), ADR-0050 decision 4. This narrows the maintainer's interrogation answer, which protected a named list of functions.
- Design ADR. Option taken: no new ADR; each design decision cites its ADR-0050 decision or says why no ADR is due. Recommendation: strong. Touches: nothing beyond the design.
- Main-session Reader Floor. Option taken: prose read in the main session is judged against the overlord's alias, opus; a user-switched session model or a per-call model setting is outside the floor. Recommendation: strong. Touches: scope.
- Comparable runs. Option taken: compare runs of the same workflow and work classification that reach the same end, by median from session logs, with run counts shown. Recommendation: strong. Touches: scope (a PRD success metric).
- Reader Floor wording (R1-04). Option taken: the weakest model the plugin declares for a rule's readers; models set by `HIVEMIND_COUNCIL_MODELS` or `HIVEMIND_DESIGN_REVIEW_MODEL` are not counted. Recommendation: strong. Touches: scope, ADR-0050 decision 2 (new in this pull request).
- Traceability unit (R1-06). Option taken: a regression traces through the Retirement Log entry, whose Home names the file, the heading and the pull request; one file's retirements per pull request is not required. Recommendation: strong. Touches: scope (the PRD's Traceability decision).
- Retirement approval. Option taken: change the approach; the maintainer approves by name every removal or narrowing of a rule, every added reason clause and every changed test, keyed on the diff and not on the audit's class. Recommendation: strong. Touches: scope (a PRD user story and criteria), ADR-0050 decisions 4 and 6 (new in this pull request), and the merge path via Promotion Gate clauses 2 and 3. This widens the maintainer's earlier answer, which asked only for retirements that remove a test pin.
- One owner per contract. Option taken: change the approach; each contract the records share has one owner, ADR-0050 decisions 2 to 6 or the design's Retirement Log entry, and every other record cites it by decision number or section name without restating its fields, examples or numbers. Recommendation: strong. Touches: scope, ADR-0050 decisions 2 to 6 (new in this pull request).
- Signature for every retirement. Option taken: every retirement, waste or outcome, names the session-log signature of the fault the rule prevented, which is its restoration trigger; a rule whose fault no session log shows is kept. Recommendation: strong. Touches: scope, ADR-0050 decision 3 (new in this pull request).
- One budget rule. Option taken: no prose byte budget ends above its value at the initiative's start, a restoration is the only raise, and the separate raise for a reason clause on a Protected Rule is removed. Recommendation: strong. Touches: scope, ADR-0050 decision 6 (new in this pull request).

## Decisions asked

None.
