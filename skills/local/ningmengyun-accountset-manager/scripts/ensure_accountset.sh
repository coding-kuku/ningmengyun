#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bash scripts/ensure_accountset.sh <keyword-or-name> [label]" >&2
  exit 2
fi

TARGET_KEYWORD="$1"
LABEL="${2:-ningmengyun}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "$SCRIPT_DIR/common.sh"

require_real_environment
open_accountset_switcher

options_json="$(list_accountset_options_json)"
set +e
match_output="$(pick_unique_match "$options_json" "$TARGET_KEYWORD")"
match_status=$?
set -e

if [[ $match_status -eq 0 && "$match_output" != "[]" ]]; then
  bash "$SCRIPT_DIR/switch_accountset.sh" "$match_output" "$LABEL"
  exit 0
fi

if [[ $match_status -eq 2 ]]; then
  echo "Multiple matching accountsets found for '$TARGET_KEYWORD': $match_output" >&2
  exit 1
fi

echo "No existing accountset matched '$TARGET_KEYWORD'. Proceeding to create a new one." >&2

if [[ -z "${NMY_ACCOUNTSET_NAME:-}" ]]; then
  export NMY_ACCOUNTSET_NAME="$TARGET_KEYWORD"
fi

bash "$SCRIPT_DIR/create_accountset.sh" "$LABEL"
