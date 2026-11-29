---
stamps:
  - path: docs/prds/abathur-council.md
    blob: 75cedfb8c1b026ad5cd3cfb8dd7c172ec897cc13
  - path: docs/initiatives/abathur-council/solution-design.md
    blob: e202f2a6953dcf34df4ced03ebf918178636f0c3
  - path: docs/adr/0047-abathur-council.md
    blob: 7b1de36358743b01eb0d9808b06d38af95b5e009
verdict: fail
open:
  critical: 0
  high: 0
  medium: 0
  low: 0
rounds: 1
clean_round: false
---

# Design review record: Abathur council

This is the initiative's first design review record. The stamps are the blobs at the commit round 1 reviewed, `f393df7e8cf59528173bbd7d834e564f1f566a17`, merge-base `14d90dd02e043d49032210e893fb576d132b6bb5`, read with `git ls-tree --full-tree <commit> -- <path>`. A record with `verdict` `fail` keeps its stamps; only the record that sets `verdict` `pass` re-stamps, to the commit its clean pass reviewed.

## Reviewed documents

- [PRD: Abathur council](../../prds/abathur-council.md)
- [Solution design: Abathur council](solution-design.md)
- [ADR-0047](../../adr/0047-abathur-council.md): the Abathur council

The [glossary](../../../CONTEXT.md) edits are reviewed but not stamped. This initiative's PRD says `**UI:** no`, so it has no UI prototype to review or stamp.

## Rounds

### Round 1

Reviewed commit `f393df7e8cf59528173bbd7d834e564f1f566a17`. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the whole PRD, solution design and ADR-0047, angles A and B, and raised 25 findings.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with the focus `design review: code truth, documented principles, governance and ADR conflicts, existing-path coverage, failure modes, trust and injection, testability`. It raised 1 finding, `bbe9ddd0` (R1R1).

The round was not clean: 26 findings, 1 high, 15 medium and 10 low, all fixed in this fix run.

## Findings

| ID | Round | Angle | Severity | Disposition | Note |
| --- | --- | --- | --- | --- | --- |
| R1A1 | 1 | A | high | fixed | Seam order: S2 is blocked only by #618 but needs the Convening rule (`council_consult`, `per_run_cap`, the `projectAutonomyTable` change, the D19 data test) and the Overlord hand-off rule's council launch and result-relay clauses, which #624 builds; the overlord launches no workflow `## Engine` does not name. Fix: move the Convening rule and the launch and result-relay clauses into #618, leaving #624 only the delivery hand-off clauses; the Seam order table, D19 and the text agree. |
| R1A2 | 1 | A | medium | fixed | The switched-option gate has two owners: the PRD names the planning agent and "the producer's own gate read"; the design (Council workflow step 6, Council result contract, D13) and ADR-0047 decision 5 have the council workflow launch one fresh hivemind:cerebrate call. Fix: one owner, stated once in the PRD and cited by the design, D13 and ADR-0047: the fresh hivemind:cerebrate gate read the council workflow requests stands as the producer's gate for both callers. Also closes local-review finding `e49263ee`. |
| R1A3 | 1 | A | medium | fixed | A clean gate and a promotion-gate trip are undefined for a design caller: ADR-0046 decision 8 and the design-decision rule read Promotion Gate clause 1 only, while the Gate read returns all three clauses. Fix: state per caller which clauses the eligibility check and the switched-option read use (clause 1 only for a design caller) and pin it in S2's verification. |
| R1A4 | 1 | A | medium | fixed | No reusable scan step exists in lib: `runScanStep`, `buildScanPrompt`, `describeScanProblem` (lib/facts.js) and `runPassScan` (lib/runner.js) are facts-file bound. Fix: specify a new council-only scan function, pruned from the other built scripts, leaving the existing facts.js and runner.js scan code byte-identical, so #618's built standard-delivery growth stays the `needs_user_fact` field only. |
| R1A5 | 1 | A | medium | fixed | The Gate read gives hivemind:cerebrate a task none of its modes covers, and P24 puts that rule in `plugin/agents/cerebrate.md`, which has 0 bytes free. Fix: name cerebrate.md as a changed file of #618 with its budget plan (a named cut, or a raise asked at slicing). |
| R1A6 | 1 | A | medium | fixed | The council takes its autonomy level from launch args, against ADR-0036 decision 8 (args carry no level) and ADR-0045 decision 6 (`unattended` only by `HIVEMIND_LAIR_STRAIN`). Fix: the council derives the level itself as #607 lets scripts read it, using `default_level` until then; no amendment of either decision. |
| R1A7 | 1 | A | medium | fixed | ADR-0047's "does not amend ADR-0037" rests only on `decide()` being unchanged, yet the design changes the standard-delivery result and resume contract (a second pause with `needs_user` false and a `council` key, three result keys, a code-built relayed reply, `decided_by` `council`, a council result with no `resume_args`). Fix: record each as an ADR-0037 amendment in ADR-0047, in the single-ADR form of #627 answer Q2 A. |
| R1A8 | 1 | A | medium | fixed | The PRD Problem Statement says a delivery run asks every weak planner question; `decide()` takes a weak recommendation (ADR-0036 decision 6). So a split on a question auto-taken today becomes a new question. Fix: correct the statement and add the trade-off to the Success Metrics context and ADR-0047 Consequences. |
| R1A9 | 1 | A | medium | fixed | The Convening criterion and D14 cite #627 answer Q6 A for "true or an absent field is never sent", but Q6 A reads "not marked", and the absent rule came from R2B1 (accepted by Q8 A). Asked; the maintainer's answer A: an absent field is never sent, only an explicit `false` convenes. Fix: cite R2B1 and this round's answer as the absent rule's origin and list it under Decisions asked. |
| R1A10 | 1 | A | medium | fixed | Prose budget check measures the built-script room but not each slice's prose growth on tight files: overlord.md (45 bytes free), synapse.md (1), decision-autonomy.md (14), idea-to-ready/SKILL.md (16), cerebrate.md (0). No raise is pre-approved. Fix: estimate each file's growth per slice and name the cuts; a raise, if any, is asked of the maintainer at slicing, before the slice is labeled ready. |
| R1A11 | 1 | A | low | fixed | D8 and ADR-0047 Consequences say each consult costs at least five agent runs; the minimum is seven (three Overseers, setting-mode synapse, Abathur, two scans), eight with the runner member, nine with a gate read, plus the council's approval prompt and the delivery revise pass. Fix: state the real minimum in both. |
| R1A12 | 1 | A | low | fixed | Overlord hand-off rule and Trust boundaries say the council reply is the one reply the overlord passes that the user did not type; `retry` after a service wait is another. Fix: call it the one such reply that answers a question. |
| R1A13 | 1 | A | low | fixed | `HIVEMIND_COUNCIL_MODELS` entry pattern differs from design-review.sh's model pattern, though the PRD asks for the design reviewer's fallback. Fix: reuse the design reviewer's pattern. |
| R1A14 | 1 | A | low | fixed | The glossary's Synapse entry ("five exact runner commands") goes stale when #618 adds a sixth runner script, and the design says the glossary is not edited. Fix: plan the Synapse entry update in #618. |
| R1A15 | 1 | A | low | fixed | Synapse Runner Gate seam omits `plugin/skills/_shared/containment.sh` (kinds `molt` and `pr` only), and S2's verification ignores the existing `tests/policy/safety-design-decision-rule.json` its edit breaks. Fix: list containment.sh in #618's seam and the existing fixture in S2. |
| R1A16 | 1 | A | low | fixed | Council workflow says "It writes no file", but synapse writes `.hivemind/council-inputs-<token>.json` during the run. Fix: it writes only the runner member's inputs file, which council-member.sh deletes after reading. |
| R1B1 | 1 | B | medium | fixed | The runner member has no deadline or Bash timeout: run-review.sh's 570-second budget assumes a 600000 ms Bash call, and synapse runs with the default timeout. Fix: set the kernel deadline for opinion mode and the Bash timeout in synapse's prompt together, and test with a slow tool. |
| R1B2 | 1 | B | medium | fixed | No source for the council inputs-file token: the runner-gate token uses the facts file name, which the council lacks, and a script has no clock or randomness. Fix: setting mode prints a token the script makes, the path is built from it, and a test runs two councils at once in one checkout. |
| R1B3 | 1 | B | medium | fixed | The design-caller result is undefined: its `needs_user` value, keys and message, how the overlord hands `council_result` to the guide, and who builds a design decision's brief (`needs_user_fact`, `gate`). Fix: add a design result form and an overlord clause for it, and name the guide's conductor as the brief's producer. |
| R1B4 | 1 | B | medium | fixed | S2 claims skill checks prove eligibility and the per-invocation cap, which rest on the conductor's judgment. Fix: put eligibility and the per-invocation count in the council workflow for caller `design` and test that code. |
| R1B5 | 1 | B | medium | fixed | Unattended outcome lifecycle writes the park from `council_result` without resuming the delivery run, losing the run's journal (ADR-0045 decision 5), and an unanswered council approval prompt stalls a strain. Fix: resume the delivery run with a park reply so it ends through its own path, and state that S3 needs the strain settings to pre-approve `hivemind:council` or degrade without it. |
| R1B6 | 1 | B | low | fixed | Failure modes assume an unreachable Overseer model is distinguishable, but `agent()` returns null on any API error. Fix: a null from a member on a configured model re-runs once on Overseer's own model, then is dropped; test both paths. |
| R1B7 | 1 | B | low | fixed | A member's `option_id` is neither tied to the input's option ids nor bounded. Fix: the member schema takes an enum of the input's option ids; a member failing it is dropped. |
| R1B8 | 1 | B | low | fixed | Hand-off eligibility fits the brief within half of `noticeBudget()`, but the council result repeats the brief plus members, dissent and the rendered question in the same 7744 characters. Fix: bound the hand-off by the council result's worst-case size. |
| R1B9 | 1 | B | low | fixed | On a suspect council result the delivery run is never resumed, and the design does not say what the final report says about its branch and checkpoint commits. Fix: resume the delivery run with a terminal reply so its own stop reports them. |
| R1R1 | 1 | review | medium | fixed | Local review tool finding `bbe9ddd0`: council outcomes the Success Metrics need are discarded (results in memory only, splits resumed with the reply only, no-result reduced to `Council: none`). Fix: every consult outcome (taken, split, no result, suspect, launch failure) is journaled as one bounded decision-journal entry with caller, outcome and member provenance, and the Success Metrics are stated as computable from those entries and the veto lists; no new store. |

## Decisions taken, listed for veto

- R1A1 fix: the Convening rule and the overlord's council launch and result-relay clauses move into #618. Strong. Touches scope.
- R1A2 fix: the fresh hivemind:cerebrate gate read the council workflow requests is the producer's gate for both callers. Strong. Touches trust.
- R1A6 fix: the council derives its autonomy level itself, `default_level` until #607; ADR-0036 decision 8 and ADR-0045 decision 6 are not amended. Strong. Touches an ADR.
- R1A7 fix: the standard-delivery result and resume changes are recorded as ADR-0037 amendments in ADR-0047. Strong. Touches an ADR amendment.
- R1A10 fix: per-slice prose growth estimated with named cuts; any budget raise is asked at slicing. Strong. Touches scope.
- R1R1 fix: consult outcomes journaled as bounded decision-journal entries; no new store. Strong. Touches scope.
- From the design run on this pull request, D1 (own council workflow; the delivery script gains only a hand-off), D2 (only the unattended split park waits for #607), D3 (dissent and member details in a council-only result shape; the shared brief gains only `needs_user_fact`), D5 (one home per rule: PRD policy, design mechanism, ADR rationale, glossary terms). Each strong. D1 and D3 touch scope; D5 none of the listed kinds.
- The guide passes its consult count in each design hand-off, and the council's code checks eligibility and the cap (this fix run). Strong. Touches none of the listed kinds.
- A split reaches the delivery run as the council's code-built split line ahead of the user's verbatim reply (this fix run). Strong. Touches trust.
- Local review finding `453cb75a` fix: ADR-0048 decision 2 is amended in ADR-0047's Status; a council launch that does not run, or a failed council run, resumes the paused delivery run and is no Instinct takeover. Strong. Touches an ADR amendment.
- Local review finding `453cb75a` fix: ADR-0048 decision 6 is amended in ADR-0047's Status; consult outcomes that are not taken decisions are journaled. Strong. Touches an ADR amendment.
- The suspect and park reply forms carry member provenance (this fix run).

## Decisions asked

- The `needs_user_fact` absent rule (R1A9). Asked in design review round 1. The maintainer's answer: A, an absent field is never sent; only an explicit `false` convenes; its origin is R2B1 of the Idea to Ready review, not #627 answer Q6 A.
- Carried from the Idea to Ready review (`docs/initiatives/idea-to-ready/review-record.md`, Moved to #638 with the council): #627 answers Q2 A, Q3 A, Q4 A, Q6 A, Q7 A; and the PRD interrogation of 2026-11-29: UI no, member agent named Overseer, the council convenes in unattended runs.
