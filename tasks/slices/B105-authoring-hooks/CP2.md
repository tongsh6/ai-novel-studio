# B105 · 正式变更后核对旧稿是否兑现

[总任务](../B105-authoring-hooks.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

依赖 [CP1](CP1.md)。与 CP3 可分别推进。

<a id="hook-fulfilled"></a>


| 步骤 | 依赖和实施动作 | 通过条件与反例 |
|---|---|---|
| CP2 · 原稿已经兑现，**doing** | CP1 通过后，接入直接保存概况和正式人物修订。收窄相关原稿的核对范围，去掉按整书排他领取和单一运行中批次的限制。兑现核对与模型任务按实际资源独立派发、确认和通知 | 同书模型仍在推理时，无关的完整兑现可以先显示“已有此结果”。部分兑现不误报，重开可追溯，不替作者采纳其余项。封面、署名和不适用的新建不派空工作 |

**四层落实与验收**　作者自行保存概况或人物资料，恰好兑现了旧提案的全部或一部分。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分“作者已经做了”和“接受整份提案”。 | 已实现的内容不再催问，其余创作决定仍交给作者。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 由正式保存触发核对，沿 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 查真实结果，无须调用 [27A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) 代办。 | 不发无关模型请求，无关封面或署名变化不触发空核对。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 关联原提案、真实保存的对象、版本及实际变化字段。 | 同书其他提案保持独立，部分相符不能报告全部完成。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 沿原保存事实确认兑现关系，独立于占用模型的推理任务。 | 不改写原交付，不重复提交，重开能查到实际由哪次保存兑现。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　CP1 通过后，在同书推理中直接保存。对照完全相符、部分相符和无关修改的显示、正式现值与仍未决定的范围。


**2026-12-30 实现。** 先沿 CP1、25-maintenance-hooks 的同一静态声明、原事务和独立资源派发核对；现有独立领取与本机模型准入已承接，未重做调度。应用将真实挂接种类传入正式保存、统一问答和原话采用；持久层以实际新旧文学字段及真实同书人物修订值登记。新建人物只执行原有失效保障，不产生空兑现；封面、署名、管理状态及无变化不登记；仅实际可运行的登记才唤醒。兑现范围下推至相关类型、人物身份、在先提交的真实原件，完整兑现仍在原事务写来源回执，部分不代作者接受，旧原件不改。退役旧队列的业务效果识别及分散的按采纳一律唤醒路径。持续复用原已验证的同模型进行中、独立确定性核对场景；保留同名、部分兑现、明确实际来源、回放幂等与封面署名无空任务判据。CP2/CP3 共计 200 项受影响业务和持久化测试通过，严格编译、format、xref、架构、diff 通过。真实桌面与 CP1/G1–G3/B48 等合批仍待验收，不代签。
