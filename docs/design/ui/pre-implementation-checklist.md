# UI 实现前自查清单

> 目的：确保每个前端组件在编码前对齐设计系统令牌与契约边界，编码后通过门禁与真实桌面窗口验证。
>
> 规则来源：`AGENTS.md` § 前端约束、[`48-design-system-and-tokens.md`](48-design-system-and-tokens.md)、[`../../coding-standards/07-frontend.md`](../../coding-standards/07-frontend.md)

---

## 事前检查（Pre-Implementation）

### 1. 设计真源与语义边界确认

- [ ] 已阅读对应的 UI 设计文档章节（`40`–`48`，其中视觉令牌与原语契约以 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 为准）
- [ ] 已确认组件所属分层（`components/ui/` 无业务原语 vs `workbench/`、`archive/`、`reading/`、`settings/`、`shared/` 业务组件）
- [ ] 已确认不自造业务语义（不发明新 `card_type` / `action_type` / 运行状态；可提交动作只消费服务端交付的 `available_actions`）
- [ ] 若改动涉及核心画面信息架构或主布局变更，已核对 `docs/design/ui/novel-studio.pen` 及 `exports/png/` 对应画面是否需要按需同步

### 2. 样式、原语与状态规范确认

- [ ] **样式方案**：使用 `styles/tokens.css` 中的语义 CSS 变量 + 组件自有 `.module.css`；无 JSX 内联 `style={{...}}`、无硬编码 hex/rgb 色值、**无跨组件寄生导入其他业务组件的 `.module.css`**
- [ ] **基础原语复用**：按钮、图标按钮、弹窗、下拉菜单、表单域、标签页、徽标、横幅、空态优先复用 `components/ui/` 原语，不重复拼装裸 Radix Portal 或自定义按钮样式
- [ ] **交互状态完备**：覆盖 `default / hover / focus-visible / active / disabled`（异步动作含 `loading` 防重入态）；状态不只靠颜色表达；输入框 `Enter` 提交已包含中文输入法 `isComposing` / `229` 保护
- [ ] **状态三分合规**：服务端持久事实归 TanStack Query（支持 `AbortSignal` 与失效刷新），实时运行流绑定当前 `Channel`，导航选择归 Zustand，不复制多份服务端状态

### 3. 文案、类型与追溯准备

- [ ] 所有用户可见中文文案已收口至 `frontend/src/lib/copy.ts` 对应命名空间，符合 [`47-ui-copy-guidelines.md`](47-ui-copy-guidelines.md)，不暴露内部英文枚举或错误码
- [ ] wire 数据结构已在 `frontend/src/lib/schemas.ts`（Zod 4）定义或复用，无 `any`
- [ ] 组件文件顶部已标注设计追溯注释（基础原语指向 `48-design-system-and-tokens.md`，业务组件指向对应 `40`–`48` 章节及适用原型帧）
- [ ] 零验收感知代码（无 `data-testid`、无验收专用环境变量或隐藏 DOM 钩子）

---

## 事后验证（Post-Implementation）

- [ ] `cd frontend && pnpm check && pnpm build` — 格式、类型检查、ESLint、Vitest 单测与生产构建全部零错误通过
- [ ] 在真实 Tauri 桌面窗口（`pnpm tauri dev`，非独立浏览器）核验受影响的默认态、空态与关键交互状态，并截取真实窗口截图随交付展示
