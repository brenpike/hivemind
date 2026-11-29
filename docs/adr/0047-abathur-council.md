# Abathur council: one decision service for choices with no strong recommendation

**Status:** accepted, 2026-11-29. Amends three accepted ADRs, and edits none of their files. [ADR-0026](0026-decision-autonomy-and-post-merge-report.md) decision 2: for design-stage decisions, a weak or absent recommendation with a clean gate goes to the council before it is deferred, recorded, taken or asked, unless its `needs_user_fact` is true or absent. ADR-0036 decision 9 keeps ADR-0026 on the current engine, so this amendment does not reach the script engine. [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md) decision 6: an eligible standard-delivery planner question whose recommendation is weak or absent goes to the council before it is taken or asked, and `decide()` stays the only place a decision is resolved. [ADR-0045](0045-lair-software-factory.md) decision 7: in an unattended run, an eligible planner question with no recommendation goes to the council before it parks, and a split or always-ask result parks as a `decision` park carrying the brief and the dissent. These rest on the user's answer Q2 A in the Idea to Ready design review, narrowed by answer Q6 A (design decisions D9 and D14). It ends [ADR-0046](0046-idea-to-ready-process.md)'s interim rule once the council ships: until the design-stage slice S2 merges, a design decision with no strong recommendation goes to the maintainer, as ADR-0046 decision 8 says. It does not amend [ADR-0037](0037-standard-delivery-on-script-engine.md): `decide()`, `resolveDecision`, the Ask Set, the list reasons, the check order and `resume_args` are unchanged, and injection-suspect stays terminal. It does not amend [ADR-0042](0042-tool-neutral-local-review.md) decision 9: `run-review.sh` still runs every local review.

## Context

Some design and delivery choices come with no strong recommendation, and each goes straight to the maintainer, or parks an unattended run. The [PRD](../prds/abathur-council.md) asks for a council: two to four read-only members look at one choice from assigned angles and, where configured, other models, and Abathur weighs them into one recommendation. The [solution design](../initiatives/abathur-council/solution-design.md) sets the HOW and its slices. This ADR records its decisions that are hard to reverse.

The council was first designed inside Idea to Ready (#614) with its own ADR-0047, which left that design when the council split out after design review round 4 (#638, seeded as #716). This ADR replaces that draft. Its decisions build on the decisions and answers Idea to Ready moved here, and the design's code truth replaces what changed since.

Today:
- `decide()` takes a weak recommendation and asks one with strength `none` (ADR-0036 decision 6).
- A weak or absent design decision is asked (ADR-0046 decision 8, answer Q16 A).
- A choice with no recommendation parks an unattended strain (ADR-0045 decision 7), which is not built yet (#607).
- `plugin/references/decision-brief-schema.json` carries `recommendation.strength`, but no dissent, no member provenance and no mark for a fact only the user holds. The build bundles it into every built workflow script.
- The built standard-delivery script is 192770 characters long, 230 under the build's 193000-character limit, which keeps a 7000 margin under the 200000-character ceiling of the Workflow approval dialog.

## Decision

1. **The council is its own workflow.** `hivemind:council` is a workflow script, `plugin/workflows/council.js`, launched only by the overlord. A delivery run hands one eligible planner question off through a pause that asks nothing; the overlord launches the council with that hand-off and resumes the delivery run with the result. The guide launches it for a design-stage decision. The delivery script grows only by the hand-off, after a size-reduction slice of the build frees room for it. See design D1 and D15.
2. **One service, two callers.** The design stages consult it for a design decision with no strong recommendation; standard-delivery consults it for a weak or unanswered planner question. pr-feedback-remediation, analysis-only and Instinct never consult it. Mid-delivery stops other than planner questions are never consulted. See design D4 and D14.
3. **The council's code picks the members.** The council workflow launches two to four members in parallel, the runner member counted: three Overseers on assigned angles and models, and one runner member on the configured local review tool when it can run. Then it launches Abathur, which returns only an option id among the input's, a strength (`strong` or `none`) and a why. Abathur never picks the members it judges. See design D13.
4. **The shared brief gains one field; the rest is council-only.** The decision brief gains only the optional boolean `needs_user_fact`. Only `false` makes a brief eligible; `true` or absent never does. The dissent, each member's angle and model, and whether a second model took part live in a council result shape that holds the whole composed brief and is bundled only into the council workflow. In the composed brief only `recommendation` and `gate` may change, and no member or Abathur text reaches options, problem, criticality, assumptions or gate. See design D3 and D13.
5. **Every gate stays the producer's.** The gate of the producer's own option is the input's; a switched option gets one fresh hivemind:cerebrate gate read. For a delivery caller, `decide()` resolves the composed brief, so a gate trip asks. For a design caller, take or ask stays the conductor's judgment under the design-decision rule. See design D12.
6. **The answer re-enters as a reply built in code.** A taken council answer reaches the delivery run as the reply of its hand-off round, `Council: Q1 <letter>.` with each member's angle and model, or `Council: none` for no result. It holds no model text. The overlord relays it as the one reply the user did not type. The run's revise pass plans again with the answer settled, logs it as decided by the council, lists it on the pull request for veto, and applies no approval from it. `resume_args` stays `{answers, build}`. A split reaches the user as one question with each side's reasoning and the dissent; the user's reply resumes the delivery run. See design D16.
7. **The convening rule is data with a per-run cap.** The autonomy table gains a top-level `council_consult` object, never a row: one value per level and `per_run_cap`. The initial values are `consult` at `high`, `skip` at `balanced` and `low`, and a cap of 2, with `unattended` set after #607. A data test fails any consulting level whose `planner_question` cell is not `auto`, so an unattended consult always convenes. Past the cap a question is resolved as it came. Hard stops, gate trips, `table_surface` asks and questions not marked `needs_user_fact` false are never consulted. See design D5, D8 and D19.
8. **A second model is optional.** A runner member, or an Overseer whose configured model differs, gives a second model. With none, members differ by angle only and the result says so; neither Codex nor Fable is required. `HIVEMIND_COUNCIL_MODELS` sets each Overseer's model with the design reviewer's fallback: an unreachable model falls back to Overseer's own, a malformed setting is reported, and the result names each member's model. See design D17.
9. **The runner member is a sixth runner-gate script.** `council-member.sh` joins the Synapse Runner Gate, its brief arriving only through `.hivemind/council-inputs-<token>.json`, with `Edit(.hivemind/council-inputs-*.json)` seeded beside the molt and pull request rules (answers Q3 A and Q7 A). It runs under the `codex-plugin` preset or a JSON argv list, shares only the runner kernel with `run-review.sh`, and names the tool, never a model. See design D10.
10. **Council text is scanned in code for both callers.** Every opinion is scanned before Abathur and Abathur's output before compose, in the council workflow. A suspect scan is terminal, and an `approval` park once unattended runs exist. A failed member is dropped; fewer than two usable opinions, off-schema Abathur output or an unusable scan gives no council result, and the question is resolved as it came. See design D20.
11. **The overlord gains no agent.** Answer Q4 A allowed adding `hivemind:abathur` and `hivemind:overseer` to the overlord's Agent allowlist. Because the council workflow's script launches them, the allowlist and the overlord's Write grant are unchanged. See design D11.
12. **The member is named Overseer.** Synapse is the runner agent and keeps its name, so the member is `overseer` and the judge `abathur`. See design D6.

## Considered options

- **The council inside the standard-delivery script.** Rejected: 230 characters remain under the build limit, and raising the limit spends the margin that keeps the script approvable.
- **A skill or agent the delivery run calls.** Rejected: an agent cannot launch the members, and a skill runs in the main session, not inside a run.
- **The council folded into a size reduction of the delivery script alone.** Rejected as the only change: it buys room once, and the next feature meets the same wall. The design pairs a build-level size reduction with a small hand-off instead.
- **Dissent and provenance inside the shared brief.** Rejected: every bundled copy and every planner's output schema would grow by a field only the council writes.
- **A new resume key for the council's answer.** Rejected: it changes `resume_args` and costs the delivery script more than the reply channel, which the revise pass already reads.
- **A council reply carrying Abathur's why.** Rejected: it would put model text in a planner prompt.
- **Abathur picking its own members.** Rejected: the judge would choose whose opinions it weighs.
- **Consulting hard stops, gate trips and every stop of a run.** Rejected: those always reach the user, and a council could only delay them.
- **Requiring two models.** Rejected by the PRD: a project with no second model configured would have no council.
- **Consult as a third `decide()` action with a council ask reason.** Rejected: it amends ADR-0037's closed Ask Set.
- **A council answering a question whose `needs_user_fact` is absent.** Rejected: a producer that leaves the field out would let the council answer a fact only the user holds.
- **Recording the council in ADR-0046.** Rejected: a separate ADR lets the council be amended alone (design D7).

## Consequences

- Fewer maintainer questions and fewer parks: a weak or unanswered question the council answers strongly is taken and listed for veto, and a real split is asked with the dissent laid out.
- Each consult costs at least five agent runs (members, Abathur, two scans) and a revise pass, and a switch adds a gate read, bounded by `per_run_cap`.
- A delivery run with an eligible question pauses once per consult with no question to the user, and the council workflow has its own approval prompt. A refused, declined or failed council launch resumes the run with `Council: none`, so the question is resolved as it came.
- The build writes denser built scripts, so the approval preview is harder to read line by line.
- Every taken council decision names each member's angle and model where the maintainer can veto it: the pull request for a delivery run, the review record and the docs pull request for a design decision.
- The council adds no credential and does not change the merge path.

### Residuals

- **A user's reply in the council's form.**
  - Scope: a reply to a hand-off round that a user types in the council reply form is journaled as the council's.
  - Ground: the overlord answers hand-off rounds itself, so a user reaches one only by typing over it.
  - Bounded impact: it grants no authority the user lacks and applies no approval; the journal misnames who decided.
  - Source: solution design, Trust boundaries.
- **A revise pass that does not settle the council's label.**
  - Scope: the question is asked again in the next pause, and is not handed off twice in one pass.
  - Ground: which shown questions a reply settles is the planner's judgment, for a council reply as for a user's.
  - Bounded impact: the user sees the question; nothing runs while it is open.
  - Source: solution design, Failure modes.

References: [docs/prds/abathur-council.md](../prds/abathur-council.md), [docs/initiatives/abathur-council/solution-design.md](../initiatives/abathur-council/solution-design.md), [ADR-0026](0026-decision-autonomy-and-post-merge-report.md), [ADR-0036](0036-analysis-only-first-workflow-on-script-engine.md), [ADR-0037](0037-standard-delivery-on-script-engine.md), [ADR-0042](0042-tool-neutral-local-review.md), [ADR-0045](0045-lair-software-factory.md), [ADR-0046](0046-idea-to-ready-process.md), [docs/initiatives/idea-to-ready/solution-design.md](../initiatives/idea-to-ready/solution-design.md), issues #607, #618, #624, #638 and #716.
