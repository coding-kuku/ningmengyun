---
name: ningmengyun-voucher-playwright
description: Automate the 柠檬云财税 (ningmengyun.com) web flow with Playwright CLI: open the 云财务入口, switch from QR to 密码登录, sign in, dismiss common post-login popups, and navigate to 凭证→查看凭证 while saving screenshots/logs. Use when verifying login/navigation after site changes, reproducing user-reported UI issues, or turning a 柠檬云操作手册 (.pages) into executable browser steps.
---

# Ningmengyun Voucher Playwright

## Prereqs (required)

- Use the Playwright wrapper script (it downloads `@playwright/cli` via `npx`).
- Prefer running from `output/playwright/<label>/` to keep artifacts contained.
- Expect fragile UI steps (captcha / popups). Use `--headed` and be ready to do a quick manual action when required.

## Quick start (fast, repeatable)


1) Set credentials as env vars (do not hardcode them into files):

```bash
export NMY_PHONE="YOUR_PHONE"
export NMY_PASSWORD="YOUR_PASSWORD"
```

2) Run the end-to-end flow (stores all artifacts under `output/playwright/<label>/.playwright-cli/`):

```bash
bash skills/local/ningmengyun-voucher-playwright/scripts/run_voucher_flow.sh ningmengyun
```

If login stalls due to captcha/verification, solve it in the headed browser window. The script keeps the browser session open and times out with the session label so you can continue from the same page.

## Standard workflow (manual driving)

Use this when you want maximum control or the site UI changed.

1) Open the entry page:

```bash
export CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
export PWCLI="$CODEX_HOME/skills/playwright/scripts/playwright_cli.sh"
mkdir -p output/playwright/ningmengyun && cd output/playwright/ningmengyun
"$PWCLI" --session ningmengyun open "https://www.ningmengyun.com/#/jz/" --headed
"$PWCLI" --session ningmengyun snapshot
```

2) Open login dialog and switch to password login:

```bash
"$PWCLI" --session ningmengyun eval "() => { const el = document.querySelector('#loginNav'); if (!el) return 'not found'; el.click(); return 'clicked'; }"
"$PWCLI" --session ningmengyun eval "() => { const nodes = Array.from(document.querySelectorAll('a,span,div,button')); const t = nodes.find(n => (n.textContent||'').trim() === '密码登录'); if (!t) return 'not found'; t.click(); return 'clicked'; }"
"$PWCLI" --session ningmengyun snapshot
```

3) Fill and submit:

```bash
"$PWCLI" --session ningmengyun fill ePHONE "$NMY_PHONE"
"$PWCLI" --session ningmengyun fill ePASS  "$NMY_PASSWORD"
"$PWCLI" --session ningmengyun click eLOGIN
"$PWCLI" --session ningmengyun screenshot
```

In practice, use the latest snapshot to resolve the refs for `请输入手机号`, `请输入密码`, and the `登录` button. If login succeeded, the URL changes to a `j*.ningmengyun.com/Default/...` page.

4) Dismiss common post-login promo popup:

```bash
"$PWCLI" --session ningmengyun eval "() => { const el = document.querySelector('img.close-btn, .close-btn'); if (!el) return 'not found'; el.click(); return 'clicked'; }"
```

5) Navigate to 凭证→查看凭证 and capture evidence:

```bash
"$PWCLI" --session ningmengyun eval "() => { const nodes = Array.from(document.querySelectorAll('a,div,span,button')); const t = nodes.find(n => (n.textContent||'').trim() === '查看凭证'); if (!t) return 'not found'; t.click(); return 'clicked'; }"
"$PWCLI" --session ningmengyun screenshot
```

On the current site, clicking the home-page shortcut `查看凭证` is more stable than expanding the left nav first.

## Handling site updates (important)

- **Never assume `e123` refs stay stable.** Always `snapshot` right before using a ref.
- If a click/fill fails due to ref drift: `snapshot` again, then choose a ref by visible text/placeholder.
- Prefer `fill`/`click` with fresh refs for inputs and buttons. When refs are hard to target, use the DOM fallbacks in `references/selectors.md`.
- If a **captcha/拼图验证** appears (“拖动下方拼图完成验证”), do not attempt to bypass it. Solve it manually in headed mode, then continue.
- If the login dialog defaults to QR: switch to 密码登录, or use QR if the account requires it.
- Avoid relying on multi-line `run-code` blocks here. The current Playwright CLI build is compatible with `eval`, `fill`, `click`, and Bash-side polling, and that path has been verified against the live site.

## Reference

- UI selectors and URL checkpoints: `references/selectors.md`
- End-to-end script (env-based, avoids echoing secrets): `scripts/run_voucher_flow.sh`
- Basic (stdlib-only) validation: `python3 scripts/validate_skill.py`
