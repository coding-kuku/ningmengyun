---
name: ningmengyun-subject-manager
description: Analyze bank-detail or voucher workbooks and decide whether 柠檬云 needs new 一级科目 or 明细科目 before voucher entry. Use when the task is to classify流水 into会计科目, avoid unnecessary customer or supplier name-based明细科目, decide the correct parent subject for any new明细科目, and then add subjects in 柠檬云 using reusable accounting rules.
---

# Ningmengyun Subject Manager

Use this skill after the correct 柠檬云账套 is already active. Pair it with the `playwright` skill. Use `ningmengyun-assisting-accounting` first if customer or supplier names still need to be entered in 辅助核算.

Read `references/202101-subject-analysis.md` only when you want a concrete worked example. The reference is an example set, not the rule source.

## Workflow

1. Confirm the active accountset and the source workbook/sheet.
2. Group transactions by business nature, not by counterparty name alone.
3. Decide whether the transaction should use:
   - an existing default subject
   - an existing subject plus 辅助核算
   - a new 明细科目 under an existing parent
   - a new 一级科目 only if the default chart truly lacks the category
4. Build a candidate-subject list first.
5. Classify each candidate as:
   - direct add
   - verify existing first
   - require policy confirmation
6. Check the current 科目管理 list before adding anything.
7. Add only the missing and justified subjects.
8. Verify the subject appears under the correct parent and remains enabled.

## Core Rule

Do not create customer or supplier names as 明细科目 under `应收账款` or `应付账款` when the账套 already uses 辅助核算 for those two subjects.

In this workflow:

- customer names belong in `辅助核算 -> 客户`
- supplier names belong in `辅助核算 -> 供应商`
- `应收账款` and `应付账款` should point to auxiliary-accounting categories rather than name-based明细科目

## When A New Subject Is Not Needed

Do not add a new subject when any of the following is true:

- the default chart already has a suitable subject
- the distinction should be handled by 辅助核算 rather than by a new明细科目
- the distinction is only a single counterparty name
- the transaction is disputed and still needs business confirmation

Examples:

- supplier payments named by company or person do not automatically justify new supplier-name明细科目
- customer receipts do not automatically justify customer-name明细科目
- bank fees usually use an expense明细科目, not a counterparty-based subject
- a single remark or single counterparty does not automatically justify a new明细科目

## When A New 明细科目 Is Usually Needed

Prefer adding a new 明细科目 under an existing parent when:

- the parent subject is correct but too broad for later voucher entry or reporting
- the same business type recurs and should be tracked separately
- the business distinction is by item type or expense type rather than by counterparty name

Typical patterns:

- recurring bank charges: add under `财务费用`
- recurring social-security payments: add under `管理费用` or use `应付职工薪酬` if the账套 follows accrual payroll clearing
- recurring merchandise categories: add under `库存商品`, `主营业务收入`, or `主营业务成本` when product-level tracking is needed
- recurring operating-supplies purchases: add under `管理费用`

## Existing Subject Verification

Do not rely on memory or on a partial visible list when deciding that a subject is missing.

Before adding any subject:

- check whether the parent subject already exists
- check whether the detail subject already exists under the same parent
- use current-page search, current tab, and visible rows together
- treat a system message such as `科目名称在同级下已存在` as final proof that the subject already exists

Minimum verification order:

1. identify the intended parent subject
2. switch to the correct account-class tab
3. inspect existing sibling detail subjects
4. add only if the target detail subject is still missing

## Addition Priority

Classify candidate subjects into three levels before operating in 柠檬云.

### Level 1: Direct Add

Direct add is appropriate when:

- the business meaning is stable
- the remark maps directly to a reusable business category
- no payroll, capitalization, or settlement policy question is involved

Typical examples:

- revenue or inventory categories such as product type
- recurring expense categories such as clearly defined fee buckets

### Level 2: Verify Existing First

Use this level for common expense-detail subjects that often already exist in the default chart.

Typical examples:

- `财务费用-手续费`
- `管理费用-社保费`
- `管理费用-办公费`

### Level 3: Require Policy Confirmation

Do not auto-add these until the user confirms the bookkeeping policy.

Typical examples:

- `管理费用-装修费`
- `长期待摊费用-装修费`
- `应付职工薪酬-社会保险费`
- personal-name related detail subjects

## Disputed Subject Rules

Stop and review instead of adding a subject immediately when:

- the same流水 could belong to inventory, expense, or long-term asset categories
- a payment is made to a personal name but the remark only says `货款`
- the business text suggests refund, clearing, or settlement rather than a normal expense or sale
- the bookkeeping policy depends on whether accrual entries already exist
- the same transaction could reasonably belong to multiple parents

Review these fields together:

- `借方发生额（支取）`
- `贷方发生额（收入）`
- `摘要`
- `备注`
- `对方户名`
- repeated occurrences across the workbook

## Parent-Subject Decision Rules

Use these default choices unless the workbook or the user indicates a different accounting policy:

- bank service fees:
  - parent subject: `财务费用`
  - suggested明细: `手续费`
- social-security bank deductions without a clearly maintained payroll-clearing flow:
  - parent subject: `管理费用`
  - suggested明细: `社保费`
- social-security deductions when payroll accrual and clearing are already used:
  - parent subject: `应付职工薪酬`
  - suggested明细: `社会保险费`
- recurring online purchases of office or daily operating supplies:
  - parent subject: `管理费用`
  - suggested明细: `办公费` or `办公用品`
- recurring装修类 small purchases with no capitalization decision:
  - disputed, confirm whether to use `管理费用-装修费` or `长期待摊费用-装修费`
- recurring merchandise purchase and sale categories:
  - parent subject: `库存商品`, `主营业务收入`, and if needed `主营业务成本`
  - suggested明细: category-based names such as `服装`, `室内用品`

General parent-selection rule:

- if the distinction is by business counterpart, prefer 辅助核算
- if the distinction is by product or service category, prefer 明细科目
- if the distinction is by expense nature, prefer 明细科目 under the corresponding expense subject
- if the distinction changes financial policy recognition timing, stop and confirm before adding

## Subject Setup Rules

When manually adding a 明细科目 in `设置 -> 科目`:

- prefer adding it under the existing parent subject instead of inventing a new一级科目
- keep the subject enabled
- inherit category and balance direction from the parent subject
- do not enable 辅助核算 on the new明细科目 if the parent already relies on customer/supplier辅助核算
- use concise business names, not transaction remarks copied verbatim

Required checks before save:

- subject name is stable and reusable
- parent subject is correct
- the subject does not already exist
- the name is not actually a customer or supplier auxiliary item

Default operating preference:

- prefer manual add over batch import for 科目管理
- use import only as an exception path after manual add becomes impractical and the import file format has already been proven valid in the current environment

## Import Strategy

Do not assume that 科目导入 behaves like 辅助核算导入.

Observed in practice:

- 辅助核算导入 is practical and repeatable
- 科目导入 is much stricter
- official-template reconstruction may still fail
- export-then-append-and-reimport may still fail

Default rule:

- use manual add as the primary path for 科目
- try batch import only when the file format has been verified in the current system behavior
- stop after repeated identical validation failures instead of generating many file variants

## Practical Checklist

Before adding a subject, confirm all of the following:

- this is not better handled by customer or supplier辅助核算
- the parent subject is correct
- the detail subject is not already present
- the business distinction is reusable, not one-off
- the item is not blocked by an unresolved accounting-policy question

If any item fails, stop and clarify before adding.

## Verification

After adding subjects:

- confirm the new subject is under the expected parent
- confirm it is enabled
- confirm there is no duplicate subject with a near-identical name
- confirm customer/supplier names were not mistakenly created as明细科目 when辅助核算 should be used instead
- record any system validation message that changes the future rule set
