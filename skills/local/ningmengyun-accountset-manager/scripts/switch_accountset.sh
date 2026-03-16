#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bash scripts/switch_accountset.sh <keyword> [label]" >&2
  exit 2
fi

KEYWORD="$1"
LABEL="${2:-ningmengyun}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "$SCRIPT_DIR/common.sh"

require_real_environment

before_appasid="$(current_appasid)"
before_header="$(current_accountset_header)"

if [[ "$before_header" == *"$KEYWORD"* ]]; then
  echo "OK: accountset already active: $before_header"
  exit 0
fi

open_accountset_switcher
options_json="$(list_accountset_options_json)"

set +e
target_name="$(pick_unique_match "$options_json" "$KEYWORD")"
status=$?
set -e
if [[ $status -ne 0 ]]; then
  if [[ $status -eq 2 ]]; then
    echo "Multiple matching accountsets found for '$KEYWORD': $target_name" >&2
  else
    echo "No matching accountset found for '$KEYWORD'." >&2
  fi
  exit 1
fi

click_dropdown_option_exact "$target_name"
state_json="$(wait_for_accountset_switch "$before_appasid" "$target_name")"

echo "OK: switched accountset"
python3 -c 'import json, sys; state = json.load(sys.stdin); name = state["accountset"].splitlines()[0] if state["accountset"] else ""; print("  name:", name); print("  url:", state["href"])' <<<"$state_json"
