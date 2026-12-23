# NovelWeb

桌面 sidecar 的 HTTP/Channel 接入层。负责真实作用域解析、作者提交和查询路由、状态通知及作者安全投影，不另实现作品业务事务、模型编排或独立持久回执账。

- [Router](lib/novel_web/router.ex)：HTTP 入口。
- [WorkspaceChannel](lib/novel_web/channels/workspace_channel.ex)：作品/会话订阅，主输入、作者问答、运行控制、正式提交后的通知与回执回查；实时活动来自应用层唯一 owner，不重新写入历史。
- [WorkSessionsController](lib/novel_web/controllers/work_sessions_controller.ex)：同书会话创建、搜索、历史分页、只读投影；新会话以真实独立身份创建。
- [WorksController](lib/novel_web/controllers/works_controller.ex)：作品管理及只读资料。
- [ProviderController](lib/novel_web/controllers/provider_controller.ex)：模型配置及可用性；[SystemController](lib/novel_web/controllers/system_controller.ex)：应用退出；[OriginPolicy](lib/novel_web/origin_policy.ex) / [CorsPlug](lib/novel_web/plugs/cors_plug.ex)：本机访问边界。

当前端到端协议以 [工作台 UI 契约](../../docs/design/07-workbench-ui-contract.md) 为准，旧多轨运行补拉、独立采纳入口与重议协议不再属于现行消费面。

测试从 [workspace_channel_test.exs](test/novel_web/channels/workspace_channel_test.exs)、[work_sessions_controller_test.exs](test/novel_web/controllers/work_sessions_controller_test.exs)、[works_controller_test.exs](test/novel_web/controllers/works_controller_test.exs) 等实际入口验证。资源授权与退出按 [AGENTS.md](../../AGENTS.md)。
