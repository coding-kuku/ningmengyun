# UI selectors and checkpoints (柠檬云财税)

Use this file when the site UI changes and the standard flow breaks.
Prefer Playwright CLI `snapshot` + ref clicks first; fall back to these selectors when refs are not reliable.

## Entry URL

- Entry: `https://www.ningmengyun.com/#/jz/`

## Login dialog

- Top-nav login trigger: `#loginNav` (often a “登录”入口)
- Switch to password login (text-based):
  - Look for exact text: `密码登录`
  - Fallback DOM search: find the first `a/span/div/button` whose trimmed `textContent` equals `密码登录`
- Phone input:
  - Placeholder: `请输入手机号`
  - Suggested selector: `input[placeholder*="手机号"]`
- Password input:
  - Placeholder: `请输入密码`
  - Suggested selector: `input[placeholder*="密码"]`
- Submit button:
  - Visible button text: `登录`

## Captcha / verification

- Slider/puzzle prompt: `拖动下方拼图完成验证`
  - If present, treat as a manual step (headed browser).

## Post-login

- Successful login URL typically matches:
  - `https://j*.ningmengyun.com/Default/Default?...`
- Common promo modal close control:
  - `.close-btn` (sometimes `img.close-btn`)
