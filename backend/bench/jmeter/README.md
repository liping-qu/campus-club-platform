# JMeter 性能压测说明

本目录提供与 [`backend/PERFORMANCE.md`](../../PERFORMANCE.md) 同口径的 **Apache JMeter 5.6** 压测计划，用于非 GUI 批量压测与生成标准 HTML Dashboard 报告。

## 压测场景

| 线程组 | 请求 | 期望状态码 | 验证目标 |
| --- | --- | --- | --- |
| `TG1 - Activity Detail` | `GET /api/activities/1` | `200` | 活动详情读缓存 QPS / P95 / P99 收益 |
| `TG2 - Activity List` | `GET /api/activities?pageNo=1&pageSize=10` | `200` | 列表 JOIN + COUNT 查询的读缓存收益 |
| `TG3 - Cache Penetration` | `GET /api/activities/999999` | `404`（显式断言为成功） | 不存在 ID 的空值标记防缓存穿透效果 |

## 运行方式

前置：已安装 Apache JMeter 5.6+ 并加入 `PATH`，且后端服务已启动（默认 `127.0.0.1:8090`）。

### Linux / macOS

```bash
# 开缓存压测（自动先预热一轮，再跑正式轮并输出 HTML 报告）
bash backend/bench/jmeter/run-jmeter.sh cache-on

# 关缓存对比（以 APP_CACHE_ENABLED=false 重启后端后执行）
bash backend/bench/jmeter/run-jmeter.sh cache-off
```

### Windows PowerShell

```powershell
.\backend\bench\jmeter\run-jmeter.ps1 -Label cache-on
.\backend\bench\jmeter\run-jmeter.ps1 -Label cache-off
```

执行完成后打开 `backend/bench/jmeter/report/<label>/index.html` 查看吞吐量（TPS/QPS）、P50/P90/P95/P99 延迟分布与错误率图表。

## 压测规范（避免失真）

1. **必须预热并丢弃首轮**：本项目实测 JVM JIT 冷启动与稳态 QPS 相差 3.7 倍（1487 vs 5612），脚本已内置预热轮。
2. **必须用非 GUI 模式（`-n`）**：GUI 模式监听器占用内存与 CPU，会导致压测客户端自身成为瓶颈。
3. **横向对比同口径**：开/关缓存切换同一份代码、同并发（32 线程 × ~6000 请求），至少各跑 3 轮比较区间而非单次峰值。
