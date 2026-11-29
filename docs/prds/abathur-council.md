# PRD: Abathur council

**UI:** no

## Problem Statement

Some design and delivery choices come with no strong recommendation. Idea to Ready's design stages ask every such design decision of the maintainer (ADR-0046). A delivery run takes a weak planner recommendation without a second look, and asks only a planner question with no recommendation or, unattended, parks on it (ADR-0036 decision 6). The maintainer answers questions that a second look from other angles and other models could often settle, and an unattended run stops where it need not. The council gives a weak choice that second look before it is taken.

The council was first designed inside Idea to Ready (#614). Its design review (#627) did not converge on it after four rounds, so the maintainer split it into its own initiative (#638, seeded as #716) with its own PRD, epic, solution design, ADR and design review.

## Solution

The **Council** (Abathur council) is a decision service for a choice with no strong recommendation. Its own code launches read-only members, each an **Overseer** on an assigned angle and model or the runner member on the configured local review tool, and then **Abathur**, which weighs their opinions into one recommendation. A caller only decides to convene the council and acts on its result (Council).

It has two callers:

- **Design stages.** Idea to Ready's design stages consult it on a design decision before the maintainer (Design stages).
- **Mid-delivery.** A delivery run consults it on a planner question before it asks the maintainer or parks (Convening).

Outcomes says what each result does.

## User Stories

- As a maintainer, I want a choice with no strong recommendation to go to the council first, so that I see either a strong recommendation or a real split with the dissent laid out.
- As a maintainer running a delivery, I want the council consulted mid-run before the run asks me or parks (Convening), so that fewer runs stop.
- As a maintainer, I want every decision the council takes listed for my veto with each member's angle and model (Outcomes), so that I can audit and reverse it.
- As a maintainer of a project with no second model configured, I want the council to still run (Council), so that it needs neither Codex nor Fable.
- As a maintainer running the Lair unattended, I want a council split to park (Outcomes), so that I can answer the parked question without re-running.
- As a maintainer, I want what only I may decide never sent to the council (Convening), so that the council never decides it.

## Acceptance Criteria

- **Council.**
  - Takes the existing decision brief, which gains only the optional `needs_user_fact` field, and returns the council's own result shape: the brief with its recommendation and strength, the reasoning, the dissent and each member's angle and model (ADR-0047 decision 4).
  - A council result holds two to four usable member opinions, the runner member's counted.
  - When a second model is configured (the local review tool through the tool-neutral runner, or Fable), one member uses it. With none, members differ by angle only and the result says so. Neither Codex nor Fable is required.
  - Each Overseer's model is configurable with the design reviewer's fallback: an unreachable model falls back to Overseer's own, and a malformed setting is reported.
  - Abathur never selects the members it judges; the council's code launches them.
  - A failed, timed-out or off-schema member is dropped and Abathur weighs the rest. Too few usable opinions, off-schema Abathur output or an unusable scan gives no council result, and the question is resolved as it came. A council launch that is refused, blocked, declined or cut, for either caller, is a failed launch and resolves the same way: a delivery run goes on, and no launch failure continues on Instinct; ADR-0047's Status owns that amendment.
  - Every member opinion and Abathur's output is treated as external content and classified for injection before it is acted on; a suspect result is a hard stop.
- **Convening.**
  - The convening rule is data, with a per-run cap. Past the cap, a question is resolved as it came.
  - Hard stops and promotion-gate trips are never sent to the council. A question is eligible only when its planner explicitly marks it as needing no fact only the user holds: `needs_user_fact` `false` (#627 answer Q6 A). `true` or an absent field is never sent (finding R2B1 of the Idea to Ready review, and the maintainer's answer A in this initiative's design review round 1).
  - Mid-delivery, the council weighs every eligible standard-delivery planner question with no strong recommendation. The validation fix limit, reviewer questions, review calls and approval or destructive-fix gates are never sent.
- **Outcomes.**
  - A strong result on the producer's option with a clean gate is taken and listed for veto.
  - A strong result on another option is taken only when the switched option's gate read is clean (Every gate stays the producer's); the work is then planned again with that answer settled.
  - A split is asked of the maintainer as one question with each side's reasoning and the dissent.
  - In an unattended run, a strong result with a clean gate is taken; a split or an always-ask call ends the run with a decision park carrying the brief and dissent.
  - Every consult outcome (taken, split, park, no result, suspect or a failed council launch) is journaled once. Each entry holds the caller, the outcome and the angle and model of each member that ran, which is none for a failed launch.
- **Design stages.** Once the council ships, Idea to Ready's design stages take the Convening and Outcomes criteria for design decisions, and the take or ask stays with the guide's conductor (ADR-0047 decision 5).
- **Size.** No built workflow script exceeds the build's 193000-character limit after the council is added. The measured room is in the solution design's Context and code truth.

## Implementation Decisions

- **Agents.** Abathur and Overseer are two new read-only agents. Synapse keeps its name as the runner agent and is not reused as a member.
- **Runner member.** The runner member runs through a sixth Synapse Runner Gate script (#627 answer Q3 A).
- **Overlord launch.** The overlord was allowed to launch the council agents (#627 answer Q4 A); because the council's code launches them, the overlord needs no new agent.
- **Inputs transport.** Council inputs travel by the inert inputs-file pattern, with a seeded `Edit(.hivemind/council-inputs-*.json)` rule (#627 answer Q7 A).
- **Every gate stays the producer's.** The council never writes or relaxes a gate. The producer's option keeps the input's gate. A switched option's gate is one fresh `hivemind:cerebrate` gate read, which the council workflow requests and copies unchanged; that read stands as the producer's gate for both callers. For both the eligibility check and the switched-option read, a delivery caller counts all three Promotion Gate clauses toward a trip or a clean gate, and a design caller counts clause 1 only (the design-decision rule, ADR-0046 decision 8).
- **Unattended.** The council convenes in unattended runs too, and its park is ADR-0045's typed decision park (Outcomes).
- **Own ADR.** The council's decisions and its amendments of accepted ADRs are recorded in one new council ADR, ADR-0047, only (#627 answer Q2 A), so ADR-0047's Status is the one list of amended ADRs. That ADR ends ADR-0046's interim rule once the council ships.
- **Ordering.** The PRD and design stages are docs only and proceed while #607 (unattended mode) is blocked on #604. Council build slices that rely on the unattended level are ordered after #607.

## Testing Decisions

- **Contract tests:** each Council and Convening criterion.
- **Engine tests:** each Outcomes criterion, by session type (interactive or unattended), including a switched option re-planned.
- **Trust tests:** the Council criteria on suspect, failed and off-schema member and Abathur output.
- **Size check:** the Size criterion after every council slice.
- **Live smoke:** one design-stage decision and one delivery run where the council resolves a question with no strong recommendation.

## Success Metrics

Each metric is computed from the council's consult journal entries and the veto lists, with no new store.

- The share of consultations ending in a strong recommendation versus a split.
- How often the maintainer vetoes a taken council decision.
- Fewer maintainer questions and fewer unattended parks per run on choices with no strong recommendation.

Trade-off: a split on a weak question that a delivery run takes today becomes a maintainer question, and is counted as one.

## Out of Scope

- The Scout research bioform from the earlier Abathur and Scout epic (#440). Only the council work is absorbed here.
- Consulting the council at a mid-delivery stop Convening does not send.
- The unattended level itself (#607) and the Lair strain contract (#604); the council builds on them.
- #623, which stays under the Lair epic #603.
- Any UI or prototype.
- Requiring a second model, Codex, Fable or consumer CI. Each is detected and degrades.
- Changing the Ask Set or the promotion gate.

## Further Notes

- **Slices.** #618 (decision brief in, recommendation and dissent out) and #624 (council consulted mid-delivery) move under the council epic from #614.
- **Placement and slice order.** See the solution design, D1 and Seam order.
- **Interim.** Until the council ships, design decisions follow ADR-0046 decision 8.
- **Sources.** The council parts of the Idea to Ready PRD as first committed, and the decisions under "Moved to #638 with the council" in the Idea to Ready review record.
