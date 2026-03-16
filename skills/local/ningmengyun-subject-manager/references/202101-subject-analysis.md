# 202101 Subject Analysis

Source workbook:

- `/Users/czj/Desktop/会计/2021银行明细.xls`
- sheet: `202101`

Related software guide facts:

- 柠檬云 supports manual add and batch import in `设置 -> 科目`
- 明细科目 should normally be added under the correct parent subject
- when `应收账款` and `应付账款` already use 辅助核算, customer and supplier names should not be rebuilt as name-based明细科目

## Transaction Classes Seen In 202101

### 1. Bank Charges

Rows:

- row 2: `收费` / `商务卡-单位结算卡年费`
- row 9: `收费` / `对公自助服务-自助设备使用费`

Recommended subject:

- use existing `财务费用`
- if a reusable明细 is missing, add `财务费用-手续费`

Why:

- these are bank service charges
- they do not justify counterparty-based明细科目

### 2. Social-Security Deduction

Rows:

- row 3: `自定义` / `ETS社保扣款`

Default recommendation:

- if there is no separate payroll accrual workflow, use `管理费用-社保费`

Disputed alternative:

- if the账套 already books payroll accrual and clearing, use `应付职工薪酬-社会保险费`

Why disputed:

- the correct subject depends on whether the payroll liability was accrued before bank payment

### 3. Sales Receipts

Rows:

- row 4: receipt from `蓬江区世祥商行`, remark `采购室内用具`
- row 5: receipt from `蓬江区世祥商行`, remark `采购服装`

Do not add:

- `应收账款-蓬江区世祥商行`

Reason:

- this should be handled by customer辅助核算, not by a new name-based明细科目

Possible category subjects if the账套 wants product-level revenue tracking:

- `主营业务收入-服装`
- `主营业务收入-室内用品`

Matching inventory/cost subjects if later needed:

- `库存商品-服装`
- `库存商品-室内用品`
- `主营业务成本-服装`
- `主营业务成本-室内用品`

### 4. Supplier Goods Payments

Rows include payments to:

- `上海衫城贸易有限公司`
- `义乌市超宏烫画有限公司`
- `广东莱纯服装有限公司`
- `义乌市郎嘉商贸有限公司`
- `义乌市弗雷娅服装有限公司`
- `奥艺(上海)贸易有限公司`
- `合肥晔彤商贸有限公司`
- `深圳市唯诺讯科技有限公司`
- `扬州非可玩具有限公司`
- `厦门视觉美电子商务集团有限公司`
- `上海童励科技有限公司`
- `深圳皇亚玩具有限公司`
- `义乌墨言文化用品有限公司`
- `扬州萌豆豆玩具有限公司`
- `深圳市奇佳工艺品有限公司`

Do not add:

- supplier-name明细科目 under `应付账款`

Reason:

- supplier identities should stay in supplier辅助核算

Possible category-based明细科目 if the账套 needs product tracking:

- `库存商品-服装`
- `库存商品-玩具`
- `库存商品-文化用品`
- `库存商品-工艺品`

Use these only when the user wants that level of分类. Do not auto-add all of them just because counterparties differ.

### 5. Online Consumption / Supplies / Decoration-like Purchases

Rows:

- row 12: `网上选购用品-特约商户-`
- row 36: `网上选购装修用品-上海羽维电子商务有限公司-`
- row 37 to row 47: multiple `网上选购用品-...`

Default recommendation:

- ordinary operating supplies: use existing `管理费用`
- if a reusable明细 is missing, add `管理费用-办公费` or `管理费用-办公用品`

Disputed item:

- `网上选购装修用品-上海羽维电子商务有限公司-`

Disputed reason:

- could be `管理费用-装修费`
- could be `长期待摊费用-装修费`
- needs capitalization-policy confirmation

### 6. Personal-Name Counterparties With Remark `货款`

Examples:

- `马丽丽`
- `马进喜`
- `曾丽纯`
- `陈述`
- `程明`
- `周志国`
- `陈启梅`
- `郭海洋`
- `李家林`
- `梁飞红`
- `卢晓春`
- `刘巨乐`

Do not automatically add:

- personal-name supplier明细科目
- personal-name expense明细科目

Reason:

- the names alone do not prove whether they are informal suppliers, reimbursements, or other settlements
- they need business confirmation before any subject expansion

## Initial Conclusion For This Workspace

### Usually worth checking in 科目管理 first

- `财务费用-手续费`
- `管理费用-社保费`
- `管理费用-办公费` or `管理费用-办公用品`
- `主营业务收入-服装`
- `主营业务收入-室内用品`
- `库存商品-服装`
- `库存商品-室内用品`

### Do not auto-add without confirmation

- any customer-name or supplier-name明细科目 under `应收账款` or `应付账款`
- `长期待摊费用-装修费`
- personal-name related明细科目
- product-category明细科目 beyond what the user explicitly wants to track

## Observed System Results

Results verified directly in 柠檬云 during this workspace session:

### Already Existing Subjects

- `5603002 手续费`
- `5602014 社保费`
- `5602004 办公费`

These should not be added again even if they are not immediately visible in a partial list view.

### Manually Added Successfully

- `5001001 服装`
- `5001002 室内用品`
- `1405001 服装`
- `1405002 室内用品`

These were added successfully by using the parent-subject `新增` action directly in 科目管理.

### Import Failure Modes Observed

The following import attempts all failed with the same system message:

- rebuilt subject template as `.xlsx`
- rebuilt official template as `.xls`
- export-then-append chart-of-accounts file as `.xls`

Observed error text:

- `请选择正确文件，重试`

Practical conclusion:

- do not treat 科目导入 as a reliable default path
- prefer manual add for subject creation in this environment
