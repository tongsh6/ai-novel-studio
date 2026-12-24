# SU01 File Level Closure

- 状态：**blocked（2026-12-10，现役实现与真实 Tauri 核心保存/重启/取消/文件失败均通过；原生非法端点及合成密钥补证受桌面输入条件阻塞）**。P1，未签收完整任务；以[现役实施与验证](#现役实施与验证2026-12-10)、[原生重启与文件失败补证](#原生重启与文件失败补证2026-12-10)及[剩余验收阻塞](#剩余验收阻塞2026-12-10)为准。
- 类型：Acceptance Slice / System Slice / Quality Slice
- 启动日期：2026-06-19

## 1. 用户 / 系统目标

按 `docs/design/acceptance/system/SU-01-model-provider.md` 的完整文件级口径，把模型供应商管理推进到可交付状态，而不是只完成一个 checkpoint 后跳到 SU-02。

历史结论（2026-06-22 二轮）：SU-01 在当时 checkout 达到文件级可交付状态，可以进入 SU-02。9/10 场景已验收；`SC-SU01-C3` 已按当前 local-file secret 设计由 `su01-local-secret-file-roundtrip` 补真实 Tauri WebView 保存、重启读回和脱敏证据。`SC-SU01-B3` 仍为 P1 部分实现，后续补 live vendor / 云端供应商真实失败矩阵；该矩阵需要真实供应商账号/额度/错误策略和更广平台资源，不在本轮用 harnessed HTTP 证据冒充关闭。

## 现役模型配置保存与恢复

**2026-12-10 作者确认重新排入候选，P1。** 发现来源：[B84 第十三、十四批](B84-web-slow-tests-and-arch-debt.md#第十三批前端与原生桌面测试治理补漏2026-12-10)、[SU-01 现役契约复核](../../docs/design/acceptance/system/SU-01-model-provider.md)。在 78694661，`ProviderSettingsDialog.handleSave` 只调用 `configureProvider`，`RuntimeConfig` 是内存态；桌面偏好及 secret 写入命令仍存在但未接到实际保存操作，`WorkbenchScreen` 已通过 `restoreModelProviderPreferences` 恢复已有偏好。此为静态确认的接线缺口，尚未真实 Tauri 复现；不得以旧 C3 PASS、Rust 局部测试或模拟写入冒称当前保存—重启闭环。

- 下一步：B91 收口后，在真实连续创作前核现役模型设置设计、保存与重启恢复的唯一责任及失败边界；复用现有 ProviderSettingsDialog、配置准入、Rust Preferences/secret 与启动恢复，不恢复旧 saveAndApply 包装、固定 capability 命令或历史兼容，不另建设置系统。修复实际作者操作，同时核 B2/C3 的持久化、B3 的端点拒绝与失败反馈、A2 的模型身份显示；A2 是否须显示具体模型按现行 UI 目标裁决，不机械复原旧布局。
- 独立验收：在作者授权的隔离配置与现有合适后端上，由真实 Tauri 操作保存、关闭、重开，确认具体 provider、模型、端点和适用的 key 按 profile 恢复，实际 runtime 与偏好一致；配置失败、取消或本地写入失败不得静默污染上次有效配置或谎报成功；密钥不进入普通偏好、响应、日志与证据，真实文件权限、隔离及读取保留。旧历史证据不改写；无库纯测试仅证明各自责任。真实模型生成/厂商凭据、额外平台验证按 B82/B83 与本任务原条件，不阻塞先处理本机配置回归。
- 与 [B85](B85-model-context-window-settings.md#设置值与实际运行值) 分工：SU01 对完整模型配置保存/恢复负责，B85 对窗口覆盖、当前生效事实和重启传递负责，可共享一次合适的真实桌面取证，不重复签收。与 B91 区分：当前运行连接状态刷新仍归 B91，不以本回归延期 B91 的必需验收。任何新库/工作树必须另获明确许可，不使用已退役验收驱动。

## 现役前置场景与范围核查（2026-12-10）

**业务前置。** 单用户桌面工作台，作者从真实模型设置入口选择一个具体 provider（本地模型分组内选择实际服务）、按支持能力填写模型/端点/密钥，点击保存，期望当前生效且在同一 profile 下重启恢复。打开设置、切换下拉、刷新列表、测试连接或取消不是保存；配置语法准入、实际网络可用性、当前运行生效及持久偏好是不同事实，不能把一次 HTTP 200 说成所有事实已成立。模型服务暂时离线不必然使合法保存的偏好作废，不擅自要求每次保存必须先发生成请求或连接测试。已保存其他 provider 后再切回也是正常场景；不可把运行时默认值冒充其已存偏好。B85 的 context window 保存与新 sidecar 启动解析有不同生效时点，不合并成 SU01 的运行态配置。

**当前 owner 与确定缺口（HEAD `5f1b549b`）。** ProviderSettingsDialog.handleSave（135ff.）只调 modelProvider.configureProvider → PUT /api/provider/config；Gateway.configure_provider（345ff.）校验并写 RuntimeConfig 进程内配置/选择，不持久化。现 WorkbenchScreen（235ff.）启动调用 restoreModelProviderPreferences 读取 Rust get_model_provider_settings / get_model_provider_api_key，仅还原已存 selected_provider，但错误被 catch 后静默忽略。Rust set_model_provider_settings 仍是真实持久写口，无当前前端消费者，且先改 provider-secrets.json、再写 preferences.json，后者失败时可能留下部分更新；现 PREFERENCES_LOCK 与 write_preference_value 已提供同进程 preferences RMW/原子文件替换，并非两文件或跨运行时事务。现 secret 写入使用 std::fs::write 后 restrict permissions，不以旧 C3 证据冒称当前保存完整/失败安全。保存时另需注意：Gateway 对空/缺省配置丢弃 nil 后合并当前配置，Rust setter 却整体写模型/端点/思考/用途模型字段；简单复活旧 wrapper 会产生清空未编辑字段、API key/偏好部分成功和运行与持久配置不一致的风险。对非当前已存 provider，Dialog 当前选项取后端 options，启动只恢复 selected_provider，因此旧 profile 的其他服务偏好/密钥尚未核回切一致性。以上后几项为可达源码推断，不冒称已实测失败。旧用户真实配置、密钥和项目数据不做迁移/兼容写入。

**本轮实际接口证据（非原生页面验收）。** Mac 真实 Tauri/BEAM 启动于独占临时 profile `su01-repro-20261210`，唯一原 dev 库，4657/5768，`NOVEL_PROVIDER_DEFAULT=strata`；实际启动配置 strata，隔离目录为空。现共享 Splash 8000 实际 /models 提供 `local/Q5-PLE8`。只在本次独占后端调用现产品 API：POST /test Splash 返回 HTTP200/connected=true，前后仍 strata；PUT /config 非法端点 `not-an-endpoint` 返回422「端点必须是完整的 http(s) URL。」且 runtime 不变；PUT /config 合法 Splash 模型/端点返回200/ok=true，options 真实 current=splash/model=local/Q5-PLE8/endpoint=http://127.0.0.1:8000/v1，隔离 profile 仍无 preferences.json/provider-secrets.json。另以未监听的本机47831作真实连接失败对照，POST /test 返回 HTTP200/ok=false/connection_refused，当前 Splash 配置仍完全不变。未发送模型推理请求、未填写/读取真实密钥。真实 app 进程存在但桌面当前为作者使用 Chrome、该 app 不在可操作窗口列表，未抢占/切换桌面，故没有实际点击保存或重启复验；接口实证结合现 handleSave 无持久写调用证明接线缺口，不能冒充完整原生实测或文件写失败实证。已实际停止本轮独占 PID/PGID 23272/23282/23313，4657/5768释放，原 Splash89914/8000 保留，空 profile/临时 override 回收，dev WAL/SHM 自然回收，唯一主工作树。

**最小现役建议范围（待实施核定）。** 复用现 UI、Gateway 准入、RuntimeConfig、Rust 同 profile 偏好与密钥文件、启动恢复。一次作者保存动作必须明确成功的含义：当前配置获准且已持久化，不能仅运行成功就关闭 Dialog，不能先持久化非法配置，部分失败应保留原有效保存事实或明确区分实际状态与失败，不谎报全部成功；先核现有提交顺序/恢复能力再选最小协调方式，不预设分布式事务、独立账本、新配置库或旧 saveAndApply 包装。保持没改的字段和其他 provider、B85 context_windows/其它偏好；空 key 不应清除已有密钥，输入新 key 才更新，若现实际明确清除动作需要实现则复用既有 clear_api_key，不把显示占位符当真实 key。配置对象按现 registry 支持能力归一，实际非当前 provider 读取所存非密及必要 key 再应用；仅真实用户请求需要的秘密进入后端，文件权限与独占 profile、原子写/失败反馈沿现 shell owner，不能向日志/options/证据泄露。启动失败不得静默伪装为恢复成功，保留可重新配置的入口。测试/刷新不改运行或文件、非法 URL 沿现后端合同明确反馈；若旧前端即时预检无现役必要性则不恢复重复校验。A2 顶栏保持现「本地模型/连接状态」设计，具体后端及模型已在设置 Dialog/实际 options，除非另有作者目标，不为历史徽标扩展界面。B85 的真实 release sidecar window 覆盖另验，不以 debug app 代签；厂商账号/订阅、完整云端错误矩阵、通用设置中心/应用架构重做不在本轮。

**验收判据。** (1) 独占 profile 实际桌面选择具体 provider/model/endpoint 保存，实际 runtime + 非密偏好一致，同 profile 关闭应用/后端重开后读回真实配置，测试/刷新无需生成 token；(2) 未保存/取消、非法配置、连接测试失败不写入/不切换；(3) 在独占 profile 使用明确合成 key 做保存、保留/按实际动作替换及重启恢复，对文件只核必要权限/布尔/相等性、不显示秘密；(4) 现有保存文件写失败时核未污染上次有效保存及当前事实、UI 诚实反馈，明确处理先写 secret 的部分失败，不给真实用户配置制造故障；(5) 合适的其他 provider/profile 隔离及未改字段/窗口偏好保留，不扩大为厂商矩阵。当前没有生产代码修改；先记录实际接口证据与场景，保持 doing，不签 B2/C3 原生结案。

## 现役实施与验证（2026-12-10）

**实现及取舍。** 基线 `5f1b549b`。`ProviderSettingsDialog` 的真实保存入口接通 `saveModelProviderSettings`：复用现 Gateway 配置准入/应用，核实际 current provider、model、endpoint 后才写现 Rust `set_model_provider_settings`；后端拒绝不写盘，两项成功才显示保存并关闭。已应用但本地失败留弹窗、提示实际运行与持久化分别核对，并刷新真实健康事实，不假称两文件/运行时为 ACID，也不自动反向覆盖当前合法运行配置。设置读取对非当前 provider 恢复其独立已存值，使用其实际本地 key 测试/刷新/保存，未输入新 key 不改密钥文件。启动恢复失败有作者可见提示，成功保存清理原提示；不将网络连通性当保存准入。仅写现 UI 可编辑的模型/端点/密钥/选择，思考、用途模型、其它 provider、B85 窗口及其它字段保持，不复活无人消费的 Rust 用途路由归一化（现 TS/Gateway 读取与校验仍在）。Rust 沿现 Preferences 同进程锁及原子文件替换共用写入实现；密钥暂存创建即 owner-only，普通偏好提交失败恢复密钥原字节或撤销新建密钥文件，恢复失败有明确错误，不承诺进程崩溃/断电的双文件事务。保留原文件/密钥存储边界，未新增配置库、DB、表、兼容机制或新命令体系；后台 Gateway 无生产修改。

**直接验证。** `pnpm typecheck`、`pnpm lint`、14文件99/99（新增3项直接 API/client 产品测试，覆盖非当前已存值及实际 key 消费/无写入、合法 runtime 准入及真实生效字段后持久化、拒绝及部分失败反馈）；`cargo test --lib` 25/25（含现命令载荷、原子权限/隔离、原隐藏字段与窗口保留、只读偏好零污染，Mac 真实 uchg 禁止替换偏好后密钥原字节恢复、旧偏好字节不变、临时文件仅剩两份合法存储）。最后一次执行 job exit0；此前 Rust 首次编译发现已退役 setter 字段仍在测试引用，按现生产契约更新该测试，未弱化独立判据。`git diff --check` 通过。文件反例是实际系统调用/隔离文件，不是 UI 实证；没有运行需额外库的后端集成，也没有扩大厂商矩阵。

**尚未签收及资源。** 当前 Mac 活动窗口为 Code，避免抢占作者桌面，本轮未启动新的 Tauri/BEAM 或真实模型调用，未在真实设置页面执行保存、测试/取消、重启、合成 key 及写入失败；保留这些原生验收义务，先前接口实证不代签。下一步用独占 profile 从真实 UI 走正常保存、关闭/重开，核实际 runtime 与文件（合成 key 仅布尔/相等性和权限），再以取消/非法端点/隔离文件失败做必要反例。B85 release sidecar 的窗口解析另验。现仅主工作树，原 dev DB 无 WAL/SHM、4657/5768未监听、原 Splash 89914/8000 保留；Rust 文件测试由现 TempDir 管理收尾。未触碰真实用户偏好、真实密钥或作者数据。SU01 保持 doing，NEXT 不换题。

## 原生验收进展（2026-12-10）

基线 `1f0aaaba`。本轮真实 Mac Tauri 及独占 BEAM，profile `su01-native-20261210`（起始目录不存在），启动默认 `strata`，使用唯一原 dev 库；共享 Splash `/models` 实际提供 `local/Q5-PLE8`。在真实设置 Dialog 从 Strata 选择 Splash，端点 `http://127.0.0.1:8000/v1`，输入实际模型，原生点击测试连接显示「连接测试通过」；独立 GET options 仍为 strata，preferences.json / provider-secrets.json 均不存在。实际点击保存后 Dialog 关闭，后端 current=splash/model=local/Q5-PLE8/endpoint=http://127.0.0.1:8000/v1/api_key_configured=false，实际同 profile preferences.json 写入相同三项，文件196 bytes，0600，SHA256 `3164508d44da9ba263a51f825ba8b179deb9abca55a34ee985ddc6be2d46557f`，无密钥文件。重新打开原生设置，实际显示 Splash、已保存模型与端点。切换 Strata，点击测试连接显示「无法连接 Strata」，点击关闭取消；独立核后端仍 Splash、上述保存文件 SHA256 完全一致、无密钥文件，证明失败测试/取消不改变现行选择或保存。无生成请求，未动作品。验证标签 SU01-native-test-no-mutation / SU01-native-save-runtime-disk-agree / SU01-native-failed-probe-cancel-no-mutation 均通过。

尚未签收：密码框 AX 关联证据不足，未输入合成 key；设置本次独占 preferences 只读准备原生失败反例时，桌面切到钉钉会议，AX 菜单失效（stale_element），未执行失败保存，不抢占会议窗口。已恢复文件权限0600，核相同 hash 且运行时仍 Splash，停止本批独占 launcher/BEAM/Tauri 37547/37557/37589，端口4657/5768及临时 override 回收，原 Splash89914/8000保留，原 dev WAL/SHM 自然回收、唯一主工作树。仅刻意保留 `~/Library/Application Support/com.ai-novel-studio.app/profiles/su01-native-20261210/preferences.json`（上述非密196字节）作为下一次同 profile 重启的真实保存前置证据；不是运行中任务，无其它本批文件。下一次先核 hash、权限及无残留进程，以相同 profile、启动默认 strata 重开并核实际恢复 Splash；再核原生写入失败、非法端点及合成密钥所需的实际可操作能力。验收结束删除该独占 profile 文件及空目录。B85 release sidecar 启动窗口不代签。未改生产实现，未触碰真实密钥或默认用户偏好，SU01 仍 doing。

## 原生重启与文件失败补证（2026-12-10）

基线 `919d2122`，未改生产代码。上轮原生保存的独占 profile `su01-native-20261210`（preferences 196 bytes / 0600 / SHA256 `3164508d44da9ba263a51f825ba8b179deb9abca55a34ee985ddc6be2d46557f`，无密钥文件）经确认未变。上轮 app/BEAM 已停止且端口、WAL/SHM 已释放；本轮同 profile 以 `NOVEL_PROVIDER_DEFAULT=strata` 启动真实 Tauri 和新 BEAM，独立 GET `/api/provider/options` 实测 current=splash、model=local/Q5-PLE8、endpoint=http://127.0.0.1:8000/v1、api_key_configured=false，偏好 SHA256 仍相同。实际原生重新打开模型设置亦显示 Splash、同模型与端点。`SU01-native-restart-restore-saved-configuration` 通过；这是 dev Tauri + 新 BEAM 的实际恢复证据，不代签 release sidecar 窗口解析。

本轮仅将独占 preferences chmod 0400，真实原生切换 Strata 并点击保存；Dialog 保持打开，AX 实测显示「保存失败：当前运行配置已应用，但未能确认本地保存完成。请重试；重启后的配置以本地实际保存结果为准。」关闭按钮恢复可用。独立 GET options 确认 runtime current=strata，但保存文件 SHA256 完全不变、仍为上次有效 Splash，未产生 secret 文件。`SU01-native-file-failure-no-false-success` 通过。该反例证明现役约定的部分成功提示和旧保存保护，并非两文件/后端事务，也没有验证进程崩溃原子性；密钥暂写后回滚此前 Mac 真实文件替换失败直接测试已覆盖，不冒充本轮原生密钥测试。

仍待原生非法端点与合成 key 保存/保留/重启。密码字段在真实 AX 中返回无 label/value 的 AXTextField，element_state 再次拒绝（缺少正向关联），后续 find_elements 因 stale_surface 未完成；桌面切为作者正在使用的 Code，不再抢占或绕过受保护的输入能力。非法端点非空输入亦未实际编辑提交。已存在的真实后端非法端点422及直接 Rust/TS 密钥权限、写入失败恢复测试不等同原生闭环。下一次只需在可操作桌面上补这两个场景，优先明确人工输入合成 key 与非法 endpoint（不得用真实凭证），不重跑已通过保存、重启、取消及文件失败；按现役判据签收，不擅自扩大任务。

资源已全部回收：恢复独占文件0600并核原 hash，停止本轮专属 launcher/BEAM/Tauri 38882/38895/38925；4657/5768、临时 override、常驻 dev WAL/SHM 均释放，原 Splash89914/8000保留；确认独占 profile 只剩原196字节非密偏好后删除该文件和空目录，上轮保留物也已收回。无新库、工作树、模型推理或真实用户偏好/密钥/作者数据改动。`SU01-restart-and-native-failure-safe-closeout` 通过。SU01 仍 doing。

## 剩余验收阻塞（2026-12-10）

基线 `f12c7e67`，工作区干净，独占 profile 已不存在、4657/5768 未监听、常驻 dev 无 WAL/SHM、仅原工作树。当前 Mac 活动窗口为钉钉会议与直播，未再启动/抢占桌面。先前两轮真实保存与重启已证明现役配置主路径，真实只读文件故障及失败连接/取消也已通过；前端99/99、Rust25/25，以及非法端点实际 API422 均有既有证据。不把工具无法关联密码字段、替换非空输入或桌面占用误作新的产品缺陷；也不以直接测试代签剩余原生义务。依据 tasks/README 排期与阻塞复核，标 blocked，保留本任务唯一责任与恢复条件，不改验收标准、不转移为普通优化。

解除条件：作者允许在空闲 Mac 桌面使用独占 profile，并能人工协助输入（或原生控制工具明确获得对应真实字段操作能力）。最小补证：①同 profile 已有有效本机配置时，实际 UI 将支持自定义端点的 provider 的 endpoint 编辑为 `not-an-endpoint`，点击保存，观察合法性拒绝、弹窗保留、运行及已保存字节不变；②实际 UI 输入仅为验收的合成 key（绝不用真实凭证）并保存，核普通偏好/响应不含 key、secret 文件0600与预期值相等、空白再保存不改原 key、关闭/重开后 runtime key configured 为真及原密钥字节相等。只读比较结果、权限、脱敏布尔证据，不输出秘密；无需访问真实云端服务或生成请求。完成后清理新独占 profile、进程与端口。没有改变产品实现，也不新增测试框架。

独立可继续：当前真实 Splash 的无 key 配置链已经证明保存/重启/错误反馈，剩余验收不构成使用这一已证本机路径开展 P1 连续创作准备的依赖；不因此宣称带 key 场景通过或完整 SU01 done。按现有 NEXT 顺序补位 P1，只先做只读前置准备，真正创作仍需核清授权书稿及空闲真实桌面。无需反复启动相同失败的自动化验收。当前轮未启动应用、未写 DB 或配置、无新增运行资源。

以下 §2–§9 原验收步骤及记录为历史证据；现役实施、状态和本轮关闭判据以本节及当前契约为准。

## 2. 开工检查

- Contract: `docs/design/acceptance/SCENARIO-BLUEPRINT.md` 的 SU-01 条目；`docs/design/acceptance/system/SU-01-model-provider.md`；`docs/design/tech-stack/05-desktop.md` 桌面/secret 存储口径；`frontend/src-tauri/src/lib.rs` local-file secret storage capability command；`scripts/tauri_slice_verify.sh` native Tauri WebView 与模型设置验收入口。
- Invariant: 没有外部自动化驱动真实页面证据时不能标“已验收”；API Key 不进入普通 UI、provider options response、业务日志、backend log 或项目文件；测试连接失败不得保存/切换 runtime 或创建 turn；产品代码不得新增验收感知逻辑。
- Boundary: 本 slice 修改验收脚本、native verifier、Tauri local-file secret 存储实现、Tauri secret storage capability、前端 provider client 类型、acceptance / task / ledger 记录；`su01-local-secret-file-roundtrip` 只补外部 driver 和 manifest，不修改 provider runtime，不新增产品验收感知逻辑。
- Consumer: 第一个真实消费者是 `WorkspaceChat` 模型设置 Dialog；决策消费者是 acceptance README / SCENARIO-BLUEPRINT / project ledger。
- Proof: `bash scripts/tauri_slice_verify.sh --list`；`bash scripts/quality_accept.sh su01-local-secret-file-roundtrip --surface tauri`；`artifacts/slice-verify/su01-local-secret-file-roundtrip-tauri/summary.json`；`bash scripts/tauri_slice_verify.sh su01-provider-test-failure-ui`；`artifacts/slice-verify/su01-provider-test-failure-ui-tauri/summary.json`；Rust `cargo test`；frontend modelProvider test；native verifier test；quality manifest check；task_done；静态扫描。
- Acceptance Driver: `scripts/quality_accept.sh su01-local-secret-file-roundtrip --surface tauri` 使用外部 macOS CGEvent/Accessibility driver 驱动真实 Tauri WebView；`scripts/tauri_slice_verify.sh su01-provider-test-failure-ui` 使用外部 Playwright driver 操作真实工作台模型设置 Dialog；产品代码新增验收感知逻辑：no。

## 3. 涉及范围

| App / Area | 是否涉及 | 说明 |
|---|---|---|
| novel_foundation | no | 不改基础类型。 |
| novel_domain | no | provider secret 不进入领域层。 |
| novel_agent | no | 不改 provider runtime 或 fixture 边界。 |
| novel_application | no | 不改 application 入口。 |
| novel_persistence | no | 不涉及 DB。 |
| novel_web | no | 不改 controller/channel。 |
| frontend | yes | Tauri provider secret 改为 profile-scoped `provider-secrets.json`（unix 0600），`modelProvider.ts` 识别 `local_file` capability；旧 unsupported UI 分支不再是当前产品口径。 |
| scripts | yes | 在既有 `tauri_slice_verify.sh` 下新增/启用 `su01-local-secret-file-roundtrip` 两阶段 driver，保存后重启 Tauri 验证读回。 |
| docs/design | yes | 回填 SU-01 文件级对账矩阵和退出判断。 |
| tasks | yes | 登记本文件和索引，提供恢复路径。 |
| quality | yes | 新增/替换为 `quality/acceptance/scenarios/su01-local-secret-file-roundtrip.yml`，并登记到 manifest。 |
| CI | no | 本轮不改 CI；既有 `tauri-platform-smoke` 保留为历史平台合同入口，不再是当前 C3 blocker。 |

## 4. 场景对账结论

| 场景 | 状态 | 证据 | 剩余缺口 | 优先级 |
|---|---|---|---|---|
| SC-SU01-A1 | 已验收 | `su01-provider-health-model`、`su01-lmstudio-disconnected-health` | 完整失败矩阵 | P1 |
| SC-SU01-A2 | 已验收 | `su01-provider-health-model`、`su01-model-provider-switching` | 非 Stub provider 切换矩阵 | P1 |
| SC-SU01-A3 | 已验收 | `su01-lmstudio-disconnected-health` | 启停/timeout/错误返回矩阵 | P1 |
| SC-SU01-B1 | 已验收 | `su01-model-provider-switching` | DeepSeek/Anthropic/LM Studio 保存矩阵 | P1 |
| SC-SU01-B2 | 已验收 | `su01-api-key-secret-redaction`；`su01-local-secret-file-roundtrip` | live vendor 错误矩阵归入 B3 后续 | P1 |
| SC-SU01-B3 | 部分实现 | `su01-provider-endpoint-validation`、`su01-provider-model-list-success` | live vendor / 云端供应商真实失败矩阵 | P1 |
| SC-SU01-B4 | 已验收 | `su01-model-provider-switching`、`su01-provider-endpoint-validation`、`su01-provider-test-failure-ui` | live vendor 错误矩阵归入 B3 后续 | P1 |
| SC-SU01-C1 | 已验收 | `su01-model-provider-switching` | 非 Stub provider 矩阵 | P1 |
| SC-SU01-C2 | 已验收 | `su01-model-provider-switching` | 长会话/历史恢复矩阵 | P2 |
| SC-SU01-C3 | 已验收 | `su01-api-key-secret-redaction`；`su01-local-secret-file-roundtrip`；Rust local-file/0600 测试；frontend `local_file` capability helper 测试；native verifier test | 当前 local-file 设计已闭；Windows/Linux 页面矩阵降为后续平台回归，不阻塞 SU-01 二轮退出 | P2 |

## 5. 当前完成计划

| # | Checkpoint | Status | 退出条件 |
|---|---|---|---|
| CP1 | 文件级审计矩阵与状态枚举收敛 | done | SU-01 文档使用允许状态；README / BLUEPRINT / ledger 同步。 |
| CP2A | Keychain WebView native 自动化能力探针 | historical | `bash scripts/tauri_slice_verify.sh su01-keychain-webview-capability` 是历史能力探针；Keychain 机制已被 local-file 决策取代，不再作为当前验收 blocker。 |
| CP2 | Local-file WebView 端到端验收能力 | done | `su01-local-secret-file-roundtrip` 从真实 Tauri WebView 打开模型设置、输入 fake Key、保存、生成 `provider-secrets.json` 0600、重启后读回 `api_key_configured=true`，并证明 secret 不进 UI/日志/项目文件。 |
| CP3 | 统一 local-file secret 产品口径 | done | 当前所有桌面平台返回 `available=true/kind=local_file`，使用 profile-scoped `provider-secrets.json`；Windows/Linux 真实页面只作为后续平台回归矩阵，不再是 C3 外部 blocker。 |
| CP4A | 测试连接失败反馈与恢复 | done | `su01-provider-test-failure-ui` 证明不可达 LM Studio endpoint 显示作者可读失败，Dialog/草稿保留，测试连接不创建 turn 或切换 runtime，修正 endpoint 后可恢复。 |
| CP4B | live vendor / 平台回归矩阵 | follow-up | live vendor 错误、云端账号/权限失败、Windows/Linux local-file 页面回归证据；需要真实账号策略、远端 runner 结果或真实页面 driver，不阻塞当前文件级二轮收口。 |

## 6. Native 自动化路径说明

既有 `scripts/tauri_slice_verify.sh` 会启动原生 Tauri 窗口，但通用 `drive_external_ui` 调用 `frontend/slice-verify/external-ui-driver.mjs`，后者通过 Playwright Chromium 打开 `http://127.0.0.1:<vite-port>`。因此通用 browser-side driver 能证明真实工作台 DOM 和后端主链，但不能证明 Tauri WebView 环境中的 `isTauri=true`、`@tauri-apps/api/core.invoke` 和桌面 shell local-file command。

`su01-keychain-webview-capability` 历史结论：

- artifact: `artifacts/slice-verify/su01-keychain-webview-capability-tauri/summary.json`
- status: `blocked`
- `can_verify_keychain_webview_roundtrip=false`
- `tauri_cli_driver_available=false`
- `tauri_driver_binary_found=true`
- `tauri_driver_binary_available=false`
- `tauri_driver_platform_supported=false`
- `system_events_responsive=false`
- `swift_ax_trusted=true`
- `safaridriver_available=true` 但 `safaridriver_usable_for_tauri_webview=false`
- `security_cli_available=true`

二轮已在 `su01-local-secret-file-roundtrip` 中沿用外部 macOS CGEvent/Accessibility driver：保存阶段驱动真实 Tauri WebView，读回阶段重启 Tauri 验证新 WebView 从 Tauri 偏好 + `provider-secrets.json` 恢复 provider runtime。runner 使用隔离 `TAURI_HOME` 和 desktop profile，不污染真实用户配置。`su01-keychain-webview-capability` 保留为历史能力探针，不再代表当前 blocker。

## 7. 验证记录

- [x] `bash scripts/tauri_slice_verify.sh --list`
- [x] `bash scripts/tauri_slice_verify.sh su01-keychain-webview-capability`（生成历史能力探针 summary；不是验收证据）
- [x] `bash scripts/quality_accept.sh su01-local-secret-file-roundtrip --surface tauri`
- [x] `artifacts/slice-verify/su01-local-secret-file-roundtrip-tauri/summary.json`
- [x] `bash scripts/tauri_slice_verify.sh su01-provider-test-failure-ui`
- [x] `artifacts/slice-verify/su01-provider-test-failure-ui-tauri/summary.json`
- [x] `cd frontend/src-tauri && cargo test`
- [x] `cd frontend/src-tauri && cargo test --locked`（本轮三平台 smoke matrix 的本机合同验证）
- [x] `.github/workflows/ci.yml` 的 `tauri-platform-smoke` job 会上传 `tauri-platform-smoke-<os>/summary.json`（远端 runner 结果待 CI 产出；summary 显式 `real_page_acceptance=false`）
- [x] `ruby -e 'require "yaml"; YAML.load_file(".github/workflows/ci.yml")'`
- [x] `pnpm --dir frontend exec vitest run src/lib/__tests__/modelProvider.test.ts`
- [x] `pnpm --dir frontend typecheck`
- [x] `pnpm --dir frontend lint`
- [x] `pnpm --dir frontend test`
- [x] `pnpm --dir frontend exec vitest run slice-verify/native-tauri-verifier.test.mjs`
- [x] 查看 `artifacts/slice-verify/su01-*/summary.json`
- [x] 审计 `scripts/tauri_slice_verify.sh` / `frontend/slice-verify/external-ui-driver.mjs`
- [x] `bash scripts/quality_manifest_check.sh`（2026-06-22 复跑通过；`su01-model-provider-switching` / `su01-local-secret-file-roundtrip` / `su01-provider-test-failure-ui` 等 SU-01 manifest 已登记，当前无 manifest warning）
- [x] `bash scripts/task_done.sh --skip-static-scan --slice su01-keychain-webview-roundtrip`（`artifacts/task-done/20260619T151655Z/manifest.json`）
- [x] `bash scripts/task_done.sh --skip-static-scan`（`artifacts/task-done/20260619T153455Z/manifest.json`）
- [x] `bash scripts/task_done.sh --skip-static-scan --slice su01-provider-test-failure-ui`（`artifacts/task-done/20260619T174608Z/manifest.json`）
- [x] `bash scripts/task_done.sh --skip-static-scan --slice su01-keychain-webview-roundtrip`（`artifacts/task-done/20260620T051101Z/manifest.json`）
- [x] `bash scripts/task_done.sh --skip-static-scan --slice su01-keychain-webview-roundtrip`（`artifacts/task-done/20260620T052106Z/manifest.json`）
- [x] `bash scripts/ai_static_scan.sh --top 10`（17/18 pass；剩余 gitleaks 为既有 `accepted_risk`，blocking=0，0 touched-file finding；latest `artifacts/static-scan/top10.md` generated 2026-06-20T06:12:19Z）

## 8. 决策日志

- 2026-06-19 — 按新的文件级闭环目标重新审计 SU-01，不再沿用“一个 checkpoint 后跳到下个文件”的旧约束。
- 2026-06-19 — 初始审计阶段先下调 B4 状态，因缺失败反馈矩阵不再计入已验收；随后由 `su01-keychain-webview-roundtrip` 补回 B2 的真实 Tauri WebView Keychain 证据。
- 2026-06-19 — Keychain WebView 端到端一度是 P0 blocker；当时不能进入 SU-02 的剩余 P0 收敛为非 macOS 真实页面 / 平台矩阵。
- 2026-06-19 — 新增 `su01-keychain-webview-capability` runner 级探针；用户同意后安装 `tauri-driver` 2.0.6 并复跑，确认 Tauri CLI 无 driver 子命令、`tauri-driver` 在 macOS 不支持、System Events 超时，Swift AX 虽 trusted 但未形成可操作 WebView DOM 的稳定驱动；该探针只登记 blocker，不构成验收 evidence。
- 2026-06-19 — 新增 `su01-keychain-webview-roundtrip` 两阶段真实 Tauri 验收：第一阶段保存 fake DeepSeek Key 到 macOS Keychain 并 reset backend runtime，第二阶段重启 Tauri 后由新 WebView 从 Tauri 偏好 + Keychain 读回并恢复 DeepSeek runtime；同时修复生产 Tauri macOS Keychain 写入不再通过 `security -w <secret>` 暴露进程参数。
- 2026-06-19 — SU-01 当前文件级对账一度更新为 7/10 已验收、3/10 部分实现；B2 的 macOS Keychain WebView 写读已关闭，随后 C3 非 macOS 产品口径推进为已实现未验收。
- 2026-06-19 — 补 `quality/acceptance/scenarios/su01-keychain-webview-roundtrip.yml` 并接入 `quality/acceptance/scenarios.yml`，将本 checkpoint 纳入质量运行体系。
- 2026-06-19 — 新增 Tauri secret storage capability command 和工作台消费：macOS 报告 `macos_keychain` 可用，非 macOS 报告 `unsupported`，工作台在 unsupported capability 下禁用 API Key 输入/清除并提示使用 macOS、后端环境 Key 或本地 LM Studio；该产品口径关闭“缺明确口径”，但不等同非 macOS 真实页面验收。
- 2026-06-20 — 新增 `su01-provider-test-failure-ui`：真实工作台模型设置 Dialog 在不可达 LM Studio endpoint 下显示“LM Studio 未启动”，Dialog 和 provider/endpoint 草稿保留，测试连接不创建 turn、不保存或切换 runtime，修正 endpoint 后测试成功。B4 从“部分实现”更新为“已验收”。
- 2026-06-20 — `SC-SU01-C3` 剩余 Windows/Linux 真实页面 / 平台矩阵登记为外部平台 blocker；当前 macOS 本机不伪造非 macOS 证据，SU-01 文件级可交付并可进入 SU-02。
- 2026-06-20 — 为 `SU01-C3-non-macOS-platform-runner` 补最小基础设施入口：`.github/workflows/ci.yml` 新增 `tauri-platform-smoke` matrix，在 macOS / Ubuntu / Windows runner 执行 `frontend/src-tauri` 的 `cargo test --locked`，并上传 `tauri-platform-smoke-<os>` artifact；summary 记录 runner、命令、exit code、Rust/Cargo 版本和 `real_page_acceptance=false`。该入口用于证明 Tauri Rust 壳和 secret capability 平台分支在真实平台可编译并执行 contract tests；这不是真实页面自动化验收，C3 仍保持“已实现未验收”。
- 2026-06-20 — 复核 quality acceptance manifest 边界：当前 `quality/acceptance/scenarios.yml` 只登记 `browser` / `tauri` surface 下由 `slice_verify` / `tauri_slice_verify` / `dogfood_run` 驱动的场景验收。`tauri-platform-smoke` 是 CI matrix 合同证据入口，summary 显式 `real_page_acceptance=false`；因此本轮不扩展 quality manifest schema，也不把平台 smoke 冒充为真实页面 scenario。后续若要把 Windows/Linux 页面对账纳入 quality manifest，应先实现对应平台真实 Tauri 页面 driver 或跨平台 secret backend 的场景入口。
- 2026-06-21 — 本轮按文件级审计复核时发现 `su01-model-provider-switching` 虽有 `tauri_slice_verify` 外部真实页面证据，但未登记 quality acceptance manifest；已补 `quality/acceptance/scenarios/su01-model-provider-switching.yml` 和 `quality/acceptance/scenarios.yml` 索引，关闭 SU-01 quality manifest 同步 warning。
- 2026-06-22 — 二轮缺口收敛时将当前产品 secret 机制从 macOS Keychain / non-macOS unsupported 口径切换到统一 profile-scoped local-file 口径，并由 `su01-local-secret-file-roundtrip` 证明真实 Tauri WebView 保存 fake Key、生成 `provider-secrets.json` 0600、重启后读回恢复 runtime 和全链路脱敏；`SC-SU01-C3` 由“已实现未验收 / external blocker”更新为“已验收”，SU-01 当前为 9/10 已验收、B3 1/10 部分实现。

## 9. 试行反馈

- 后续如果引入 `tauri-driver`、Appium、系统 UI 自动化或其它 native WebView driver，必须先确认不会向生产代码加入验收专用 hook，也不能把 fixture provider 注册进 production runtime；安装或全局配置变更需要用户明确许可。


<a id="bug-033"></a>

- [ ] **BUG-033** 云端仅配置 API Key 即被顶栏显示为已连接。2026-12-24 第五周期发现，经作者21:05明确 Clean 只退役旧架构、21:08要求研发缺陷登记后留本任务正常研发阶段处理。源码核定：Anthropic/DeepSeek/OpenAICompatible 云端 health_check 仅校验 key 非空即 :ok，Gateway 轻量检查与 metadata 分别解析，ProviderController.health 将 :ok 一律标为 connected=true，WorkbenchTopBar 以此显示已连接。真实测试连接另走 GET /models，配置事实不证明网络、密钥有效或生成可用。后续沿现有 provider 健康/设置 owner 区分配置就绪、实际探活与不可用，保持当前被动检查成本，不额外发生成请求；依据本次实际检查路由同源提供模型状态。用合成配置、真实受控 transport 的直接边界回归，云端凭证及实模验收另按授权。本轮未改实现。
