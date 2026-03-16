---
name: ningmengyun-voucher-entry
description: Enter 柠檬云凭证 from bank-detail or voucher workbooks after the accountset, auxiliary-accounting data, and subject configuration are ready. Use when the task is to record real vouchers, verify that `应收账款` and `应付账款` open the expected customer or supplier auxiliary selectors, handle save-time blockers, and avoid late-stage rework during monthly voucher entry.
---

# Ningmengyun Voucher Entry

Use this skill after the correct 柠檬云账套 is active. Pair it with the `playwright` skill. Use `ningmengyun-assisting-accounting` and `ningmengyun-subject-manager` first when customers, suppliers, or subject setup may still be incomplete.

## Workflow

1. Confirm the active accountset and period.
2. Read the source workbook and group the target voucher lines by voucher number.
3. Run a voucher-readiness check before bulk entry:
   - receipt vouchers using `应收账款` must open `客户` auxiliary selection
   - payment vouchers using `应付账款` must open `供应商` auxiliary selection
   - the needed customer or supplier names must already exist
4. Prove the path on one representative receipt voucher and one representative payment voucher before entering the full month.
5. Enter vouchers in source order.
6. After each saved voucher, confirm save success before starting the next one.

## Voucher-Readiness Check

Do not start monthly voucher entry only because the auxiliary-accounting list looks correct.

Observed failure mode in this workspace:

- customer and supplier master data existed
- but `1122 应收账款` and `2202 应付账款` were not wired to the matching auxiliary categories
- the problem appeared only during voucher entry, causing rework in the middle of the month

Required pre-entry checks:

- `1122 应收账款` uses `辅助核算 -> 客户`
- `2202 应付账款` uses `辅助核算 -> 供应商`
- one receipt voucher line can select the expected customer
- one payment voucher line can select the expected supplier

If any check fails, stop entry and fix configuration first.

## Entry Pattern

For each voucher:

1. Set the voucher date.
2. Fill the first-line summary.
3. Select the first-line subject.
4. Enter the first-line amount on the correct side.
5. Move to the next line and repeat.
6. When `应收账款` or `应付账款` is selected, complete the auxiliary selector before continuing.
7. Confirm the debit and credit totals match.
8. Save and wait for explicit success feedback.

## Practical Rules

- Prefer a real interactive path over raw DOM value injection when the page relies on focus-driven behavior.
- `snapshot` before using new refs; refs drift often on this page.
- Use `Tab` intentionally. This page often commits the current cell only after moving focus.
- After selecting a subject, inspect whether the page opened an auxiliary selector, a balance prompt, or an amount cell; do not assume the next field.
- Do not trust a filled textbox alone. Verify the subject text rendered into the voucher line and the amount landed on the intended side.
- Treat `beforeunload` dialogs as expected when leaving an edited settings page. Accept or save explicitly before navigating away.
- Session expiry can happen during long entry runs. If the page shows `您的登录状态已过期，请您重新登录。`, re-login and resume.

## Validation After Each Voucher

- the line text renders the expected summary
- the subject text renders the expected account and auxiliary item
- the amount digits appear on the correct debit or credit side
- the totals show a balanced voucher
- the page shows explicit save success, such as `亲，保存成功啦！`

## Recommended Start For A New Month

Use these two test vouchers first:

- one receipt voucher with `应收账款 + 客户`
- one payment voucher with `应付账款 + 供应商`

Only continue with the rest of the month after both paths succeed end-to-end.
