## 发生了什么

调用 `GET /platform/storage/data-sync/snapshot` 完整性探测时缺少 `server_id` 或 `snapshot_hash`，或 `snapshot_hash` 不是 64 位小写十六进制字符。

## 接下来怎么做

请同时传入两个查询参数，其中快照哈希使用同步上传方所用的 64 位小写十六进制字符串，然后重试探测。
