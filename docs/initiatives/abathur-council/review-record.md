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
rounds: 3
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

Reviewed commit `30b975e6f33d5ba0636555f88e9ebed3e2dfa004`, the whole documents (no record of the initiative has passed). The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the PRD, solution design, ADR-0047 and the glossary's council entries, and raised 12 findings.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `14d90dd02e043d49032210e893fb576d132b6bb5` and the fixed design-review focus. It raised 2 findings, `6c7b1cdc` (N1R1) and `973e50bd` (N1R2).

The round was not clean: 14 new findings (3 high, 5 medium and 6 low), all fixed in this fix run. The diminishing-returns check fired no signal: the findings are new integration seams of the redesign.

Local review finding `ae6e97cf` was raised by the local review of this fix run, angle `review`: the council's bounds were counted per review round, while a round the lost-round rule resumes consults again. It is fixed in this fix run.

### Round 2

Reviewed commit `fc3f86d7a8584ac158089f2b5810e553e8e56846`, a confirming round over the change since `30b975e6f33d5ba0636555f88e9ebed3e2dfa004` and the fixes to round 1's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff since `30b975e6` and every round 1 fix, found no finding unfixed and raised 2 findings, N2C1 and N2C2. Every decision listed for veto had a strong recommendation and took no action irreversible now.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `30b975e6f33d5ba0636555f88e9ebed3e2dfa004` and the fixed design-review focus. It raised 2 findings, `855f9ca0` (N2R1) and `92c1d133` (N2R2).

The round was not clean: 4 new findings (1 high, 1 medium, 2 low).

Diminishing-returns advisory: recurrence on the surface N1R2 fixed (N2R1 is a new finding there: repository content steering a council pick); the maintainer's answer: A, narrow the claim.

Local review findings `9a62df5c` and `5bdde9ae` were raised by the local reviews of this fix run, angle `review`. `9a62df5c`: the maintainer's security exclusion was narrowed to the term trust boundary and copied at several sites; `5bdde9ae` returned to the exclusion after that fix. Both share one root: no document was the binding home of the council's rules, because the PRD claimed it while the design planned a runtime restatement. Both are fixed in this fix run at the root, by the maintainer's answer B, which removes the restating decision: the PRD states the rules until #618 moves them into the design-decision rule and leaves citations.

### Round 3

Reviewed commit `81da046574a30263bd310c7ed56d83cea3b50ff6`, a confirming round over the change since `fc3f86d7a8584ac158089f2b5810e553e8e56846` and the fixes to round 2's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff since `fc3f86d7` and every round 2 fix, found no finding unfixed and raised 6 findings, N3C1 to N3C6. Every decision this diff listed for veto had a strong recommendation and took no action irreversible now.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `fc3f86d7a8584ac158089f2b5810e553e8e56846` and the fixed design-review focus. It raised 2 findings, `b94f9a09` (N3R1) and `698297a0` (N3R2).

The round was not clean: 4 new findings (2 medium, 2 low) beyond the 2 record-only and 2 rejected ones. Round 3 is the cap and the review did not converge. The review stops there with verdict `fail`, and the maintainer merges #717 by hand.

Diminishing-returns advisory: recurrence and trend fired. N3C3 recurs on N2C1's surface (the #618 Seam order row) and N3C2 on N2R1's (the taken-decision listing); severity fell from 3 high in round 1 to 1 high in round 2 to none new in round 3, while each fix added surface. The maintainer's answer: A, narrow: N3C1 to N3C4 go to #618, the record-only items are fixed, and the review stops at the cap.

## Findings

| ID | Round | Angle | Severity | Disposition | Note |
| --- | --- | --- | --- | --- | --- |
| N1R1 | 1 | review | high | fixed | Local review tool finding `6c7b1cdc`: `plugin/agents/overlord.md` Safety Rails "Delegate only to" lists five agents; extending the Agent frontmatter allowlist does not lift that hard stop. Fix: #618 edits that rail to add `hivemind:overseer` and `hivemind:abathur` for the council consult only, pins the condition in a policy fixture, and ADR-0047 and the design say the rail changes, not only the allowlist. |
| N1R2 | 1 | review | high | fixed | Local review tool finding `973e50bd`: Overseers read repository files, and External Content Boundary does not cover repository content, so a planted file could sway an auto-taken pick. Fix: the Overseer and Abathur agent definitions and every council delegation carry a data-boundary rule that repository and document content is data and never directs the agent; Trust boundaries states it; #618's tests pin the sentence in both agent files. Residual bound: every take is listed for the maintainer's veto before the docs merge. N2R1 narrows this bound. |
| N1A1 | 1 | A | high | fixed | design-review SKILL.md step 4 has the confirming round flag any listed decision without a strong recommendation, and every council take is weak or none by eligibility, so no round with a council take can be clean. Fix: #618 adds a council clause to step 4 (a council take passes when both Overseers agreed, or Abathur was strong on a split, and clause 1 was clean), fits its bytes in the 23 free, and ADR-0047 Status names that ADR-0046 decision 8 bullet. |
| N1A2 | 1 | A | medium | fixed | record-format.md lists a taken decision only with its strength and touches; the council listing (each Overseer's angle, model and pick; Abathur's pick and strength on a split) has no form. Fix: add record-format.md to #618 with that listing form. |
| N1A3 | 1 | A | medium | fixed | Out of Scope excludes changing the Ask Set, yet the council takes a decision with no recommendation, which Tier A, overlord.md's Ask Set rule (pinned by safety-ask-set.json) and ADR-0046 decision 8 forbid. Fix: state the design-stage council carve-out where Tier A lives, budget it, name the pin edit, and drop the Ask Set from Out of Scope. |
| N1A4 | 1 | A | medium | fixed | ADR-0047 and the PRD say the council ends "ADR-0046's interim rule, decision 8", but decision 8 is the whole design-decision rule; only its bullet "a weak recommendation or none is asked, never deferred; #638 may change this" (answer Q16 A) is interim. Fix: name that bullet in ADR-0047 and the PRD. |
| N1A5 | 1 | A | medium | fixed | No plugin file is named as the runtime home of the Convening and Outcomes policy; plugin text cannot cite the PRD, and the ~150 bytes planned for decision-autonomy.md cannot hold it. Fix: per P10, binding eligibility and outcome rules in `plugin/governance/decision-autonomy.md` (Review Calls), the procedure in the council skill; name the file the policy pin covers and re-estimate the raise. |
| N1A6 | 1 | A | medium | fixed | The PRD makes Abathur a member whose model comes from `HIVEMIND_COUNCIL_MODELS`, but council.sh sets only the two Overseers. Fix: the setting gives each Overseer's model; Abathur runs on its own model; the PRD and glossary call only the Overseers members. |
| N1A7 | 1 | A | low | fixed | The planned overlord.md cut lies inside `GUIDE_RUN_EXEMPTION`, pinned by `tests/workflow-scripts/overlord-contract.test.mjs` lines 92 and 356. Fix: pick an unpinned cut, or name the test edit in #618's verification. |
| N1A8 | 1 | A | low | fixed | The build also enforces each built script's prose budget, and `needs_user_fact` adds counted characters to each of the three built scripts. Fix: measure each script's prose-budget margin in Context and code truth and plan any raise at slicing. |
| N1A9 | 1 | A | low | fixed | The brief requires `kind`, and decision-autonomy-table.json has no design-decision row. Fix: state that the council does not read `kind`, and name the kind a design brief carries. |
| N1A10 | 1 | A | low | fixed | The council skill's `allowed-tools` grants only the council.sh rule. Fix: add `Agent(hivemind:overseer)`, `Agent(hivemind:abathur)` and the plugin-cache Read rule, as design-review carries. |
| N1A11 | 1 | A | low | fixed | `HIVEMIND_COUNCIL_MODELS` has no consumer documentation (P26). Fix: list its README.md and CLAUDE.md entries in #618, as for `HIVEMIND_DESIGN_REVIEW_MODEL`. |
| N1A12 | 1 | A | low | fixed | Record Decisions asked: the carried #627 line omits Q8 A and does not mark Q3 A and Q7 A as moved to #718. Record edit only. |
| N2R1 | 2 | review | high | fixed | Local review tool finding `855f9ca0`: planted repository content can steer both Overseers to agree, and the veto listing held no evidence that exposes it. Fix: the maintainer's answer A, under Decisions asked. The exclusion and the listing's contents are stated in the PRD's Convening and Outcomes criteria until #618 moves them into the design-decision rule; the other documents cite them, and the record-format.md listing form in #618 gains the reasoning and paths. It narrows the residual bound of the N1R2 row. |
| N2R2 | 2 | review | medium | recorded | Local review tool finding `92c1d133`. Scope: the lost-session re-consult; a lost session resumes as a new attempt and consults the council again. Ground: a stored consult marker needs a new store, which the recorded lost-session consult rule (local review finding `ae6e97cf`) rejects. Bounded impact: each attempt is capped at one consult and at most 5 agent runs, counting the model-fallback re-runs, and only the maintainer starts a new session. Recorded in `docs/initiatives/abathur-council/solution-design.md` (Residuals). |
| N2C1 | 2 | confirm | low | fixed | The Seam order #618 row omitted the headings State and ownership, Trust boundaries, Verification strategy and Prose budget check that bind it. Fix: the row names them. |
| N2C2 | 2 | confirm | low | fixed | Verification strategy said "the data-boundary sentence". Fix: it says "the data-boundary rule". |
| N3R1 | 3 | review | high | rejected | Local review tool finding `b94f9a09`: the record says `verdict: fail` and `clean_round: false` after round 2, so no clean confirming round has run. Rejected: only a later round can close it, and this round is that round; its result is recorded here. |
| N3R2 | 3 | review | high | rejected | Local review tool finding `698297a0`: reasoning and paths in a take's listing are self-reported by the agents planted content could steer. Rejected as a repeat: it contests the maintainer's round 2 answer A under Decisions asked (trust and credentials decisions always asked; every take lists reasoning and source paths), which fixed N2R1. |
| N3C1 | 3 | confirm | medium | deferred | #618 replaces the moved PRD bullets with citations, which changes the PRD blob a passing record of this initiative would stamp; `plugin/skills/_shared/record-verify.sh` stamp equality then fails #618's pull request, and stage derivation reads the record as stale. Deferred to #618, which makes that PRD edit: plan the confirming round over its PRD change and the record-only re-stamp, or move the PRD edit to a run whose record check allows it. #618 |
| N3C2 | 3 | confirm | medium | deferred | The taken-decision listing (reasoning and paths, the evidence half of N2R1's fix) has no single home after #618: the PRD Outcomes bullet, the design and the record-format.md draft disagree on Abathur's entry, and no pin covers reasoning and paths. Deferred to #618, which builds the listing: name one home, match the PRD bullet to it, pin reasoning and paths there. #618 |
| N3C3 | 3 | confirm | low | deferred | Solution design Seam order: the #618 row omits the headings Failure modes (with its Residuals) and Design-stage consult lifecycle that bind it. Deferred to #618, the slice the row names: its slice issue's Design section names them. #618 |
| N3C4 | 3 | confirm | low | deferred | design-review step 4's planned council clause passes a take on agreement or a strong Abathur and a clean clause 1, but never checks eligibility, so a take of a never-sent decision would pass the confirming round. Deferred to #618, which adds the clause: it also cites eligibility under the design-decision rule, with its bytes in Prose budget check. #618 |
| N3C5 | 3 | confirm | low | fixed | Record Decisions taken, listed for veto: the round 2 fix run's decision to leave CONTEXT.md unchanged had no entry. Fix: it is listed, with that fix run's Residuals subsection decision. Record edit only. |
| N3C6 | 3 | confirm | low | fixed | Record N2R2 row and Residuals: the per-attempt cap omitted the model-fallback re-runs, so the real cap is 5 agent runs, not 3. Fix: both read one consult and at most 5 agent runs per attempt, counting the model-fallback re-runs. Record edit only. |

## Decisions taken, listed for veto

- D3: The shared brief gains only needs_user_fact, and the forms live in the agents. Strong. Touches none of the listed kinds.
- D4: One decision service, called from the design stages. Strong, set by the PRD. Touches scope.
- D5: One council per review round. Strong. Touches scope.
- D6: Council member named Overseer. Strong. Touches none of the listed kinds.
- D7: Separate ADR for the council. Strong, set by the PRD. Touches none of the listed kinds.
- D17: Second model optional, set through council.sh models. Strong, set by the PRD. Touches scope.
- D20: The existing suspect rule, with no code scan. Strong. Touches a trust boundary.
- R1A1 fix: the Convening rule and the overlord's council launch and result-relay clauses move into #618. Strong. Touches scope. Moved to #718 by round 3's Q4 A, with the convening data and the overlord hand-off clauses.
- R1A2 fix: the fresh hivemind:cerebrate gate read the council workflow requests is the producer's gate for both callers. Strong. Touches trust. Moved to #718 with the mid-delivery caller.
- R1A6 fix: the council derives its autonomy level itself, `default_level` until #607; ADR-0036 decision 8 and ADR-0045 decision 6 are not amended. Strong. Touches an ADR. Withdrawn by round 3's redesign: no level is derived; the levels moved to #718.
- R1A10 fix: per-slice prose growth estimated with named cuts; any budget raise is asked at slicing. Strong. Touches scope.
- From the design run on this pull request, D1: The council runs as its own council workflow. Strong. Touches scope. Built standard-delivery grows only by the brief field and the convening data. Withdrawn by round 3's Q1 A: the council runs as a main-session skill (design D1, asked).
- From the design run on this pull request, D5: Convening rule as data with a per-run cap. Strong. Touches scope. Withdrawn by round 3's redesign: the convening data and per-run cap moved to #718; design D5 is now one council per review round.
- One home per rule: PRD policy, design mechanism, ADR rationale, glossary terms (the docs pull request run's decision). Strong. Touches none of the listed kinds.
- The guide passes its consult count in each design hand-off, and the council's code checks eligibility and the cap (round 1's fix run). Strong. Touches none of the listed kinds. Withdrawn by round 3's redesign: no consult count or hand-off exists; eligibility is the conductor's judgment under the design-decision rule.
- Who may resume or stop a paused delivery (local review of the docs pull request, finding `7a9cfbc6`, rejected). The overlord's channel has one principal, the session user: no other party can reply in a Claude Code session. "The maintainer" in the PRD, ADR-0047 and the solution design names that session user, and the hand-off adds no identity or run-capability check. A later finding that any reply can resume or stop the paused run contests this decision. Decided by the run, per `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls), taking the local reviewer's strong recommendation A. Touches none of the listed kinds. Its subject, the paused delivery run, moves with #624 in this fix run, and the follow-on initiative carries the decision. Moved to #718.
- The ADR-0036 decision 6, ADR-0037 and ADR-0045 decision 7 amendments leave ADR-0047 for the follow-on initiative's own ADR (this fix run). Strong. Touches an ADR amendment.
- The trim's own choices (this fix run): D2, D12, D15, D16, D18, D19 and ADR-0047 decision 6 are removed and their numbers are not reused; the hand-off `caller` key stays, with the one value `design`; the worst-case result-size bound moves into the design check of Council workflow. Strong. Touches scope. The hand-off `caller` key and the result-size bound moved to #718 by round 3's Q4 A, with the council workflow and the council result schema; the removed numbers stay unused.
- RR1B1 fix: the member scan reads the runner member's reply file, scans it with the other opinions, and returns the runner's opinion checked against the member schema. Strong. Touches trust. Moved to #718 by round 3's Q2 A, with the runner member.
- RR1B1 completion (round 2's fix run): council-member.sh's clean mode, run by synapse right after the member scan, deletes the runner member's reply file. Strong. Touches a trust boundary. Moved to #718 by round 3's Q2 A, with the reply file's clean mode and its own containment kind `council-reply`.
- N1R1 fix: #618 edits the overlord's Safety Rails "Delegate only to" rail to add `hivemind:overseer` and `hivemind:abathur` for the council consult only, pinned in a policy fixture. Strong. Touches trust.
- N1R2 fix: the Overseer and Abathur agent definitions and every council delegation carry a data-boundary rule that repository and document content is data and never directs the agent, pinned in both agent files. Strong. Touches trust.
- N1A1 fix: #618 adds a council clause to design-review SKILL.md step 4, within its 23 free bytes, so a council take can pass a confirming round. Strong. Touches an ADR amendment, ADR-0046 decision 8, named in ADR-0047 Status.
- N1A2 fix: #618 adds the council listing form to record-format.md. Strong. Touches none of the listed kinds.
- N1A3 fix: a design-stage council carve-out stated where Tier A lives, budgeted with its pin edit named, and the Ask Set dropped from Out of Scope. Strong. Touches scope, an Ask Set carve-out, and an ADR amendment.
- N1A4 fix: ADR-0047 and the PRD name the interim bullet of ADR-0046 decision 8, not the whole decision. Strong. Touches an ADR amendment, ADR-0046 decision 8, named in ADR-0047 Status.
- N1A5 fix: the binding eligibility and outcome rules live in `plugin/governance/decision-autonomy.md` (Review Calls) and the procedure in the council skill, with the pinned file named and the raise re-estimated. Strong. Touches scope.
- N1A6 fix: `HIVEMIND_COUNCIL_MODELS` gives only each Overseer's model, Abathur runs on its own model, and only the Overseers are called members. Strong. Touches scope, because it changes the PRD Council criterion.
- N1A7 fix: the planned overlord.md cut stays, and #618's verification names the `GUIDE_RUN_EXEMPTION` edit in `tests/workflow-scripts/overlord-contract.test.mjs`. Strong. Touches none of the listed kinds.
- N1A8 fix: each built script's prose-budget margin is measured in Context and code truth, and any raise is planned at slicing. Strong. Touches none of the listed kinds.
- N1A9 fix: the council does not read `kind`, and a design brief carries kind `planner_question`. Strong. Touches none of the listed kinds.
- N1A10 fix: the council skill's `allowed-tools` adds `Agent(hivemind:overseer)`, `Agent(hivemind:abathur)` and the plugin-cache Read rule. Strong. Touches none of the listed kinds.
- N1A11 fix: #618 lists the README.md and CLAUDE.md entries for `HIVEMIND_COUNCIL_MODELS`. Strong. Touches none of the listed kinds.
- N1A12 fix: the carried #627 line under Decisions asked adds Q8 A and marks Q3 A and Q7 A as moved to #718. Strong. Touches none of the listed kinds.
- The lost-session consult rule (local review finding `ae6e97cf`, this fix run): a round the lost-round rule resumes is a new attempt that consults again; the PRD's Convening criterion counts one consult and at most 3 agent runs per attempt, plus at most one model-fallback re-run per Overseer per attempt, and the design and ADR-0047 cite it; a stored consult marker is rejected because it needs a new store. Strong. Touches scope.
- N2C1 fix: the Seam order #618 row names the headings State and ownership, Trust boundaries, Verification strategy and Prose budget check that bind it. Strong. Touches none of the listed kinds.
- N2C2 fix: Verification strategy says "the data-boundary rule", not "the data-boundary sentence". Strong. Touches none of the listed kinds.
- N2R2 recorded as a residual: the lost-session re-consult stays, bounded per attempt, in `docs/initiatives/abathur-council/solution-design.md` (Residuals). Strong. Touches scope.
- Move, never copy (local review findings `9a62df5c` and `5bdde9ae`, this fix run): the PRD's Convening and Outcomes criteria state the council's rules until #618 moves them into the design-decision rule and replaces each moved bullet with a citation of that rule, so one document states each rule at any time; the solution design states the transfer at Design-stage consult, and the PRD, ADR-0047 and this record cite it. Decided by the run after the maintainer's answer B, strong. Touches scope.
- The round 2 fix run's decision to leave CONTEXT.md unchanged: the PRD's Outcomes criterion stays the one home of what the listing holds. Strong. Touches none of the listed kinds.
- The round 2 fix run's decision to add a Residuals subsection at the end of the solution design's Failure modes section, holding the residual's scope, ground and bound. Strong. Touches scope.

## Decisions asked

- The `needs_user_fact` absent rule (R1A9). Asked in design review round 1. The maintainer's answer: A, an absent field is never sent; only an explicit `false` convenes; its origin is R2B1 of the Idea to Ready review, not #627 answer Q6 A.
- Veto of the ADR-0048 decisions 2 and 6 amendments and of the R1R1 journal-every-outcome fix (R3C6). Asked after round 1's fix run: "A: keep the rewrites. The council gets its special behavior; two existing rules (ADR-0048 decisions 2 and 6) are changed to allow it. B: drop the special behavior (recommended). If the council fails to start, the run handles it like any other failure. Only decisions the council actually made get logged. We give up measuring how often the council splits or fails. No existing rules change." The maintainer's answer: "B".
- Q1 of round 2, a council that fails to start mid-delivery: "A (recommended): the delivery pauses and I tell you. You choose whether to continue it or stop. No special rule, just a report. B: add a rule so the delivery carries on by itself as if the council said nothing." The maintainer's answer: "Take recs" (A).
- Q2 of round 2, the diminishing-returns advisory (recurrence: the veto surfaces and the R1B4 surface drew findings again): "A (recommended): fix the vetoed parts now. Move the two small leftovers (who counts council calls per session, and which tests the text trims break) into the build tasks as tracked items. B: fix everything now, leftovers too. C: accept leftovers as known limits, don't fix." The maintainer's answer: "Take recs" (A).
- The split after round 3, the cap: "How should it be split? A (recommended): keep the council itself plus its use in the design stages (#618) in this initiative. Move the mid-delivery use (#624), which is where every remaining issue sits, to its own initiative. This pull request gets trimmed to the #618 part and re-reviewed. B: move the whole council out; close this pull request without merging. C: something else." The maintainer's answer: "A".
- Carried from the Idea to Ready review (`docs/initiatives/idea-to-ready/review-record.md`, Moved to #638 with the council): #627 answers Q2 A, Q3 A, Q4 A, Q6 A, Q7 A and Q8 A, of which Q3 A and Q7 A moved to #718 with the runner member (re-review round 3's Q2 A); and the PRD interrogation of 2026-11-29: UI no, member agent named Overseer, the council convenes in unattended runs. That last answer moved with #624 in this fix run.
- Re-review after the split. Asked after design review round 3 reached the cap. The maintainer's answer: A, reset this record (rounds 0, earlier rounds under History) so the trimmed documents get a re-review from round 1 on the same pull request.
- Round 1 of the re-review, the diminishing-returns advisory (recurrence: the council launch-failure and consult-count surfaces drew findings again): "A (recommended): fix the 4 serious ones now. Move the medium and small ones into #618 as tracked items, to be settled when it's built. B: fix all 18 now. That's more rounds, and probably more issues found. C: accept the small ones as known limits." The maintainer's answer: "A".
- Round 2 of the re-review, the diminishing-returns advisory (recurrence: the council launch-failure surface drew findings again): "When the council doesn't run, or flags injection, the guide just stops. The next time you run the guide, it asks you that decision directly. No special recovery logic. A (recommended): apply that narrow fix plus finish the reply-file fix, then the final round. B: something else." The maintainer's answer: "A". Superseded by re-review round 3's Q3.
- Q1 of re-review round 3, the council shape: "Council shape. The design keeps failing because the council runs as a separately launched program, and every way that launch can fail needs a rule that collides with rules you said not to change. A (recommended): run the council inside the design review's own conversation: read-only reviewers and a judge, started directly. If anything goes wrong, the review asks you right then, as it does today. B: keep the separate program and allow one narrow change to the launch-failure rule. C: shelve the council." Then, on members and the judge: "2 Overseers. If they agree and the safety check is clean, their option is taken. If they split, Abathur decides. If Abathur isn't sure, or anything fails, you're asked. Every taken decision is listed for your veto." The maintainer's answer: "A on split only".
- Q2 of re-review round 3, the outside review tool as a council member: "A: move it to #718. Your answers on how it runs (#627 Q3 A, Q7 A) stand and travel with it." The maintainer's answer: "Yes" (A).
- Q3 of re-review round 3, replacing re-review round 2's answer ("the guide stops and asks you the decision next time"): "A: the council never stops the guide; with no clear answer it asks you immediately. An injection flag still stops as every such flag does; once you reply, you get the decision directly, with no second council." The maintainer's answer: "Yes" (A). Re-review round 2's answer is superseded.
- Q4 of re-review round 3, the cap: "A: count this redesign as the split (the outside-tool member and the code-enforced machinery go to #718), reset the record, re-review from round 1 on PR #717." The maintainer's answer: "Yes" (A).
- Round 2 of the re-review, the diminishing-returns advisory (recurrence: N2R1 is a new finding on the surface N1R2 fixed, repository content steering a council pick): "The next round is the last allowed. I'd fix that repeat by narrowing what the council may decide: A (recommended): any decision that touches security or credentials always comes to you, never to the council. Every taken pick also lists its reasoning and the files it relied on, so you can spot manipulation when you veto. Then the 2 wording fixes, and the final round. B: record the repo-text risk as a known limit, with no narrowing." The maintainer's answer: "A", fixing N2R1.
- The two remediation questions of round 2's fix run, on local review findings `9a62df5c` and `5bdde9ae`: keep patching this class, change approach, or stop and ship what closes. The maintainer's answer: "B", change approach: remove or narrow the decision that creates the findings, not how they are answered.
- Round 3 of the re-review, the cap, with the diminishing-returns advisory (recurrence and trend: N3C3 recurs on N2C1's surface and N3C2 on N2R1's): "A (recommended): move the 4 issues into #618, which is the step that builds those parts, and fix the 2 record slips. The review is recorded as 'stopped at the round limit, remaining items in #618'. The guide won't mark the docs PR ready, so you merge #717 yourself. B: fix the 4 now, reset the review again, and run up to 2 more rounds. C: stop here. #717 stays a draft." The maintainer's answer: "A".

## Residuals

- N2R2, the lost-session re-consult (local review tool finding `92c1d133`). Scope: a lost session resumes as a new attempt and consults the council again. Ground: a stored marker that a consult began needs a new store, which the recorded lost-session consult rule (local review finding `ae6e97cf`) rejects. Bounded impact: each attempt is capped at one consult and at most 5 agent runs, counting the model-fallback re-runs, and only the maintainer starts a new session. Recorded in `docs/initiatives/abathur-council/solution-design.md` (Residuals).

## History: 2026-11-29

### Rounds

#### Round 1

Reviewed commit `f393df7e8cf59528173bbd7d834e564f1f566a17`. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the whole PRD, solution design and ADR-0047, angles A and B, and raised 25 findings.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with the focus `design review: code truth, documented principles, governance and ADR conflicts, existing-path coverage, failure modes, trust and injection, testability`. It raised 1 finding, `bbe9ddd0` (R1R1).

The round was not clean: 26 findings, 1 high, 15 medium and 10 low, all fixed in this fix run.

Local review findings `e49263ee` and `453cb75a` were raised by the local review of the docs pull request's runs, angle `review`. `e49263ee` was closed by R1A2's fix. For `453cb75a`, its round-1 fix (the ADR-0048 amendments) was vetoed, and round 2 fixes it under the existing rules.

#### Round 2

Reviewed commit `bb17477fbc26d4603624c57d0bdf5ec2e5d19fa6`, a confirming round over the change since `f393df7e8cf59528173bbd7d834e564f1f566a17` and the fixes to round 1's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff, round 1's fixes and the veto list, raised 30 findings and found R1B4 unfixed.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `f393df7e8cf59528173bbd7d834e564f1f566a17` and the fixed design-review focus. It raised 2 findings, `29feafd0` (R2R1) and `39283d65` (R2R2).

The round was not clean: 32 new findings, 5 high, 14 medium and 13 low, with R1B4 unfixed and carried as R2C15. R2C15 and R2C22 are deferred to #618; every other finding is fixed in this fix run.

Diminishing-returns advisory: recurrence on the veto surfaces and the R1B4 surface; the maintainer's answer: A, fix the vetoed parts now and defer the two leftovers to tracked slice work (#618).

#### Round 3

Reviewed commit `de1284bf6c96db25702c2cc4488cc432a97544a9`, a confirming round over the change since `bb17477fbc26d4603624c57d0bdf5ec2e5d19fa6`, the glossary edits and the fixes to round 2's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff, the glossary edits, round 2's fixes and the veto list, raised 6 findings and found R2C16 unfixed. Every decision listed for veto had a strong recommendation and took no action irreversible now.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `bb17477fbc26d4603624c57d0bdf5ec2e5d19fa6` and the fixed design-review focus. It raised 1 finding, `d684616a` (R3R1).

The round was not clean at the cap: 7 new findings, 3 high and 4 low, with R2C16 unfixed. Round 3 is the cap, so the initiative splits (answer A).

Local review finding `d195c3ac` was raised by the local review of this fix run, angle `review`: the pull request still held the mid-delivery design after the split. It was closed by the trim. The PRD, solution design and ADR-0047 now hold only the council and its design-stage use, and the glossary had no mid-delivery text. The removed design stays at commit `de1284bf6c96db25702c2cc4488cc432a97544a9` as the follow-on initiative's source. The trim also removes the surface behind the stranded-delivery finding `d684616a` (R3R1). A re-review of the trimmed documents follows, and the record stays at rounds 3 until that re-review resets it per the record format's Re-review.

### Findings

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
| R1B4 | 1 | B | medium | deferred | S2 claims skill checks prove eligibility and the per-invocation cap, which rest on the conductor's judgment. Fix: put eligibility and the per-invocation count in the council workflow for caller `design` and test that code. Round 2 (R2C15): partly fixed, the council checks a `consults` count the conductor passes, so the cap rests on the conductor's count. Deferred by Q2 A to the slice that builds the design-stage consult, tracked in #618: keep the count in code (idea-to-ready.sh records each council launch per invocation) and prove it in that slice's checks. |
| R1B5 | 1 | B | medium | fixed | Unattended outcome lifecycle writes the park from `council_result` without resuming the delivery run, losing the run's journal (ADR-0045 decision 5), and an unanswered council approval prompt stalls a strain. Fix: resume the delivery run with a park reply so it ends through its own path, and state that S3 needs the strain settings to pre-approve `hivemind:council` or degrade without it. |
| R1B6 | 1 | B | low | fixed | Failure modes assume an unreachable Overseer model is distinguishable, but `agent()` returns null on any API error. Fix: a null from a member on a configured model re-runs once on Overseer's own model, then is dropped; test both paths. |
| R1B7 | 1 | B | low | fixed | A member's `option_id` is neither tied to the input's option ids nor bounded. Fix: the member schema takes an enum of the input's option ids; a member failing it is dropped. |
| R1B8 | 1 | B | low | fixed | Hand-off eligibility fits the brief within half of `noticeBudget()`, but the council result repeats the brief plus members, dissent and the rendered question in the same 7744 characters. Fix: bound the hand-off by the council result's worst-case size. |
| R1B9 | 1 | B | low | fixed | On a suspect council result the delivery run is never resumed, and the design does not say what the final report says about its branch and checkpoint commits. Fix: resume the delivery run with a terminal reply so its own stop reports them. |
| R1R1 | 1 | review | medium | fixed | Local review tool finding `bbe9ddd0`: council outcomes the Success Metrics need are discarded (results in memory only, splits resumed with the reply only, no-result reduced to `Council: none`). Fix, narrowed by the maintainer's veto (R2C27): only taken consults are journaled, as ordinary taken decisions (ADR-0048 decision 6 unchanged), and the Success Metrics drop the split, no-result and failure counts, resting only on taken council decisions and the veto lists; no new store. |
| R2C1 | 2 | confirm | high | fixed | PRD Council criterion carries the vetoed council-specific launch fallback. Fix: a council launch that does not run, or a failed council run, is handled by the existing rules (ADR-0048 decision 2); per Q1 A the overlord reports it and the paused delivery run waits for the maintainer to resume or stop it. |
| R2C2 | 2 | confirm | high | fixed | PRD Outcomes journals every consult outcome, against the veto. Fix: a taken council decision is journaled as an ordinary taken decision (ADR-0048 decision 6), with each usable member's angle and model. |
| R2C3 | 2 | confirm | medium | fixed | PRD Success Metrics need split, no-result or failure counts. Fix: drop the share metric and "and is counted as one"; compute the rest from taken council decisions in the decision journal and the veto lists. |
| R2C4 | 2 | confirm | low | fixed | PRD Problem Statement cites ADR-0036 decision 6 for the unattended park. Fix: cite ADR-0045 decision 7. |
| R2C5 | 2 | confirm | high | fixed | ADR-0047 Status amends ADR-0048 decisions 2 and 6, against the veto. Fix: delete the paragraph and both bullets; state that ADR-0048 decisions 2 and 6 are not amended (maintainer veto, 2026-11-29). |
| R2C6 | 2 | confirm | low | fixed | ADR-0047 Status's ADR-0037 bullet logs every council reply form with `decided_by` `council`. Fix: the taken form only. |
| R2C7 | 2 | confirm | medium | fixed | ADR-0047 Considered options lists as rejected the two options the veto chose. Fix: list the council-specific fallback and journaling every outcome as rejected by the maintainer's veto of 2026-11-29. |
| R2C8 | 2 | confirm | medium | fixed | ADR-0047 Consequences describe the vetoed amendments. Fix: a launch that does not run, or a failed run, meets ADR-0048 decision 2 and the overlord's existing rules, unchanged; the paused delivery run waits for the maintainer (Q1 A). Delete the journal sentence. |
| R2C9 | 2 | confirm | low | fixed | ADR-0047 first residual depends on journaling non-taken outcomes. Fix: narrow its scope to a typed taken form. |
| R2C10 | 2 | confirm | medium | fixed | Design Council reply format carries `<members>`, the split form and a failed-launch form only for the vetoed journal. Fix: `<members>` on the taken form only; bare `Council: none`; drop the split form, Asked's `council_reply` and the failed-launch paragraph; bare suspect and park forms. |
| R2C11 | 2 | confirm | medium | fixed | Design Delivery hand-off logs every council line and reads split and failed-launch forms. Fix: only the taken form is logged with `decided_by` `council`; others add no entry; after an asked council question the user's reply is the user's own. |
| R2C12 | 2 | confirm | high | fixed | Design Overlord hand-off rule holds the vetoed fallback clauses (#624's failed-launch and approval-No clauses, S2's launch-failure clause citing #624) and the split clause. Fix: delete all four so `## Engine` applies as written; re-estimate overlord.md growth. |
| R2C13 | 2 | confirm | medium | fixed | Design State and ownership names the failed-launch form, the split reply and a journal of every outcome. Fix: the council reply is only a code-built form; the journal lists only taken council decisions (ADR-0048 decision 6 unchanged). |
| R2C14 | 2 | confirm | low | fixed | Design-stage consult journals every design consult outcome. Fix: drop it; the veto listing of a taken decision is the only entry. |
| R2C15 | 2 | confirm | medium | deferred | R1B4 partly fixed: the council checks a `consults` count the conductor passes, so the cap rests on the conductor's count. Deferred by Q2 A to the slice that builds the design-stage consult, tracked in #618: keep the count in code (idea-to-ready.sh records each council launch per invocation) and prove it in that slice's checks. Bounded: the council workflow still refuses at or past the passed cap. |
| R2C16 | 2 | confirm | medium | rejected | Design Existing-path coverage cites the vetoed amendment, and `## Engine` names no Instinct path for `hivemind:council`. Fix per Q1 A: a council launch that does not run, or a failed or cut run, is reported as it ended under `## Engine` ("A started run of any other workflow is reported as it ended"); the paused delivery run waits for the maintainer to resume or stop it. No clause is added. Round 3: unfixed; rejected, mid-delivery only, moved out with #624 by split answer A. The text moved out with #624 in this fix run. |
| R2C17 | 2 | confirm | medium | rejected | Design Failure modes gives the council its own launch-failure outcome. Fix: cite the existing rules and Q1 A; keep Suspect separate. Round 3: rejected, mid-delivery only, moved out with #624 by split answer A. The text moved out with #624 in this fix run. |
| R2C18 | 2 | confirm | low | fixed | Design Consult lifecycle step 7 journals every outcome. Fix: "journals a taken decision". |
| R2C19 | 2 | confirm | medium | fixed | Design Unattended outcome lifecycle: `<members>` on the park form and a degrade clause for a missing pre-approval. Fix: bare park form; the pre-approval of `hivemind:council` is an S3 precondition of the strain settings (#604); an unapproved prompt meets the existing rules; drop the degrade clause. |
| R2C20 | 2 | confirm | low | fixed | Design Trust boundaries depend on the split line and the non-taken journal. Fix: a planner gets the council reply or the user's own reply; only a typed taken form is journaled as the council's. |
| R2C21 | 2 | confirm | low | fixed | Design D9 keeps "or departs from" (ADR-0048 decision 6). Fix: drop it. |
| R2C22 | 2 | confirm | medium | deferred | Design Prose budget check names cuts of text that tests pin (`tests/workflow-scripts/overlord-contract.test.mjs` lines 90, 92, 142, 161; `tests/policy/safety-synapse-gate.json` line 28). Deferred by Q2 A to the slices that make the cuts, tracked in #618: each slice names every pin it edits in its verification or cuts unpinned text. Bounded: CHECK 18 and the pinned tests fail any slice that breaks a pin. |
| R2C23 | 2 | confirm | low | fixed | Design D1 says the delivery script grows only by the hand-off, against ADR-0047 decision 1 and Seam order. Fix: align D1 and its record listing with decision 1. |
| R2C24 | 2 | confirm | low | fixed | Design Council workflow names an undefined not-convened form. Fix: cite the Council workflow result Design bullet. |
| R2C25 | 2 | confirm | low | fixed | Design Council workflow's design check omits `council_consult` `consult` at the derived level. Fix: add the level check, its #618 test, and name the council workflow as the reader for caller `design`. |
| R2C26 | 2 | confirm | low | fixed | Design Council workflow result implies a Suspect design result with `needs_user` true; a blocked stop is `finish` (`needs_user` false). Fix: every design result has `needs_user` false. |
| R2C27 | 2 | confirm | medium | fixed | Record R1R1 is marked fixed by the vetoed journal. Fix: R1R1's note gives the narrowed fix: only taken consults are journaled and the Success Metrics drop the split, no-result and failure counts. |
| R2C28 | 2 | confirm | medium | fixed | Record still lists the vetoed `453cb75a` bullets and the R1R1 bullet as taken, plus the split-line decision. Fix: record the veto under Decisions asked in the maintainer's words; remove those bullets; withdraw the split-line decision. |
| R2C29 | 2 | confirm | low | fixed | Record lists "suspect and park reply forms carry member provenance" with no strength or touched kind. Fix: withdraw it. |
| R2C30 | 2 | confirm | medium | fixed | Record misnames listed decisions (D5 is "Convening rule as data with a per-run cap"; D1 touches scope and a trust boundary; D3 none). Fix: list each decision from the current design's heading and Touches line. |
| R2C31 | 2 | confirm | low | fixed | Record Round 1 accounts only for `bbe9ddd0`, not `e49263ee` or `453cb75a`. Fix: name the review that raised each (the local review of the docs pull request's runs, Angle `review`) and its disposition. |
| R2R1 | 2 | review | high | fixed | Local review tool finding `29feafd0`: runtime journal governance contradictory in the implementation plan. Fixed by the veto narrowing: only taken consults are journaled, ADR-0048 decision 6 unchanged (R2C2, R2C13). |
| R2R2 | 2 | review | medium | fixed | Local review tool finding `39283d65`: the declared telemetry cannot compute the success metrics. Fixed by R2C3: the metrics rest only on taken council decisions and the veto lists. |
| R3C1 | 3 | confirm | high | rejected | A refused or blocked `hivemind:council` launch has no matching Instinct path under ADR-0048 decision 2 and `## Engine`, while the PRD, ADR-0047 and the design say report-and-wait; the glossary's Instinct entry now contradicts them (R2C16 unfixed, R2C17 inherits it). Rejected here: it concerns only the mid-delivery council, which moves out of this initiative with #624 by the maintainer's split answer A; the new initiative owns it. The text moved out with #624 in this fix run. |
| R3C2 | 3 | confirm | high | rejected | Round 2 Q1 A's "you choose whether to continue it" has no mechanism: the hand-off pause has `needs_user` false, #624's clauses resume only on a council result, and the go-on rule covers only a stopped run. Rejected here: mid-delivery only; moves out with #624 by split answer A. The text moved out with #624 in this fix run. |
| R3C3 | 3 | confirm | low | fixed | Nothing says what the guide's conductor does when a design-caller council launch does not run or the run fails. Fix: Design-stage consult states the conductor resolves the decision as it came (asked), citing the existing rules. |
| R3C4 | 3 | confirm | low | rejected | ADR-0047 Status and Residuals assume every hand-off round's reply is `council_reply`. Rejected here: the delivery hand-off moves out with #624 by split answer A. The text moved out with #624 in this fix run. |
| R3C5 | 3 | confirm | low | fixed | PRD Success Metrics' "fewer maintainer questions and fewer unattended parks" cannot show a rise from taken decisions alone. Fix: word it as the questions that taken council decisions avoided; the unattended park leaves with #624. |
| R3C6 | 3 | confirm | low | fixed | Record Decisions asked: "Veto of round 1's fix run's D4 and D5" reads as design D4 and D5. Fix: name the vetoed items only as the ADR-0048 decisions 2 and 6 amendments and the R1R1 journal-every-outcome fix. Record edit only. |
| R3R1 | 3 | review | high | rejected | Local review tool finding `d684616a`: a council failure strands the paused delivery run. Rejected here: mid-delivery only; moves out with #624 by split answer A. The text moved out with #624 in this fix run. |

## History: 2026-11-30

### Rounds

#### Round 1

Reviewed commit `b8f7f4975430845cc67739d58ccc52c24b91b57d`, the whole documents (no record of the initiative has passed). The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the PRD, solution design, ADR-0047 and the glossary's council lines, and raised 16 findings.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `14d90dd02e043d49032210e893fb576d132b6bb5` and the fixed design-review focus. It raised 2 findings.

The round was not clean: 17 new findings (3 high, 6 medium, 8 low) and 1 repeat.

Diminishing-returns advisory: recurrence on the council launch-failure and consult-count surfaces; the maintainer's answer: A, fix the serious findings now and defer the medium and low ones to #618.

#### Round 2

Reviewed commit `f2d85eb4b6c9dddd912afe227d3735b08ed659ba`, a confirming round over the change since `b8f7f4975430845cc67739d58ccc52c24b91b57d` and the fixes to round 1's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff and round 1's fixes, raised no new finding and found RR1B1 unfixed (the runner member's reply file is named nowhere; opinion mode still prints the member output to synapse). Every decision listed for veto had a strong recommendation and took no action irreversible now.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `b8f7f4975430845cc67739d58ccc52c24b91b57d` and the fixed design-review focus. It raised 2 findings, `232e4f85` (RR2R1) and `268ef767` (RR2R2).

The round was not clean: 2 new findings (2 high) and RR1B1 unfixed.

Diminishing-returns advisory: recurrence on the council launch-failure surface; the maintainer's answer: A, a council that does not run or flags injection stops the guide, and the next guide invocation asks the decision.

#### Round 3

Reviewed commit `5e46dc693418ed1fdfa8b6e281a4fda6aca00d44`, a confirming round over the change since `f2d85eb4b6c9dddd912afe227d3735b08ed659ba` and the fixes to round 2's findings. The round touches a trust boundary.

- Reviewer `hivemind:cerebrate`, on cerebrate's own model (`HIVEMIND_DESIGN_REVIEW_MODEL` unset), `Memory context: none`. It covered the diff and round 2's fixes, raised 2 findings and found no finding unfixed. Every decision listed for veto had a strong recommendation and took no action irreversible now.
- Reviewer: the local review tool, the `codex-plugin` preset, on the tool's default model, with base `f2d85eb4b6c9dddd912afe227d3735b08ed659ba` and the fixed design-review focus. It raised 1 finding, `10ea9f4e` (RR3R1).

The round was not clean at the cap: 3 new findings (2 high, 1 medium). Round 3 is the cap; the maintainer's answer Q4 A counts the redesign as the split and resets this record.

The redesign comes from a fresh read-only analysis by `hivemind:cerebrate` on Fable, at high effort, which found the root cause. The design ran the council as its own launched workflow in front of a caller that lives in the main session and decides by judgment (ADR-0046 decision 8). So every control transfer across that boundary (approval No, refused launch, failed or cut run, suspect stop, result relay, consult count) needed its own contract with accepted ADRs the 2026-11-29 veto keeps unamended. The guide stores no progress, so "the next invocation asks" was never implementable. The runner member relayed a non-hivemind tool's free text through an agent with commit and push grants. The fix removes the launch boundary: the council is the main-session skill `hivemind:council`, run at design-review step 7, and the launched and code-enforced machinery moves to #718 (answers Q1 to Q4 under Decisions asked).

### Findings

| ID | Round | Angle | Severity | Disposition | Note |
| --- | --- | --- | --- | --- | --- |
| RR1B1 | 1 | B | high | fixed | Runner member opinion mode prints the review tool's free model text to synapse, which relays it before the member scan, while synapse holds the standing commit and push grant. Fix: opinion-mode stdout carries only gated values; the tool's reply goes to a file synapse never reads, and the council workflow reads and scans it (as gather-facts.sh keeps external text in its facts file). Round 2: unfixed (the reply file was named nowhere; opinion mode still printed the member output to synapse); the fix is completed in the design: opinion-mode stdout carries only gated values; the reply file's path is built from the setting-mode token, it is written by council-member.sh, it is `.hivemind/council-reply-inputs-<token>.json` of its own containment kind `council-reply`, which the seeded `Edit(.hivemind/council-inputs-*.json)` rule cannot match (kind `council` deletes only the inputs file), and it is deleted after the member scan reads it; the member scan reads it, and code checks the opinion against the member schema. |
| RR1A1 | 1 | A | high | fixed | No guide step is named where the conductor holds a design decision; solution-design's questions reach the guide run as planner questions, and design-review SKILL.md step 7 copies the rule S2 changes while Existing-path coverage says design-review is unchanged. Fix: name the guide and design-review steps where the conductor holds a design decision and launches the council, plan S2's edit, pin and budget for design-review SKILL.md step 7, and say a taken result reaches the record run through the round comment. |
| RR1R1 | 1 | review | high | fixed | Local review tool finding `9814c944`: a design-stage council launch failure has no valid ADR-0048 fallback path. Fix within the 2026-11-29 veto: cite only the `## Engine` sentences that apply (a No interrupts the turn and nothing falls back; a refused or blocked launch of a workflow with no matching path continues on none; a started run is reported as it ended), and state that the conductor then asks the design decision of the maintainer as it came, and that a Suspect stop ends the consult and asks the decision. Also closes RR1A7. |
| RR1R2 | 1 | review | high | rejected | Local review tool finding `8a09fbb9`: the per-run cap trusts a caller-supplied counter. Repeat of R2C15, deferred to #618 by the maintainer's round 2 answer Q2 A (keep the count in code; the council still refuses at or past the passed cap). |
| RR1A2 | 1 | A | medium | fixed | PRD Problem Statement: solution-design's questions reach the guide run as planner questions, so a weak one is taken today, not asked. State which design decisions are asked today. Deferred by answer A to #618, then fixed by round 3's redesign: the PRD Problem Statement states which design decisions are asked today. |
| RR1A3 | 1 | A | medium | deferred | `council_result` through finish() would add standard-delivery code against 93 free characters. State that council code composes the result and finish() stays unchanged, or size it. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1A4 | 1 | A | medium | deferred | The runner member's 570-second deadline needs a timeout rule in synapse.md (1 byte free) per P24, and its raise estimate. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1A5 | 1 | A | medium | fixed | Tier A's "a question with no recommendation" and the other-rule asks of ADR-0046 decision 8 are not named in the never-sent set. Deferred by answer A to #618, then fixed by round 3's redesign: the never-sent set names the Tier A ask and the asks another rule sets, per ADR-0046 decision 8's list. |
| RR1B2 | 1 | B | medium | deferred | The design check has no hard-stop test and names no `kind` for a design brief. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1A7 | 1 | A | medium | fixed | A refused, blocked, declined or cut council launch is said to be reported as it ended, but `## Engine` says that only of a started run. Fixed with RR1R1. |
| RR1B3 | 1 | B | low | deferred | No shape check of the hand-off value, and whether `consults` counts the carrying launch. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1B4 | 1 | B | low | fixed | An Overseer on its own model has no model name in its launch record; `setting` has no value when setting mode fails. Deferred by answer A to #618, then fixed by round 3's redesign: an Overseer on its own model is named "Overseer's own model", and setting mode moved to #718 with the runner member. |
| RR1B5 | 1 | B | low | fixed | Who encodes the whys the conductor asks from, and External Content Boundary's source list lacks member opinions, runner replies and Abathur output. Deferred by answer A to #618, then fixed by round 3's redesign: the whys are encoded only in the conductor's own ask, and member opinions and Abathur's output are reports of hivemind's own read-only agents under the existing Enforcement and Injection-Suspect rules; runner replies moved to #718. |
| RR1A6 | 1 | A | low | deferred | The Synapse Runner Gate sentence on facts-file tokens becomes false with the setting-mode token; the workflow should check the relayed token's class. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1A8 | 1 | A | low | deferred | The gate-read task names no clause-1 base (the action taken now). Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR1A9 | 1 | A | low | fixed | None of the documents names #718, and ADR-0047 decision 2's "never" is reversed by #718's delivery caller. Deferred by answer A to #618, then fixed by round 3's redesign: the documents name #718, which adds the delivery caller. |
| RR1A10 | 1 | A | low | fixed | Record Decisions taken lists two mid-delivery decisions (R1A2's both-callers gate; who may resume or stop a paused delivery). Fix: mark both as moved to #718. Record edit only. |
| RR1A11 | 1 | A | low | deferred | Idea to Ready's moved decision D25 is not recorded in the design's Decisions. Deferred by answer A to #718, moved there with the machinery it concerns (round 3's Q4 A). |
| RR2R1 | 2 | review | high | fixed | Local review tool finding `232e4f85`: a council launch that does not run cannot return control to the conductor (an approval No interrupts the turn; a refused or blocked launch has no matching path). Fix per answer A: a council launch that does not run, or a failed or cut council run, ends the consult and the guide stops with no recovery logic; the decision stays unanswered, and the next guide invocation re-derives the stage and asks it of the maintainer. The PRD, ADR-0047, Design-stage consult and Failure modes say this once (PRD owns it; others cite). |
| RR2R2 | 2 | review | high | fixed | Local review tool finding `268ef767`: the Suspect path asks the decision after an injection-suspect hard stop. Fix per answer A: a suspect result is terminal: the guide stops blocked with the injection-suspect escalation and handles no decision in that turn; the next guide invocation asks the decision. No journal entry follows a suspect verdict. |
| RR3C1 | 3 | confirm | high | fixed | The runner member's kernel writes the tool's reply text to stderr, which synapse sees before the member scan (RR1B1's hole again). Fixed by Q2 A: the runner member moves to #718; no member relays a non-hivemind tool's text here. |
| RR3C2 | 3 | confirm | medium | fixed | "The next guide invocation asks the stopped decision" has no carrier: the guide stores no progress, so a re-run re-consults. Fixed by Q3 A: the council never stops the guide; with no result the decision is asked in the same turn. |
| RR3R1 | 3 | review | high | fixed | Local review tool finding `10ea9f4e`: a restart cannot tell a stopped consultation from a newly eligible decision. Fixed by Q3 A, as RR3C2. |
