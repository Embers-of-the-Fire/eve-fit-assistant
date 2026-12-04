## 发生了什么

`/platform/storage/data-sync/sync` 路由每次同步运行只终结一个长连接 WebSocket。该请求未携带 WebSocket 升级头，因此 Worker 以 HTTP 426 拒绝了它。

## 接下来怎么做

请使用同步客户端（`bootstrap/data/d1`，通过 `./x ci release-data d1-sync` 调用）或任何会发送 `Upgrade: websocket` 握手并携带同步令牌的 WebSocket 客户端。
