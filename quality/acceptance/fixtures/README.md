# 验收固定输入与合成样例索引

返回 [场景验收入口](../README.md)。本目录是设计/验收输入，不保存本次执行报告；fixture 存在不等于真实页面或实模已通过。

| 文件或目录 | 职责 |
|---|---|
| [tianlong-v1.json](tianlong-v1.json) | 作者确认的《天龙八部神游记》统一后续创作验收素材（作品、角色、确认记忆；B33/B27 独立合成前态） |
| [b27-semantic-cases/](b27-semantic-cases/README.md) | B27 固定 20 例语义案例卡与输入快照 |
| [prose-quality/](prose-quality/README.md) | VS-00E 质量基线坏样本 |
| [model-interaction/](model-interaction/README.md) | VS-00M 原完整主样例与历史包引用映射；其余候选合成样例只从固定 Git 归档查阅，不参与现役执行。 |

## 后续创作验收素材（作者 2026-12-03 裁决）

- 新的真实模型创作、真实桌面完整业务及 R18/R19 长篇质量场景以 `tianlong-v1.json` 为作品基线，复用 `scripts/lib/tianlong_fixture.exs` 的隔离库物化与现有档案读取边界。以 SHA256 冻结本次素材；作者设定与合成前态分开，不读写作者运行库，不把合成正文、历史对话或配方认定为作者原稿。
- B33 保留原六条判据和历史登记；新登记添加 `work_fixture: {id: "tianlong-v1", sha256: <素材实际哈希>}`，用 `scripts/native_b33_evidence.mjs` 的 `b33WorkScenarios` 派生冻结输入及其原文哈希。现有 seed/prepare/capture/verify 同源消费该登记，S3 改为讨论韩无忧是否适合成为主角，其余输入、效果及保护不变。
- B27 新本地批次 `node scripts/native_b27_cp4_targeted_batch.mjs --plan --local-attempt <独立标识>` 默认采用天龙素材；`--run` 执行前仍须满足源码冻结、真实模型、原生桌面和清理约束。原五案复现使用显式 `--corpus original`，历史目录、父登记、失败分母及原判据不变，新素材的结果不能倒签原五案。
- 已冻结的协议/单元/确定性机制夹具和历史验收原件不作全仓文本替换。旧创作场景必须按其独立语义义务迁移前态、输入与证据选择；不能只改作品标题。当前迁移状态和剩余入口见 [R08](../../../tasks/slices/B87-model-interaction-request-projection/R08.md)。
