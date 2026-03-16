---
name: ningmengyun-accountset-manager
description: Switch to an existing 柠檬云账套 or create a new one after collecting required fields. Use when the user wants to select a ledger/accountset by keyword, verify whether a matching accountset already exists, or create a missing accountset in 柠檬云财税 through the live browser session.
---

# Ningmengyun Accountset Manager

Use this skill after a real 柠檬云 browser session is already logged in. Pair it with the `playwright` skill. If login is not ready, use the login skill first.

## Script First

Prefer the bundled scripts. Fall back to manual Playwright steps only when the page changed enough that the scripts cannot complete.

Primary entrypoint:

```bash
bash skills/local/ningmengyun-accountset-manager/scripts/ensure_accountset.sh "奇点" ningmengyun
```

Lower-level entrypoints:

```bash
bash skills/local/ningmengyun-accountset-manager/scripts/switch_accountset.sh "奇点" ningmengyun

export NMY_ACCOUNTSET_NAME="幻式（江门新会）服装有限公司"
export NMY_START_YEAR="2021年"
export NMY_START_MONTH="1月"
export NMY_ACCOUNTING_STANDARD="小企业会计准则"
export NMY_VAT_TYPE="小规模纳税人"
bash skills/local/ningmengyun-accountset-manager/scripts/create_accountset.sh ningmengyun
```

## Workflow

1. Ask the user which action they want:
   - switch to an existing accountset
   - create a new accountset
2. If the user gives only a company keyword or accountset keyword, treat it as a switch-first request.
3. Check existing accountsets before creating anything.
4. Create a new accountset only when:
   - no existing accountset matches the user's keyword, and
   - the user confirms creation or explicitly asks to create one
5. Prefer `scripts/ensure_accountset.sh` when the user wants the end result directly.

## Switch Existing Accountset

1. Open the accountset switcher in the top-left area near the current date.
2. If normal click fails, use DOM interaction on the Element Plus selector:
   - target `.accountset-info .el-select-v2__wrapper`, `.accountset-info .el-select-v2`, or nearby select container
   - `mousedown` plus `click` is more reliable than plain click
3. Read the dropdown options and fuzzy-match against the user keyword.
4. If there is exactly one strong match, click it.
5. If there are multiple plausible matches, stop and ask the user which one to use.
6. Click the exact dropdown option node, not a larger container:
   - prefer `li`, `.el-select-dropdown__option-item`, or `.el-select-dropdown__item`
   - avoid clicking wrapper nodes whose text contains the whole page content
7. Verify success in this order:
   - page URL `appasid` changes to the target accountset context
   - top-left accountset name matches the target
   - the page title or content stabilizes after the switch
8. If only the top-left accountset name changes but `appasid` does not change, treat it as an incomplete switch and retry. Do not report success yet.
9. If a page refresh restores the previous accountset, treat the earlier switch as failed and repeat the selection using the exact option node.

## Create New Accountset

Ask for every required field before opening submission:

- unit name
- start year
- start month
- accounting standard
- VAT type

Use these Chinese labels when talking to the user:

- `单位名称`
- `启用年份`
- `启用月份`
- `会计准则`
- `增值税种类`

Do not assume missing values unless the user already provided them in the current task.

For script-driven creation, accept these env vars or prompt interactively:

- `NMY_ACCOUNTSET_NAME`
- `NMY_START_YEAR`
- `NMY_START_MONTH`
- `NMY_ACCOUNTING_STANDARD`
- `NMY_VAT_TYPE`

## Creation Steps

1. Open the accountset switcher.
2. Click `+点击新增账套`.
3. On the `账套` page, click `新建账套`.
4. Fill `单位名称`.
5. Set `启用年月`.
6. Set `会计准则`.
7. Set `增值税种类`.
8. Click `创建账套`.
9. Verify success by both:
   - page redirects to a new home page
   - top-left accountset name and period match the requested values

## Required Guardrails

- Use a headed real browser session. Do not run this flow in a sandboxed or network-disabled environment.
- Always snapshot before using `e123`-style refs.
- Re-snapshot after opening dropdowns, dialogs, or after navigation.
- Close blocking overlays before interacting with the top-left switcher. In this site, `.advertisement-container` and `img.close-btn` / `.close-btn` can intercept clicks.
- After typing `单位名称`, autocomplete suggestions may appear and block later clicks. If that happens, continue by selecting dropdown options through DOM evaluation or dismiss the suggestion layer first.
- The accountset selector and year/month controls are Element Plus widgets. If direct ref-based click is unstable, locate visible text or option elements in the DOM and click the exact target node.
- For accountset switching, do not trust header text alone. A false-positive state can occur where the header shows the target accountset but the URL still keeps the old `appasid`.
- If the switch appears partial, wait briefly and re-check live state before retrying. Use live `location.href` plus `.accountset-info` text as the source of truth.
- Do not create a duplicate accountset when an existing one already matches the user intent.
- If multiple existing accountsets partially match the keyword, ask the user instead of guessing.

## Observed Failure Modes

- Popup overlay intercepts clicks on the top-left switcher.
- Clicking a broad node containing `+点击新增账套` can hit the wrong container and not navigate.
- Clicking a broad node containing an accountset name can update the header text without actually changing the active `appasid`.
- Refresh can reveal whether the switch really persisted. If refresh returns to the old accountset, the prior switch attempt failed.
- The stable success pattern for switching is:
  - dropdown opened
  - exact option node clicked
  - URL changed to a different `appasid`
  - header text matched the target after navigation settled

## Known Effective Selectors And Signals

- Accountset switcher area: top-left `.accountset-info`
- Popup close target: `img.close-btn`, `.close-btn`
- Existing accountset option node: `li`, `.el-select-dropdown__option-item`, `.el-select-dropdown__item`
- New accountset entry text: `+点击新增账套`
- Accountset page button text: `新建账套`
- Creation submit text: `创建账套`
- Success signal: landed on `/Default/Default?appasid=...` with the requested accountset shown in the header

## Scripts

- `scripts/ensure_accountset.sh`
  - Input: `<keyword-or-name> [label]`
  - Behavior: open the switcher, match an existing accountset, switch if found, otherwise continue to creation after collecting required fields
- `scripts/switch_accountset.sh`
  - Input: `<keyword> [label]`
  - Behavior: match a unique existing accountset and switch only when `appasid` really changes
- `scripts/create_accountset.sh`
  - Input: `[label]`
  - Behavior: create a new accountset, but switch instead if an exact existing name already exists
