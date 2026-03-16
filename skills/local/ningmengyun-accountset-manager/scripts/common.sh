#!/usr/bin/env bash
set -euo pipefail

LABEL="${LABEL:-ningmengyun}"
SESSION="${PLAYWRIGHT_CLI_SESSION:-$LABEL}"
SNAPSHOT_TIMEOUT_SECONDS="${NMY_SNAPSHOT_TIMEOUT_SECONDS:-15}"
STATE_TIMEOUT_SECONDS="${NMY_STATE_TIMEOUT_SECONDS:-12}"

mkdir -p "output/playwright/$LABEL"
cd "output/playwright/$LABEL"

export CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
export PWCLI="${PWCLI:-$CODEX_HOME/skills/playwright/scripts/playwright_cli.sh}"

run() {
  "$PWCLI" --session "$SESSION" "$@"
}

die() {
  echo "$*" >&2
  exit 1
}

require_real_environment() {
  if [[ "${CODEX_SANDBOX:-}" != "" && "${CODEX_SANDBOX:-}" != "0" && "${CODEX_SANDBOX:-}" != "false" ]]; then
    die "This script must run outside the sandbox. Current CODEX_SANDBOX=${CODEX_SANDBOX}."
  fi

  if [[ "${CODEX_SANDBOX_NETWORK_DISABLED:-}" == "1" ]]; then
    die "This script requires real network access and cannot run with CODEX_SANDBOX_NETWORK_DISABLED=1."
  fi
}

extract_result_block() {
  awk '
    /^### Result$/ { in_result=1; next }
    /^### Ran / && in_result { exit }
    in_result { print }
  '
}

js_eval_result() {
  local script="$1"
  local output
  output="$(run eval "$script")"
  printf '%s\n' "$output" | extract_result_block
}

js_eval_json() {
  local result
  result="$(js_eval_result "$1")"
  python3 -c '
import sys
text = sys.stdin.read().strip()
if not text:
    raise SystemExit(1)
print(text)
' <<<"$result"
}

latest_snapshot_after() {
  local min_epoch="$1"
  local candidate

  for candidate in $(ls -1t .playwright-cli/page-*.yml 2>/dev/null); do
    if [[ ! -s "$candidate" ]]; then
      continue
    fi

    if [[ "$(stat -f '%m' "$candidate")" -lt "$min_epoch" ]]; then
      continue
    fi

    printf '%s\n' "$candidate"
    return 0
  done

  return 1
}

wait_for_fresh_snapshot() {
  local min_epoch="$1"
  local started_at
  started_at="$(date +%s)"

  while true; do
    local snapshot_path
    snapshot_path="$(latest_snapshot_after "$min_epoch" || true)"
    if [[ -n "$snapshot_path" ]]; then
      printf '%s\n' "$snapshot_path"
      return 0
    fi

    if (( "$(date +%s)" - started_at >= SNAPSHOT_TIMEOUT_SECONDS )); then
      return 1
    fi

    sleep 1
  done
}

capture_snapshot_or_die() {
  local started_at
  started_at="$(date +%s)"

  run snapshot >/dev/null
  wait_for_fresh_snapshot "$started_at" || die "No fresh non-empty Playwright snapshot was created."
}

page_state_json() {
  js_eval_json '() => ({
    href: location.href,
    title: document.title,
    accountset: document.querySelector(".accountset-info")?.innerText || ""
  })'
}

current_url() {
  local state_json
  state_json="$(page_state_json)"
  python3 -c 'import json, sys; print(json.load(sys.stdin)["href"])' <<<"$state_json"
}

current_appasid() {
  current_url | sed -n 's/.*[?&]appasid=\([^&]*\).*/\1/p'
}

current_accountset_header() {
  local state_json
  state_json="$(page_state_json)"
  python3 -c 'import json, sys; print(json.load(sys.stdin)["accountset"])' <<<"$state_json"
}

close_popup_if_present() {
  js_eval_result '() => {
    const close = document.querySelector("img.close-btn, .close-btn");
    if (!close) return "not found";
    close.click();
    return "clicked";
  }' >/dev/null || true
}

open_accountset_switcher() {
  close_popup_if_present
  js_eval_result '() => {
    const wrapper = document.querySelector(".accountset-info .el-select-v2__wrapper, .accountset-info .el-select-v2, .accountset-info [class*=select]");
    if (!wrapper) return "selector not found";
    wrapper.dispatchEvent(new MouseEvent("mousedown", { bubbles: true }));
    wrapper.click();
    return "opened";
  }' >/dev/null
}

list_accountset_options_json() {
  js_eval_json '() => {
    const texts = Array.from(document.querySelectorAll("li[role=option], .el-select-dropdown__option-item, .el-select-dropdown__item"))
      .map(e => (e.textContent || "").trim())
      .filter(Boolean);
    return [...new Set(texts)];
  }'
}

pick_unique_match() {
  local options_json="$1"
  local keyword="$2"
  python3 -c '
import json
import sys

keyword = sys.argv[1].strip()
options = json.load(sys.stdin)

exact = [x for x in options if x == keyword]
if len(exact) == 1:
    print(exact[0])
    raise SystemExit(0)
if len(exact) > 1:
    print(json.dumps(exact, ensure_ascii=False))
    raise SystemExit(2)

partial = [x for x in options if keyword and keyword in x]
if len(partial) == 1:
    print(partial[0])
    raise SystemExit(0)
if len(partial) > 1:
    print(json.dumps(partial, ensure_ascii=False))
    raise SystemExit(2)

print("[]")
raise SystemExit(1)
' "$keyword" <<<"$options_json"
}

click_dropdown_option_exact() {
  local target="$1"
  local target_json
  target_json="$(python3 -c 'import json, sys; print(json.dumps(sys.argv[1], ensure_ascii=False))' "$target")"
  js_eval_result "() => {
    const targetText = $target_json;
    const node = Array.from(document.querySelectorAll('li[role=option], .el-select-dropdown__option-item, .el-select-dropdown__item'))
      .find(e => (e.textContent || '').trim() === targetText);
    if (!node) return 'not found';
    node.dispatchEvent(new MouseEvent('mousedown', { bubbles: true }));
    node.click();
    return 'clicked';
  }" >/dev/null
}

wait_for_accountset_switch() {
  local before_appasid="$1"
  local target_name="$2"
  local started_at
  started_at="$(date +%s)"

  while true; do
    local state_json
    state_json="$(page_state_json)"
    local current_appasid_val
    local header_text
    current_appasid_val="$(python3 -c 'import json, re, sys; href = json.load(sys.stdin)["href"]; m = re.search(r"[?&]appasid=([^&]+)", href); print(m.group(1) if m else "")' <<<"$state_json")"
    header_text="$(python3 -c 'import json, sys; print(json.load(sys.stdin)["accountset"])' <<<"$state_json")"

    if [[ "$header_text" == *"$target_name"* && -n "$current_appasid_val" && "$current_appasid_val" != "$before_appasid" ]]; then
      printf '%s\n' "$state_json"
      return 0
    fi

    if (( "$(date +%s)" - started_at >= STATE_TIMEOUT_SECONDS )); then
      if [[ "$header_text" == *"$target_name"* && "$current_appasid_val" == "$before_appasid" ]]; then
        die "Incomplete switch: header changed to '$target_name' but appasid did not change."
      fi
      die "Timed out waiting for accountset switch to '$target_name'."
    fi

    sleep 1
  done
}

click_text_exact() {
  local text="$1"
  local text_json
  text_json="$(python3 -c 'import json, sys; print(json.dumps(sys.argv[1], ensure_ascii=False))' "$text")"
  js_eval_result "() => {
    const targetText = $text_json;
    const node = Array.from(document.querySelectorAll('a,button,div,span'))
      .filter(e => (e.textContent || '').replace(/\s+/g, '').trim() === targetText.replace(/\s+/g, '').trim())
      .sort((a, b) => ((a.textContent || '').length - (b.textContent || '').length))[0];
    if (!node) return 'not found';
    node.click();
    return 'clicked';
  }" >/dev/null
}

extract_new_accountset_refs() {
  local snapshot_path="$1"
  python3 - "$snapshot_path" <<'PY'
import re
import sys
from pathlib import Path

lines = Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
refs = {}

def ref_in_line(line):
    m = re.search(r"\[ref=(e\d+)\]", line)
    return m.group(1) if m else None

for i, line in enumerate(lines):
    if 'textbox "请输入完整的单位名称"' in line:
        refs["unit_ref"] = ref_in_line(line)
    if '"*启用年月："' in line:
        found = []
        for j in range(i + 1, min(i + 12, len(lines))):
            if '[cursor=pointer]' in lines[j]:
                ref = ref_in_line(lines[j])
                if ref:
                  found.append(ref)
        if len(found) >= 2:
            refs["year_ref"] = found[0]
            refs["month_ref"] = found[1]
    if '"*会计准则："' in line:
        for j in range(i + 1, min(i + 8, len(lines))):
            if '[cursor=pointer]' in lines[j]:
                ref = ref_in_line(lines[j])
                if ref:
                    refs["standard_ref"] = ref
                    break
    if '创建账套' in line and '[cursor=pointer]' in line and "create_ref" not in refs:
        ref = ref_in_line(line)
        if ref:
            refs["create_ref"] = ref

required = ["unit_ref", "year_ref", "month_ref", "standard_ref", "create_ref"]
missing = [k for k in required if k not in refs]
if missing:
    raise SystemExit(f"missing refs: {', '.join(missing)}")

for key in required:
    print(f"{key}={refs[key]}")
PY
}
