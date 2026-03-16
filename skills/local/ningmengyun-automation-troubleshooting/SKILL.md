---
name: ningmengyun-automation-troubleshooting
description: Diagnose common technical automation issues when using Playwright with 柠檬云, including login-state confusion, stale refs, popup interception, false accountset switches, and navigation problems after login. Use when the browser flow behaves inconsistently or page state seems contradictory.
---

# Ningmengyun Automation Troubleshooting

Use this skill as a technical guide for 柠檬云 browser automation problems. Pair it with the `playwright` skill.

## Core Principle

Trust live page state over helper-script completion.

When script output and page state disagree, prefer:

- current URL
- visible header/accountset text
- current dialog content
- fresh snapshot after the last meaningful UI change

Also trust rendered business state over raw input values.

In this environment, a textbox may contain a value while the page has not yet committed that value into the real voucher or settings state.

Prefer checking:

- rendered row text
- rendered subject text
- rendered debit or credit digits
- explicit success prompt
- post-save page state

## Login Issues

If login appears to fail:

1. Check whether the browser is already on a `/Default/Default?appasid=...` page.
2. Check whether the page title and main content are already from the logged-in app.
3. If yes, treat the login as successful even if the helper script ended with screenshot or snapshot timeout.

Common pattern:

- login helpers may fail in trailing screenshot/snapshot steps
- the page may already be logged in
- do not restart the whole flow until you verify current page state

Preferred recovery order:

1. inspect current URL
2. inspect visible app content
3. snapshot
4. continue from the current page if the app is already loaded
5. restart login only when the page is clearly still unauthenticated

## Navigation After Login

After a successful login:

- prefer clicking site menus or using page-internal routing
- do not immediately `open` a deep link if it can reset page state or mix old and new page contexts

If navigation behaves oddly:

- capture a fresh snapshot
- confirm the current page URL
- use visible menu links such as `设置 -> 辅助核算` instead of reopening the site from scratch

Observed good pattern:

- login to home page
- then click `设置`
- then click the target settings link such as `辅助核算`

Observed bad pattern:

- login to home page
- immediately `open` a deep settings URL
- end up on expired, blank, or contradictory page state

Additional rule:

- prefer in-page navigation or `location.href` changes inside the current logged-in page over Playwright `open` when the existing session is already active
- `open` can create a fresh page context and silently drop the state you intended to keep

## Blank Page Or `about:blank`

If the browser suddenly lands on a blank page, do not assume the site itself is down.

In this environment, the common causes are:

- `open` created or switched to a fresh page context instead of continuing in the already logged-in app page
- a stale session mixed an old app tab with a new blank tab
- a previous action triggered navigation, but the next command ran against the wrong active tab before the app finished settling

Practical meaning:

- the blank page is usually a session-navigation problem, not a normal business-page state inside 柠檬云
- this often appears after mixing helper scripts, manual `open`, and existing live tabs in the same session

Preferred response:

1. inspect the current URL first
2. if it is `about:blank`, list or inspect tabs before doing any more clicks
3. continue on the tab that still holds the real app URL
4. if tabs or state are mixed beyond recovery, start a fresh session instead of trying to repair the blank one

## Beforeunload And Leave-Page Dialogs

Common trigger:

- leaving a settings or voucher page that still thinks there are unsaved edits

Observed pattern in this workspace:

- navigation away from `科目` or `新增凭证` opened a `beforeunload` dialog
- ordinary key presses did not handle it
- the correct response was to explicitly accept or dismiss the dialog

Practical rules:

- if a page shows modal state `beforeunload`, do not keep issuing normal click or press commands
- handle the dialog first with dialog accept or dismiss
- after the dialog resolves, verify whether the target navigation actually happened

## Focus-Driven Form Behavior

柠檬云凭证页 is heavily focus-driven.

Observed effects:

- some values appear in inputs but are not committed until focus moves away
- `Tab` can be required to move from summary to subject, from subject to amount, or to commit amount digits
- the next field after a subject selection is context-dependent:
  - amount cell
  - auxiliary selector
  - balance hint area

Practical rules:

- treat focus changes as part of the workflow, not as incidental UI behavior
- after every important field entry, verify what field is now active
- do not assume the next `Tab` lands in the same type of cell across different subjects

## Rendered State Versus Raw Input State

Do not treat `fill` success as proof that the business entry is correct.

Observed failure mode:

- Playwright filled an input successfully
- but the meaningful rendered state still had not updated or had updated on the wrong logical line

Use these stronger checks:

- subject name is rendered in the voucher line, not only present in the search textbox
- amount digits appear on the intended debit or credit side
- auxiliary item is rendered together with the subject when applicable
- totals reflect the intended voucher, not an earlier partial state

## Broad Text Match Risks

Broad text matching can hit the wrong node on 柠檬云.

Observed failure modes:

- clicking text `保存` may hit the wrong save control when multiple save-related nodes are present
- clicking text `辅助核算` can hit the left menu instead of the checkbox or category control inside a form
- clicking text `科目` can hit a menu group or tab different from the intended target

Practical rules:

- prefer scoped selectors inside the relevant row, dialog, or form section
- when using text matching, confirm the surrounding container before clicking
- if a term appears both in navigation and in the current form, treat broad text click as unsafe

## Session Expiry During Long Runs

Long voucher-entry or settings sessions can expire mid-run.

Observed signal:

- dialog text `您的登录状态已过期，请您重新登录。`

Practical rules:

- treat this as session expiry, not as a normal business-page prompt
- stop current form actions immediately
- re-login first
- after re-login, restore the accountset and page, then re-verify the exact step you were on
- do not assume unsaved form state survived the expiry

## Accountset Switching Issues

If the header changes but behavior still looks wrong:

- verify `appasid` changed
- verify the header accountset name changed
- if only the header changed, treat it as a false switch and retry

Prefer clicking the exact dropdown option node:

- `li`
- `.el-select-dropdown__option-item`
- `.el-select-dropdown__item`

Do not click broad wrapper nodes whose text contains the whole page.

If accountset switching keeps looking inconsistent:

- compare current `appasid`
- compare header text
- refresh only after deciding whether the current switch is real or false

## Popup And Overlay Issues

Common blockers:

- advertisement overlay
- save-success prompts
- confirm-delete dialogs
- import dialogs

Rules:

- close old prompts before the next action
- do not reuse stale refs after a dialog opens or closes
- snapshot again after each major modal change

Useful selectors seen in this environment:

- popup close: `img.close-btn`, `.close-btn`
- generic dialog close: `.el-message-box__close`, `.el-dialog__headerbtn`, `[class*=close]`

When a prompt closes or appears:

- assume old refs are stale
- re-snapshot before the next click

Also include:

- save-success tips such as `亲，保存成功啦！` should be treated as a positive state checkpoint
- once a success prompt appears, prefer reading it before starting the next operation

## File Upload Issues

For import dialogs:

- click `选取文件` first
- only then use Playwright `upload`
- if upload says related modal state is missing, reopen the file chooser and upload immediately
- if upload says file access denied, move the file under the current Playwright session directory first

Verified constraints:

- upload dialog accepts `.xls,.xlsx`
- Playwright upload may only allow files under the active session working directory

Recommended upload sequence:

1. open import dialog
2. click `选取文件`
3. upload immediately
4. click `上传`
5. snapshot and read success or failure prompt

## Stale Session Or Mixed Page Issues

Warning signs:

- `about:blank`
- repeated `您的登录状态已过期，请您重新登录。`
- browser opens but page state contradicts the last successful action
- old prompts from a previous action remain visible

Response:

1. Inspect current page state.
2. Decide whether the page is still usable.
3. If usable, continue from the existing page.
4. If not usable, start a fresh session and avoid mixing it with old one.

Do not assume every failure requires a new session, but use a fresh session when the current one is clearly polluted.

Signs a session is clearly polluted:

- repeated expired-login dialogs after actions that should stay inside the app
- `about:blank` mixed with old refs
- the same session alternates between logged-in and expired pages after `open`

Another strong warning sign:

- a command result says it acted on a field or button, but the live rendered page does not reflect that business change

In that case:

- inspect whether the action hit the wrong DOM node
- inspect whether focus remained in a transient editor instead of committing
- avoid compounding the problem with more blind input

## Snapshot Discipline

Always snapshot again after:

- login transitions
- opening or closing a dialog
- switching accountsets
- navigating between settings pages
- confirming a delete
- uploading a file

This is required because refs drift often on 柠檬云.
