---
name: ningmengyun-assisting-accounting
description: Add or batch-import customer and supplier auxiliary-accounting entries in 柠檬云. Use when the task is to record 二级会计科目/辅助核算 from bank-detail or voucher workbooks, review disputed counterparties, avoid misclassification, and then create or import customer/supplier entries into the active 柠檬云账套.
---

# Ningmengyun Assisting Accounting

Use this skill after the correct 柠檬云账套 is already active. Pair it with the `playwright` skill. Use `ningmengyun-accountset-manager` first if the accountset still needs to be selected.

## Workflow

1. Confirm the target accountset.
2. Read the source workbook and build raw customer/supplier candidates.
3. Split the raw candidates into:
   - direct candidates
   - disputed candidates
4. Review disputed candidates before importing.
5. Check which entries already exist in 辅助核算.
6. Add only missing entries:
   - use batch import when the page template and file upload path are available
   - use manual add for one-off fixes or small corrections
7. Check voucher-readiness before reporting success:
   - if later vouchers will use `应收账款`, confirm the subject is configured as `辅助核算 -> 客户`
   - if later vouchers will use `应付账款`, confirm the subject is configured as `辅助核算 -> 供应商`
   - verify at least one representative receipt voucher line and one representative payment voucher line can actually open the expected auxiliary selector
8. Verify the final lists and counts in 柠檬云.

## Workbook Heuristics

For bank-detail workbooks such as `2021银行明细.xls`:

- use `对方户名` as the raw counterparty field
- use debit/credit direction only as the first-pass hint
- preserve monthly context so disputed names can be traced back to sheet and row
- check the same name across the full workbook before final classification

Practical first-pass hints:

- mainly credit-side business receipts: candidate customer
- mainly debit-side business payments: candidate supplier

Do not stop at this first pass.

## Direct Candidate Rules

A direct candidate can be imported automatically only when all of the following are true:

- the counterparty clearly looks like a business entity
- the business identity is stable across the workbook
- the direction is consistent with the intended classification
- there is no sign that the entry is refund, reversal, clearing, or platform settlement

## Disputed Candidate Rules

Treat an entry as disputed instead of importing it directly when any of the following is true:

- it appears on both debit and credit sides across the workbook
- it has only tiny or isolated transactions
- it looks like a personal name rather than a business counterparty
- it looks like a tax clearing account, settlement account, or platform reserve account
- its main business identity is unclear even though the name looks like a company

Default exclusion examples:

- personal names
- `待报解预算收入...`
- names containing `客户备付金`

Common disputed examples seen in this environment:

- a mainly supplier company that also has a single small credit-side refund
- a company name with only one tiny incoming or outgoing amount
- a company that appears once in a settlement-like or rebate-like row

## Disputed Candidate Validation

For each disputed candidate, review more than the name. Check:

- transaction amount size
- frequency across months
- whether it is mainly incoming or mainly outgoing across the workbook
- other rows for the same counterparty
- nearby business text, summary, or remark-like fields when available
- whether the pattern looks like refund, reversal, fee rebate, clearing, or platform settlement instead of normal receivable/payable business

Then decide:

- mainly incoming business counterparty: customer
- mainly outgoing business counterparty: supplier
- both directions but one identity is dominant: keep only the dominant identity
- still unclear: stop automatic import and ask the user

Example outcomes from this workspace:

- `上海衫城贸易有限公司`
  - disputed because it appeared on both debit and credit sides
  - final decision: keep as supplier only
- `深圳市腾讯计算机系统有限公司`
  - disputed because only tiny dual-direction amounts appeared
  - final decision: do not import as customer by default

## Import Rule

Do not classify customer or supplier entries by `借方/贷方 + 对方户名` alone.

Use direction only as the first-pass hint. Apply the disputed-candidate review before final classification.

Do not create both customer and supplier entries for the same name unless the business identity is explicitly confirmed.

Do not treat a single small refund or reversal as enough evidence to create a new customer.

## Batch Import

Prefer batch import when there are many missing entries.

On the 柠檬云 page:

- open `设置 -> 辅助核算`
- use the `客户` or `供应商` tab
- click `导入`
- prefer the locally stored official templates first:
  - `templates/客户导入模板.xls`
  - `templates/供应商导入模板.xls`
- only click `下载模板` again when the local templates are missing or the site template appears to have changed
- build an `.xls` or `.xlsx` file matching the official template
- upload the file through the page dialog
- confirm the success count

Template facts verified in this environment:

- customer template required columns:
  - `*客户编码（长度不超过18位）`
  - `*客户名称`
  - `客户类别`
  - `经营地址`
  - `联系人`
  - `手机`
  - `税号`
  - `备注`
- supplier template required columns:
  - `*供应商编码（长度不超过18位）`
  - `*供应商名称`
  - `供应商类别`
  - `经营地址`
  - `联系人`
  - `手机`
  - `税号`
  - `备注`
- upload accepts `.xls,.xlsx`

Recommended import order:

1. load the local official template from this skill
2. if needed, re-download the live site template and compare it with the local one
3. build a clean import file with only direct candidates
4. remove entries already existing in 柠檬云
5. import suppliers and customers separately
6. review the success count
7. spot-check several names in the resulting list

## Manual Add

Use manual add when:

- only one or two entries need correction
- a disputed candidate is confirmed after review
- a mistaken imported entry must be removed

Manual pattern:

- open `设置 -> 辅助核算`
- go to `客户` or `供应商`
- click `新增`
- keep the default enabled state unless the user says otherwise
- save and confirm the row appears in the list

Manual correction pattern:

- use this for mistaken imported entries
- remove the wrong entry from the wrong category first
- verify the same name still exists in the correct category if it should be preserved there

## Verification

After import or manual edits:

- confirm the expected count in the list
- confirm the specific target names appear
- confirm mistaken names were not imported, or were removed if already imported
- if correcting mistakes, verify the name is removed from the wrong category and preserved in the correct category
- if the next task is voucher entry, do not stop at list verification; also verify live voucher usability

## Voucher-Readiness Guardrail

Adding customers or suppliers is not enough by itself.

Observed failure mode in this workspace:

- auxiliary-accounting master data was imported correctly
- but `应收账款` / `应付账款` were not configured to use that auxiliary accounting
- voucher entry then reached the real business step and had to stop for rework

Practical rule:

- treat `辅助核算` and `科目管理` as one chained workflow when the user's end goal is voucher entry
- before reporting the auxiliary step complete, check whether the downstream voucher subjects are wired to the correct auxiliary category
- prefer fixing the subject configuration immediately rather than discovering the gap later during voucher entry

Minimum handoff checks to the voucher-entry step:

- customer names needed by receipt vouchers exist in `客户`
- supplier names needed by payment vouchers exist in `供应商`
- `1122 应收账款` uses `辅助核算 -> 客户`
- `2202 应付账款` uses `辅助核算 -> 供应商`
- one live voucher test confirms the expected auxiliary selector appears

Minimum post-import checks:

- one count check
- one sample check near the start of the imported range
- one sample check near the end of the imported range
- one disputed-name check for names that were intentionally excluded or corrected
