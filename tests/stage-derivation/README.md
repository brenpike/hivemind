# tests/stage-derivation

Fixture home for `tools/test_stage_derivation.sh`, the offline behavioral runner
for the stage derivation library `plugin/skills/_shared/stage-derivation.sh`
(issue #621, ADR-0046): `hivemind_stage_derive`, `hivemind_stage_handoff` and
the evidence read `hivemind_stage_evidence_gh`. The library's header holds its
full contract, the evidence JSON v1 and the precedence; this file describes how
the suite tests it.

The suite needs only bash, git and jq, and makes no live `gh` call. It builds
every commit in a scratch repository with plumbing (`hash-object`,
`update-index --index-info`, `write-tree`, `mktree`, `commit-tree`), so every
tree entry mode is exact. A case's docs head commit has its trunk commit as
parent, so the merge-base that verify reads is real. A recording `git` wrapper
first on `PATH` logs each git argv. A recording `gh` stub beside it logs each
call's argv and serves a canned reply only for a call whose argv matches a
route exactly, else exits 1; the suite fails when any derive or handoff case
called it. `HOME` points into the scratch space and `GIT_CONFIG_NOSYSTEM` is
set, so no user or system git config reaches a case.

Each call sources the readiness check library, the record verify library and the
stage derivation library, in that order, in a fresh `bash -c` twice, once under
`set -euo pipefail` and once under `set -u` alone, and both runs must give the
same stdout, stderr and exit status. Every git argv a case runs must start with
`--no-replace-objects --literal-pathspecs`.

## docs.json

A map from a document name to its content: PRDs whose `**UI:**` line is `yes`,
`no`, `maybe` or missing, another initiative's PRD, a solution design, a
delivered one and a full one (`design-full`, every template section, the one a
passing slice's Design block links), the UI prototype's `index.html`,
`notes.md` with no `## Verdict` section, with an empty one and with a filled one
(CRLF), and a malformed review record.

## cases.json

A list of cases. Each has a `name`, a `trunk` spec and either `expect` or
`error`.

### Specs

`trunk` builds the trunk commit. `docs`, when present, builds the docs head
commit, with the trunk commit as parent. A spec is `{docs, records, objects}`,
each key optional:

- `docs` maps a repository path to a `docs.json` name. A docs spec starts from
  the trunk spec's documents; `null` deletes a path.
- `records` is a list of review records, each written at its `path`, by default
  `docs/initiatives/demo/review-record.md`. A docs spec without `records` keeps
  the trunk spec's. A record is `{raw: <docs.json name>}`, or it is built from
  `stamps`, `verdict` (default `pass`), `open` (default all 0), `rounds` (default
  2) and `clean_round` (default true), with a Findings table of one fixed low
  row. A stamp is a path, stamped with the blob of its document in the same
  spec, or `{path, doc}`, stamped with the blob of the `docs.json` document
  `doc`, so a stale stamp names other content. The default stamps are the PRD
  and the solution design of the record's slug.
- `objects` turns a path into a `symlink` (to `target`), a `gitlink`, a `tree`
  (the file moves to `<path>/child.md`) or a `symlinked-dir` (the folder moves
  to `target` and a symlink takes its place). A docs spec carries only its own
  objects.

### Evidence

`evidence` is shorthand for evidence JSON v1, expanded by the suite:

- `seeds` defaults to one open seed, issue 1, by a writer, whose body opens
  with the demo marker and a CRLF line ending; a seed entry defaults `state`,
  `author_can_write` and `body` the same way.
- A `pull_requests` entry defaults to an open `docs/demo` pull request from
  `acme/widgets` by a writer, not a draft, whose head is the docs head commit.
- A `branches` entry defaults to the docs head commit, used by no pull request.
- A `slices` entry is an open slice under issue 1 whose labels hold every rating
  family; `rated` false keeps only the type label, `labels` replaces the label
  names, and `labels_truncated` true sets `hasNextPage`. `body` replaces the
  body, `blocked_by` gives the blocked-by nodes (`number`, `state`),
  `readiness_patch` is merged over the snapshot, and `last_edited_at`,
  `renamed_at` and `ready_events` default to none. A ready event needs
  `created_at`; its `actor` defaults to a `User` and `actor_can_write` to true.
  The epic defaults to issue 1, labeled `type:epic`, with one sub-issue per
  slice.
- `version` and `epic` may be given to break the evidence; a given epic carries
  its own `labels`.

`evidence_raw` instead gives the stdin bytes verbatim.

Placeholders in evidence, arguments and `expect`: `{{trunk}}` and `{{docs}}`
are the case's commits, `{{short}}` the trunk's 7-hex prefix, `{{upper}}` the
trunk in capitals and `{{unfetched}}` a well-formed id of no object.

### Arguments and expectations

Derive runs with the trunk commit, `acme/widgets`, `main` and `demo`, unless
`trunk_arg`, `repo_arg`, `trunk_name_arg` or `slug_arg` overrides one.

- `expect` gives `stage`, `status`, `next` and `reasons`, compared exactly, and
  `ignored`, compared exactly and empty by default. `seed`, `docs` and `slices`
  are compared when given. The output must be one compact object with the
  contract's keys in order, naming the slug and the trunk commit.
- `error` gives the failure token: exit 2, stdout empty and exactly one stderr
  line. `no_git` true also asserts no git call.
- `lacks` lists text stdout must not hold, and `no_git_text` text no git argv
  may hold.

### Review record on trunk

Per ADR-0046's 2026-12-04 amendment, a review record that parses on trunk was
accepted by the human merge that put it there. `trunk-record-failing` (verdict
`fail`, rounds 1) and `trunk-record-open-finding` (one open low finding) give
`docs-pull-request / done / slice` with no reasons, and so does
`trunk-record-failing-capped-stale`: verdict `fail`, rounds 3, every open count
0, `clean_round` false and a solution design stamp holding other content.
`trunk-stale-record`, a passing record with that stale stamp, still gives
`design-review / stale / re-review`. A docs head case keeps the pass rule, so
`docs-record-failing` still gives `design-review / in-progress / review`.

## handoff-cases.json

A list of handoff check cases, run with `hivemind_stage_handoff` and the
arguments trunk commit, `acme/widgets`, `main` and `demo`; `trunk_arg`
overrides the first. Each has a `name`, an optional `trunk` spec, `evidence`
and either `expect` or `error`, with `no_git` as in cases.json.

- `trunk` defaults to a current trunk: the PRD `prd`, the solution design
  `design-full` and a passing record stamping both.
- Each `slices` entry first takes two handoff defaults, then the cases.json
  shorthand: a body whose Design block links that solution design, its
  `Readiness check` heading and the record, and one `readiness:ready` labeled
  event by a `User` writer at `2026-02-01T00:00:00Z`. An entry's own `body` or
  `ready_events` replaces them.
- `expect` gives `result`, `reasons` and `slices`, compared exactly, and
  `ignored`, compared exactly and empty by default. The output must be one
  compact object with the contract's keys in order, naming the slug and the
  trunk commit.
- `derive`, when given, also runs `hivemind_stage_derive` on the same evidence
  and compares its `stage`, `status`, `next` and `reasons` exactly, and its
  `ignored` with the case's `expect.ignored`.

`record-failing`, a trunk record at verdict `fail` with no slice, gives only
`no_slices`: the record counts once merged. `pass-record-failing-accepted` is
`pass-one-slice-blocked` with a trunk record at verdict `fail` whose solution
design stamp holds other content; it still gives `pass`, and no slice carries
a record code.

## gh-cases.json

Cases of the evidence read, run with `hivemind_stage_evidence_gh` and the
arguments `acme/widgets` and `demo` through the recording `gh` stub. The file
is one object:

- `base` maps a reply key to a canned reply. A key names one call: `seeds`
  (the seed marker search), `pull-requests` (the docs pull request search),
  `refs` (the docs branches), `epic:<n>` (the seed's labels and sub-issues),
  `snapshot:<n>` (the readiness check's snapshot read), `timeline:<n>` (the
  slice's lastEditedAt, labeled and renamed events) or `permission:<login>` (the
  REST permission read). A reply is `json`, written as one line, or `raw` text,
  with `rc` gh's exit status, 0 by default. The suite pins each call's argv,
  the constant GraphQL query and every variable as its own `-f` or `-F` entry,
  so a call whose argv differs in any byte gets no reply and exits 1. The base
  replies make one full read: a seed by a writer beside a malformed-marker
  issue, a marker on a later line and a Bot's seed; same-repository, fork,
  deleted-fork, Bot, unnamed and non-`docs/` pull requests; used, unused and
  non-`docs/` branches; and two slices whose ready events have a non-latest
  actor, a reader as latest actor, and a null actor, a Bot and a writer tied.
  Every pull request node carries `state` `OPEN`.
- `cases` each run the read against `base` with the case's `replies` merged
  over it (`null` removes one) and each `patch` (`reply`, `path`, `value`) set
  in a reply's `json`. `calls` lists the reply keys of the calls one run must
  make, in order, and nothing else; the suite checks the log of both shell
  modes. Then exactly one of: `expect`, the whole evidence, compared exactly,
  where `{"$reply": <key>}` stands for that reply's issue node; `checks`, a
  list of `path` and `value` pairs the output must hold; or `error`, the
  failure token, with stdout empty and one stderr line. `args` replaces the
  arguments, `gh` false runs with no `gh` on `PATH`, and `libs` `stage-only`
  sources this library alone. Every case also asserts no git call.
  `no-call:merged-pull-request` serves one `MERGED` node, which the search
  index can still list as open: it is absent from the evidence and no
  permission read is made for its author. `gh-failed:pull-request-state-missing`
  serves a node with no `state`, which gives `gh-failed`.
- `pipes` each name a recorded fixture, from `cases.json` or (`fixture`
  `handoff`) `handoff-cases.json`. The suite expands the fixture's evidence,
  serves it as the replies gh would give for it (each seed author
  `seed-author-<n>` and pull request author `pr-author-<n>`, a writer per the
  fixture's flags, and each pull request's `state` `OPEN`), reads it back with the evidence read, and pipes the output
  into derive, and for a handoff fixture also the handoff check, at the
  fixture's commits: each must give the fixture's expected result, with no gh
  call.

## Cases in the script

Cases that need no fixture run from the script itself: the library's form (no
shebang, no `BASH_SOURCE`, no sourced file, the `P18 FLOOR EXCEPTION` marker,
no `gh` command but the evidence read's GraphQL and permission calls, `bash -n`,
and sourcing twice changes no option or variable),
argument-count `usage` with no git call for both functions, a path slug's
`usage` for the handoff check, `missing-library` with no git call for both,
`git-failed` for a deleted tree object, the same result from a subdirectory
working directory, and that no derive or handoff case called `gh`.
