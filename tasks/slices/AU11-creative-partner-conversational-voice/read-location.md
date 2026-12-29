# AU11 · 定位要写的章节和续读规则

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　05 查目录、选位置。对照跳写、空章位和已有空章，读上章不切换写作目标。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="reading-tools-delivery"></a>

### AU11-3 · 定位、读证与续查怎样支撑修改

**四层落实与验收**　作者指定写第六章，主创先查第五章，再改为跳写。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创分清写作位置和参考位置，能在缺纲时起笔。 | 查前章后仍写第六章。只讨论时不占位置。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [05](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) 分开浏览和明确选位，续页仅沿 [分页](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor) 约定。 | 同卷空位、已有空章、已有正文给出不同后续选择，核位时不逼填题名。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 按当前卷章结构和所指对象给位置、已有题名及选位变化。 | 浏览、选位、跳写后逐次核实际选项，作者不用抄内部编号。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 动笔前按目录版本核位置，提交时复核影响落点的变化。 | 插章导致旧位置失效时给重查路径。只读目录不建章，不改原目标。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　用同一目录对照顺写、跳写和临时插章。查 [17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 实发目标、拟建预览及采用后目录，核没有重复建章。

**2026-12-28 复核，实施 todo。** 依[§17 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#reading-tool-instructions)与[统一续读](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)，从真实当次请求和后继读写使用入手。复用已有分页，逐页核对范围和实际读到的内容。相同目的已取得同版有效依据时不增加机械往返。

| 作者场景 | 第一步与接续 | 验收与反例 |
|---|---|---|
| 05 查目录或选位 | 沿现行 chapters、structure、stats 与[章位核定](first-draft.md#new-prose-instructions)对照。只查前文、明确换位、卷后开篇和沿稿分开核 | 取材不换目标，空章位、空章和正文不能混用。核位不要求题名。05 的沿稿值不预选 18B 或指定手改版 |
| 所有分页入口 | 先用 06、07、08 对照各自真实翻页，再随 01、05、09、20、25A、25B 迁移，检查同版、同条件、同权限和停止原因 | 续页只传该工具给出的 cursor。未读不能说没有，换版本不拼页。跨页读到的正文必须能按原段取用，不能让主创再配对页号与技术标识。时间关系与读段资格由 [B54](../B54-continuity-time-and-state/capture.md#time-relation-instructions)同验 |
