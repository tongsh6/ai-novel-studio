# VS-00M 历史完整主样例

这里只保留 [完整主样例](exchanges/05-full-local-revision.json) 和 [原合成引用映射](fixture-ref-map.json) 供作者阅读；它们来自源基线 `f13ff640`，不是现役产品输入或真实模型证据。原 44 正例、56 反例、拆分阅读视图、84 wire 片段以及全部映射原字节均在 Git `89b44a95e22f0c4902c5dfff5002838b3097b12d` 的本目录树中，旧执行器已退役。

完整设计入口：[VS-00M 历史设计附件](../../../../docs/design/contracts/model-interaction/README.md)；各案例判据见 [覆盖矩阵](../../../../docs/design/acceptance/model-interaction-coverage.md)，当前实现以 VS-00M/VS-00L 与实际产品契约为准。仅历史查阅时可用 `git show 89b44a95e22f0c4902c5dfff5002838b3097b12d:quality/acceptance/fixtures/model-interaction/exchanges/04-explore-loop.json` 读取单文件，无需恢复整套旧资产。引用映射中的旧路径指向该历史包，不是可运行文件依赖。
