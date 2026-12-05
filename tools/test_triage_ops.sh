#!/usr/bin/env bash
#
# Behavioral unit runner for the triage MECHANISM substrate (triage-backlog skill, STEP-002).
#
# OFFLINE git/jq/bash TEST — CI-runnable with ONLY git + jq + bash present (NO gh / network /
# auth). git serves only the readiness cases' hermetic scratch repositories and a local bare
# origin (scratch HOME, fixed identity and dates, plumbing-built commits), with gh stubbed. It
# drives the pure transform core of:
#   plugin/skills/triage-backlog/scripts/triage-ops.sh
# via its documented offline seam (TRIAGE_OPS_OFFLINE=1 + the injection flags
# --current-labels-file / --response-file / --targets), feeds canned fixtures from
# tests/triage-backlog/, and asserts the emitted JSON equals a golden fixture under
# tests/triage-backlog/expected/. Each transform (triage_palette, compute_mutex_delta,
# build_deps_add_payload, surface_dep_response, normalize_deps_read, list-issues identity) is a
# PURE function of its injected input, so every case is deterministic and offline.
#
# Comparison is canonicalized (object keys sorted via -S, arrays deep-sorted) so jq key/element
# ordering can never flake the match. The palette shape cases assert structural invariants
# (family/value counts = 36 labels, every color a 6-hex string) rather than a frozen golden, so a
# deliberate color re-shade does not falsely fail while a count drift still does.
#
# Mirrors tools/test_fetch_normalize.sh's pass/fail counter + per-case assertion + helper-fn +
# exit-nonzero-on-any-fail + scratch-tmpdir-on-trap conventions. Read-only: the only writes are
# scratch files in a disposable tmpdir removed on EXIT.
#
# Usage:
#   ./tools/test_triage_ops.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=lib/scratch.sh
. "$SCRIPT_DIR/lib/scratch.sh" || exit 2
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
OPS="$REPO_ROOT/plugin/skills/triage-backlog/scripts/triage-ops.sh"
TB_DIR="$REPO_ROOT/tests/triage-backlog"
EXPECTED_DIR="$TB_DIR/expected"

[ -f "$OPS" ] || { echo "FAIL: script under test missing: $OPS" >&2; exit 2; }
[ -d "$TB_DIR" ] || { echo "FAIL: triage-backlog fixture dir missing: $TB_DIR" >&2; exit 2; }
[ -d "$EXPECTED_DIR" ] || { echo "FAIL: expected-output dir missing: $EXPECTED_DIR" >&2; exit 2; }
command -v jq >/dev/null 2>&1 || { echo "FAIL: jq is required to run this suite" >&2; exit 2; }
REAL_GIT="$(command -v git)" || { echo "FAIL: git is required to run this suite" >&2; exit 2; }

make_scratch_dir TMPDIR_TEST
trap 'rm -rf "$TMPDIR_TEST"' EXIT

PASS_COUNT=0
FAIL_COUNT=0
pass() { echo "PASS [$1] $2"; PASS_COUNT=$((PASS_COUNT + 1)); }
failed() { echo "FAIL [$1] $2"; FAIL_COUNT=$((FAIL_COUNT + 1)); }

# canon: deep-canonicalize one JSON value into a single deterministic line. Sort object keys (-S)
# and recursively sort every array, so neither key order nor array element order can flake an
# exact-match comparison. (The script already `unique`s its delta arrays, but deep-sorting here
# makes the test robust to any future ordering change in the transform.)
canon() {
  jq -S -c '
    def deepsort:
      if type == "array" then map(deepsort) | sort
      elif type == "object" then map_values(deepsort)
      else . end;
    deepsort'
}

# run_case <case> <expected-fixture-abspath> -- <ops-arg...>
# Invoke triage-ops.sh under the OFFLINE seam with the given args, canonicalize stdout, and
# exact-match against the canonicalized expected fixture. A nonzero exit, empty, or mismatched
# output fails the case loudly.
run_case() {
  local case_name="$1" expected_fix="$2"; shift 2
  [ "$1" = "--" ] && shift
  if [ ! -f "$expected_fix" ]; then failed "$case_name" "expected fixture missing: $expected_fix"; return; fi

  local expected actual
  if ! expected="$(canon < "$expected_fix")"; then
    failed "$case_name" "could not canonicalize expected fixture $expected_fix"
    return
  fi
  if ! actual="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" "$@" 2>/dev/null | canon)"; then
    failed "$case_name" "triage-ops failed (args: $*)"
    return
  fi
  if [ "$actual" = "$expected" ]; then
    pass "$case_name" "($(basename "$expected_fix"))"
  else
    failed "$case_name" "(args: $*)
    expected: $expected
    actual:   $actual"
  fi
}

# run_exit0_case <case> -- <ops-arg...>
# Like run_case but ONLY asserts the script exited 0 (no pipe masking status). Used to lock the
# cycle-rejection-must-not-crash invariant: a GraphQL cycle response surfaces a warning record AND
# exits 0 so a batch keeps going. Captures status WITHOUT a pipe.
run_exit0_case() {
  local case_name="$1"; shift
  [ "$1" = "--" ] && shift
  local out status
  out="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" "$@" 2>/dev/null)"
  status=$?
  if [ "$status" -eq 0 ]; then
    pass "$case_name" "exit=0 (args: $*)"
  else
    failed "$case_name" "expected exit 0, got $status (args: $*; stdout: $out)"
  fi
}

# run_exit1_case <case> -- <ops-arg...>
# Asserts the script exited NONZERO (fail-closed). Used to lock the deps-add
# fail-closed invariant: a non-cycle GraphQL error, an empty/non-JSON transport
# error, or a malformed-success response MUST surface as nonzero so the caller
# never proceeds as if a dependency edge were written. Captures status WITHOUT a
# pipe so the exit code is the script's own, not jq's.
run_exit1_case() {
  local case_name="$1"; shift
  [ "$1" = "--" ] && shift
  local out status
  out="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" "$@" 2>/dev/null)"
  status=$?
  if [ "$status" -ne 0 ]; then
    pass "$case_name" "exit=$status (args: $*)"
  else
    failed "$case_name" "expected nonzero exit, got 0 (args: $*; stdout: $out)"
  fi
}

# ── Palette shape + idempotence ───────────────────────────────────────────────────
# ensure-labels offline emits the baked palette JSON. Assert the family/value census (36 labels:
# readiness 9, type 8, effort 5, moscow 4, priority/risk/difficulty 3 each, control 1) so a label
# add/drop is caught, and assert every color is a 6-hex string so a malformed color is caught.
PALETTE="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" ensure-labels 2>/dev/null)"

assert_jq() {
  local case_name="$1" filter="$2"
  if printf '%s' "$PALETTE" | jq -e "$filter" >/dev/null 2>&1; then
    pass "$case_name" "$filter"
  else
    failed "$case_name" "palette assertion failed: $filter"
  fi
}

assert_jq "palette:total-36"        'length == 36'
assert_jq "palette:readiness-9"     '[.[] | select(.family=="readiness")] | length == 9'
assert_jq "palette:type-8"          '[.[] | select(.family=="type")] | length == 8'
assert_jq "palette:effort-5"        '[.[] | select(.family=="effort")] | length == 5'
assert_jq "palette:moscow-4"        '[.[] | select(.family=="moscow")] | length == 4'
assert_jq "palette:priority-3"      '[.[] | select(.family=="priority")] | length == 3'
assert_jq "palette:risk-3"          '[.[] | select(.family=="risk")] | length == 3'
assert_jq "palette:difficulty-3"    '[.[] | select(.family=="difficulty")] | length == 3'
assert_jq "palette:control-1"       '[.[] | select(.family=="control")] | length == 1'
assert_jq "palette:color-hex6"      'all(.[]; .color | test("^[0-9a-fA-F]{6}$"))'
# Control label triage:locked is the single human-only unmanaged label — it must exist (ensured)
# but be marked managed:false so the mutex reconcile can never select it.
assert_jq "palette:locked-unmanaged" 'any(.[]; .name=="triage:locked" and .managed==false)'
# Idempotence/determinism: a second offline emit is byte-identical to the first (no nondeterminism).
PALETTE2="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" ensure-labels 2>/dev/null)"
if [ "$(printf '%s' "$PALETTE" | canon)" = "$(printf '%s' "$PALETTE2" | canon)" ]; then
  pass "palette:idempotent-emit" "two emits identical"
else
  failed "palette:idempotent-emit" "two ensure-labels emits diverged"
fi

# ── Per-family mutex delta (remove-all-then-set) ──────────────────────────────────
# A conflicting duplicate (priority:low + priority:medium) with target priority:high: the delta
# REMOVES both stale priority values and ADDS priority:high. Foreign labels (initiative:foo,
# triage:locked) are present in the current set but MUST NOT appear in remove.
run_case "mutex:priority-conflict" "$EXPECTED_DIR/delta-priority-conflict.json" -- \
  apply-labels 7 --targets '{"priority":"high"}' \
  --current-labels-file "$TB_DIR/current-priority-conflict.json"

# ── Idempotent no-op ──────────────────────────────────────────────────────────────
# Current value already equals the target (priority:high): the family contributes NO remove and NO
# add — low-churn stability (already-correct value is not removed-and-re-added).
run_case "mutex:noop-already-correct" "$EXPECTED_DIR/delta-priority-noop.json" -- \
  apply-labels 7 --targets '{"priority":"high"}' \
  --current-labels-file "$TB_DIR/current-priority-noop.json"

# ── Multi-family + foreign-label safety ───────────────────────────────────────────
# Three target families at once; current set carries stale values, an already-correct value
# (readiness:ready), and foreign labels (initiative:alpha, wontfix, custom:thing, triage:locked).
# Golden delta proves: stale priority/type removed, new values added, readiness:ready is a no-op,
# and NO foreign label is in remove.
run_case "mutex:multi-foreign" "$EXPECTED_DIR/delta-multi-foreign.json" -- \
  apply-labels 12 --targets '{"priority":"high","type":"bug","readiness":"ready"}' \
  --current-labels-file "$TB_DIR/current-multi-foreign.json"

# Direct foreign-safety assertion: NO non-family / initiative / triage:locked label may ever be in
# the remove set, across the multi-family delta. Locks the foreign-label + triage:locked invariants
# independently of the golden file.
FOREIGN_DELTA="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" apply-labels 12 \
  --targets '{"priority":"high","type":"bug","readiness":"ready"}' \
  --current-labels-file "$TB_DIR/current-multi-foreign.json" 2>/dev/null)"
if printf '%s' "$FOREIGN_DELTA" | jq -e '
    .remove as $r
    | ([ "initiative:alpha", "wontfix", "custom:thing", "triage:locked" ]
       | all(. as $f | ($r | index($f)) == null))' >/dev/null 2>&1; then
  pass "mutex:foreign-never-removed" "no foreign/locked label in remove set"
else
  failed "mutex:foreign-never-removed" "a foreign or triage:locked label leaked into remove (delta: $FOREIGN_DELTA)"
fi

# ── Foreign label sharing a MANAGED family prefix is never removed ────────────────
# Regression for the palette-bounded remove set: a non-palette label that shares a
# managed family prefix (priority:customer under target priority:high, and
# type:legal-hold) must NOT be scheduled for removal. Only the palette-managed
# stale value (priority:low) is removed. Removing on prefix alone would clobber
# human/project labels — the contract says foreign labels are invisible.
run_case "mutex:foreign-prefix-not-removed" "$EXPECTED_DIR/delta-priority-foreign-prefix.json" -- \
  apply-labels 9 --targets '{"priority":"high"}' \
  --current-labels-file "$TB_DIR/current-priority-foreign-prefix.json"

# ── apply-labels: live path rejects --current-labels-file (security regression) ──
# STEP-R001 fix: a LIVE (non-offline) invocation supplying --current-labels-file MUST
# be rejected fail-closed (exit 2) BEFORE any gh call — the flag is a test seam only.
# Supplying it live would let a caller spoof the label set and bypass triage:locked.
# No TRIAGE_OPS_OFFLINE — this runs in live mode. The die fires before require_gh,
# so no gh dependency and the result is deterministic.
LIVE_STATUS=0
bash "$OPS" apply-labels 9 \
  --current-labels-file "$TB_DIR/current-priority-foreign-prefix.json" \
  --targets '{"priority":"high"}' >/dev/null 2>&1 || LIVE_STATUS=$?
if [ "$LIVE_STATUS" -ne 0 ]; then
  pass "apply-labels:live-current-labels-file-rejected" "exit=$LIVE_STATUS (expected nonzero)"
else
  failed "apply-labels:live-current-labels-file-rejected" "expected nonzero exit, got 0 (live path must reject --current-labels-file)"
fi

# ── list-issues: live path rejects --response-file (security regression) ──────
# STEP-S001 shared guard: a LIVE (non-offline) invocation supplying --response-file
# MUST be rejected fail-closed (exit 2) BEFORE any gh call — the flag is a test seam
# only. No TRIAGE_OPS_OFFLINE — runs in live mode; die fires before require_gh.
LIVE_STATUS=0
bash "$OPS" list-issues \
  --response-file "$TB_DIR/list-issues-response.json" >/dev/null 2>&1 || LIVE_STATUS=$?
if [ "$LIVE_STATUS" -ne 0 ]; then
  pass "list-issues:live-response-file-rejected" "exit=$LIVE_STATUS (expected nonzero)"
else
  failed "list-issues:live-response-file-rejected" "expected nonzero exit, got 0 (live path must reject --response-file)"
fi

# ── deps-read: live path rejects --response-file (security regression) ────────
# STEP-S001 shared guard: a LIVE invocation supplying --response-file MUST be
# rejected fail-closed (exit 2) BEFORE any gh call.
LIVE_STATUS=0
bash "$OPS" deps-read 5 \
  --response-file "$TB_DIR/deps-read-response.json" >/dev/null 2>&1 || LIVE_STATUS=$?
if [ "$LIVE_STATUS" -ne 0 ]; then
  pass "deps-read:live-response-file-rejected" "exit=$LIVE_STATUS (expected nonzero)"
else
  failed "deps-read:live-response-file-rejected" "expected nonzero exit, got 0 (live path must reject --response-file)"
fi

# ── deps-add: live path rejects --response-file (security regression) ─────────
# STEP-S001 shared guard: a LIVE invocation supplying --response-file MUST be
# rejected fail-closed (exit 2) BEFORE the live addBlockedBy mutation.
LIVE_STATUS=0
bash "$OPS" deps-add --issue-id I_a --blocked-by-id I_b \
  --response-file "$TB_DIR/deps-add-cycle-response.json" >/dev/null 2>&1 || LIVE_STATUS=$?
if [ "$LIVE_STATUS" -ne 0 ]; then
  pass "deps-add:live-response-file-rejected" "exit=$LIVE_STATUS (expected nonzero)"
else
  failed "deps-add:live-response-file-rejected" "expected nonzero exit, got 0 (live path must reject --response-file)"
fi

# ── deps-add GraphQL payload shape ────────────────────────────────────────────────
# Offline deps-add WITHOUT --response-file builds the GraphQL variables payload. Assert the exact
# variable keys (issueId, blockingIssueId) with node ids passed through as DATA.
run_case "deps-add:payload-shape" "$EXPECTED_DIR/deps-add-payload.json" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb

# Direct key-set assertion: the payload has EXACTLY {issueId, blockingIssueId} — no extra/missing
# variable keys (a drift in the mutation variable contract is caught).
PAYLOAD="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add --issue-id I_aaa --blocked-by-id I_bbb 2>/dev/null)"
if printf '%s' "$PAYLOAD" | jq -e '(keys | sort) == ["blockingIssueId","issueId"]' >/dev/null 2>&1; then
  pass "deps-add:payload-key-set" "keys == issueId + blockingIssueId"
else
  failed "deps-add:payload-key-set" "unexpected payload key set (payload: $PAYLOAD)"
fi

# ── Cycle-rejection surfacing (must not crash) ────────────────────────────────────
# A canned GraphQL cycle-rejection response via --response-file surfaces a structured WARNING record
# (status warning, kind cycle-rejected) AND the script exits 0 — a rejected dependency never crashes
# the batch.
run_case "deps-add:cycle-surface" "$EXPECTED_DIR/deps-add-cycle.json" -- \
  deps-add --response-file "$TB_DIR/deps-add-cycle-response.json"
run_exit0_case "deps-add:cycle-exit0" -- \
  deps-add --response-file "$TB_DIR/deps-add-cycle-response.json"

# ── deps-add FAIL-CLOSED on non-cycle / transport / malformed responses ───────────
# A non-cycle GraphQL error (auth/permission), an empty/non-JSON transport error, and
# a malformed-success body each MUST surface as a NONZERO exit so the caller never
# treats a failed dependency write as handled. Only the cycle rejection above is the
# recoverable exit-0 warning.
run_exit1_case "deps-add:noncycle-error-exit1" -- \
  deps-add --response-file "$TB_DIR/deps-add-noncycle-error-response.json"
run_exit1_case "deps-add:empty-transport-exit1" -- \
  deps-add --response-file "$TB_DIR/deps-add-empty-response.json"
run_exit1_case "deps-add:malformed-success-exit1" -- \
  deps-add --response-file "$TB_DIR/deps-add-malformed-success-response.json"
# Mixed `.errors` array: a cycle error FIRST and a non-cycle (auth/permission)
# error SECOND MUST fail closed — recoverability is decided over the WHOLE array,
# not just .errors[0], so a first-error-only check can no longer mask the failed
# write behind a benign cycle.
run_exit1_case "deps-add:mixed-cycle-noncycle-exit1" -- \
  deps-add --response-file "$TB_DIR/deps-add-mixed-error-response.json"

# ── deps-read normalize + list-issues identity ────────────────────────────────────
# A canned blockedBy GraphQL response normalizes into the stable deps-read schema.
run_case "deps-read:normalize" "$EXPECTED_DIR/deps-read-normalized.json" -- \
  deps-read 5 --response-file "$TB_DIR/deps-read-response.json"

# ── deps-read FAIL-CLOSED on GraphQL error / null-issue responses ──────────────────
# A blockedBy read has NO recoverable failure variant: a 200-with-`.errors`
# body (auth/rate-limit/schema) and a null `.data.repository.issue` each MUST surface
# as a NONZERO exit so the caller never demotes a failed read into an empty "no
# blockers" dependency set and makes triage decisions from corrupted state.
run_exit1_case "deps-read:graphql-error-exit1" -- \
  deps-read 5 --response-file "$TB_DIR/deps-read-graphql-error-response.json"
run_exit1_case "deps-read:null-issue-exit1" -- \
  deps-read 5 --response-file "$TB_DIR/deps-read-null-issue-response.json"
# Field-completeness gate: a 200 body that satisfies the outer shape (issue
# present, nodes is an array) but carries null issue id and null blocker
# id/number/title MUST fail closed — null identifiers would normalize into a
# record that cannot be matched for later deps-add/removal.
run_exit1_case "deps-read:null-fields-exit1" -- \
  deps-read 5 --response-file "$TB_DIR/deps-read-null-fields-response.json"
# Pagination fail-close: the query requests only the first 50 blockers, so a
# response whose blockedBy connection reports `pageInfo.hasNextPage == true` has
# unfetched blockers. Emitting it would normalize as if those blockers do not
# exist (driving bogus re-triage removals / re-adds), so a continued page MUST
# fail closed rather than surface a partial blocker set.
run_exit1_case "deps-read:paginated-exit1" -- \
  deps-read 5 --response-file "$TB_DIR/deps-read-paginated-response.json"

# list-issues offline re-emits the injected response verbatim (identity pass-through).
run_case "list-issues:identity" "$EXPECTED_DIR/list-issues-identity.json" -- \
  list-issues --response-file "$TB_DIR/list-issues-response.json"

# ── list-issues: cap-hit fail-closed ──────────────────────────────────────────────
# STEP-L001: the cap check runs uniformly in BOTH offline and live paths. When the
# injected fixture has EXACTLY --limit rows the subcommand MUST fail closed (nonzero)
# — the cap may have silently truncated the backlog.
# list-issues-response.json has 2 rows; --limit 2 triggers the cap check.
LIST_RESPONSE_TMP="$TMPDIR_TEST/list-response-tmp.json"
cp "$TB_DIR/list-issues-response.json" "$LIST_RESPONSE_TMP"

LIST_STATUS=0
TRIAGE_OPS_OFFLINE=1 bash "$OPS" list-issues \
  --limit 2 --response-file "$LIST_RESPONSE_TMP" >/dev/null 2>&1 || LIST_STATUS=$?
if [ "$LIST_STATUS" -ne 0 ]; then
  pass "list-issues:cap-hit-fail-closed" "exit=$LIST_STATUS (2 rows, --limit 2 triggers cap)"
else
  failed "list-issues:cap-hit-fail-closed" "expected nonzero exit when row_count == limit, got 0"
fi

# ── list-issues: under-cap passthrough ────────────────────────────────────────────
# Fewer rows than --limit: row_count (2) -lt limit (3) → exit 0 passthrough.
LIST_STATUS=0
TRIAGE_OPS_OFFLINE=1 bash "$OPS" list-issues \
  --limit 3 --response-file "$LIST_RESPONSE_TMP" >/dev/null 2>&1 || LIST_STATUS=$?
if [ "$LIST_STATUS" -eq 0 ]; then
  pass "list-issues:under-cap-ok" "exit=0 (2 rows, --limit 3 is under cap)"
else
  failed "list-issues:under-cap-ok" "expected exit 0 when row_count < limit, got $LIST_STATUS"
fi

# ── deps-add: offline locked labels → skipped-locked record, exit 0, no payload ──
# STEP-L001 lock gate: --issue-labels-file with triage:locked present → emits
# {"id":<issue_id>,"status":"skipped-locked"}, exit 0, and NO {issueId,...} payload.
LOCKED_FILE="$TMPDIR_TEST/labels-locked.json"
cp "$TB_DIR/labels-locked.json" "$LOCKED_FILE"

run_case "deps-add:offline-locked-skipped" "$EXPECTED_DIR/deps-add-skipped-locked.json" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb --issue-labels-file "$LOCKED_FILE"

# Lock exit-0 invariant: a locked issue emits the record AND exits 0 (same as apply-labels
# skipped-locked — the batch must keep going, the skip is not an error).
run_exit0_case "deps-add:offline-locked-exit0" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb --issue-labels-file "$LOCKED_FILE"

# No payload emitted when locked: stdout must NOT contain the {issueId,...} payload line.
LOCKED_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb --issue-labels-file "$LOCKED_FILE" 2>/dev/null)"
if printf '%s' "$LOCKED_OUT" | jq -e 'has("issueId") | not' >/dev/null 2>&1; then
  pass "deps-add:offline-locked-no-payload" "no {issueId} payload emitted when locked"
else
  failed "deps-add:offline-locked-no-payload" "locked path emitted a payload (stdout: $LOCKED_OUT)"
fi

# ── deps-add: offline unlocked labels → payload emitted ───────────────────────────
# STEP-L001: gate only fires on locked sets. An unlocked --issue-labels-file must
# let the flow reach build_deps_add_payload and emit the {issueId,blockingIssueId} line.
UNLOCKED_FILE="$TMPDIR_TEST/labels-unlocked.json"
cp "$TB_DIR/labels-unlocked.json" "$UNLOCKED_FILE"

run_case "deps-add:offline-unlocked-proceeds" "$EXPECTED_DIR/deps-add-payload.json" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb --issue-labels-file "$UNLOCKED_FILE"

# ── deps-add: live path rejects --issue-labels-file (security regression) ─────────
# STEP-L001: in the LIVE path, --issue-labels-file is a test seam and MUST be rejected
# fail-closed (exit 2) BEFORE any gh call — it could spoof the label set and bypass
# triage:locked on the addBlockedBy mutation path.
LIVE_STATUS=0
bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-file "$TB_DIR/labels-locked.json" >/dev/null 2>&1 || LIVE_STATUS=$?
if [ "$LIVE_STATUS" -ne 0 ]; then
  pass "deps-add:live-issue-labels-file-rejected" "exit=$LIVE_STATUS (expected nonzero)"
else
  failed "deps-add:live-issue-labels-file-rejected" "expected nonzero exit, got 0 (live path must reject --issue-labels-file)"
fi

# ── deps-add: lock-read FAIL-CLOSED via --issue-labels-response (N004) ───────────
# The --issue-labels-response seam injects the RAW node(id:) labels GraphQL response
# and routes it through validate_response_shape (the shared kernel). Every malformed
# or error body MUST fail closed: nonzero exit AND no {issueId,...} payload on stdout.
# This proves the kernel guard is closed at the lock-read site in deps-add.

# Case 1: .errors envelope → kernel rejects, nonzero exit, no payload.
LABELS_RESP_ERR_TMP="$TMPDIR_TEST/labels-raw-errors.json"
cp "$TB_DIR/labels-raw-errors.json" "$LABELS_RESP_ERR_TMP"

run_exit1_case "deps-add:lock-read-errors-exit1" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_ERR_TMP"

LOCK_ERR_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_ERR_TMP" 2>/dev/null)" || true
if printf '%s' "$LOCK_ERR_OUT" | grep -qF '"issueId"'; then
  failed "deps-add:lock-read-errors-no-payload" "errors body emitted a payload (stdout: $LOCK_ERR_OUT)"
else
  pass "deps-add:lock-read-errors-no-payload" "no {issueId} payload on .errors response"
fi

# Case 2: null .data.node → kernel rejects (malformed-read), nonzero exit, no payload.
LABELS_RESP_NULL_TMP="$TMPDIR_TEST/labels-raw-null-data.json"
cp "$TB_DIR/labels-raw-null-data.json" "$LABELS_RESP_NULL_TMP"

run_exit1_case "deps-add:lock-read-null-node-exit1" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_NULL_TMP"

LOCK_NULL_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_NULL_TMP" 2>/dev/null)" || true
if printf '%s' "$LOCK_NULL_OUT" | grep -qF '"issueId"'; then
  failed "deps-add:lock-read-null-node-no-payload" "null-node body emitted a payload (stdout: $LOCK_NULL_OUT)"
else
  pass "deps-add:lock-read-null-node-no-payload" "no {issueId} payload on null-node response"
fi

# Case 3: null label name element → kernel elem_pred fails, nonzero exit, no payload.
LABELS_RESP_NULLELEM_TMP="$TMPDIR_TEST/labels-raw-null-elem.json"
cp "$TB_DIR/labels-raw-null-elem.json" "$LABELS_RESP_NULLELEM_TMP"

run_exit1_case "deps-add:lock-read-null-elem-exit1" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_NULLELEM_TMP"

LOCK_NULLELEM_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_NULLELEM_TMP" 2>/dev/null)" || true
if printf '%s' "$LOCK_NULLELEM_OUT" | grep -qF '"issueId"'; then
  failed "deps-add:lock-read-null-elem-no-payload" "null-elem body emitted a payload (stdout: $LOCK_NULLELEM_OUT)"
else
  pass "deps-add:lock-read-null-elem-no-payload" "no {issueId} payload on null-elem response"
fi

# Case 4: continued page (hasNextPage==true) → root_pred fails, nonzero exit, no payload.
# The page-1 nodes do NOT contain triage:locked, proving fail-closed on the pagination
# signal itself rather than on a visible lock.
LABELS_RESP_PAGINATED_TMP="$TMPDIR_TEST/labels-raw-paginated.json"
cp "$TB_DIR/labels-raw-paginated.json" "$LABELS_RESP_PAGINATED_TMP"

run_exit1_case "deps-add:lock-read-paginated-failclosed" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_PAGINATED_TMP"

LOCK_PAGINATED_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_PAGINATED_TMP" 2>/dev/null)" || true
if printf '%s' "$LOCK_PAGINATED_OUT" | grep -qF '"issueId"'; then
  failed "deps-add:lock-read-paginated-no-payload" "paginated body emitted a payload (stdout: $LOCK_PAGINATED_OUT)"
else
  pass "deps-add:lock-read-paginated-no-payload" "no {issueId} payload on continued-page response"
fi

# ── deps-add: lock-read CLEAN via --issue-labels-response (N004) ─────────────────
# Proves the kernel passes clean bodies through to the lock gate correctly.

# Case 4: clean raw body WITH triage:locked → skipped-locked record, exit 0, no payload.
LABELS_RESP_LOCKED_TMP="$TMPDIR_TEST/labels-raw-locked.json"
cp "$TB_DIR/labels-raw-locked.json" "$LABELS_RESP_LOCKED_TMP"

run_case "deps-add:lock-read-locked-skipped" "$EXPECTED_DIR/deps-add-skipped-locked.json" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_LOCKED_TMP"

run_exit0_case "deps-add:lock-read-locked-exit0" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_LOCKED_TMP"

LOCK_LOCKED_OUT="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" deps-add \
  --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_LOCKED_TMP" 2>/dev/null)"
if printf '%s' "$LOCK_LOCKED_OUT" | grep -qF '"issueId"'; then
  failed "deps-add:lock-read-locked-no-payload" "locked raw response emitted a payload (stdout: $LOCK_LOCKED_OUT)"
else
  pass "deps-add:lock-read-locked-no-payload" "no {issueId} payload when raw response carries triage:locked"
fi

# Case 5: clean raw body WITHOUT triage:locked → proceeds to {issueId,blockingIssueId} payload.
LABELS_RESP_UNLOCKED_TMP="$TMPDIR_TEST/labels-raw-unlocked.json"
cp "$TB_DIR/labels-raw-unlocked.json" "$LABELS_RESP_UNLOCKED_TMP"

run_case "deps-add:lock-read-unlocked-payload" "$EXPECTED_DIR/deps-add-payload.json" -- \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb \
  --issue-labels-response "$LABELS_RESP_UNLOCKED_TMP"

# ── list-issues: FAIL-CLOSED on error-envelope and null-element row (N004) ───────
# The shared kernel validates produced rows before the cap check and before emitting
# the backlog. Neither an error envelope nor a row with null identifiers may be
# passed through as the backlog.

# Case 6: error envelope body → .errors present, kernel fails closed, nonzero exit.
LIST_ERR_TMP="$TMPDIR_TEST/list-issues-error-response.json"
cp "$TB_DIR/list-issues-error-response.json" "$LIST_ERR_TMP"

LIST_STATUS=0
TRIAGE_OPS_OFFLINE=1 bash "$OPS" list-issues \
  --limit 500 --response-file "$LIST_ERR_TMP" >/dev/null 2>&1 || LIST_STATUS=$?
if [ "$LIST_STATUS" -ne 0 ]; then
  pass "list-issues:error-envelope-fail-closed" "exit=$LIST_STATUS (error envelope rejected by kernel)"
else
  failed "list-issues:error-envelope-fail-closed" "expected nonzero exit on error envelope, got 0"
fi

# Case 7: null-element row (null number field) → elem_pred fails, kernel rejects, nonzero exit.
LIST_NULLELEM_TMP="$TMPDIR_TEST/list-issues-null-elem-response.json"
cp "$TB_DIR/list-issues-null-elem-response.json" "$LIST_NULLELEM_TMP"

LIST_STATUS=0
TRIAGE_OPS_OFFLINE=1 bash "$OPS" list-issues \
  --limit 500 --response-file "$LIST_NULLELEM_TMP" >/dev/null 2>&1 || LIST_STATUS=$?
if [ "$LIST_STATUS" -ne 0 ]; then
  pass "list-issues:null-elem-row-fail-closed" "exit=$LIST_STATUS (null-number row rejected by kernel)"
else
  failed "list-issues:null-elem-row-fail-closed" "expected nonzero exit on null-elem row, got 0"
fi

# ── deps-read: owner/repo shape guard — fail-closed on malformed NWO token ───────
# STEP-001 guard: after `gh repo view --json nameWithOwner` returns, the kernel-projected
# token must match ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ or die exit 1.  We exercise the
# LIVE path (no TRIAGE_OPS_OFFLINE) with a PATH-shadowed gh stub that answers
# `repo view --json nameWithOwner` with a synthetic {"nameWithOwner":"<TOKEN>"}.
# The stub is parameterized via STUB_NWO so one script covers all cases.
# The stub need not handle `gh api graphql` — the guard die()s before that call.
#
# Positive happy-path: the existing offline deps-read:normalize case locks the well-formed
# path.  If a clean live positive assertion is desired it would require a full graphql stub;
# instead we omit it and note that coverage above is sufficient.

STUBBIN_DIR="$TMPDIR_TEST/stubbin"
mkdir -p "$STUBBIN_DIR"
cat > "$STUBBIN_DIR/gh" <<'STUB_EOF'
#!/usr/bin/env bash
# Minimal gh stub: answers `repo view --json nameWithOwner` only.
# If `api graphql` is reached, the malformed token slipped PAST the shape guard.
# The caller invokes `gh api graphql ... 2>/dev/null`, so a stderr marker would be
# swallowed — drop a SENTINEL FILE next to this stub (a path it derives from $0,
# unaffected by the caller's stderr redirection) so the test can observe whether
# the split was ever reached. This makes the guard-before-split property load-bearing
# rather than vacuous.
if [ "${1:-}" = "api" ] && [ "${2:-}" = "graphql" ]; then
  printf 'reached gh api graphql — shape guard did NOT fire before the split\n' \
    > "$(dirname "$0")/STUB_REACHED_GRAPHQL"
  exit 1
fi
for arg in "$@"; do
  case "$arg" in
    nameWithOwner)
      printf '{"nameWithOwner":"%s"}\n' "${STUB_NWO:-ownerrepo}"
      exit 0
      ;;
  esac
done
exit 1
STUB_EOF
chmod +x "$STUBBIN_DIR/gh"

# Case 1: no slash — token "ownerrepo" must fire the guard (exit nonzero).
# Also verify the guard message appears on stderr so we know the RIGHT guard fired.
NWO_NOSTUB_STDERR="$TMPDIR_TEST/nostub-stderr.txt"
NWO_NOSTUB_STATUS=0
STUB_NWO="ownerrepo" PATH="$STUBBIN_DIR:$PATH" \
  bash "$OPS" deps-read 5 >"$TMPDIR_TEST/nostub-out.txt" 2>"$NWO_NOSTUB_STDERR" \
  || NWO_NOSTUB_STATUS=$?
if [ "$NWO_NOSTUB_STATUS" -ne 0 ]; then
  pass "deps-read:malformed-no-slash-failclosed" "exit=$NWO_NOSTUB_STATUS (token: ownerrepo)"
else
  failed "deps-read:malformed-no-slash-failclosed" "expected nonzero exit, got 0 (token: ownerrepo)"
fi
# Confirm the guard message is present — failure here means a DIFFERENT guard fired.
if grep -qF "is not a valid 'owner/repo' token" "$NWO_NOSTUB_STDERR"; then
  pass "deps-read:malformed-no-slash-guard-message" "guard message found in stderr"
else
  failed "deps-read:malformed-no-slash-guard-message" \
    "guard message absent from stderr (stderr: $(cat "$NWO_NOSTUB_STDERR"))"
fi

# Case 2: extra slash — token "owner/repo/extra" must fire the guard (exit nonzero).
# Pre-fix, owner/repo/extra would split (owner=owner, repo=repo/extra) and REACH
# gh api graphql; the stub now marks that path loudly, so this case proves the
# shape guard fires BEFORE the split rather than passing vacuously on the stub's
# generic exit 1. Assert: nonzero exit + guard message present + GraphQL NOT reached.
NWO_EXTRA_STDERR="$TMPDIR_TEST/extra-stderr.txt"
NWO_EXTRA_STATUS=0
rm -f "$STUBBIN_DIR/STUB_REACHED_GRAPHQL"  # clear any stale sentinel before the run
STUB_NWO="owner/repo/extra" PATH="$STUBBIN_DIR:$PATH" \
  bash "$OPS" deps-read 5 >"$TMPDIR_TEST/extra-out.txt" 2>"$NWO_EXTRA_STDERR" \
  || NWO_EXTRA_STATUS=$?
if [ "$NWO_EXTRA_STATUS" -ne 0 ]; then
  pass "deps-read:malformed-extra-slash-failclosed" "exit=$NWO_EXTRA_STATUS (token: owner/repo/extra)"
else
  failed "deps-read:malformed-extra-slash-failclosed" "expected nonzero exit, got 0 (token: owner/repo/extra)"
fi
# Confirm the SHAPE guard fired (not some other failure) — same guard message as case 1.
if grep -qF "is not a valid 'owner/repo' token" "$NWO_EXTRA_STDERR"; then
  pass "deps-read:malformed-extra-slash-guard-message" "guard message found in stderr"
else
  failed "deps-read:malformed-extra-slash-guard-message" \
    "guard message absent from stderr (stderr: $(cat "$NWO_EXTRA_STDERR"))"
fi
# Confirm the split was NEVER reached: the stub's sentinel file must be ABSENT.
# This is the property the guard exists to enforce — fail-closed BEFORE the split.
# (The caller's `gh api graphql ... 2>/dev/null` swallows stderr, so the stub
# signals via a sentinel file that the redirection cannot suppress.)
if [ -e "$STUBBIN_DIR/STUB_REACHED_GRAPHQL" ]; then
  failed "deps-read:malformed-extra-slash-guard-before-split" \
    "owner/repo split reached gh api graphql — guard did NOT fire before the split"
else
  pass "deps-read:malformed-extra-slash-guard-before-split" "graphql not reached; guard fired before split"
fi

# ── readiness: hermetic scratch repository ────────────────────────────────────────
# readiness reads a slice's documents at the trunk commit from the git repository of its working
# directory. The scratch repository holds plumbing-built commits of readiness-docs.json (a
# passing slice document set modeled on tests/readiness-check/docs.json) and of its variants; each
# `{{blob:<path>}}` placeholder renders as the blob id of <path>'s content, so the review record's
# stamps match. HOME, the git identity and the dates are fixed, so the commit ids are
# reproducible. Every offline readiness run uses the offline test flags, --trunk-commit standing
# in for the fetched trunk tip, from inside that repository.

# abort_readiness_setup <message>: prints a readiness setup failure and exits 2.
abort_readiness_setup() { echo "FAIL: readiness setup: $1" >&2; exit 2; }

RD_DIR="$TMPDIR_TEST/readiness"
RD_REPO="$RD_DIR/repo"
RD_DOCS="$TB_DIR/readiness-docs.json"
RD_SNAPSHOTS="$TB_DIR/readiness-snapshots.json"
RD_REPO_VIEW="$TB_DIR/readiness-repo-view.json"
for rd_fixture in "$RD_DOCS" "$RD_SNAPSHOTS" "$RD_REPO_VIEW"; do
  [ -f "$rd_fixture" ] || abort_readiness_setup "fixture missing: $rd_fixture"
done
mkdir -p "$RD_DIR/home" || abort_readiness_setup "cannot create the scratch HOME"
export HOME="$RD_DIR/home"
export GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=triage-ops-test GIT_AUTHOR_EMAIL=triage-ops-test@example.invalid
export GIT_COMMITTER_NAME=triage-ops-test GIT_COMMITTER_EMAIL=triage-ops-test@example.invalid
export GIT_AUTHOR_DATE='2026-01-01T00:00:00Z' GIT_COMMITTER_DATE='2026-01-01T00:00:00Z'
"$REAL_GIT" init -q "$RD_REPO" || abort_readiness_setup "git init"

# run_scratch_git <arg...>: real git in the scratch repository.
run_scratch_git() { "$REAL_GIT" -C "$RD_REPO" "$@"; }

# store_doc_blob <docs-file> <path> <blobs-json>: writes the blob of <docs-file>'s <path>, each
# `{{blob:<p>}}` placeholder rendered from <blobs-json>, and prints its id. An unrendered
# placeholder fails.
store_doc_blob() {
  local doc_file="$RD_DIR/doc"
  jq -j --arg path "$2" --argjson blobs "$3" '
    .[$path] | gsub("\\{\\{blob:(?<p>[^}]*)\\}\\}"; $blobs[.p] // error("unrendered placeholder"))' \
    "$1" >"$doc_file" || return 1
  run_scratch_git hash-object -w --no-filters "$doc_file"
}

# commit_docs <docs-file> <message> [<parent>]: writes every document of <docs-file> (an object
# of path to content), plain documents first so the stamped ones render their blob ids, and
# commits their tree with <message>, a child of <parent> when given. Sets RD_BUILT_COMMIT and
# RD_BLOBS (path to blob id).
commit_docs() {
  local docs_file="$1" message="$2" plain_text stamped_text doc_path doc_blob index_info="" tree
  local -a doc_paths=() parent_args=()
  [ -z "${3:-}" ] || parent_args=(-p "$3")
  plain_text="$(jq -r 'to_entries[] | select(.value | contains("{{") | not) | .key' "$docs_file")" \
    || return 1
  stamped_text="$(jq -r 'to_entries[] | select(.value | contains("{{")) | .key' "$docs_file")" \
    || return 1
  mapfile -t doc_paths <<<"$plain_text"$'\n'"$stamped_text"
  RD_BLOBS='{}'
  for doc_path in "${doc_paths[@]}"; do
    [ -n "$doc_path" ] || continue
    doc_blob="$(store_doc_blob "$docs_file" "$doc_path" "$RD_BLOBS")" || return 1
    RD_BLOBS="$(jq -c --arg p "$doc_path" --arg b "$doc_blob" '. + {($p): $b}' <<<"$RD_BLOBS")" \
      || return 1
    index_info+="100644 $doc_blob"$'\t'"$doc_path"$'\n'
  done
  rm -f "$RD_DIR/index" || return 1
  printf '%s' "$index_info" | GIT_INDEX_FILE="$RD_DIR/index" run_scratch_git update-index --index-info \
    || return 1
  tree="$(GIT_INDEX_FILE="$RD_DIR/index" run_scratch_git write-tree)" || return 1
  RD_BUILT_COMMIT="$(run_scratch_git commit-tree "$tree" "${parent_args[@]}" -m "$message" </dev/null)"
}

commit_docs "$RD_DOCS" readiness-docs || abort_readiness_setup "cannot commit readiness-docs.json"
RD_COMMIT="$RD_BUILT_COMMIT"
RD_PRD_BLOB="$(jq -r '.["docs/prds/demo.md"] // empty' <<<"$RD_BLOBS")"
[ -n "$RD_PRD_BLOB" ] || abort_readiness_setup "readiness-docs.json lacks docs/prds/demo.md"

# Each readiness-snapshots.json scenario becomes one --snapshot-file: issue snapshot nodes keyed by
# issue number.
rd_scenarios_text="$(jq -r 'keys[]' "$RD_SNAPSHOTS")" || abort_readiness_setup "cannot list the scenarios"
mapfile -t rd_scenarios <<<"$rd_scenarios_text"
for rd_scenario in "${rd_scenarios[@]}"; do
  jq --arg s "$rd_scenario" '.[$s]' "$RD_SNAPSHOTS" >"$RD_DIR/snapshot.$rd_scenario.json" \
    || abort_readiness_setup "cannot write scenario $rd_scenario"
done

# The gh stub drops a sentinel and fails, so a live case proves its rejection came before any gh call.
RD_GH_DIR="$RD_DIR/gh-bin"
mkdir -p "$RD_GH_DIR" || abort_readiness_setup "cannot create the gh stub dir"
# shellcheck disable=SC2016
printf '%s\n' '#!/bin/sh' ': >"$(dirname "$0")/GH_CALLED"' 'exit 1' >"$RD_GH_DIR/gh" \
  && chmod +x "$RD_GH_DIR/gh" || abort_readiness_setup "cannot write the gh stub"

# run_readiness <scenario> <overlay> [<commit>]: runs readiness offline from the scratch repository
# over the scenario's snapshot file, with --trunk-commit RD_COMMIT unless <commit> is given. Sets
# RD_OUT, RD_ERR and RD_STATUS.
run_readiness() {
  RD_STATUS=0
  RD_OUT="$(cd "$RD_REPO" && TRIAGE_OPS_OFFLINE=1 bash "$OPS" readiness \
    --overlay "$2" --snapshot-file "$RD_DIR/snapshot.$1.json" --repo-response-file "$RD_REPO_VIEW" \
    --trunk-commit "${3:-$RD_COMMIT}" 2>"$RD_DIR/stderr")" || RD_STATUS=$?
  RD_ERR="$(cat "$RD_DIR/stderr")"
}

# expect_readiness_lines <case> <expected-json> [<commit>]: passes when the last run exited 0 and
# printed one line per expected {issue, track, result, reasons} object, in order, each naming
# <commit> (RD_COMMIT unless given).
expect_readiness_lines() {
  if [ "$RD_STATUS" -ne 0 ]; then
    failed "$1" "exit=$RD_STATUS (stderr: $RD_ERR)"
    return
  fi
  if printf '%s\n' "$RD_OUT" | jq -n -e --argjson expected "$2" --arg commit "${3:-$RD_COMMIT}" '
      [inputs] as $lines
      | ($lines | length) == ($expected | length)
        and all($lines[]; .commit == $commit)
        and ([$lines[] | {issue, track, result, reasons: (.reasons | sort)}]
             == [$expected[] | .reasons |= sort])' >/dev/null 2>&1; then
    pass "$1" "$(printf '%s\n' "$RD_OUT" | jq -s -c 'map({issue, result, reasons})')"
  else
    failed "$1" "expected: $2
    actual:   $RD_OUT"
  fi
}

# expect_readiness_refused <case> [<stderr-text>]: passes when the last run exited non-zero with
# empty stdout and, when <stderr-text> is given, its stderr holds it.
expect_readiness_refused() {
  if [ "$RD_STATUS" -eq 0 ] || [ -n "$RD_OUT" ]; then
    failed "$1" "expected non-zero exit and empty stdout, got exit=$RD_STATUS (stdout: $RD_OUT)"
  elif [ -n "${2:-}" ] && [[ "$RD_ERR" != *"$2"* ]]; then
    failed "$1" "stderr lacks '$2' (stderr: $RD_ERR)"
  else
    pass "$1" "exit=$RD_STATUS, empty stdout"
  fi
}

# expect_live_rejected <case> <ops-arg...>: runs triage-ops live (TRIAGE_OPS_OFFLINE unset) from the
# scratch repository with the gh stub first on PATH; passes on exit 2, empty stdout and no gh call.
expect_live_rejected() {
  local case_name="$1" out status=0
  shift
  rm -f "$RD_GH_DIR/GH_CALLED"
  out="$(cd "$RD_REPO" && env -u TRIAGE_OPS_OFFLINE PATH="$RD_GH_DIR:$PATH" bash "$OPS" "$@" 2>/dev/null)" \
    || status=$?
  if [ "$status" -eq 2 ] && [ -z "$out" ] && [ ! -e "$RD_GH_DIR/GH_CALLED" ]; then
    pass "$case_name" "exit=2, empty stdout, no gh call"
  else
    failed "$case_name" "expected exit 2, empty stdout and no gh call; got exit=$status (stdout: $out; gh called: $([ -e "$RD_GH_DIR/GH_CALLED" ] && echo yes || echo no))"
  fi
}

# expect_offline_refused <case> <want-status|nonzero> <ops-arg...>: runs triage-ops offline and
# passes when it exited with <want-status> (any non-zero for `nonzero`) and printed nothing.
expect_offline_refused() {
  local case_name="$1" want="$2" out status=0
  shift 2
  out="$(TRIAGE_OPS_OFFLINE=1 bash "$OPS" "$@" 2>/dev/null)" || status=$?
  if [ -n "$out" ] || [ "$status" -eq 0 ] || { [ "$want" != nonzero ] && [ "$status" -ne "$want" ]; }; then
    failed "$case_name" "expected exit $want and empty stdout, got exit=$status (stdout: $out)"
  else
    pass "$case_name" "exit=$status, empty stdout"
  fi
}

RD_SEVEN_TARGETS='{"readiness":"ready","type":"enhancement","effort":"m","moscow":"must","priority":"high","risk":"low","difficulty":"low"}'
RD_ALL_RATINGS_MISSING='"rating_missing:readiness","rating_missing:type","rating_missing:effort","rating_missing:moscow","rating_missing:priority","rating_missing:risk","rating_missing:difficulty"'
RD_PASS='[{"issue":201,"track":"slice","result":"pass","reasons":[]}]'

# ── readiness: overlay ────────────────────────────────────────────────────────────
# A never-triaged slice fails on every rating family and its missing Dependencies edge; the
# seven-family overlay plus blocked_by makes the same live snapshot pass.
run_readiness untriaged '{"201":{}}'
expect_readiness_lines "readiness:never-triaged-no-overlay-fails" \
  "[{\"issue\":201,\"track\":\"slice\",\"result\":\"fail\",\"reasons\":[$RD_ALL_RATINGS_MISSING,\"dependency_edge_missing:150\"]}]"
run_readiness untriaged "{\"201\":{\"targets\":$RD_SEVEN_TARGETS,\"blocked_by\":[150]}}"
expect_readiness_lines "readiness:never-triaged-overlay-passes" "$RD_PASS"

# ── readiness: post-apply re-check ────────────────────────────────────────────────
# Six families and the edge are live; the re-check overlay of exactly readiness:ready passes, and
# without it only rating_missing:readiness remains.
run_readiness applied '{"201":{"targets":{"readiness":"ready"}}}'
expect_readiness_lines "readiness:recheck-ready-overlay-passes" "$RD_PASS"
run_readiness applied '{"201":{}}'
expect_readiness_lines "readiness:recheck-no-overlay-fails" \
  '[{"issue":201,"track":"slice","result":"fail","reasons":["rating_missing:readiness"]}]'

# A family the apply should have written is absent from the live snapshot: the re-check names it.
run_readiness dropped '{"201":{"targets":{"readiness":"ready"}}}'
expect_readiness_lines "readiness:recheck-dropped-family-fails" \
  '[{"issue":201,"track":"slice","result":"fail","reasons":["rating_missing:risk"]}]'

# ── readiness: Dependencies edges before readiness ────────────────────────────────
run_readiness no-edge '{"201":{}}'
expect_readiness_lines "readiness:edge-missing-fails" \
  '[{"issue":201,"track":"slice","result":"fail","reasons":["dependency_edge_missing:150"]}]'
run_readiness no-edge '{"201":{"blocked_by":[150]}}'
expect_readiness_lines "readiness:edge-in-overlay-passes" "$RD_PASS"
# The edge is in the live snapshot and its blocker is still open: the slice passes.
run_readiness ready '{"201":{}}'
expect_readiness_lines "readiness:edge-in-snapshot-open-blocker-passes" "$RD_PASS"
# An edge already present is not added twice by the overlay.
run_readiness ready '{"201":{"blocked_by":[150]}}'
expect_readiness_lines "readiness:edge-in-both-passes" "$RD_PASS"

# A locked issue is checked like any other.
run_readiness locked '{"201":{}}'
expect_readiness_lines "readiness:locked-issue-checked" "$RD_PASS"

# One call evaluates every overlay issue in ascending issue order; the failing one carries its reasons.
run_readiness batch '{"202":{},"201":{}}'
expect_readiness_lines "readiness:batch-fail-with-reasons" \
  "[{\"issue\":201,\"track\":\"slice\",\"result\":\"pass\",\"reasons\":[]},{\"issue\":202,\"track\":\"slice\",\"result\":\"fail\",\"reasons\":[$RD_ALL_RATINGS_MISSING]}]"

# ── readiness: bad overlays ───────────────────────────────────────────────────────
# Each is refused before any read: non-zero exit, empty stdout.
RD_BAD_OVERLAYS=(
  'unknown-family|{"201":{"targets":{"color":"red"}}}'
  'unknown-value|{"201":{"targets":{"priority":"urgent"}}}'
  'triage-family|{"201":{"targets":{"triage":"locked"}}}'
  'not-object-array|[]'
  'not-object-string|"201"'
  'not-json|nope'
  'empty-object|{}'
  'value-not-object|{"201":["readiness:ready"]}'
  'targets-not-object|{"201":{"targets":["readiness:ready"]}}'
  'blocked-by-zero|{"201":{"blocked_by":[0]}}'
  'blocked-by-negative|{"201":{"blocked_by":[-150]}}'
  'blocked-by-fraction|{"201":{"blocked_by":[1.5]}}'
  'blocked-by-string|{"201":{"blocked_by":["150"]}}'
  'blocked-by-not-array|{"201":{"blocked_by":150}}'
  'key-zero|{"0":{}}'
  'key-leading-zero|{"0201":{}}'
  'key-text|{"abc":{}}'
  'extra-key|{"201":{"labels":[]}}'
)
for rd_bad in "${RD_BAD_OVERLAYS[@]}"; do
  run_readiness ready "${rd_bad#*|}"
  expect_readiness_refused "readiness:bad-overlay:${rd_bad%%|*}"
done

# ── readiness: bad commits ────────────────────────────────────────────────────────
# --trunk-commit accepts only a full lowercase hex id; a ref, a short id or uppercase hex is refused.
for rd_bad in "main" "HEAD" "short|${RD_COMMIT:0:7}" "uppercase|${RD_COMMIT^^}"; do
  run_readiness ready '{"201":{}}' "${rd_bad#*|}"
  expect_readiness_refused "readiness:bad-commit:${rd_bad%%|*}"
done

# ── readiness: no caller-supplied commit ──────────────────────────────────────────
# A positional commit is refused, a full hex id included; offline, --trunk-commit is required.
expect_offline_refused "readiness:positional-commit-refused" 2 \
  readiness "$RD_COMMIT" --overlay '{"201":{}}' --snapshot-file "$RD_DIR/snapshot.ready.json" \
  --repo-response-file "$RD_REPO_VIEW" --trunk-commit "$RD_COMMIT"
expect_offline_refused "readiness:offline-trunk-commit-required" 2 \
  readiness --overlay '{"201":{}}' --snapshot-file "$RD_DIR/snapshot.ready.json" \
  --repo-response-file "$RD_REPO_VIEW"

# ── readiness: library failures ───────────────────────────────────────────────────
# A non-zero library return leaves stdout empty: no line counts as a pass.
run_readiness ready '{"201":{}}' "deadbeefdeadbeefdeadbeefdeadbeefdeadbeef"
expect_readiness_refused "readiness:commit-unknown" "readiness-check-error: commit-unresolvable"
run_readiness ready '{"201":{}}' "$RD_PRD_BLOB"
expect_readiness_refused "readiness:commit-is-blob" "readiness-check-error: commit-unresolvable"
run_readiness truncated '{"201":{}}'
expect_readiness_refused "readiness:snapshot-truncated" "readiness-check-error: truncated"
run_readiness malformed '{"201":{}}'
expect_readiness_refused "readiness:snapshot-malformed" "readiness-check-error: snapshot-malformed"
run_readiness ready '{"201":{},"999":{}}'
expect_readiness_refused "readiness:snapshot-absent-node" "readiness-check-error: snapshot-malformed"

# ── readiness / deps-add: live runs reject the test flags ─────────────────────────
expect_live_rejected "readiness:live-snapshot-file-rejected" \
  readiness --overlay '{"201":{}}' --snapshot-file "$RD_DIR/snapshot.ready.json"
expect_live_rejected "readiness:live-repo-response-file-rejected" \
  readiness --overlay '{"201":{}}' --repo-response-file "$RD_REPO_VIEW"
expect_live_rejected "readiness:live-trunk-commit-rejected" \
  readiness --overlay '{"201":{}}' --trunk-commit "$RD_COMMIT"
expect_live_rejected "readiness:live-positional-commit-rejected" \
  readiness "$RD_COMMIT" --overlay '{"201":{}}'
for rd_bad in "leading-dash|-origin" "dot-dot|or..igin" "charset|or;igin" "empty|"; do
  expect_live_rejected "readiness:live-invalid-remote:${rd_bad%%|*}" \
    readiness --overlay '{"201":{}}' --remote "${rd_bad#*|}"
done
expect_live_rejected "deps-add:live-blocked-by-number-response-rejected" \
  deps-add --issue-id I_aaa --blocked-by-number 151 \
  --blocked-by-number-response "$TB_DIR/deps-blocker-number-response.json"

# ── readiness: live trunk derivation ──────────────────────────────────────────────
# A consumer repository cloned from a local bare origin, with a recording gh stub answering
# `gh repo view` and `gh api graphql`. The consumer's HEAD is an off-trunk docs commit whose review
# record has verdict fail; origin's trunk first lacks the record, then holds the same record. Live,
# readiness ignores HEAD and reads the trunk tip it fetches into FETCH_HEAD only.
RD_RECORD_PATH="docs/initiatives/demo/review-record.md"
jq --arg p "$RD_RECORD_PATH" '.[$p] |= sub("\nverdict: pass\n"; "\nverdict: fail\n")' "$RD_DOCS" \
  >"$RD_DIR/docs-record-fail.json" || abort_readiness_setup "cannot write the record-fail documents"
jq -e --arg p "$RD_RECORD_PATH" '.[$p] | contains("\nverdict: fail\n")' "$RD_DIR/docs-record-fail.json" \
  >/dev/null || abort_readiness_setup "the record-fail documents lack verdict: fail"
jq --arg p "$RD_RECORD_PATH" 'del(.[$p])' "$RD_DOCS" >"$RD_DIR/docs-no-record.json" \
  || abort_readiness_setup "cannot write the record-less documents"
commit_docs "$RD_DIR/docs-no-record.json" trunk-without-record \
  || abort_readiness_setup "cannot commit the record-less trunk"
RD_TRUNK_NO_RECORD="$RD_BUILT_COMMIT"
commit_docs "$RD_DIR/docs-record-fail.json" trunk-record-fail "$RD_TRUNK_NO_RECORD" \
  || abort_readiness_setup "cannot commit the record-fail trunk"
RD_TRUNK_RECORD_FAIL="$RD_BUILT_COMMIT"
commit_docs "$RD_DIR/docs-record-fail.json" docs-head-record-fail "$RD_TRUNK_NO_RECORD" \
  || abort_readiness_setup "cannot commit the off-trunk docs head"
RD_DOCS_HEAD="$RD_BUILT_COMMIT"

RD_ORIGIN="$RD_DIR/origin.git"
RD_CONSUMER="$RD_DIR/consumer"
"$REAL_GIT" init -q --bare "$RD_ORIGIN" || abort_readiness_setup "git init --bare"
"$REAL_GIT" -C "$RD_ORIGIN" symbolic-ref HEAD refs/heads/main || abort_readiness_setup "origin HEAD"
run_scratch_git push -q "$RD_ORIGIN" "$RD_TRUNK_NO_RECORD:refs/heads/main" \
  || abort_readiness_setup "cannot push the record-less trunk"
"$REAL_GIT" clone -q "$RD_ORIGIN" "$RD_CONSUMER" 2>/dev/null || abort_readiness_setup "git clone"
run_scratch_git push -q "$RD_CONSUMER" "$RD_DOCS_HEAD:refs/heads/docs" \
  || abort_readiness_setup "cannot push the docs head to the consumer"
"$REAL_GIT" -C "$RD_CONSUMER" checkout -q docs || abort_readiness_setup "cannot check out the docs head"
[ "$("$REAL_GIT" -C "$RD_CONSUMER" rev-parse HEAD)" = "$RD_DOCS_HEAD" ] \
  || abort_readiness_setup "consumer HEAD is not the docs head"

RD_LIVE_GH_DIR="$RD_DIR/gh-live-bin"
mkdir -p "$RD_LIVE_GH_DIR" || abort_readiness_setup "cannot create the recording gh stub dir"
cp "$RD_REPO_VIEW" "$RD_LIVE_GH_DIR/repo-view.json" || abort_readiness_setup "cannot stage the repo view"
jq -c '.ready["201"]
  | .labels.pageInfo = {hasNextPage: false} | .blockedBy.pageInfo = {hasNextPage: false}
  | .subIssues.pageInfo = {hasNextPage: false} | .parent.labels.pageInfo = {hasNextPage: false}
  | {data: {repository: {issue: .}}}' "$RD_SNAPSHOTS" >"$RD_LIVE_GH_DIR/issue-response.json" \
  || abort_readiness_setup "cannot write the issue response"
# shellcheck disable=SC2016
printf '%s\n' '#!/bin/sh' 'gh_dir="$(dirname "$0")"' 'printf "%s\n" "$*" >>"$gh_dir/calls.log"' \
  'case "$1 $2" in' '  "repo view") cat "$gh_dir/repo-view.json" ;;' \
  '  "api graphql") cat "$gh_dir/issue-response.json" ;;' '  *) exit 1 ;;' 'esac' \
  >"$RD_LIVE_GH_DIR/gh" && chmod +x "$RD_LIVE_GH_DIR/gh" \
  || abort_readiness_setup "cannot write the recording gh stub"

# run_live_readiness <overlay> [<ops-arg>...]: runs readiness live (TRIAGE_OPS_OFFLINE unset) from
# the consumer repository with the recording gh stub first on PATH and a fresh call log. Sets
# RD_OUT, RD_ERR and RD_STATUS.
run_live_readiness() {
  local overlay="$1"
  shift
  RD_STATUS=0
  : >"$RD_LIVE_GH_DIR/calls.log"
  RD_OUT="$(cd "$RD_CONSUMER" && env -u TRIAGE_OPS_OFFLINE PATH="$RD_LIVE_GH_DIR:$PATH" \
    bash "$OPS" readiness --overlay "$overlay" "$@" 2>"$RD_DIR/stderr")" || RD_STATUS=$?
  RD_ERR="$(cat "$RD_DIR/stderr")"
}

# expect_graphql_calls <case> <yes|no>: passes when the last live run's gh call log holds an
# `api graphql` call (yes) or none (no).
expect_graphql_calls() {
  local seen=no
  grep -q '^api graphql' "$RD_LIVE_GH_DIR/calls.log" && seen=yes
  if [ "$seen" = "$2" ]; then
    pass "$1" "api graphql called: $seen"
  else
    failed "$1" "expected api graphql called: $2, got $seen (calls: $(cat "$RD_LIVE_GH_DIR/calls.log"))"
  fi
}

# list_consumer_refs: prints every ref of the consumer repository with its object id, and HEAD.
list_consumer_refs() {
  "$REAL_GIT" -C "$RD_CONSUMER" for-each-ref --format='%(refname) %(objectname)' \
    && "$REAL_GIT" -C "$RD_CONSUMER" rev-parse HEAD
}

# Control: read at the docs head, the record-fail commit passes.
run_readiness ready '{"201":{}}' "$RD_DOCS_HEAD"
expect_readiness_lines "readiness:control-docs-head-passes-if-read" "$RD_PASS" "$RD_DOCS_HEAD"

# (a) origin's trunk lacks the record: the run reads origin's trunk tip, not the docs head.
run_live_readiness '{"201":{}}'
expect_readiness_lines "readiness:live-reads-origin-trunk-not-head" \
  '[{"issue":201,"track":"slice","result":"fail","reasons":["record_missing"]}]' "$RD_TRUNK_NO_RECORD"
expect_graphql_calls "readiness:live-reads-origin-trunk-not-head:issue-read" yes

# (b) origin's trunk holds the record with verdict fail: the run passes at the fetched tip, and
# (c) the fetch moves no ref, only FETCH_HEAD.
run_scratch_git push -q "$RD_ORIGIN" "$RD_TRUNK_RECORD_FAIL:refs/heads/main" \
  || abort_readiness_setup "cannot advance origin's trunk"
rd_refs_before="$(list_consumer_refs)" || abort_readiness_setup "cannot list the consumer refs"
run_live_readiness '{"201":{}}'
expect_readiness_lines "readiness:live-trunk-record-fail-passes" "$RD_PASS" "$RD_TRUNK_RECORD_FAIL"
rd_refs_after="$(list_consumer_refs)" || abort_readiness_setup "cannot list the consumer refs"
rd_fetch_head="$("$REAL_GIT" -C "$RD_CONSUMER" rev-parse --verify -q 'FETCH_HEAD^{commit}')" || rd_fetch_head=""
if [ "$rd_refs_before" = "$rd_refs_after" ] && [ "$rd_fetch_head" = "$RD_TRUNK_RECORD_FAIL" ]; then
  pass "readiness:live-fetch-writes-fetch-head-only" "refs unchanged, FETCH_HEAD at origin's trunk tip"
else
  failed "readiness:live-fetch-writes-fetch-head-only" "refs before: $rd_refs_before
    refs after:  $rd_refs_after
    FETCH_HEAD:  $rd_fetch_head"
fi

# (d) a --remote naming no remote fails the fetch before any issue read.
run_live_readiness '{"201":{}}' --remote no-such-remote
if [ "$RD_STATUS" -eq 1 ] && [ -z "$RD_OUT" ]; then
  pass "readiness:live-unknown-remote-fails" "exit=1, empty stdout"
else
  failed "readiness:live-unknown-remote-fails" "expected exit 1 and empty stdout, got exit=$RD_STATUS (stdout: $RD_OUT)"
fi
expect_graphql_calls "readiness:live-unknown-remote-fails:no-issue-read" no

# ── deps-add --blocked-by-number ──────────────────────────────────────────────────
# The blocker number resolves offline into the same {issueId, blockingIssueId} payload.
run_case "deps-add:blocked-by-number-payload" "$EXPECTED_DIR/deps-add-payload.json" -- \
  deps-add --issue-id I_aaa --blocked-by-number 151 \
  --blocked-by-number-response "$TB_DIR/deps-blocker-number-response.json"
# A null resolution fails closed with no payload.
expect_offline_refused "deps-add:blocked-by-number-null-no-payload" nonzero \
  deps-add --issue-id I_aaa --blocked-by-number 151 \
  --blocked-by-number-response "$TB_DIR/deps-blocker-number-null-response.json"
# Naming the blocker both ways is a usage failure.
expect_offline_refused "deps-add:blocked-by-id-and-number-usage" 2 \
  deps-add --issue-id I_aaa --blocked-by-id I_bbb --blocked-by-number 151 \
  --blocked-by-number-response "$TB_DIR/deps-blocker-number-response.json"

# ── Summary ───────────────────────────────────────────────────────────────────────
echo
echo "triage-ops: $PASS_COUNT passed, $FAIL_COUNT failed"
[ "$FAIL_COUNT" -eq 0 ] || exit 1
exit 0
