# Scenario Invariants Index

本目录放机器强制的场景化不变量 driver。它们从真实主链入口验证 anti-hardcode / causal binding / input variation，不应被产品代码感知或绕过。

| 文件 | 角色 |
|---|---|
| `main_chain.exs` | I1/I2/I3 共用真实主链入口、作用域订阅与正式交付事件收集，不判断各不变量。 |
| `main_chain_test.exs` | 独立正反例：多次交付、错 run、缺回执及失败/超时。 |
| `run_i1_causal.exs` | I1 因果绑定：artifact item 必须与 Provider 响应字段精确绑定。 |
| `run_i2_variation.exs` | I2 输入差异：语义独立输入产出的 artifact item_id 集合不得重叠。 |
| `run_i3_nonce.exs` | I3 种子贯通：用户输入随机标识符必须出现在最终用户可见 artifact 内容字段。 |
| `run_n_narr.exs` | N-NARR 作者过程叙事绑定：作者可见 reasoning narrative 必须字节绑定到同 run ProviderOutput。 |
| `run_icache_prefix.exs` | I-CACHE-1 prompt 前缀共享：已迁移调用点的 call_pair / 跨 run / 连续两轮请求必须覆盖约定分层边界（VS-00I §7）；2026-11-07 起含 Chat/Anthropic/Responses 三投影的连续轮度量。 |
