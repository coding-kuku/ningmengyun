#!/usr/bin/env bash
set -euo pipefail

LABEL="${1:-ningmengyun}"
SESSION="${PLAYWRIGHT_CLI_SESSION:-$LABEL}"
ENTRY_URL="${NMY_ENTRY_URL:-https://www.ningmengyun.com/#/jz/}"
LOGIN_TIMEOUT_SECONDS="${NMY_LOGIN_TIMEOUT_SECONDS:-45}"
SNAPSHOT_TIMEOUT_SECONDS="${NMY_SNAPSHOT_TIMEOUT_SECONDS:-15}"

mkdir -p "output/playwright/$LABEL"
cd "output/playwright/$LABEL"

export CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
export PWCLI="${PWCLI:-$CODEX_HOME/skills/playwright/scripts/playwright_cli.sh}"

run() {
  "$PWCLI" --session "$SESSION" "$@"
}

best_effort() {
  if ! "$@"; then
    echo "WARN: command failed but flow will continue: $*" >&2
  fi
}

require_real_environment() {
  if [[ "${CODEX_SANDBOX:-}" != "" && "${CODEX_SANDBOX:-}" != "0" && "${CODEX_SANDBOX:-}" != "false" ]]; then
    echo "This script must run outside the sandbox." >&2
    echo "Current CODEX_SANDBOX=${CODEX_SANDBOX}." >&2
    exit 3
  fi

  if [[ "${CODEX_SANDBOX_NETWORK_DISABLED:-}" == "1" ]]; then
    echo "This script requires real network access and cannot run with CODEX_SANDBOX_NETWORK_DISABLED=1." >&2
    exit 3
  fi
}

prompt_for_credentials() {
  if [[ -z "${NMY_PHONE:-}" && -t 0 ]]; then
    read -r -p "柠檬云手机号: " NMY_PHONE
    export NMY_PHONE
  fi

  if [[ -z "${NMY_PASSWORD:-}" && -t 0 ]]; then
    read -r -s -p "柠檬云密码: " NMY_PASSWORD
    echo
    export NMY_PASSWORD
  fi

  if [[ -z "${NMY_PHONE:-}" || -z "${NMY_PASSWORD:-}" ]]; then
    echo "Missing credentials." >&2
    echo "Provide them interactively or set env vars first:" >&2
    echo "  export NMY_PHONE=\"...\"" >&2
    echo "  export NMY_PASSWORD=\"...\"" >&2
    exit 2
  fi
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
  local timeout_seconds="$2"
  local started_at
  started_at="$(date +%s)"

  while true; do
    local snapshot_path
    snapshot_path="$(latest_snapshot_after "$min_epoch" || true)"
    if [[ -n "$snapshot_path" ]]; then
      printf '%s\n' "$snapshot_path"
      return 0
    fi

    if (( "$(date +%s)" - started_at >= timeout_seconds )); then
      return 1
    fi

    sleep 1
  done
}

capture_snapshot_or_die() {
  local snapshot_started_at
  snapshot_started_at="$(date +%s)"

  run snapshot >/dev/null

  local snapshot_path
  snapshot_path="$(wait_for_fresh_snapshot "$snapshot_started_at" "$SNAPSHOT_TIMEOUT_SECONDS" || true)"
  if [[ -z "$snapshot_path" ]]; then
    echo "No fresh non-empty Playwright snapshot was created." >&2
    exit 1
  fi

  printf '%s\n' "$snapshot_path"
}

ref_from_snapshot() {
  local snapshot_path="$1"
  local needle="$2"

  python3 - "$snapshot_path" "$needle" <<'PY'
import re
import sys
from pathlib import Path

snapshot = Path(sys.argv[1])
needle = sys.argv[2]
text = snapshot.read_text(encoding="utf-8")
for line in text.splitlines():
    if needle in line:
        match = re.search(r"\[ref=(e\d+)\]", line)
        if match:
            print(match.group(1))
            raise SystemExit(0)
raise SystemExit(1)
PY
}

wait_for_url_fragment() {
  local fragment="$1"
  local timeout_seconds="$2"
  local started_at
  started_at="$(date +%s)"

  while true; do
    local current_url
    current_url="$(run eval '() => location.href' | tr -d '\r' | awk '/^"https?:/ { gsub(/^"|"$/, "", $0); print; exit }')"

    if [[ -n "$current_url" && "$current_url" == *"$fragment"* ]]; then
      printf '%s\n' "$current_url"
      return 0
    fi

    if (( "$(date +%s)" - started_at >= timeout_seconds )); then
      echo "Timed out waiting for URL containing '$fragment'." >&2
      if run eval "() => !!Array.from(document.querySelectorAll('div,span')).find(n => (n.textContent || '').includes('拖动下方拼图完成验证'))" | grep -q "true"; then
        echo "Captcha or verification layer is present. Solve it in the headed browser, then continue with the existing session: $SESSION" >&2
      fi
      return 1
    fi

    sleep 1
  done
}

require_real_environment
prompt_for_credentials

run open "$ENTRY_URL" --headed
run resize 1440 900
capture_snapshot_or_die >/dev/null
best_effort run screenshot

# Open login dialog and switch to password login.
run eval "() => { const el = document.querySelector('#loginNav'); if (!el) return 'not found'; el.click(); return 'clicked'; }"
run eval "() => { const nodes = Array.from(document.querySelectorAll('a,span,div,button')); const t = nodes.find(n => (n.textContent || '').trim() === '密码登录'); if (!t) return 'not found'; t.click(); return 'clicked'; }"
snapshot_path="$(capture_snapshot_or_die)"
best_effort run screenshot

phone_ref="$(ref_from_snapshot "$snapshot_path" 'textbox "请输入手机号"')"
password_ref="$(ref_from_snapshot "$snapshot_path" 'textbox "请输入密码"')"
login_ref="$(ref_from_snapshot "$snapshot_path" 'button "登录"')"

run fill "$phone_ref" "$NMY_PHONE"
run fill "$password_ref" "$NMY_PASSWORD"
run click "$login_ref"
logged_in_url="$(wait_for_url_fragment "/Default/" "$LOGIN_TIMEOUT_SECONDS")"

best_effort run screenshot
best_effort run snapshot

echo "OK: login succeeded: $logged_in_url"
echo "Artifacts saved under: $(pwd)/.playwright-cli/"
