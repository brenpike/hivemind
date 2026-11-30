# Abathur council: one decision service for choices with no strong recommendation

**Status:** accepted, 2026-11-29. Amends an accepted ADR, and edits none of its files. [ADR-0026](0026-decision-autonomy-and-post-merge-report.md) decision 2: an eligible design-stage decision per the PRD's Convening criterion goes to the council before it is deferred, recorded, taken or asked. [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md) decision 9 keeps ADR-0026 on the current engine, so this amendment does not reach the script engine. It rests on the user's answer Q2 A in the Idea to Ready design review, narrowed by answer Q6 A (design decisions D9 and D14). It ends [ADR-0046](0046-idea-to-ready-process.md)'s interim rule, decision 8, when the design-stage slice S2 merges. It does not amend [ADR-0042](0042-tool-neutral-local-review.md) decision 9 (design D10). It does not amend ADR-0036 decision 8 or [ADR-0045](0045-lair-software-factory.md) decision 6, because the council derives its autonomy level itself: the autonomy table's `default_level` until #607 lets scripts read the level, so no launch arg carries a level and `unattended` is still selected only by `HIVEMIND_LAIR_STRAIN` (design Council workflow). It does not amend [ADR-0048](0048-retire-json-state-machine.md) decisions 2 and 6 (maintainer veto, 2026-11-29). The council's mid-delivery use (#624) moved to its own initiative, which records its own amendments of ADR-0036 decision 6, ADR-0037 and ADR-0045 decision 7 in its own ADR.

## Context

Some design choices come with no strong recommendation, and each goes straight to the maintainer. The [PRD](../prds/abathur-council.md) asks for a council: read-only members look at one choice from assigned angles and, where configured, other models, and Abathur weighs them into one recommendation. The [solution design](../initiatives/abathur-council/solution-design.md) sets the HOW and its slices. This ADR records its decisions that are hard to reverse.

The council was first designed inside Idea to Ready (#614) with its own ADR-0047, which left that design when the council split out after design review round 4 (#638, seeded as #716). This ADR replaces that draft. Its decisions build on the decisions and answers Idea to Ready moved here, and the design's code truth replaces what changed since. After design review round 3 the maintainer split the mid-delivery use (#624) out into its own follow-on initiative (answer A).

Today:
- A design decision with no strong recommendation is asked (ADR-0046 decision 8, answer Q16 A).
- `plugin/references/decision-brief-schema.json` carries `recommendation.strength`, but no dissent, no member provenance and no mark for a fact only the user holds. The build bundles it into every built workflow script.
- The built standard-delivery script nearly fills the build's 193000-character limit, which keeps a 7000 margin under the 200000-character ceiling of the Workflow approval dialog; its measured length and free characters are in the design's Context and code truth.

## Decision

1. **The council is its own workflow.** `hivemind:council` is a workflow script, `plugin/workflows/council.js`, launched only by the overlord, for the guide's conductor on a design-stage decision. Built standard-delivery grows only by the brief field and the convening data. See design D1 and Seam order.
2. **One service, called from the design stages.** The design stages consult it for a design decision eligible per the PRD's Convening criterion; standard-delivery, pr-feedback-remediation, analysis-only and Instinct never consult it. See design D4 and D14.
3. **The council's code picks the members.** The council workflow launches three Overseers plus the runner member when it can run, then Abathur, which never picks the members it judges. See design D13 and Council workflow.
4. **The shared brief gains one field; the rest is council-only.** The decision brief gains only the optional boolean `needs_user_fact`, and the dissent and member provenance live in a council result shape bundled only into the council workflow. See design D3, Brief field contract and Council result contract.
5. **Every gate stays the producer's.** The council never writes or relaxes a gate. A switched option's gate is the fresh hivemind:cerebrate gate read the council workflow requests, which stands as the producer's gate. Its one owner is the PRD's Implementation Decisions (Every gate stays the producer's). See also the PRD's Design stages, and design Trust boundaries.
6. **Moved with #624.** The answer re-entry decision moved to the follow-on initiative, and this number is not reused.
7. **The convening rule is data with a per-run cap.** The autonomy table gains a top-level `council_consult` object, never a row, with one value per level and `per_run_cap`. Its initial values are design D8. See the PRD's Convening criterion and design D5 and Convening rule.
8. **A second model is optional.** Neither Codex nor Fable is required, and `HIVEMIND_COUNCIL_MODELS` sets each Overseer's model. See the PRD's Council criterion and design D17.
9. **The runner member is a sixth runner-gate script.** `council-member.sh` joins the Synapse Runner Gate, its brief arriving only through `.hivemind/council-inputs-<token>.json`, with `Edit(.hivemind/council-inputs-*.json)` seeded beside the molt and pull request rules (answers Q3 A and Q7 A). It shares only the runner kernel with `run-review.sh`, and names the tool, never a model. The runner member's reply returns only through a reply file that synapse never reads, which the council workflow's member scan reads and scans. See design Runner member script and D10.
10. **Council text is scanned in code.** The council workflow scans every member opinion and Abathur's output, and a council result needs at least two usable opinions. See the PRD's Council criterion, and design D20, Council workflow and Failure modes.
11. **The overlord gains no agent.** Answer Q4 A allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Because the council workflow's script launches them, the allowlist and the overlord's Write grant are unchanged. See design D11.
12. **The member is named Overseer.** Synapse is the runner agent and keeps its name, so the member is `overseer` and the judge `abathur`. See design D6.

## Considered options

- **The council inside the standard-delivery script.** Rejected: almost no room remains under the build limit (design Context and code truth), and raising the limit spends the margin that keeps the script approvable.
- **A skill or agent in place of the workflow.** Rejected: an agent cannot launch the members, and a skill runs in the main session, not inside a run.
- **Dissent and provenance inside the shared brief.** Rejected: every bundled copy and every planner's output schema would grow by a field only the council writes.
- **Abathur picking its own members.** Rejected: the judge would choose whose opinions it weighs.
- **Consulting hard stops, gate trips and every stop of a run.** Rejected: those always reach the user, and a council could only delay them.
- **The council taking its level from its launch args.** Rejected: ADR-0036 decision 8 keeps the level out of launch args, and ADR-0045 decision 6 selects `unattended` only by `HIVEMIND_LAIR_STRAIN`.
- **Requiring two models.** Rejected by the PRD: a project with no second model configured would have no council.
- **A council answering a question whose `needs_user_fact` is absent.** Rejected: a producer that leaves the field out would let the council answer a fact only the user holds.
- **Recording the council in ADR-0046.** Rejected: a separate ADR lets the council be amended alone (design D7).
- **A council-specific launch fallback.** Rejected by the maintainer's veto of 2026-11-29.
- **Journaling every consult outcome.** Rejected by the maintainer's veto of 2026-11-29.

## Consequences

- Fewer maintainer questions: a design decision with no strong recommendation that the council answers strongly is taken and listed for veto, and a real split is asked with the dissent laid out.
- Each consult costs at least seven agent runs (three Overseers, setting-mode synapse, Abathur and two scans), nine with the runner member (its opinion-mode and clean-mode synapse runs) and ten with a gate read, plus the council workflow's approval prompt, bounded by `per_run_cap`.
- The PRD's Council criterion says what ends the consult and stops the guide: a council launch that does not run, a failed or cut council run, or a suspect stop. The overlord's `## Engine` rules stay as written, and no Instinct path matches the council (design Failure modes).
- Every taken council decision names each member's angle and model where the maintainer can veto it: the review record and the docs pull request.
- The council adds no credential and does not change the merge path.

References: [docs/prds/abathur-council.md](../prds/abathur-council.md), [docs/initiatives/abathur-council/solution-design.md](../initiatives/abathur-council/solution-design.md), [ADR-0026](0026-decision-autonomy-and-post-merge-report.md), [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md), [ADR-0042](0042-tool-neutral-local-review.md), [ADR-0045](0045-lair-software-factory.md), [ADR-0046](0046-idea-to-ready-process.md), [ADR-0048](0048-retire-json-state-machine.md), [docs/initiatives/idea-to-ready/solution-design.md](../initiatives/idea-to-ready/solution-design.md), issues #607, #618, #624, #638 and #716.
