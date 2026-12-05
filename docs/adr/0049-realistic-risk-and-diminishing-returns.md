# Realistic risk decides review fixes, and loops stop at diminishing returns

**Status:** accepted, 2026-12-04. Amends three accepted ADRs. [ADR-0038](0038-root-cause-at-the-first-finding.md) decisions 1 and 2: likelihood and impact now decide, root causes included (decisions 1 and 2 below). [ADR-0037](0037-standard-delivery-on-script-engine.md), Amendment 2026-11-07: loop caps open a draft PR and service limits are waited out (issue 549, PR 2): a loop cap now opens a ready PR (decision 6). ADR-0037, Amendment 2026-10-23: local review holds the pull request on every path (issue 444), its two-round rule for diminishing returns: one edge-case-only round now ends local review (decision 5). [ADR-0046](0046-idea-to-ready-process.md) decision 6, the diminishing-returns check: the check now picks its option itself and lists it for veto (decision 7). ADR-0046's own text is aligned only at its own re-review, so its file is not edited here.

## Context

For months the maintainer has asked that review loops stop chasing edge cases that will not realistically happen, and stop once fixes reach diminishing returns. The rules did not follow that direction.

ADR-0038 began from a whack-a-mole run: three structural fixes hardened a boundary that does not exist. Its answer was to triage at the first finding, and to fix every found root cause at its source, whatever its impact. That second rule brought the chasing back. A root cause that needs an exotic setup or a hostile local process still had to be fixed in the PR that found it, so each round found the next unlikely case on the same surface and fixed it.

Three more rules kept loops running. Local review could exit on diminishing returns only after two edge-case-only rounds in a row. A finding counted as out of the threat model only when a project had recorded one; with none recorded, recording one was a call to ask or take before the finding could be rejected. And a loop cap opened a draft PR, which the maintainer then had to turn ready by hand.

## Decision

1. **A likelihood gate opens First-Finding Triage.** Before any fix or escalation, every non-trivial finding is asked: would it realistically happen in normal use? A finding that needs what the default threat model excludes, or an exotic setup, does not. It is accepted, listed in the PR body (or its review thread once the PR is open), and never fixed, escalated, filed or blocking.
2. **Impact and likelihood decide, root causes included.** A realistic, high-impact root cause is still fixed at its source in the PR that found it, introduced or inherited. Any other root cause is a one-line PR note. Origin is still never a ground for a residual.
3. **A default threat model.** Inside it: one local user; the agent, its own tools, the plugin and the checkout are trusted; nothing else runs against the same checkout at the same time. Outside it: a race between concurrent commands on one checkout; a hostile local user or process; tampering with the checkout, `.hivemind/` or the tools. External content stays untrusted. Until a project records its own threat model, a reviewer cites this one as the record, and never asks or hardens. Its home is `### Default Threat Model` under `## First-Finding Triage` in `plugin/governance/remediation-doctrine.md`.
4. **Only a realistic, high-impact finding is escalated or replanned.** Any other finding gets a simple fix or a one-line PR note, with no deferral destination needed.
5. **One edge-case-only round ends local review.** The reviewer takes the diminishing-returns exit after a single round whose findings are all edge cases or wording. The two-round gate is dropped. The fix-ledger detector in `hivemind:detect-remediation-signals` keeps its own minimum of 2 iterations.
6. **A loop cap opens a ready PR that lists what is left.** At a loop cap the run opens the PR ready for review, listing the open findings. A launch that asks for a draft keeps the draft. Instinct still stops at its cap.
7. **Design review follows the same rule.** A finding accepted on likelihood is rejected and leaves a round clean. When the diminishing-returns check fires, it picks its option itself and lists the choice for veto, instead of asking.

## Text homes

- `plugin/governance/remediation-doctrine.md`: the likelihood gate, question 1 and question 4 of `## First-Finding Triage`, `### Default Threat Model` and `## Bounded-Impact Gating`.
- `plugin/agents/local-reviewer.md`, `plugin/agents/github-reviewer.md`, `plugin/agents/overlord.md` and `plugin/agents/cerebrate.md`: the triage, the one-round exit and the escalation bar.
- `plugin/skills/detect-remediation-signals/references/cluster-case-studies.md`: the lesson fixes only a root cause that triage keeps.
- `plugin/skills/design-review/SKILL.md` and `plugin/skills/design-review/references/record-format.md`: likelihood-accepted findings and the diminishing-returns check.
- `plugin/governance/workflow.md` (PR Requirements) and `plugin/skills/open-plan-pr/SKILL.md`: a capped run's ready PR.
- `plugin/workflow-src/lib/gates.js`, `plugin/workflow-src/lib/pr.js`, `plugin/workflow-src/lib/record.js`, `plugin/workflow-src/standard-delivery/review.js` and `plugin/workflow-src/standard-delivery/contract.js`, and the generated scripts that follow.
- `docs/engineering-principles.md` P27 and `README.md`.

## Considered options

| Option | Rejected because |
|---|---|
| Keep a draft PR at a cap when `HIVEMIND_AUTO_MERGE` is set | It adds a second cap path for one setting. The PR lists the leftovers, and post-PR review still gates the merge |
| Extend the ready PR at a cap to Instinct | Rejected for now: kept out of this change |
| Keep the two-round gate for diminishing returns | It forces one more round of edge cases after the first one shows the loop is done |

## Consequences

- Review rounds end sooner, and unlikely findings reach the maintainer as PR notes instead of fixes.
- ADR-0038's whack-a-mole guard stays: triage still runs at the first finding, and a realistic, high-impact root cause is still fixed at its source.
- A project with real concurrent use or a hostile-process risk records its own threat model, which replaces the default.

### Residuals

- **Auto-merge of a capped PR.** When `HIVEMIND_AUTO_MERGE` is set, a PR opened ready at a cap can merge with findings left. Bounded: the PR lists them, and post-PR review still gates the merge.
- **A wrong likelihood call.** A finding judged unlikely may be a real defect, and it ships. Bounded: the PR lists every accepted finding, and post-PR review reads the diff again.
- **Rejected findings are listed by short id only.** The PR names each one by its id, not its text, so no reviewer text reaches the PR. Bounded: the maintainer can look up each id before the merge.
