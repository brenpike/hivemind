# PRD: Abathur council

**UI:** no

## Problem Statement

Some design choices come with no strong recommendation. Idea to Ready's design stages ask every such design decision of the maintainer (ADR-0046 decision 8). The maintainer answers questions that a second look from other angles and other models could often settle. The council gives a weak choice that second look before it is taken.

The council was first designed inside Idea to Ready (#614). Its design review (#627) did not converge on it after four rounds, so the maintainer split it into its own initiative (#638, seeded as #716) with its own PRD, epic, solution design, ADR and design review. After design review round 3 the maintainer split the mid-delivery use (#624) into its own follow-on initiative (answer A). That initiative's design source is this pull request's head before the trim, commit de1284bf6c96db25702c2cc4488cc432a97544a9.

## Solution

The **Council** (Abathur council) is a decision service for a choice with no strong recommendation. Its own code launches read-only members, each an **Overseer** on an assigned angle and model or the runner member on the configured local review tool, and then **Abathur**, which weighs their opinions into one recommendation. A caller only decides to convene the council and acts on its result (Council).

It has one caller, the design stages: Idea to Ready's design stages consult it on a design decision before the maintainer (Design stages). The follow-on initiative adds the delivery caller (Out of Scope).

Outcomes says what each result does.

## User Stories

- As a maintainer, I want a choice with no strong recommendation to go to the council first, so that I see either a strong recommendation or a real split with the dissent laid out.
- As a maintainer, I want every decision the council takes listed for my veto with each member's angle and model (Outcomes), so that I can audit and reverse it.
- As a maintainer of a project with no second model configured, I want the council to still run (Council), so that it needs neither Codex nor Fable.
- As a maintainer, I want what only I may decide never sent to the council (Convening), so that the council never decides it.

## Acceptance Criteria

- **Council.**
  - Takes the existing decision brief, which gains only the optional `needs_user_fact` field, and returns the council's own result shape: the brief with its recommendation and strength, the reasoning, the dissent and each member's angle and model (ADR-0047 decision 4).
  - A council result holds two to four usable member opinions, the runner member's counted.
  - When a second model is configured (the local review tool through the tool-neutral runner, or Fable), one member uses it. With none, members differ by angle only and the result says so. Neither Codex nor Fable is required.
  - Each Overseer's model is configurable with the design reviewer's fallback: an unreachable model falls back to Overseer's own, and a malformed setting is reported.
  - Abathur never selects the members it judges; the council's code launches them.
  - A failed, timed-out or off-schema member is dropped and Abathur weighs the rest. Too few usable opinions, off-schema Abathur output or an unusable scan gives no council result, and the question is resolved as it came. A council launch that does not run, or a failed or cut council run, ends the consult under the overlord's existing `## Engine` rules as written (solution design Failure modes), and the guide stops with no recovery logic: the decision stays unanswered, and the next guide invocation re-derives its stage and asks the decision of the maintainer.
  - Every member opinion and Abathur's output is treated as external content and classified for injection before it is acted on. A suspect result is terminal: the guide stops blocked with the injection-suspect escalation and handles no decision in that turn, no journal entry follows a suspect verdict, and the next guide invocation asks the decision of the maintainer.
- **Convening.**
  - The convening rule is data, with a per-run cap. Past the cap, a question is resolved as it came.
  - Hard stops and promotion-gate trips are never sent to the council. A question is eligible only when its producer explicitly marks it as needing no fact only the user holds: `needs_user_fact` `false` (#627 answer Q6 A). `true` or an absent field is never sent (finding R2B1 of the Idea to Ready review, and the maintainer's answer A in this initiative's design review round 1).
- **Outcomes.**
  - A strong result on the producer's option with a clean gate is taken and listed for veto.
  - A strong result on another option is taken only when the switched option's gate read is clean (Every gate stays the producer's).
  - A split is asked of the maintainer as one question with each side's reasoning and the dissent.
  - Only a taken council decision is journaled, as an ordinary taken decision (ADR-0048 decision 6), with each usable member's angle and model, and is listed for veto in the design stage's veto listing.
- **Design stages.** Once the council ships, Idea to Ready's design stages take the Convening and Outcomes criteria for design decisions, and the take or ask stays with the guide's conductor (ADR-0047 decision 5).
- **Size.** No built workflow script exceeds the build's 193000-character limit after the council is added. The measured room is in the solution design's Context and code truth.

## Implementation Decisions

- **Agents.** Abathur and Overseer are two new read-only agents. Synapse keeps its name as the runner agent and is not reused as a member.
- **Runner member.** The runner member runs through a sixth Synapse Runner Gate script (#627 answer Q3 A).
- **Overlord launch.** The overlord was allowed to launch the council agents (#627 answer Q4 A); because the council's code launches them, the overlord needs no new agent.
- **Inputs transport.** Council inputs travel by the inert inputs-file pattern, with a seeded `Edit(.hivemind/council-inputs-*.json)` rule (#627 answer Q7 A).
- **Every gate stays the producer's.** The council never writes or relaxes a gate. The producer's option keeps the input's gate. A switched option's gate is one fresh `hivemind:cerebrate` gate read, which the council workflow requests and copies unchanged; that read stands as the producer's gate. The eligibility check and the switched-option read each count Promotion Gate clause 1 only toward a trip or a clean gate, per the design-decision rule (ADR-0046 decision 8).
- **Own ADR.** ADR-0047 holds this initiative's decisions and its amendment of ADR-0026 decision 2 (#627 answer Q2 A), so ADR-0047's Status is this initiative's one list of amended ADRs. The follow-on initiative records its own amendments of ADR-0036, ADR-0037 and ADR-0045 in its own ADR. ADR-0047 ends ADR-0046's interim rule once the council ships.
- **Ordering.** #618, then the design-stage slice. Neither relies on #607.

## Testing Decisions

- **Contract tests:** each Council and Convening criterion.
- **Engine tests:** each Outcomes criterion, including a switched option.
- **Trust tests:** the Council criteria on suspect, failed and off-schema member and Abathur output.
- **Size check:** the Size criterion after every council slice.
- **Live smoke:** one design-stage decision where the council resolves a question with no strong recommendation.

## Success Metrics

Each metric is computed from taken council decisions in the decision journal and from the veto lists, with no new store.

- How often the maintainer vetoes a taken council decision.
- The maintainer questions per design review that taken council decisions avoided on choices with no strong recommendation.

## Out of Scope

- The Scout research bioform from the earlier Abathur and Scout epic (#440). Only the council work is absorbed here.
- The follow-on initiative's work: the council consulted mid-delivery (#624), the built-script size reduction and the unattended outcome.
- #623, which stays under the Lair epic #603.
- Any UI or prototype.
- Requiring a second model, Codex, Fable or consumer CI. Each is detected and degrades.
- Changing the Ask Set or the promotion gate.

## Further Notes

- **Slices.** #618 (decision brief in, recommendation and dissent out) moves under the council epic from #614. #624 (council consulted mid-delivery) belongs to the follow-on initiative (Out of Scope).
- **Placement and slice order.** See the solution design, D1 and Seam order.
- **Interim.** Until the council ships, design decisions follow ADR-0046 decision 8.
- **Sources.** The council parts of the Idea to Ready PRD as first committed, and the decisions under "Moved to #638 with the council" in the Idea to Ready review record.
