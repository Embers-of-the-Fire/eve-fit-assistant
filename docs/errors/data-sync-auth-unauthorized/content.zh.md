## 发生了什么

数据同步 Worker 拒绝了该请求，因为 `Authorization` 承载令牌与 Worker 配置的 `SYNC_TOKEN` 密钥不匹配。

## 接下来怎么做

请确认客户端令牌（`efa.dev.toml` 中的 `[d1].token`、`--token` 参数或 CI 密钥 `D1_SYNC_TOKEN`）与 Worker 的 `SYNC_TOKEN` 密钥一致，然后重新运行同步。
