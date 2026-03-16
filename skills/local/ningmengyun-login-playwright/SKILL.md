---
name: ningmengyun-login-playwright
description: Automate the 柠檬云财税 (ningmengyun.com) login flow with Playwright CLI: open the 云财务入口, switch from QR to 密码登录, collect credentials when missing, sign in, and confirm the session reached the logged-in home page while saving best-effort artifacts. Use when verifying login after site changes or reproducing user-reported login issues.
---

# Ningmengyun Login Playwright

## Prereqs (required)

- Use the Playwright wrapper script (it downloads `@playwright/cli` via `npx`).
- Prefer running from `output/playwright/<label>/` to keep artifacts contained.
- Run this skill only in a real environment. Do not run the login script inside a Codex sandbox.
- Expect fragile UI steps (captcha / popups). Use `--headed` and be ready to do a quick manual action when required.




## Quick start (fast, repeatable)

1) Set credentials as env vars, or let the script prompt for them interactively:

```bash
export NMY_PHONE="YOUR_PHONE"
export NMY_PASSWORD="YOUR_PASSWORD"
```

2) Run the login flow outside the sandbox (stores artifacts under `output/playwright/<label>/.playwright-cli/`):

```bash
bash skills/local/ningmengyun-login-playwright/scripts/run_login_flow.sh ningmengyun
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
```

In practice, use a fresh non-empty snapshot to resolve the refs for `请输入手机号`, `请输入密码`, and the `登录` button. Login succeeds when the URL changes to a `j*.ningmengyun.com/Default/...` page; screenshots and snapshots after submit are best-effort only.

4) Confirm login by checking the URL or title:

```bash
"$PWCLI" --session ningmengyun eval '() => ({ href: location.href, title: document.title })'
```

## Handling site updates (important)

- **Never assume `e123` refs stay stable.** Always `snapshot` right before using a ref.
- If a click/fill fails due to ref drift: `snapshot` again, then choose a ref by visible text/placeholder.
- Prefer `fill`/`click` with fresh refs for inputs and buttons. When refs are hard to target, use the DOM fallbacks in `references/selectors.md`.
- If a **captcha/拼图验证** appears (“拖动下方拼图完成验证”), do not attempt to bypass it. Solve it manually in headed mode, then continue.
- If the login dialog defaults to QR: switch to 密码登录, or use QR if the account requires it.
- If the QR panel shows an expired-code state such as `二维码过期` or `请点击刷新`, treat that as a normal login failure mode. Refresh the QR code or switch to `密码登录` before continuing.
- The script prompts for `NMY_PHONE` / `NMY_PASSWORD` when they are missing and a TTY is available. In non-interactive mode, export them first.
- The script rejects sandboxed runs by checking `CODEX_SANDBOX` and `CODEX_SANDBOX_NETWORK_DISABLED`.
- Fresh snapshot checks require the file to be newer than the current step and non-empty before refs are extracted.
- Avoid relying on multi-line `run-code` blocks here. The current Playwright CLI build is compatible with `eval`, `fill`, `click`, and Bash-side polling, and that path has been verified against the live site.

## Reference

- UI selectors and URL checkpoints: `references/selectors.md`
- Login script (env-based, avoids echoing secrets): `scripts/run_login_flow.sh`
- Basic (stdlib-only) validation: `python3 scripts/validate_skill.py`
