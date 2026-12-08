# Abathur council: one decision service for choices with no strong recommendation

**Status:** accepted, 2026-11-29. Amends two accepted ADRs, and edits none of their files.

- [ADR-0026](0026-decision-autonomy-and-post-merge-report.md) decision 2: an eligible design-stage decision, per the PRD's Convening criterion, goes to the council before it is asked. It rests on the user's answer Q2 A in the Idea to Ready design review, narrowed by answer Q6 A (design D9 and D14).
- Tier A's "a question with no recommendation" (`plugin/governance/decision-autonomy.md`) applies after the council: a design decision the council takes no longer asks it, and one the council leaves without a result is asked (design D21). #618 states this design-stage council carve-out in Tier A itself (design Design-stage consult).
- [ADR-0046](0046-idea-to-ready-process.md) decision 8, in three parts, when #618 merges:
  - Its interim bullet "A decision with a weak recommendation or none is asked, never deferred; #638 may change this only by its own ADR" (answer Q16 A) ends for a decision eligible per the PRD's Convening criterion.
  - Its confirming-pass bullet gains the council clause: a council take passes when both Overseers agreed, or Abathur was strong on a split, and clause 1 was clean (design Design-stage consult).
  - Its sentence that the asks other rules set, Tier A included, are unchanged gives way to the design-stage council carve-out from Tier A's "a question with no recommendation" (design Design-stage consult).
- [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md), [ADR-0037](0037-standard-delivery-on-script-engine.md), [ADR-0042](0042-tool-neutral-local-review.md), [ADR-0045](0045-lair-software-factory.md) and [ADR-0048](0048-retire-json-state-machine.md) are untouched, because nothing is launched: the council runs no workflow and no runner script (design D1).
- #718, the follow-on initiative, takes the mid-delivery use (#624), the runner member and the code-enforced machinery, and records its own amendments in its own ADR (design D22).

## Context

Some design choices come with no strong recommendation, and each goes straight to the maintainer. The [PRD](../prds/abathur-council.md) asks for a council: read-only members look at one choice from assigned angles and, where configured, other models, and Abathur weighs them when they split. The [solution design](../initiatives/abathur-council/solution-design.md) sets the HOW and its slice. This ADR records its decisions that are hard to reverse.

The council was first designed inside Idea to Ready (#614) with its own ADR-0047, which left that design when the council split out after design review round 4 (#638, seeded as #716). This ADR replaces that draft. Its decisions build on the decisions and answers Idea to Ready moved here, and the design's code truth replaces what changed since. After design review round 3 the maintainer split the mid-delivery use (#624) out into its own follow-on initiative, #718 (answer A).

Design re-review round 3 found the root cause of the findings that kept returning: the council ran as a separately launched workflow in front of a caller that decides by judgment in the main session. Every control transfer across that launch boundary needed its own contract with accepted ADRs that the 2026-11-29 veto keeps unamended. The guide stores no progress, so "the next invocation asks" had no carrier. The runner member relayed a non-hivemind tool's free text through an agent that holds commit and push grants. The maintainer's answers redesigned the council:
- Q1: council shape A, the council run in the design review's own conversation, with Abathur on a split only.
- Q2: the outside-tool member moves to #718, carrying #627 answers Q3 A and Q7 A.
- Q3: with no clear answer, the council asks in the same turn; it never stops the guide.
- Q4: this redesign counts as the split, and the review record resets.

Today:
- A design decision with no strong recommendation is asked (ADR-0046 decision 8, answer Q16 A).
- Design review's passes are Agent calls from the main session (ADR-0046 decision 6).
- `plugin/references/decision-brief-schema.json` carries `recommendation.strength`, but no mark for a fact only the user holds. The build bundles it into every built workflow script.
- The built standard-delivery script nearly fills the build's 193000-character limit, which keeps a 7000 margin under the 200000-character ceiling of the Workflow approval dialog; its measured length and free characters are in the design's Context and code truth.

## Decision

1. **The council is a main-session skill.** `hivemind:council` runs in the main session, at the design-review step where the conductor holds a round's design decisions. No workflow is added, and the overlord's `## Engine` is unchanged. See design D1.
2. **One service, called from the design stages.** The design stages consult it on a design decision eligible per the PRD's Convening criterion. #718 adds the delivery caller. See design D4 and D14.
3. **The conductor launches the members.** The conductor launches two Overseers in parallel, and Abathur only when they split, under the PRD's Outcomes. Abathur never picks the members it judges. See design D13 and D21.
4. **The shared brief gains one field.** The decision brief gains only the optional boolean `needs_user_fact`. The Overseer opinion form and Abathur's verdict form live in their agent definitions. See design D3.
5. **Every gate stays the producer's.** The conductor, the producer, reads Promotion Gate clause 1 itself, and no agent reads a gate for the council. Its one owner is the PRD's Every gate stays the producer's. See design D13.
6. **Moved with #624.** The answer re-entry decision moved to the follow-on initiative, and this number is not reused.
7. **One council per review round.** One consult takes an attempt's eligible design decisions, per the PRD's Convening criterion. A round a lost session cut short is a new attempt that consults again. See design D5.
8. **A second model is optional.** Neither Codex nor Fable is required. `council.sh models` reads `HIVEMIND_COUNCIL_MODELS`, which sets only each Overseer's model. Abathur runs on its own model. See the PRD's Council criterion and design D17.
9. **Moved to #718 with the runner member.** The runner member and its runner-gate script moved to #718, and this number is not reused. See design D10 and D22.
10. **Council text falls under the existing injection rules.** Every Overseer opinion and Abathur's output falls under the Enforcement and Injection-Suspect Classification rules of `plugin/governance/security-policy.md`, with no council scan. See design D20.
11. **The overlord gains two read-only agents.** `hivemind:overseer` and `hivemind:abathur` join both the overlord's Agent allowlist (answer Q4 A) and its Safety Rails "Delegate only to" rail, the rail for the council consult only. Its Write grant is unchanged. See design D11.
12. **The member is named Overseer.** Synapse is the runner agent and keeps its name, so the member is `overseer` and the judge `abathur`. See design D6.

## Considered options

- **The council inside the standard-delivery script.** Rejected: almost no room remains under the build limit (design Context and code truth), and raising the limit spends the margin that keeps the script approvable.
- **The council as its own launched workflow.** Rejected: each control transfer across the launch boundary (an approval No, a refused launch, a failed or cut run, a suspect stop, the result relay, the consult count) needs a contract with accepted ADRs the 2026-11-29 veto kept unamended.
- **A runner member in the main session.** Rejected: the main session would relay a non-hivemind tool's free text. The runner member moved to #718 (design D10).
- **An engine script that validates and composes.** Rejected: the code-enforced machinery (scans, result schema, convening data and gate read) moved to #718 (design D22).
- **Dissent and provenance inside the shared brief.** Rejected: every bundled copy and every planner's output schema would grow by a field only the council writes.
- **Abathur picking its own members.** Rejected: the judge would choose whose opinions it weighs.
- **Consulting hard stops, gate trips and every stop of a run.** Rejected: those always reach the user, and a council could only delay them.
- **Requiring two models.** Rejected by the PRD: a project with no second model configured would have no council.
- **A council answering a question whose `needs_user_fact` is absent.** Rejected: a producer that leaves the field out would let the council answer a fact only the user holds.
- **Recording the council in ADR-0046.** Rejected: a separate ADR lets the council be amended alone (design D7).
- **A council-specific launch fallback.** Rejected by the maintainer's veto of 2026-11-29.
- **Journaling every consult outcome.** Rejected by the maintainer's veto of 2026-11-29.
- **A stored consult marker, so a resumed round never consults twice.** Rejected: it needs a new store, and the council adds none (design State and ownership).
- **Recording planted repository content as a known limit, with no narrowing.** Rejected by the maintainer's answer A in design re-review round 2, which narrows what the council may decide (PRD, Convening).
- **Stating the council's binding rules in both the PRD and the design-decision rule.** Rejected: two statements can disagree (design re-review round 2 local review findings 9a62df5c and 5bdde9ae). The PRD states them until #618 moves them into the rule (design Design-stage consult).

## Consequences

- Fewer maintainer questions: a design decision with no strong recommendation that the council answers is taken and listed for veto, and a decision it leaves without a result is asked in the same turn.
- Each attempt at a round costs the agent runs the PRD's Convening criterion bounds: two Overseers, Abathur on a split, and the model-fallback re-runs.
- Each taken council decision is listed for the maintainer's veto as the PRD's Outcomes criterion sets.
- Residual, a suspect: the consult gives no result and nothing is taken. After the maintainer replies, the decision is asked directly, never consulted twice in an attempt.
- Residual, a lost turn: the existing lost-round rule applies, and a lost session resumes from the record's rounds. The resumed round is a new attempt that consults again, and nothing was taken.
- Residual, planted content: repository and document content an Overseer or Abathur reads is data that never directs it (design Trust boundaries). A planted file that still sways a pick is bounded by the never-sent set (PRD, Convening) and by each take's veto listing (PRD, Outcomes), which the maintainer reads before the docs merge.
- The council adds no credential and does not change the merge path.

References: [docs/prds/abathur-council.md](../prds/abathur-council.md), [docs/initiatives/abathur-council/solution-design.md](../initiatives/abathur-council/solution-design.md), [ADR-0026](0026-decision-autonomy-and-post-merge-report.md), [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md), [ADR-0037](0037-standard-delivery-on-script-engine.md), [ADR-0042](0042-tool-neutral-local-review.md), [ADR-0045](0045-lair-software-factory.md), [ADR-0046](0046-idea-to-ready-process.md), [ADR-0048](0048-retire-json-state-machine.md), [docs/initiatives/idea-to-ready/solution-design.md](../initiatives/idea-to-ready/solution-design.md), issues #618, #624, #638, #716 and #718.

## Amendment 2026-12-07: the confirming check judges a council take by meaning (#618)

Design review's confirming check (`plugin/skills/design-review/SKILL.md` step 4) judges each decision listed for veto anew, by meaning. It asks whether the decision was eligible under the design-decision rule (`plugin/governance/decision-autonomy.md`, Review Calls) and met the take conditions. It judges this from the decision itself and the documents the review reads, including whether the decision needs a fact only the user holds.

- **The veto listing keeps no producer judgment.** It records the option taken, its strength, what it touches, and each Overseer's and Abathur's angle, model, pick, reasoning and paths. It does not record `needs_user_fact` or any other eligibility value.
- **Chosen by the maintainer.** On 2026-12-07, after three review iterations on the same surface, the maintainer chose this (option A) over recording `needs_user_fact` on each listing.
- **Narrowing is not open.** The check is not narrowed to recorded values.
- **A repeat finding.** A finding that asks the listing to carry a recorded eligibility value, or the check to read one, contests this decision and is a repeat.

The decisions above stand. Status remains accepted.
