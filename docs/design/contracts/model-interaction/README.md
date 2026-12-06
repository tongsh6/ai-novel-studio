# VS-00M · 完整模型交互设计候选审查材料

本目录属于 [VS-00M 设计候选](../VS-00M-model-interaction-request-response-contract-pack.md) 的审查附件，不是另一份冻结协议。其应用对象是非持久化设计视图，不新增生产 RequestIR、能力注册表或采纳事实源。

**源基线**：`f13ff6406a002eff54397b906872255048c31763`；**本次归档核对基线**：`04492ea3b7a08cd4ce363110c099c6b4446a7488`。两者不混用；最新输出通道/envelope/SSE 变更见 [归档说明与差异](integration-notes.md)，未将旧草案假定为已符合当前合同。

> 2026-12-03 U3-E：候选 Schema/字段字典与存在性审计中的 `AgentRunPolicy` / 固定策略来源是冻结历史快照，保留原件与哈希；实际 run 预算、权限与恢复以当前 VS-00M、UA-01 及 B87 R08 为准，旧重复实体与持久列已退役，禁止作为现役实现依据。

## 阅读顺序

1. [完整局部修订请求／响应／系统结果](../../../../quality/acceptance/fixtures/model-interaction/exchanges/05-full-local-revision.json)：唯一完整主样例，合成数据，不是线上日志。
2. 原拆分阅读视图、三类 Provider 参考报文、九份候选 Schema、44 正例与 56 反例均保留于 Git `89b44a95e22f0c4902c5dfff5002838b3097b12d` 的原交付树，按 [归档说明](integration-notes.md) 查阅，不再常驻工作树。
3. [协议规范](01-protocol-spec.md) → [逐字段字典](02-field-dictionary.md) → [状态与不变量](03-state-and-invariants.md)（历史设计对照）。
4. [场景和反例覆盖矩阵](../../acceptance/model-interaction-coverage.md)：保留独立判据与当前原生验收设计，不要求重新运行旧校验器。
5. [归档说明与差异](integration-notes.md)：历史材料不替代现役 VS-00L/VS-00M、产品代码及真实请求/桌面验证。

## 文件与子目录索引

| 路径 | 职责 |
|---|---|
| [00-sources.md](00-sources.md) | 原固定基线来源及可信边界；不自动更新成当前实现事实 |
| [01-protocol-spec.md](01-protocol-spec.md) | 原包协议规范，保留原有字段与表述；导航已调整 |
| [02-field-dictionary.md](02-field-dictionary.md) | 原包生成的逐字段字典，与 JSON 字典配套，不是另一字段定义源 |
| [03-state-and-invariants.md](03-state-and-invariants.md) | 生命周期、错误/恢复和系统事实边界 |
| [04-provider-mapping.md](04-provider-mapping.md) | 离线参考映射；不替代现役 adapter，不签真实 API 验收 |
| [05-existence-audit-and-gaps.md](05-existence-audit-and-gaps.md) | 原包存在性审计与未决点 |
| [07-implementation-and-review.md](07-implementation-and-review.md) | 源基线的原 B87 批次消费关系；当前归属见下节，不维护第二任务状态 |
| [integration-notes.md](integration-notes.md) | 归档决策、已知新旧差异、去重、codegen 和验证边界 |
| [integration-manifest.json](integration-manifest.json) | 历史文件迁移映射、哈希、别名去重与原包出处；保留原始归档记录，不作为现役执行清单 |
| [sources.json](sources.json) | 原包来源索引，固定基线不变 |
| [reference/](reference/README.md) | 要素/字段/工具/任务类型的审查快照；不是第二生产注册表 |

## 设计归属和验收归属

上游始终是 [VS-00M](../VS-00M-model-interaction-request-response-contract-pack.md)、[VS-00L](../VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 与领域设计。2026-11-24 起，实施归属为 [B87 R00–R08、R17–R19](../../../../tasks/slices/B87-model-interaction-request-projection.md) 与 [B89 A01–A08](../../../../tasks/slices/B89-author-controlled-execution.md)（原 R09–R16）；实际执行状态分别只在两份原任务维护。B89 由作者明确重新排期后才恢复，不作为 B87 完成前置。原包的批次映射及固定源基线保留为历史参考，不据此扩回 B87 的当前范围。

历史离线校验通过只表示原包合成样例的自洽性，不表示 B87/B89 任一批次完成、契约 Frozen、Elixir 接线、Tauri 实测、数据库授权/事务或文学质量已通过。现役验证使用当前生产投影、真实模型请求及桌面入口，不自动启用生成类型，不注册旧候选为正式 PASS 场景。
