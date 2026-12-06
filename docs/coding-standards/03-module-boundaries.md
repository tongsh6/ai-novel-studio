# 模块边界

模块和 App 必须有清晰的职责界限，禁止跨边界引用。

## 3.1 App 间依赖（AGENTS.md 强制规则）

参见 `AGENTS.md` 中的「架构约束」章节。编译期强制，违反即编译失败。

**简记**：`novel_web → novel_application → {novel_agent, novel_domain} → novel_foundation`

## 3.2 模块规模治理

行数是**代理指标**，不是合格判据；本质判据是**职责与变更理由**。直接按源头判据进行职责审查和治理决定，遵循 [04 — 错误处理](04-error-handling.md) 的先追源头原则。

### 3.2.1 源头判据：一个模块一个变更理由

新增逻辑前先问落点：

- 模块能否用一句话说明职责？新增逻辑属于该职责吗？
- 两个任务同时修改它时，变更理由是否独立？
- 是否已有同一规则或职责的唯一 owner？是否产生重复真源、循环依赖或跨层耦合？
- 拆分能否减少独立理解、修改、测试的成本，还是只增加接口、跳转和协作成本？

优先复用真实 owner；确有独立职责且无合适 owner 时才新增模块。大文件或小文件均须审查实际职责；不得以行数代替定性判断。

### 3.2.2 按需规模证据

2026-11-29 作者裁决已取消仅凭行数判定架构不合格的规则；2026-12-06 按研发阶段代码必要性收敛原则进一步退役自动规模扫描、历史比较基线、增长公式与豁免登记。行数、改动频率仍可按需用 `wc -l`、`git diff`、`git log` 作为定位线索，不维护专用扫描器、定期规模报告或阈值门禁。原真实架构检查与产品验证不变。

- 禁止机械压缩、删除语义注释/空行、合并无关代码、_impl 式搬运或为凑数字增加无真实消费者的抽象。

### 3.2.3 职责审查与治理决定

在现有任务记录/变更 review 中，对已发现职责问题的模块及已明确纳入任务范围的存量文件记录实际职责、变更理由、调用者/依赖、具体问题及证据、处理决定、验证方式。真实职责混杂、重复真源、错误层级、循环依赖或有证据的维护性缺陷必须治理；若独立问题需要后续任务，须明确原责任及退出条件，不能借工具退役自行结案。

高内聚模块可保留；小而职责混杂的模块仍须治理。文案 SSOT、契约样本、纯数据聚合按实际职责审查，不为合理聚合新增豁免或平行处置台账。

### 3.2.4 拆分模式库

| 文件类型 | 拆分方向 |
|---|---|
| GenServer / Channel | 状态机与命令处理分离：纯状态转移函数模块 + 按动作域拆 process/handler 模块；Channel 的 `handle_in` 分派保持薄 |
| Application 服务（编排） | 用例编排与领域规则分离：编排模块只做 step 排序/预算/错误传播，领域判定下沉为纯函数模块 |
| Workflow（`agent_run_flows/*`） | 按阶段拆 step 模块，共享 `AuthoringSession`/结果契约；不要复制会话状态 |
| Repository / Ecto | 按聚合根或查询域拆；事务边界留在唯一入口 |
| React 组件 | 容器（数据/副作用 hooks）与渲染子组件分离；文案留在 `copy.ts`，不随组件拆散 |

### 3.2.5 其他规模指标

| 指标 | 建议 | 说明 |
|------|------|------|
| 单个函数行数 | 20 行 | 超过提取子函数；CRAP < 10 由 ub-mode crapper 管理（Elixir 当前无工具覆盖） |
| 函数参数数 | 4 个 | 超过用 Map 或 Struct |
| public 函数数 | 12 个 | 模块对外契约规模；明显超过通常意味着多个职责 |

存量拆分按「变更频率 × 规模」排序，登记为独立架构债务任务，不与功能 slice 混做。

## 3.3 模块内聚

同一模块内的所有公有函数应在同一抽象层级上操作同一概念：

```elixir
# BAD — 混合了兴趣点计算和存储
def calculate_interest(principal, rate), do: principal * rate
def save_to_db(result), do: Repo.insert(result)

# GOOD — 职责分离
defmodule InterestCalculator do
  def calculate(principal, rate), do: principal * rate
end
defmodule InterestRepository do
  def save(result), do: Repo.insert(result)
end
```

## 3.4 循环依赖

禁止模块间相互引用。如果出现双向引用，提取共同依赖到新模块。

```elixir
# BAD — A 引用 B，B 引用 A
defmodule A, do: def run, do: B.work()
defmodule B, do: def work, do: A.run()

# GOOD — 提取公共协议
defmodule Protocol, do: @callback run()
defmodule A, do: def run, do: Protocol.run()
defmodule B, do: def work, do: Protocol.run()
```

## 3.5 文件与模块一致性

- 一个文件只定义一个主模块（可包含同模块的私有子模块）
- 文件名必须与主模块名的最后一段一致（`NovelApplication.TurnService` → `turn_service.ex`）
