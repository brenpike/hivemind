#!/usr/bin/env bash
#
# Behavioral unit runner for the council engine:
#   plugin/skills/council/scripts/council.sh
#
# OFFLINE bash TEST — needs only bash (NO git / gh / network / auth). Every case runs council.sh
# once with HIVEMIND_COUNCIL_MODELS unset, then applies the case's own setting, and asserts its
# exact stdout bytes, stderr bytes and exit status. A static section asserts the engine sources no
# shared library and does not self-locate, so it needs no bootstrap-table row. Mirrors
# tools/test_design_review.sh's pass/fail counter, exit 1 on any failure, exit 2 on set-up failure
# and scratch dir removed on EXIT. Read-only: the only writes are in the scratch dir.
#
# Usage:
#   ./tools/test_council.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=lib/scratch.sh
. "$SCRIPT_DIR/lib/scratch.sh" || exit 2
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
COUNCIL_SCRIPT="$REPO_ROOT/plugin/skills/council/scripts/council.sh"

PASS_COUNT=0
FAIL_COUNT=0
pass() { echo "PASS [$1] $2"; PASS_COUNT=$((PASS_COUNT + 1)); }
failed() { echo "FAIL [$1] $2"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
setup_fail() { echo "FAIL: set-up: $1" >&2; exit 2; }

[ -f "$COUNCIL_SCRIPT" ] || setup_fail "missing $COUNCIL_SCRIPT"

make_scratch_dir TMPDIR_TEST
trap 'rm -rf "$TMPDIR_TEST"' EXIT

CALL_N=0
CALL_RC=0
CALL_OUT=""
CALL_ERR=""
SCRIPT_ENV=()
INVALID_OUT=$'risk=default\nfit=default\nsetting=invalid\n'
DEFAULT_OUT=$'risk=default\nfit=default\n'
USAGE_ERR=$'council-error: usage\n'

# script_call <arg>...: runs council.sh once with the setting unset and each SCRIPT_ENV assignment
# applied; leaves its results in CALL_RC, CALL_OUT, CALL_ERR.
script_call() {
  local base status=0
  CALL_N=$((CALL_N + 1))
  base="$TMPDIR_TEST/call.$CALL_N"
  env -u HIVEMIND_COUNCIL_MODELS ${SCRIPT_ENV[@]+"${SCRIPT_ENV[@]}"} \
    bash "$COUNCIL_SCRIPT" "$@" </dev/null >"$base.out" 2>"$base.err" || status=$?
  CALL_RC="$status"
  CALL_OUT="$base.out"
  CALL_ERR="$base.err"
}

# file_is <file> <expected-bytes>: 0 when <file> holds exactly <expected-bytes>.
file_is() {
  local expected_file="$TMPDIR_TEST/expected.$CALL_N"
  printf '%s' "$2" >"$expected_file" || setup_fail "cannot write $expected_file"
  cmp -s "$1" "$expected_file"
}

# expect_call <case> <rc> <stdout-bytes> <stderr-bytes>: asserts the last call's results.
expect_call() {
  local case_name="$1" want_rc="$2" want_out="$3" want_err="$4"
  if [ "$CALL_RC" != "$want_rc" ]; then
    failed "$case_name" "rc $CALL_RC, want $want_rc (stdout: $(cat "$CALL_OUT") stderr: $(cat "$CALL_ERR"))"
  elif ! file_is "$CALL_OUT" "$want_out"; then
    failed "$case_name" "stdout: $(cat "$CALL_OUT"), want: $want_out"
  elif ! file_is "$CALL_ERR" "$want_err"; then
    failed "$case_name" "stderr: $(cat "$CALL_ERR"), want: $want_err"
  else
    pass "$case_name" "rc $CALL_RC"
  fi
}

# expect_setting <case> <setting> <stdout-bytes>: runs `models` under <setting> and asserts exit
# 0, <stdout-bytes> and an empty stderr.
expect_setting() {
  SCRIPT_ENV=("HIVEMIND_COUNCIL_MODELS=$2")
  script_call models
  expect_call "$1" 0 "$3" ""
  SCRIPT_ENV=()
}

test_unset() {
  SCRIPT_ENV=()
  script_call models
  expect_call "models:unset" 0 "$DEFAULT_OUT" ""
  expect_setting "models:empty" "" "$DEFAULT_OUT"
}

test_one_entry() {
  local value
  for value in claude-opus-4-1 'claude-sonnet-4-5[1m]' gpt-5.1-codex o3:high \
    "a$(printf 'b%.0s' $(seq 1 63))"; do
    expect_setting "models:one:$value" "$value" "risk=$value"$'\nfit=default\n'
  done
  expect_setting "models:one:trailing-comma" "o3," $'risk=o3\nfit=default\n'
  expect_setting "models:one:padded" "  o3  " $'risk=o3\nfit=default\n'
}

test_two_entries() {
  local value
  for value in 'claude-opus-4-1,gpt-5.1-codex' 'claude-opus-4-1 gpt-5.1-codex' \
    'claude-opus-4-1, gpt-5.1-codex' ',claude-opus-4-1,,gpt-5.1-codex,' \
    '  claude-opus-4-1   gpt-5.1-codex  '; do
    expect_setting "models:two:$(printf '%q' "$value")" "$value" \
      $'risk=claude-opus-4-1\nfit=gpt-5.1-codex\n'
  done
  expect_setting "models:two:brackets" 'claude-sonnet-4-5[1m],o3:high' \
    $'risk=claude-sonnet-4-5[1m]\nfit=o3:high\n'
}

test_off_pattern() {
  local value
  for value in 'x;rm' '-leading' '$(id)' "a$(printf 'b%.0s' $(seq 1 64))" $'line\nbreak' \
    'model/slash' $'tab\there' 'o3,model/slash' 'model/slash,o3' 'o3,-leading' 'o3 $(id)' \
    ',' ' ' ' , , ' $'o3,\n'; do
    expect_setting "models:invalid:$(printf '%q' "$value")" "$value" "$INVALID_OUT"
  done
}

test_too_many() {
  local value
  for value in 'a,b,c' 'a b c' 'a, b, c, d' 'o3,o3,o3'; do
    expect_setting "models:too-many:$(printf '%q' "$value")" "$value" "$INVALID_OUT"
  done
}

test_usage() {
  SCRIPT_ENV=()
  script_call
  expect_call "usage:no-arg" 2 "" "$USAGE_ERR"
  script_call models extra
  expect_call "usage:extra-arg" 2 "" "$USAGE_ERR"
  script_call models models
  expect_call "usage:repeated-arg" 2 "" "$USAGE_ERR"
  local arg
  for arg in model Models --models '' verify -h; do
    script_call "$arg"
    expect_call "usage:unknown:$(printf '%q' "$arg")" 2 "" "$USAGE_ERR"
  done
  SCRIPT_ENV=("HIVEMIND_COUNCIL_MODELS=o3,gpt-5.1-codex")
  script_call
  expect_call "usage:no-arg-with-setting" 2 "" "$USAGE_ERR"
  script_call models extra
  expect_call "usage:extra-arg-with-setting" 2 "" "$USAGE_ERR"
  SCRIPT_ENV=()
}

test_static() {
  local hits
  hits="$(grep -n -E -v '^[[:space:]]*#' "$COUNCIL_SCRIPT" | grep -E 'BASH_SOURCE')" || hits=""
  if [ -z "$hits" ]; then
    pass "static:no-self-locate" "no BASH_SOURCE on a non-comment line"
  else
    failed "static:no-self-locate" "$hits"
  fi
  hits="$(grep -n -E '^[[:space:]]*(\.|source)[[:space:]]' "$COUNCIL_SCRIPT")" || hits=""
  if [ -z "$hits" ]; then
    pass "static:no-source" "sources no shared library"
  else
    failed "static:no-source" "$hits"
  fi
}

test_unset
test_one_entry
test_two_entries
test_off_pattern
test_too_many
test_usage
test_static

echo ""
echo "test_council: $PASS_COUNT passed, $FAIL_COUNT failed"
[ "$FAIL_COUNT" -eq 0 ] || exit 1
exit 0
