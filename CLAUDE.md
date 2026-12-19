# CLAUDE.md

Guidance for Claude Code instances working **on this repo** (not consuming the published plugin).

## What this repo is

Source for the `hivemind` Claude Code plugin + a single-plugin marketplace pointing at it. The agent roster lives in `plugin/agents/` and the skill roster in `plugin/skills/` — read those directories for the current set rather than a count here; governance docs are plugin **runtime data** loaded by agents, not just human reference.

**Design for the consumer project.** HIVEMIND runs in arbitrary consumer projects. This repo's CI, `tools/validate.sh`, branch ruleset, admin bypass and local settings exist to develop the plugin, not as things the plugin may rely on. Never plan or design a feature that requires a consumer to have CI, required checks, a ruleset, Codex, Fable, claude-mem or any other optional capability; detect it and degrade with a stated fallback. See `docs/engineering-principles.md` P26.

## Engineering principles

Project engineering principles governing how prose, scripts, and skills are factored across agents/skills/governance live in `docs/engineering-principles.md`. Consult it before extracting procedure out of an agent or skill, or when deciding whether something belongs in a script, a skill, or a governance doc.

Prose under `plugin/` follows `docs/engineering-principles.md` P25 (Prose Authoring) and must fit its byte budget in `tests/policy/prose-byte-budget.json` (`tools/policy_check.sh` CHECK 18); raising a budget needs a user-approved entry in `tests/policy/prose-budget-raises.json`, which CHECK 18 checks against the merge-base.

## Repository layout

```
.claude-plugin/marketplace.json   # marketplace manifest at repo root → source: ./plugin
plugin/                           # plugin root (resolves to ${CLAUDE_PLUGIN_ROOT})
  .claude-plugin/plugin.json      # plugin manifest (name, version)
  agents/{overlord,cerebrate,drone,changeling,synapse,local-reviewer,github-reviewer,overseer,abathur}.md
  hooks/                          # hooks.json + synapse-gate.sh (PreToolUse runner gate)
  skills/<skill-name>/SKILL.md
  skills/_shared/                 # cross-skill shared assets: reference docs (LANGUAGE.md, DEEPENING.md) plus shell libraries sourced by skill engine scripts
  governance/                     # *.md loaded by agents at runtime
  workflows/                      # *.js generated workflow scripts, built from workflow-src/
  workflow-src/                   # workflow script sources, built by tools/build_workflows.mjs
README.md
CLAUDE.md
```

`${CLAUDE_PLUGIN_ROOT}` resolves to `plugin/` because that's where `plugin.json` lives. All cross-refs inside `plugin/` use `${CLAUDE_PLUGIN_ROOT}/...` paths — never relative or repo-rooted paths.

Anything the runtime loads must live under `plugin/`.

## Editing rules specific to this repo

- **Path refs across plugin files MUST use `${CLAUDE_PLUGIN_ROOT}/...`.** Bare `governance/foo.md` or `agents/foo.md` paths break when consumers install the plugin. Grep for bare paths before merging.
- **Agent frontmatter limits:** Claude Code plugin system does not honor `mcpServers` or `permissionMode` in agent frontmatter. Read-only enforcement on cerebrate is its `tools:` list, not `permissionMode`. That list holds no Bash, Write or Edit. A `Bash(...)` entry grants the whole Bash tool (ADR-0010, amendment 2026-10-20), so never add one. `tests/policy/safety-planner-no-write.json` pins the list. Don't re-add these fields.
- **A plugin script path in a command or `Bash(...)` grant is one double-quoted word:** `bash "${CLAUDE_PLUGIN_ROOT}/skills/<s>/scripts/<s>.sh" <args>`, and the grant `Bash(bash "${CLAUDE_PLUGIN_ROOT}/skills/<s>/scripts/<s>.sh" *)`. A bare path splits when the plugin path holds a space. In prose the path may also be a path-only code span or a `](...)` link target. `tools/policy_check.sh` CHECK 17 flags every other form in plugin Markdown.
- **Skills are namespaced as `hivemind:<skill>`** when consumed. Internal cross-references in skill/agent bodies should use the namespaced form so docs match runtime behavior.
- **Governance docs are load-bearing.** Renaming a section header inside `plugin/governance/*.md` may break agent rules that reference that header by name. Search for header references before renaming. A governance citation has one form: `${CLAUDE_PLUGIN_ROOT}/governance/<doc>.md` (Heading, Heading), e.g. `${CLAUDE_PLUGIN_ROOT}/governance/definitions.md` (Unsafe Git State, Worker Self-Check), or `${CLAUDE_PLUGIN_ROOT}/governance/<doc>.md` whole. Each name is a heading's exact text, with no `#` marks. A heading whose text holds a parenthesis or comma is cited by its parent section. `tests/workflow-scripts/governance-section-refs.test.mjs` fails any other form, and any name that is not exactly one heading of its doc, in plugin Markdown and JSON.

## Versioning

Single source of truth: `plugin/.claude-plugin/plugin.json` `"version"`. Each bump adds a dated `CHANGELOG.md` section. Policy: `plugin/governance/versioning.md`. README has no version.

## Branching / PR workflow

This repo dogfoods its own plugin's workflow. Authoritative rules: `plugin/governance/workflow.md`, `plugin/governance/definitions.md`. When working here, follow them — overlord → working branch → checkpoint commits → PR → Codex review.

Default branches:
- Trunk / PR base: `main`
- Working branch naming: per `workflow.md` (Branch Creation)

## Validation

No compiler or code-coverage suite. This is mostly a Markdown plugin; the only built files are the generated workflow scripts. The full validation suite (`tools/validate.sh --all`) enforces four categories of gates:

1. **JSON manifests parse** — both `plugin/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.
2. **Prose/contract linter** — `tools/policy_check.sh --strict`. Validates `plugin/` files against fixtures in `tests/policy/`, `tests/plugin/`, and `tests/workflows/`, and checks that `${CLAUDE_PLUGIN_ROOT}/...` path refs resolve. Advisory by default; `--strict` fails on any finding not in `tests/policy/policy-lint-allowlist.json`. Bare-path invariant enforced here (`CHECK8`).
3. **Report-format linter** — `tools/validate_reports.sh --batch tests/reports/`. Validates agent report fixtures against report format contracts.
4. **Workflow scripts**: the build drift check (`node tools/build_workflows.mjs --check`, generated `plugin/workflows/*.js` match their sources) plus the node tests in `tests/workflow-scripts/`, run by `tools/test_workflow_scripts.sh`. Needs Node 18 or later.

### Local pre-merge

Validation runs **once, before opening the PR**, at the `validate` workflow state. The gate is exactly one command:

```bash
bash tools/validate.sh --changed
```

It escalates to the full suite by itself (see the FAIL-CLOSED guarantee below), so the gate never also runs `--all` or `--self-test`. Those two stay CI and manual checks, listed below for that use only.

This resolves the merge-base against `origin/main` → `main` → `HEAD~1`, computes the changed-file set (committed diff + uncommitted working-tree changes), and runs only the suites relevant to those paths. The path→suite mapping lives in `tools/validate.sh`; docs here summarise it rather than duplicate it.

**FAIL-CLOSED guarantee:** any unmapped path inside a code-bearing tree, an unresolvable base ref, or any edit to `tools/**` (validator bootstrap) escalates automatically to the full suite. `.claude/settings.json` routes to two suites: the policy suite, because a policy fixture asserts its rule set as raw text, and the `json-manifests` parse gate, because only a real `json.load` proves Claude Code can still load the file after an edit; the rest of `.claude/` stays docs-only by design. Nothing relevant is ever silently skipped.

Not part of the gate: for a manual exhaustive local run identical to the push-to-main CI gate:

```bash
bash tools/validate.sh --all
```

Not part of the gate: to assert manually that the path→suite mapping covers every suite and test directory (no coverage gaps):

```bash
bash tools/validate.sh --self-test
```

Smoke install in a scratch Claude Code session before publishing breaking layout changes:

```text
/plugin marketplace add <local-path-or-git-url>
/plugin install hivemind@brenpike
```

### CI behavior

CI runs via `.github/workflows/policy-check.yml` (job: `policy-check`), enforced on every PR and every push to `main`:

- **PR:** `bash tools/validate.sh --changed --base origin/main` — path-selective subset.
- **Push to main:** `bash tools/validate.sh --all` — full suite merge gate (belt-and-suspenders).

### Change-Class Validation

`tools/validate.sh --changed` performs change-class selection automatically. There is no manual table to consult: the dispatcher maps each changed path to the relevant suites (FAIL-CLOSED) and runs only those. Edits outside every code-bearing tree (e.g. `README.md`, `docs/` outside `docs/initiatives/`, `docs/prds/` and `docs/adr/`) produce no code-suite runs; edits inside `plugin/`, `.claude-plugin/`, `tools/`, or `tests/` trigger the appropriate suites or, when a path is unmapped, the full suite. Edits under `docs/initiatives/`, `docs/prds/` or `docs/adr/` route to the record verify suite (`tools/verify_records.sh`).

## Common pitfalls

- Adding a new governance doc but forgetting to reference it from an agent → dead file.
- Adding a new skill but forgetting `${CLAUDE_PLUGIN_ROOT}/skills/_shared/...` ref when reusing shared helpers.
- Editing `marketplace.json` `source` away from `./plugin` — breaks consumer installs.
- Putting plugin content at repo root instead of under `plugin/` — `${CLAUDE_PLUGIN_ROOT}` will not resolve where authors expect.
- Adding/renaming a load-bearing governance section with named consumers (or editing a `tests/policy/safety-*.json`) without adding the consumer-assertion fixture → unprotected coupling (P3).
- Authoring a `tests/policy/safety-*.json` fixture without reading the pin-authoring contract in `tests/policy/README.md` → overclaimed or wrong-clause pins that leave the suite green through a real regression.
- Adding a bare or never-matching file-tool entry (`Read`, `Write`, `Edit`, `Glob`, `Grep`) to a non-executor skill's `allowed-tools` → fails CHECK 16. Use `Read(~/.claude/plugins/cache/brenpike/hivemind/**)` or the navigator's own `Edit(.hivemind/...)` inputs-file entry (`docs/skill-authoring.md` "Skill File-Tool Grants").
- A `tools/` script that runs `mktemp` inside a command, process or backtick substitution (with any wrapper or option before it) or at the start of a statement, or calls a scratch helper inside a substitution → fails CHECK 19. Use `make_scratch_dir` or `make_scratch_file` from `tools/lib/scratch.sh`, called as a bare statement. The scan reads one line at a time, so reword a flagged line rather than expect a wider scan.

## Companion plugins referenced

`claude-mem` is optional — cerebrate reads its memory directly via the MCP search tool (`mcp__plugin_claude-mem_mcp-search__*`) when present, skips when absent. Writes go through claude-mem's automatic capture (there is no write MCP tool). When `claude_mem=yes` and claude-mem is installed, `seed-hive` provisions claude-mem's `CLAUDE_CODE_PATH` in `~/.claude-mem/settings.json` (only when currently empty) so its background worker can locate the `claude` binary. Do not hard-require it from any agent or skill.

`codex@openai-codex` is optional — it is the default local-review preset (`codex-plugin`) for the pre-PR review the `local-reviewer` agent runs via `hivemind:adaptation-cycle`. Local review itself is tool-neutral. When no reviewer can run, local review is skipped and the PR body and final report carry a warning; output the review cannot parse, or a reviewer that modified the working tree, blocks. Run `codex:setup` after installation. Do not hard-require it from any agent or skill.

The local review tool is picked by `HIVEMIND_LOCAL_REVIEWER`, set in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). Unset → the `codex-plugin` preset when the Codex plugin is installed, else local review is skipped with a PR warning. The value is the preset name `codex-plugin` or a JSON argv list run with no shell: an element exactly `{prompt}` receives the whole prompt as one argument, else the prompt goes on stdin (e.g. `["codex","exec","--sandbox","read-only","-"]`, `["copilot","-p","{prompt}","-s","--no-ask-user","--deny-tool=write","--deny-tool=shell"]`). Any other value skips local review. Every reviewer runs through the plugin script `run-review.sh`, granted by the adaptation-cycle skill's `allowed-tools`, so no allow rule is needed; a permission refusal of that call blocks local review. `HIVEMIND_LOCAL_REVIEW_MODEL` is removed: set the model in the tool's own config or in the argv list. Reference: ADR-0042.

The default post-PR watch (see Branching / PR workflow above) can be switched off standing-wide via `HIVEMIND_SKIP_PR_WATCH`, set in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). Unset/empty → the overlord watches normally per its default-watch rule (zero behavior change). Set (checked by presence) → the overlord never watches, short-circuiting the read of the request text entirely. Because the committed settings file is in-repo, the key inherits into brood worktrees. Reference: ADR-0029.

The post-PR watch treats every Bot account that submitted a review or left a 👍 on the PR as an automated reviewer, with no reviewer product named in code. `HIVEMIND_PR_REVIEWERS` names more Bot logins, comma- or space-separated, the `[bot]` suffix optional, set in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). Unset/empty → no change. It adds to the default set and never narrows it; every listed login is still Bot-gated. `github-actions[bot]` counts only when listed. The `codex-only` filter is retired: use `<login>`. The loop never requests a review. Because the committed settings file is in-repo, the key inherits into brood worktrees. Reference: ADR-0043.

The merge after a clean post-PR watch is opt-in via `HIVEMIND_AUTO_MERGE`, set in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). Unset/empty → no change: the watch never merges and the human merges. The value is the merge method: `merge`, `squash` or `rebase`. Set → after the watch ends clean on a reviewer approval, including the settled form (`REVIEWER_SETTLED`: an in-scope Bot reviewed or 👍'd, no reviewer's latest review requests changes, 600 quiet seconds, every thread resolved or ending in HIVEMIND's own reply), the fixed script `merge-approved.sh` merges once, with no AI judgment, only when the PR is open and not a draft, an in-scope Bot reviewed or 👍'd, no reviewer's latest review requests changes, every thread is settled, and the head commit's check rollup is `SUCCESS`; it passes `--match-head-commit`. `HIVEMIND_AUTO_MERGE_ADMIN`, checked by presence, lets the script retry with `--admin` only when the plain merge is refused and its own check saw every check pass. Pending or failed CI keeps the watch running, so a CI failure is still fixed and the merge is retried at the next settled approval. On a PR that touches `docs/prds/`, `docs/initiatives/` or `docs/adr/`, renames a file or overflows its first page of 100 files, the script also runs a record gate: it fetches the head and base from the remote that names `OWNER/REPO` and runs record verify in merge mode. A record that fails prints `MERGE=skipped:record-blocked`, a check it cannot run prints `MERGE=skipped:record-unread`, and the human merges; a close-out pull request, whose one change marks a solution design delivered, skips the record check; a base that moved since its first read prints `MERGE=wait:base-moved`. Because the committed settings file is in-repo, the keys inherit into brood worktrees. Reference: ADR-0044.

The model of the cerebrate pass in `hivemind:design-review` is set by `HIVEMIND_DESIGN_REVIEW_MODEL`, in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). Unset, empty or malformed → the pass runs on cerebrate's own model; a malformed value is also reported as invalid. A model the pass cannot reach yields no round, and the pass re-runs on cerebrate's own model. The review record names each pass's reviewer and model. Because the committed settings file is in-repo, the key inherits into brood worktrees. Reference: ADR-0046.

The models of the two Overseers in the `hivemind:council` consult are set by `HIVEMIND_COUNCIL_MODELS`, in the `env` block of `.claude/settings.json` (committed) or `.claude/settings.local.json` (gitignored, per-account). The value is comma- or space-separated: entry 1 is the risk Overseer's model, entry 2 the fit Overseer's. Unset or empty → both run on Overseer's own model and the members differ by angle only; a malformed value is reported as invalid, never echoed, and both fall back. A model an Overseer cannot reach re-runs once on Overseer's own model. Abathur runs on its own model. Because the committed settings file is in-repo, the key inherits into brood worktrees. Reference: ADR-0047.

## Brood execution

The plugin supports parallel multi-overlord execution via spawn-brood and brood-status skills. Each brood session runs in its own git worktree as an independent Claude Code instance.

- **Architecture decision:** `docs/adr/0007-fleet-children-unaware-coordinator-dashboard.md` — children have zero brood awareness; coordinator is a status dashboard
- **Brood manifest:** `.hivemind/broods/<brood-id>/manifest.json` — one per brood, written by `spawn-brood.sh` and listed by `plugin/skills/_shared/brood-state.sh`, anchored to the spawning checkout root; already gitignored under `.hivemind/`. Layout reference: `docs/references/brood-manifest-model.md`.
- **Worktree sessions:** `.claude/worktrees/` (gitignored)

Children are standard overlord sessions receiving a task description. No brood-specific code paths exist in child sessions.

## Local developer setup

Periodically prune stale entries from `.claude/settings.local.json`. Common dead rules to remove: old project-name allowlist entries (e.g. `agent-framework` paths that no longer exist), malformed pseudo-Bash entries that don't match Claude Code's `Bash(...)` syntax, and any rule for the Codex plugin cache path, which local review no longer uses (ADR-0042). A bloated local allowlist accumulates false grants and obscures the actual permission surface.
