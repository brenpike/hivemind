# Abathur council: one decision service for choices with no strong recommendation

**Status:** accepted, 2026-11-29. Amends accepted ADRs, and edits none of their files. [ADR-0026](0026-decision-autonomy-and-post-merge-report.md) decision 2: an eligible design-stage decision per the PRD's Convening criterion goes to the council before it is deferred, recorded, taken or asked. ADR-0036 decision 9 keeps ADR-0026 on the current engine, so this amendment does not reach the script engine. [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md) decision 6: an eligible standard-delivery planner question per the PRD's Convening criterion goes to the council before it is taken or asked, and `decide()` stays the only place a decision is resolved. [ADR-0045](0045-lair-software-factory.md) decision 7: in an unattended run, an eligible planner question per the PRD's Convening criterion goes to the council before it parks, and its result parks per the PRD's Outcomes criterion. These rest on the user's answer Q2 A in the Idea to Ready design review, narrowed by answer Q6 A (design decisions D9 and D14). It ends [ADR-0046](0046-idea-to-ready-process.md)'s interim rule, decision 8, when the design-stage slice S2 merges. It does not amend [ADR-0042](0042-tool-neutral-local-review.md) decision 9 (design D10). It does not amend ADR-0036 decision 8 or ADR-0045 decision 6, because the council derives its autonomy level itself: the autonomy table's `default_level` until #607 lets scripts read the level, so no launch arg carries a level and `unattended` is still selected only by `HIVEMIND_LAIR_STRAIN` (design Council workflow).

[ADR-0037](0037-standard-delivery-on-script-engine.md) is amended in the same form, per design review round 1 (R1A7), for the standard-delivery result and resume changes the council needs (design Delivery hand-off and Council workflow result). `decide()` and its Ask Set are unchanged (design D12), and injection-suspect stays terminal.
- **A second result with `needs_user` false.** The hand-off pause carries a `council` hand-off value and asks nothing. Amends ADR-0037's Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2), whose service wait (`pauseForRetry`) was the only such result.
- **Three result keys.** The result keys of `plugin/workflow-src/lib/result.js` gain `council`, `council_reply` and `council_result`. Amends the same amendment, which added `retry_minutes` to that list.
- **A code-built reply the overlord relays.** The reply to a hand-off round is the council workflow's `council_reply`, built in code and relayed verbatim by the overlord, so a reply the user did not type answers a question. Amends ADR-0037 decision 24, where a resume reply is the user's, and the reasons of Amendment 2026-10-25: no cumulative pause cap for delivery runs (local review finding 2884d256), where only the user's reply resumes a run: `per_run_cap` bounds the hand-offs a run makes.
- **An answer entry with `decided_by` `council`.** A reply in the council reply form is logged with `decided_by` `council`. Amends the `decided_by` bullet of Amendment 2026-11-07 (issue 549, PR 2), where `buildAnswerEntry` writes `decided_by` `run` for the run's own wait, and the answer log of Amendment 2026-10-28: answers kept across replans, and a build check on resume (issue 472), whose `reply` holds the user's words.
- **A council workflow result with no `resume_args`.** No council workflow result carries `resume_args`, its asked form with `needs_user` true included: the overlord resumes the delivery run, never the council run. Amends ADR-0037 decision 8, where the overlord resumes the paused run, and the build id bullet of Amendment 2026-10-28 (issue 472), where a pause's `resume_args` is `{answers, build}`. The delivery run's `resume_args` stays `{answers, build}`.

[ADR-0048](0048-retire-json-state-machine.md) is amended in the same form, for the council's launch fallback and journal.
- **A council launch that does not run is no Instinct takeover.** A refused, blocked, declined or cut launch of `hivemind:council` for either caller, and a failed council run, resumes the paused delivery run with the bare `Council: none`, and the guide's conductor resolves a design decision as it came. Amends ADR-0048 decision 2, where a refused or blocked launch of any workflow continues on Instinct; every other launch keeps decision 2.
- **Every consult outcome is journaled.** Consult outcomes that are not taken decisions are journaled as bounded entries per the PRD's Outcomes criterion; a taken consult stays an ordinary "Decided for you" line. Amends ADR-0048 decision 6, where the journal lists a run's taken decisions.

## Context

Some design and delivery choices come with no strong recommendation, and each goes straight to the maintainer, or parks an unattended run. The [PRD](../prds/abathur-council.md) asks for a council: read-only members look at one choice from assigned angles and, where configured, other models, and Abathur weighs them into one recommendation. The [solution design](../initiatives/abathur-council/solution-design.md) sets the HOW and its slices. This ADR records its decisions that are hard to reverse.

The council was first designed inside Idea to Ready (#614) with its own ADR-0047, which left that design when the council split out after design review round 4 (#638, seeded as #716). This ADR replaces that draft. Its decisions build on the decisions and answers Idea to Ready moved here, and the design's code truth replaces what changed since.

Today:
- `decide()` takes a weak recommendation and asks one with strength `none` (ADR-0036 decision 6).
- A design decision with no strong recommendation is asked (ADR-0046 decision 8, answer Q16 A).
- A choice with no recommendation parks an unattended strain (ADR-0045 decision 7), which is not built yet (#607).
- `plugin/references/decision-brief-schema.json` carries `recommendation.strength`, but no dissent, no member provenance and no mark for a fact only the user holds. The build bundles it into every built workflow script.
- The built standard-delivery script nearly fills the build's 193000-character limit, which keeps a 7000 margin under the 200000-character ceiling of the Workflow approval dialog; its measured length and free characters are in the design's Context and code truth.

## Decision

1. **The council is its own workflow.** `hivemind:council` is a workflow script, `plugin/workflows/council.js`, launched only by the overlord. A delivery run hands one eligible planner question off through a pause that asks nothing; the overlord launches the council with that hand-off and resumes the delivery run with the result. The guide launches it for a design-stage decision. The delivery script grows only by the brief field, the convening data and the hand-off, and the hand-off lands after a size-reduction slice of the build frees room for it. See design D1, D15 and Seam order.
2. **One service, two callers.** The design stages and standard-delivery consult it, each for a decision eligible per the PRD's Convening criterion; pr-feedback-remediation, analysis-only and Instinct never consult it. See design D4 and D14.
3. **The council's code picks the members.** The council workflow launches three Overseers plus the runner member when it can run, then Abathur, which never picks the members it judges. See design D13 and Council workflow.
4. **The shared brief gains one field; the rest is council-only.** The decision brief gains only the optional boolean `needs_user_fact`, and the dissent and member provenance live in a council result shape bundled only into the council workflow. See design D3, Brief field contract and Council result contract.
5. **Every gate stays the producer's.** The council never writes or relaxes a gate. A switched option's gate is the fresh hivemind:cerebrate gate read the council workflow requests, which stands as the producer's gate for both callers. Its one owner is the PRD's Implementation Decisions (Every gate stays the producer's). See also the PRD's Design stages, and design D12 and Trust boundaries.
6. **The answer re-enters as a reply built in code.** The overlord relays a council answer to the delivery run as the code-built reply of its hand-off round, so `resume_args` stays `{answers, build}`. See the PRD's Outcomes criterion, and design D16, Council reply format and Delivery hand-off.
7. **The convening rule is data with a per-run cap.** The autonomy table gains a top-level `council_consult` object, never a row, with one value per level and `per_run_cap`. Its initial values are design D8, and a data test keeps every consulting level able to convene (design D19). See the PRD's Convening criterion and design D5 and Convening rule.
8. **A second model is optional.** Neither Codex nor Fable is required, and `HIVEMIND_COUNCIL_MODELS` sets each Overseer's model. See the PRD's Council criterion and design D17.
9. **The runner member is a sixth runner-gate script.** `council-member.sh` joins the Synapse Runner Gate, its brief arriving only through `.hivemind/council-inputs-<token>.json`, with `Edit(.hivemind/council-inputs-*.json)` seeded beside the molt and pull request rules (answers Q3 A and Q7 A). It shares only the runner kernel with `run-review.sh`, and names the tool, never a model. See design D10.
10. **Council text is scanned in code for both callers.** The council workflow scans every member opinion and Abathur's output, and a council result needs at least two usable opinions. See the PRD's Council criterion, and design D20, Council workflow and Failure modes.
11. **The overlord gains no agent.** Answer Q4 A allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Because the council workflow's script launches them, the allowlist and the overlord's Write grant are unchanged. See design D11.
12. **The member is named Overseer.** Synapse is the runner agent and keeps its name, so the member is `overseer` and the judge `abathur`. See design D6.

## Considered options

- **The council inside the standard-delivery script.** Rejected: almost no room remains under the build limit (design Context and code truth), and raising the limit spends the margin that keeps the script approvable.
- **A skill or agent the delivery run calls.** Rejected: an agent cannot launch the members, and a skill runs in the main session, not inside a run.
- **The council folded into a size reduction of the delivery script alone.** Rejected as the only change: it buys room once, and the next feature meets the same wall. The design pairs a build-level size reduction with a small hand-off instead.
- **Dissent and provenance inside the shared brief.** Rejected: every bundled copy and every planner's output schema would grow by a field only the council writes.
- **A new resume key for the council's answer.** Rejected: it changes `resume_args` and costs the delivery script more than the reply channel, which the revise pass already reads.
- **A council reply carrying Abathur's why.** Rejected: it would put model text in a planner prompt.
- **Abathur picking its own members.** Rejected: the judge would choose whose opinions it weighs.
- **Consulting hard stops, gate trips and every stop of a run.** Rejected: those always reach the user, and a council could only delay them.
- **The council taking its level from its launch args.** Rejected: ADR-0036 decision 8 keeps the level out of launch args, and ADR-0045 decision 6 selects `unattended` only by `HIVEMIND_LAIR_STRAIN`.
- **Requiring two models.** Rejected by the PRD: a project with no second model configured would have no council.
- **Consult as a third `decide()` action with a council ask reason.** Rejected: it amends ADR-0037's closed Ask Set.
- **A council answering a question whose `needs_user_fact` is absent.** Rejected: a producer that leaves the field out would let the council answer a fact only the user holds.
- **Recording the council in ADR-0046.** Rejected: a separate ADR lets the council be amended alone (design D7).
- **A refused council launch continuing on Instinct (ADR-0048 decision 2).** Rejected: Instinct runs no script and no consult, so the delivery would lose its run, journal and checkpoint commits.
- **Journaling only taken consults.** Rejected: the Success Metrics need every outcome, with no new store.

## Consequences

- Fewer maintainer questions and fewer parks: a question with no strong recommendation that the council answers strongly is taken and listed for veto, and a real split is asked with the dissent laid out.
- A split on a weak planner question that `decide()` takes today becomes a maintainer question (ADR-0036 decision 6).
- Each consult costs at least seven agent runs (three Overseers, setting-mode synapse, Abathur and two scans), eight with the runner member and nine with a gate read, plus the council workflow's approval prompt and the delivery revise pass, bounded by `per_run_cap`.
- A delivery run with an eligible question pauses once per consult with no question to the user, and the council workflow has its own approval prompt. A council launch that does not run, or a failed council run, falls back as Status states (ADR-0048 decision 2).
- The build writes denser built scripts, so the approval preview is harder to read line by line.
- Every taken council decision names each member's angle and model where the maintainer can veto it: the pull request for a delivery run, the review record and the docs pull request for a design decision. Every consult outcome is journaled with its caller, its outcome and the angle and model of each member that ran, per the PRD's Outcomes.
- The council adds no credential and does not change the merge path.

### Residuals

- **A user's reply in the council's form.**
  - Scope: a reply to a hand-off round that a user types in any council reply form, including `Council: suspect`, `Council: park` and a split line ahead of a user's reply, is journaled as the council's.
  - Ground: the overlord answers hand-off rounds itself, so a user reaches one only by typing over it.
  - Bounded impact: it grants no authority the user lacks and applies no approval; the journal misnames who decided.
  - Source: solution design, Trust boundaries.
- **A revise pass that does not settle the council's label.**
  - Scope: the question is asked again in the next pause, and is not handed off twice in one pass.
  - Ground: which shown questions a reply settles is the planner's judgment, for a council reply as for a user's.
  - Bounded impact: the user sees the question; nothing runs while it is open.
  - Source: solution design, Failure modes.

References: [docs/prds/abathur-council.md](../prds/abathur-council.md), [docs/initiatives/abathur-council/solution-design.md](../initiatives/abathur-council/solution-design.md), [ADR-0026](0026-decision-autonomy-and-post-merge-report.md), [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md), [ADR-0037](0037-standard-delivery-on-script-engine.md), [ADR-0042](0042-tool-neutral-local-review.md), [ADR-0045](0045-lair-software-factory.md), [ADR-0046](0046-idea-to-ready-process.md), [ADR-0048](0048-retire-json-state-machine.md), [docs/initiatives/idea-to-ready/solution-design.md](../initiatives/idea-to-ready/solution-design.md), issues #607, #618, #624, #638 and #716.
