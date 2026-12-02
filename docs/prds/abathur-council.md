# PRD: Abathur council

**UI:** no

## Problem Statement

Some design choices come with no strong recommendation. The maintainer answers questions that a second look from other angles and other models could often settle. The council gives a weak choice that second look before it is taken.

Today, a weak design decision the guide's conductor holds at `hivemind:design-review` step 7 is asked of the maintainer under ADR-0046 decision 8. A design question that a guide run raises as a planner question follows the planner-question rules, `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Decision Tiers, The Autonomy 2x2), not that rule.

The council was first designed inside Idea to Ready (#614). Its design review (#627) did not converge on it after four rounds, so the maintainer split it into its own initiative (#638, seeded as #716) with its own PRD, epic, solution design, ADR and design review. After design review round 3 the maintainer split the mid-delivery use (#624) into its own follow-on initiative, #718 (answer A). #718's design source is this pull request's head before the trim, commit de1284bf6c96db25702c2cc4488cc432a97544a9. Design re-review round 3 moved to #718 everything the council launched or enforced in code (Out of Scope).

## Solution

The **Council** (Abathur council) is a decision service for a choice with no strong recommendation. It is a main-session skill, `hivemind:council`. Its caller, the guide's conductor at `hivemind:design-review` step 7, launches two read-only **Overseers**, each on an assigned angle, and launches **Abathur**, which weighs both opinions into one recommendation, only when they split (Council). The conductor decides whether to convene (Convening) and acts on the result (Outcomes).

It has one caller, the design stages (Design stages). #718 adds the delivery caller (Out of Scope).

## User Stories

- As a maintainer, I want a choice with no strong recommendation to go to the council first, so that I see either a clear recommendation or a real split with the dissent laid out.
- As a maintainer, I want every decision the council takes listed for my veto (Outcomes), so that I can audit and reverse it.
- As a maintainer of a project with no second model configured, I want the council to still run (Council), so that it needs neither Codex nor Fable.
- As a maintainer, I want what only I may decide never sent to the council (Convening), so that the council never decides it.

## Acceptance Criteria

The Convening and Outcomes criteria state the council's binding rules until #618 moves them into the design-decision rule, per the solution design's Design-stage consult.

- **Council.**
  - Takes the existing decision brief, which gains only the optional `needs_user_fact` field.
  - Its members are the two Overseers. Abathur is launched only on a split, judges the members and is not one.
  - Each Overseer's model comes from `HIVEMIND_COUNCIL_MODELS` with the design reviewer's fallback: an unreachable model falls back to the agent's own, and a malformed setting is reported. With none configured, members differ by angle only and the veto listing says so. Abathur runs on its own model.
  - Neither Codex nor Fable is required.
  - Abathur never selects the members it judges; the conductor launches them.
- **Convening.**
  - Eligibility is the conductor's judgment under the design-decision rule, `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls).
  - A decision is eligible only when it has no strong recommendation (strength weak or none) and its `needs_user_fact` is explicitly `false`. An absent or `true` field is never sent (origin R2B1 of the Idea to Ready review, and the maintainer's answer A in this initiative's design review round 1).
  - Never sent: a Tier A ask (except the weak or absent recommendation itself, which makes a decision eligible), an action irreversible now, or an ask another rule sets, per ADR-0046 decision 8's list; and a decision that touches security or credentials. Such a decision is always asked of the maintainer and never sent to the council (origin: the maintainer's answer A to the diminishing-returns question of design re-review round 2).
  - An attempt is one run of a review round. A round that `hivemind:design-review`'s existing lost-round rule resumes after a lost session is a new attempt and consults again, because no store records that a consult began and nothing was taken.
  - One council per attempt: every eligible decision of the attempt goes in one consult, and each Overseer gives one opinion per decision.
  - At most 3 agent runs per attempt at a round, plus at most one model-fallback re-run per Overseer per attempt.
  - There is no consult counter, per-run cap or convening table.
- **Outcomes.**
  - Both Overseers pick the same option and the conductor's Promotion Gate clause 1 read of the action taken now is clean: the decision is taken.
  - They split: Abathur weighs both. Abathur strong with clause 1 clean: the decision is taken, with the dissent.
  - Anything else gives no result, and the decision is asked of the maintainer in the same turn, with the opinions shown when usable. That covers Abathur not strong; a member, after any model-fallback re-run, or Abathur that errors, times out, is denied or returns malformed output on any brief, which gives no result for every decision of the consult; and a clause 1 trip.
  - Instruction-like text in an opinion or in Abathur's output falls under the existing rules of `${CLAUDE_PLUGIN_ROOT}/governance/security-policy.md` (Enforcement, Injection-Suspect Classification). It is surfaced at once, the consult gives no result and nothing is taken. After the maintainer replies, the decision is asked directly and is never consulted twice in an attempt.
  - A session lost during a consult resumes under `hivemind:design-review`'s existing lost-round rule. Nothing is taken from the lost attempt, and the resumed round is a new attempt (Convening).
  - A taken decision is listed for veto with each Overseer's angle, model, pick, reasoning and the repository paths it relied on, and on a split Abathur's, through the round comment, the record run and the veto comment.
  - A decision not taken lands under the review record's Decisions asked.
  - There is no new store, and ADR-0048 is untouched.
- **Design stages.** Once #618 merges, the conductor at `hivemind:design-review` step 7 takes the Convening and Outcomes criteria for design decisions, and the take or ask stays the conductor's.
- **Size.** No built workflow script exceeds the build's 193000-character limit after the brief gains `needs_user_fact`; the council adds no workflow script. The measured room is in the solution design's Context and code truth.

## Implementation Decisions

- **Agents.** Abathur and Overseer are two new read-only agents, each with `tools:` Read, Glob, Grep. Synapse keeps its name as the runner agent and is not a member.
- **Runner member and inputs transport.** Moved to #718, which carries #627 answers Q3 A and Q7 A.
- **Overlord launch.** The overlord's Agent allowlist and its Safety Rails "Delegate only to" rail both gain `hivemind:overseer` and `hivemind:abathur`, the rail for the council consult only (#627 answer Q4 A).
- **Every gate stays the producer's.** The council never writes or relaxes a gate. The producer is the conductor, which reads Promotion Gate clause 1 itself, per the design-decision rule; there is no gate-read agent.
- **Own ADR.** ADR-0047 holds this initiative's decisions, and its Status is this initiative's one list of amended ADRs: ADR-0026 decision 2 (#627 answer Q2 A) and ADR-0046 decision 8. When #618 merges it ends ADR-0046 decision 8's bullet "a weak recommendation or none is asked, never deferred; #638 may change this" (answer Q16 A). #718 records its own amendments in its own ADR.
- **Ordering.** One slice, #618, which does not rely on #607.

## Testing Decisions

- **Policy pins:** the `tools:` lists of the Overseer and Abathur agents, and the council's rule text where it lives: the design-decision rule in `${CLAUDE_PLUGIN_ROOT}/governance/decision-autonomy.md` (Review Calls).
- **Shell test:** `council.sh models` over a set, unset and malformed `HIVEMIND_COUNCIL_MODELS`, and `council.sh` refusing any argument but `models`.
- **Confirming pass:** the design review's confirming pass checks each consult's take or ask.
- **Veto:** the maintainer's veto audits each taken decision from its listing.
- **Live smoke:** one design-stage decision with no strong recommendation that goes through the council.
- **Size check:** the Size criterion on #618.

## Success Metrics

Each metric is computed from the review records' veto listings and Decisions asked, with no new store.

- How often the maintainer vetoes a taken council decision.
- The maintainer questions per design review that taken council decisions avoided on choices with no strong recommendation.

## Out of Scope

- The Scout research bioform from the earlier Abathur and Scout epic (#440). Only the council work is absorbed here.
- Everything moved to #718: the runner member; the convening table data, levels and per-run cap; code scans and the council-only scan function; the council result schema and notice-size check; the fresh-cerebrate gate read; the `hivemind:council` workflow and the overlord hand-off clauses; Idea to Ready's moved D25; the mid-delivery use, #624; the built-script size reduction and the unattended outcome.
- #623, which stays under the Lair epic #603.
- Any UI or prototype.
- Requiring a second model, Codex, Fable or consumer CI. Each is detected and degrades.
- Changing the promotion gate.

## Further Notes

- **Slices.** #618 (decision brief in, recommendation and dissent out) moves under the council epic from #614. #624 (council consulted mid-delivery) belongs to #718 (Out of Scope).
- **Placement and slice order.** See the solution design, D1, D22 and Seam order.
- **Interim.** Until #618 merges, design decisions follow ADR-0046 decision 8's bullet "a weak recommendation or none is asked, never deferred; #638 may change this".
- **Sources.** The council parts of the Idea to Ready PRD as first committed, and the decisions under "Moved to #638 with the council" in the Idea to Ready review record.
