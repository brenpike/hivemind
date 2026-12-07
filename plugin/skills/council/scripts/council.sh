#!/usr/bin/env bash
#
# council.sh — engine entrypoint for the hivemind:council skill (ADR-0047 decision 8). It reads the
# configured model of each Overseer from HIVEMIND_COUNCIL_MODELS. It makes no judgment and writes
# nothing: no file, no scratch path, no git call.
#
# Usage:
#   council.sh models
#
# INPUT
#   HIVEMIND_COUNCIL_MODELS  a list of entries separated by commas or spaces; a run of separators
#                            is one separator, and leading or trailing separators are ignored.
#                            Entry 1 sets the risk Overseer's model, entry 2 the fit Overseer's.
#                            Each entry must match ^[A-Za-z0-9][A-Za-z0-9._:\[\]-]{0,63}$, the
#                            pattern of design-review.sh's model subcommand.
#
# OUTPUT CONTRACT
#   models   Prints `risk=<model>` then `fit=<model>`, each `default` when it has no entry:
#              unset or empty        risk=default, fit=default
#              one entry             risk=<entry 1>, fit=default
#              two entries           risk=<entry 1>, fit=<entry 2>
#            A non-empty setting holding no entry, more than two entries, or any entry off the
#            pattern prints `risk=default`, `fit=default`, then `setting=invalid`. A malformed
#            value is never printed. Abathur's model is not read here. Exit 0.
#
# FAILURE CONTRACT: no argument, more than one argument, or any argument other than `models`
# leaves stdout empty, prints exactly one stderr line `council-error: usage` and exits 2, before
# the setting is read.
#
# P18 floor: `set -euo pipefail` before the first statement. The script sources no shared library
# and does not self-locate.

set -euo pipefail

MODEL_FIRST_CHARS='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
MODEL_PATTERN="^[${MODEL_FIRST_CHARS}][]${MODEL_FIRST_CHARS}._:[-]{0,63}\$"
SEPARATOR_RUN_PATTERN='^[, ]+'
ENTRY_RUN_PATTERN='^[^, ]+'
MODEL_ENTRIES=()

# council_fail <token>: prints `council-error: <token>` to stderr and exits 2.
council_fail() {
  printf 'council-error: %s\n' "$1" >&2
  exit 2
}

# split_model_entries <value>: sets MODEL_ENTRIES to the runs of characters other than comma and
# space in <value>, in order. Returns 1 when a part of <value> matches neither run pattern.
split_model_entries() {
  local rest="$1"
  MODEL_ENTRIES=()
  while [ -n "$rest" ]; do
    if [[ "$rest" =~ $SEPARATOR_RUN_PATTERN ]]; then
      rest="${rest:${#BASH_REMATCH[0]}}"
    elif [[ "$rest" =~ $ENTRY_RUN_PATTERN ]]; then
      MODEL_ENTRIES+=("${BASH_REMATCH[0]}")
      rest="${rest:${#BASH_REMATCH[0]}}"
    else
      return 1
    fi
  done
}

# print_invalid_setting: the output for a setting that cannot be used.
print_invalid_setting() {
  printf 'risk=default\nfit=default\nsetting=invalid\n'
}

# run_models: the models subcommand.
run_models() {
  local value="${HIVEMIND_COUNCIL_MODELS-}"
  local risk_model=default fit_model=default entry
  if [ -z "$value" ]; then
    printf 'risk=%s\nfit=%s\n' "$risk_model" "$fit_model"
    return 0
  fi
  if ! split_model_entries "$value" || [ "${#MODEL_ENTRIES[@]}" -eq 0 ] \
    || [ "${#MODEL_ENTRIES[@]}" -gt 2 ]; then
    print_invalid_setting
    return 0
  fi
  for entry in "${MODEL_ENTRIES[@]}"; do
    if ! [[ "$entry" =~ $MODEL_PATTERN ]]; then
      print_invalid_setting
      return 0
    fi
  done
  risk_model="${MODEL_ENTRIES[0]}"
  if [ "${#MODEL_ENTRIES[@]}" -eq 2 ]; then
    fit_model="${MODEL_ENTRIES[1]}"
  fi
  printf 'risk=%s\nfit=%s\n' "$risk_model" "$fit_model"
}

if [ "$#" -ne 1 ] || [ "$1" != models ]; then
  council_fail usage
fi
run_models
