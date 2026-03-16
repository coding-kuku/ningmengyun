#!/usr/bin/env bash
set -euo pipefail

LABEL="${1:-ningmengyun}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "$SCRIPT_DIR/common.sh"

prompt_required_fields() {
  if [[ -z "${NMY_ACCOUNTSET_NAME:-}" && -t 0 ]]; then
    read -r -p "单位名称: " NMY_ACCOUNTSET_NAME
    export NMY_ACCOUNTSET_NAME
  fi
  if [[ -z "${NMY_START_YEAR:-}" && -t 0 ]]; then
    read -r -p "启用年份(如 2021年): " NMY_START_YEAR
    export NMY_START_YEAR
  fi
  if [[ -z "${NMY_START_MONTH:-}" && -t 0 ]]; then
    read -r -p "启用月份(如 1月): " NMY_START_MONTH
    export NMY_START_MONTH
  fi
  if [[ -z "${NMY_ACCOUNTING_STANDARD:-}" && -t 0 ]]; then
    read -r -p "会计准则: " NMY_ACCOUNTING_STANDARD
    export NMY_ACCOUNTING_STANDARD
  fi
  if [[ -z "${NMY_VAT_TYPE:-}" && -t 0 ]]; then
    read -r -p "增值税种类: " NMY_VAT_TYPE
    export NMY_VAT_TYPE
  fi

  [[ -n "${NMY_ACCOUNTSET_NAME:-}" ]] || die "Missing NMY_ACCOUNTSET_NAME."
  [[ -n "${NMY_START_YEAR:-}" ]] || die "Missing NMY_START_YEAR."
  [[ -n "${NMY_START_MONTH:-}" ]] || die "Missing NMY_START_MONTH."
  [[ -n "${NMY_ACCOUNTING_STANDARD:-}" ]] || die "Missing NMY_ACCOUNTING_STANDARD."
  [[ -n "${NMY_VAT_TYPE:-}" ]] || die "Missing NMY_VAT_TYPE."
}

wait_for_accountset_creation() {
  local before_appasid="$1"
  local target_name="$2"
  local target_period="$3"
  local started_at
  started_at="$(date +%s)"

  while true; do
    local state_json
    state_json="$(page_state_json)"
    local current_appasid_val
    local header_text
    current_appasid_val="$(python3 -c 'import json, re, sys; href = json.load(sys.stdin)["href"]; m = re.search(r"[?&]appasid=([^&]+)", href); print(m.group(1) if m else "")' <<<"$state_json")"
    header_text="$(python3 -c 'import json, sys; print(json.load(sys.stdin)["accountset"])' <<<"$state_json")"

    if [[ "$header_text" == *"$target_name"* && "$header_text" == *"$target_period"* && -n "$current_appasid_val" && "$current_appasid_val" != "$before_appasid" ]]; then
      printf '%s\n' "$state_json"
      return 0
    fi

    if (( "$(date +%s)" - started_at >= STATE_TIMEOUT_SECONDS )); then
      die "Timed out waiting for new accountset '$target_name' to become active."
    fi

    sleep 1
  done
}

require_real_environment
prompt_required_fields

before_appasid="$(current_appasid)"

open_accountset_switcher
options_json="$(list_accountset_options_json)"

if python3 -c 'import json, os, sys; options = json.load(sys.stdin); target = os.environ["NMY_ACCOUNTSET_NAME"]; raise SystemExit(0 if target in options else 1)' <<<"$options_json"
then
  echo "Existing accountset found. Switching instead of creating."
  bash "$SCRIPT_DIR/switch_accountset.sh" "$NMY_ACCOUNTSET_NAME" "$LABEL"
  exit 0
fi

click_text_exact "+点击新增账套"
sleep 1
click_text_exact "新建账套"

snapshot_path="$(capture_snapshot_or_die)"
eval "$(extract_new_accountset_refs "$snapshot_path")"

run fill "$unit_ref" "$NMY_ACCOUNTSET_NAME"
run click "$year_ref"
TARGET_TEXT="$NMY_START_YEAR" click_dropdown_option_exact "$NMY_START_YEAR"
run click "$month_ref"
TARGET_TEXT="$NMY_START_MONTH" click_dropdown_option_exact "$NMY_START_MONTH"
run click "$standard_ref"
TARGET_TEXT="$NMY_ACCOUNTING_STANDARD" click_dropdown_option_exact "$NMY_ACCOUNTING_STANDARD"

vat_type_json="$(python3 -c 'import json, sys; print(json.dumps(sys.argv[1], ensure_ascii=False))' "$NMY_VAT_TYPE")"
js_eval_result "() => {
  const targetText = $vat_type_json;
  const node = Array.from(document.querySelectorAll('label, span, div'))
    .find(e => (e.textContent || '').trim() === targetText);
  if (!node) return 'not found';
  node.click();
  return 'clicked';
}" >/dev/null

run click "$create_ref"
state_json="$(wait_for_accountset_creation "$before_appasid" "$NMY_ACCOUNTSET_NAME" "${NMY_START_YEAR}${NMY_START_MONTH}")"

echo "OK: created accountset"
python3 -c 'import json, sys; state = json.load(sys.stdin); name = state["accountset"].splitlines()[0] if state["accountset"] else ""; print("  name:", name); print("  url:", state["href"])' <<<"$state_json"
