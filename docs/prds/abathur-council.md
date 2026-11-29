# PRD: Abathur council

**UI:** no

## Problem Statement

Some design and delivery choices come with no strong recommendation. Today each one goes straight to the maintainer: Idea to Ready's design stages ask every weak or absent design decision (ADR-0046), and a delivery run asks a weak or unanswered planner question or, unattended, parks on it. The maintainer answers questions that a second look from other angles and other models could often settle, and an unattended run stops where it need not.

The council was first designed inside Idea to Ready (#614). Its design review (#627) did not converge on it after four rounds, so the maintainer split it into its own initiative (#638, seeded as #716) with its own PRD, epic, solution design, ADR and design review.

## Solution

The **Council** (Abathur council) is a decision service for a choice with no strong recommendation. The council's own code launches two to four read-only members, each an **Overseer** with an assigned angle and model, or one runner member on the configured local review tool. Then it launches **Abathur**, which weighs their opinions into one recommendation with its strength and reasoning. The council's code composes the result brief, which keeps the dissent and names each member's angle and model. A caller only decides to convene the council and acts on its result.

It has two callers:

- **Design stages.** Idea to Ready's design stages send a design decision with no strong recommendation to the council before the maintainer.
- **Mid-delivery.** A delivery run sends a weak or unanswered planner question, one its planner explicitly marked as needing no fact only the user holds, to the council before it asks the maintainer or parks.

A strong result with a clean gate is taken, journaled and listed for veto. A split reaches the maintainer as one question with each side's reasoning; in an unattended run it parks with the brief and dissent.

## User Stories

- As a maintainer, I want a choice with no strong recommendation to go to the council first, so that I see either a strong recommendation or a real split with the dissent laid out.
- As a maintainer running a delivery, I want the council consulted mid-run on a weak or unanswered planner question before the run asks me or parks, so that fewer runs stop.
- As a maintainer, I want every decision the council takes listed for my veto with each member's angle and model, so that I can audit and reverse it.
- As a maintainer of a project with no second model configured, I want the council to run on angles alone and say so, so that it needs neither Codex nor Fable.
- As a maintainer running the Lair unattended, I want a council split to park with the brief and dissent, so that I can answer the parked question without re-running.
- As a maintainer, I want hard stops, promotion-gate trips and questions needing a fact only I hold never sent to the council, so that it never decides what only I may decide.

## Acceptance Criteria

- **Council.**
  - Takes a decision brief and returns one with a recommendation, its strength, the reasoning, the dissent and each member's angle and model.
  - A council has two to four members, the runner member counted among them.
  - When a second model is configured (the local review tool through the tool-neutral runner, or Fable), one member uses it. With none, members differ by angle only and the brief says so. Neither Codex nor Fable is required.
  - Each member's model is configurable with the same fallback as the design reviewer's: an unreachable model falls back to the default, and the brief names each member's model.
  - Abathur never selects the members it judges; the council's code launches them.
  - A failed, timed-out or off-schema member is dropped and Abathur weighs the rest. Too few usable opinions, or off-schema Abathur output, gives no council result, and the question is resolved as it came.
  - Every member opinion and Abathur's output is treated as external content and classified for injection before it is acted on; a suspect result is a hard stop.
- **Convening.**
  - The convening rule is data, with a per-run cap. Past the cap, a question is resolved as it came.
  - Hard stops, promotion-gate trips and questions marked as needing a fact only the user holds are never sent to the council. A question with no mark is never sent either: only an explicit mark that it needs no such fact makes it eligible.
  - Mid-delivery, the council weighs every weak or unanswered planner question its planner explicitly marked as needing no fact only the user holds.
- **Outcomes.**
  - A strong result on the producer's option with a clean gate is taken, journaled and listed for veto.
  - A strong result on another option is taken only when the producer's own gate read of it is clean; the work is then planned again with that answer settled.
  - A split is asked of the maintainer as one question with each side's reasoning and the dissent.
  - In an unattended run, a strong result with a clean gate is taken and journaled; a split or an always-ask call ends the run with a decision park carrying the brief and dissent.
- **Design stages.** Once the council ships, Idea to Ready's design stages send a design decision with no strong recommendation to the council before the maintainer, and list each council-taken decision for veto.
- **Size.** No built workflow script exceeds the build limit after the council is added.

## Implementation Decisions

- **One decision service, two callers.** Its contract is the existing decision brief, extended with strength, dissent and per-member provenance. The council's code launches the members and then Abathur, and composes the result brief; a caller only decides to convene it. Abathur returns only an option among the input's, a strength and a why.
- **Agents.** Abathur and Overseer are two new read-only agents. Synapse keeps its name as the runner agent and is not reused as a member.
- **Runner member.** The runner member runs through a sixth Synapse Runner Gate script (#627 answer Q3 A).
- **Overlord launch.** The overlord was allowed to launch the council agents (#627 answer Q4 A); because the council's code launches them, the overlord needs no new agent.
- **Planner marker.** Planners mark a question that needs a fact only the user holds through one brief field, `needs_user_fact`. Only `false` makes a question eligible; `true` or an absent field never does. A switched option re-plans with the answer settled; a split is asked (#627 answer Q6 A).
- **Inputs transport.** Council inputs travel by the inert inputs-file pattern, with a seeded `Edit(.hivemind/council-inputs-*.json)` rule (#627 answer Q7 A).
- **Every gate stays the producer's.** The council never writes or relaxes a gate. The producer's option keeps the input's gate; a switched option gets one fresh gate read by the planning agent, which the council requests and copies unchanged.
- **Unattended.** The council convenes in unattended runs too. A split or always-ask call becomes a typed decision park carrying the brief and dissent (ADR-0045).
- **Own ADR.** The council's decisions, and its amendments of ADR-0026, ADR-0036 and ADR-0045, are recorded in one new council ADR, ADR-0047, only (#627 answer Q2 A). That ADR ends ADR-0046's interim rule that a design decision with no strong recommendation goes straight to the maintainer.
- **Size constraint.** The built standard-delivery workflow script measured 192770 characters on 2026-11-29, against a 193000-character build limit and a 200000-character hard ceiling of the Workflow approval dialog, so about 230 characters remain. The mid-delivery council cannot be added inside that script as first designed. Where it runs (a separate workflow, a skill or agent the run calls, a consult the overlord runs between runs, or the council paired with a size reduction of the built script) is settled in the solution design, before any slice targets that script.
- **Ordering.** The PRD and design stages are docs only and proceed while #607 (unattended mode) is blocked on #604. Council build slices that rely on the unattended level are ordered after #607.

## Testing Decisions

- **Contract tests:** the brief in and out, member count bounds, the provenance and no-second-model note, model fallback, the convening rule, the per-run cap, and hard stops, gate trips and questions whose `needs_user_fact` is `true` or absent never consulted.
- **Engine tests:** a consult turns into take, ask or park by session type (interactive or unattended) and council result, including a switched option re-planned.
- **Trust tests:** a suspect member opinion or Abathur output stops the run; a failed member or Abathur gives the stated fallback.
- **Size check:** the build's script length limit holds after every council slice.
- **Live smoke:** one design-stage decision and one delivery run where the council resolves a weak-recommendation question.

## Success Metrics

- The share of consultations ending in a strong recommendation versus a split.
- How often the maintainer vetoes a taken council decision.
- Fewer maintainer questions and fewer unattended parks per run on weak-recommendation choices.

## Out of Scope

- The Scout research bioform from the earlier Abathur and Scout epic (#440). Only the council work is absorbed here.
- Consulting the council at mid-delivery stops other than planner questions: the validation fix limit, reviewer questions, review calls, and approval or destructive-fix gates.
- The unattended level itself (#607) and the Lair strain contract (#604); the council builds on them.
- #623, which stays under the Lair epic #603.
- Any UI or prototype.
- Requiring a second model, Codex, Fable or consumer CI. Each is detected and degrades.
- Changing the Ask Set or the promotion gate.

## Further Notes

- **Slices.** #618 (decision brief in, recommendation and dissent out) and #624 (council consulted mid-delivery) move under the council epic from #614.
- **Open for the solution design:** where the mid-delivery council runs, given the size constraint; and which slices of #618 and #624 rely on #607's unattended level.
- **Interim.** Until the council ships, Idea to Ready's design stages send a design decision with no strong recommendation straight to the maintainer.
- **Sources.** The council parts of the Idea to Ready PRD as first committed, and the decisions under "Moved to #638 with the council" in the Idea to Ready review record.
