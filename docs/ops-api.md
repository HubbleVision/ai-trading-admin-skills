# Research Ledger Ops API 对接文档

> **只读**接口，供 **Research 验证链排障**（仓库 **ai-trading-research-debug-skills**，skill：`research-ledger-debug`；**Claude Code** 用 `cc/skills/`，**OpenClaw** 用 `openclaw/skills/`）使用：查验证任务列表、评分详情、原始 research record。  
> 面向有密钥的内部研发/运维，**不是**泛化的「admin 控制台」能力。具体包括：按 Agent / round 查看验证任务，以及已完成任务的价格曲线与多维评分详情。

**密钥**：各环境的 `HUBBLE_ADMIN_KEY` 由运维注入（如 Workers Secret / 内部密码库），**不得**写入本仓库或聊天。下列示例用环境变量代替。

## 1. 认证

所有 `/api/ops/*` 端点统一通过 **HTTP header** 鉴权：

| Header | Value |
|--------|-------|
| `X-Hubble-Admin-Key` | 当前环境的 `HUBBLE_ADMIN_KEY`（由运维提供） |

**鉴权行为**：

| 情况 | 返回 |
|------|------|
| 缺失 `X-Hubble-Admin-Key` header | `404 Not Found`（隐身） |
| Header 存在但值不匹配 | `401 { "error": "Unauthorized" }` |
| Header 值匹配 | 正常处理 |

> Admin key 独立于 Market Server 使用的 `HUBBLE_AUTH_KEY`，可独立轮换。请勿将此 key 放入任何前端代码或公开仓库。

## 2. 环境与 Base URL

`<host>` 随 Cloudflare Workers 部署域名而定，通常形如：

| 环境 | 默认 Workers 域 |
|------|----------------|
| staging | `https://research-ledger-staging.<account>.workers.dev` |
| production | `https://research-ledger-prod.<account>.workers.dev` |

如挂了自定义域名，以实际为准。以下所有示例用 `{BASE_URL}` 代替。

## 3. 接口列表

| 方法 | 路径 | 用途 |
|------|------|------|
| GET | `/api/ops/verification/tasks` | 列表 + 多维 filter |
| GET | `/api/ops/verification/tasks/:id` | 单任务完整详情（价格路径 + 评分 + 原始 research record 摘要） |
| GET | `/api/ops/research-records/:id` | 拉取单条 research record 原始内容（含 LLM 原始 analyses） |

### 3.1 `GET /api/ops/verification/tasks`

**用途**：按 Research Agent / 时间 / 状态等维度筛选验证任务列表。

#### Query 参数

| 参数 | 类型 | 说明 |
|------|------|------|
| `agentUrl` | string | Research Agent URL 精确匹配 |
| `symbol` | string | 交易对精确匹配（无斜杠格式，如 `BTCUSDT`） |
| `roundId` | string | PM Agent 决策轮次 ID 精确匹配 |
| `recordId` | string | `research_records.id` 精确匹配（`rc_<roundId>_<endpointId>` 格式） |
| `pmId` | string | 触发该任务的 PM Agent ID（经 `research_records.requested_by_pm_id` 反查） |
| `status` | string | 任务状态，**支持逗号分隔多选**。可选值：`pending` / `running` / `completed` / `failed` |
| `verdict` | string | 最终判定，**支持逗号分隔多选**。可选值：`correct` / `incorrect` |
| `createdAfter` | integer (ms) | 任务创建时间下界（包含） |
| `createdBefore` | integer (ms) | 任务创建时间上界（包含） |
| `verifyAtAfter` | integer (ms) | 验证时间（verifyAt）下界 |
| `verifyAtBefore` | integer (ms) | 验证时间上界 |
| `search` | string | 模糊搜索 `symbol / roundId / agentUrl / agentName`（SQL LIKE） |
| `sort` | string | 排序字段；可选 `createdAt` / `updatedAt` / `dispatchedAt` / `verifyAt` / `finalScore`；默认 `createdAt` |
| `order` | string | `asc` / `desc`；默认 `desc` |
| `page` | integer | 页码，从 1 开始，默认 1 |
| `pageSize` | integer | 每页条数，1–100，默认 20 |

#### Response `200`

```json
{
  "tasks": [
    {
      "id": "vt_round_xxx_ep_yyy_BTCUSDT",
      "researchRecordId": "rc_round_xxx_ep_yyy",
      "roundId": "round_xxx",
      "endpointId": "ep_yyy",
      "researchAgentUrl": "https://research-agent.example.com/analyze",
      "researchAgentName": "Example Research Agent",
      "symbol": "BTCUSDT",
      "exchange": "binance",
      "signal": "bullish",
      "confidence": 0.78,
      "basePrice": 63412.1,
      "decisionTimestamp": 1745000000000,
      "dispatchedAt": 1745000000500,
      "verifyAt": 1745010800000,
      "neutralToleranceBps": null,
      "checkpoints": "[{\"offsetHours\":3,\"description\":\"3h\"}]",
      "totalCheckpoints": 1,
      "status": "completed",
      "workflowInstanceId": "abc123",
      "finalScore": 72.5,
      "finalVerdict": "correct",
      "createdAt": 1745000001000,
      "updatedAt": 1745010900000
    }
  ],
  "total": 137,
  "page": 1,
  "pageSize": 20,
  "totalPages": 7,
  "sort": "createdAt",
  "order": "desc",
  "filters": {
    "agentUrl": "https://research-agent.example.com/analyze",
    "status": ["completed"],
    "createdAfter": 1744000000000,
    "createdBefore": 1745000000000
  }
}
```

#### 错误响应

| 状态 | 情况 |
|------|------|
| `400` | `status` 或 `verdict` 含非法值，返回 `{ "error": "Invalid status values: xxx. Allowed: ..." }` |
| `401` | `X-Hubble-Admin-Key` 不匹配 |
| `404` | `X-Hubble-Admin-Key` 缺失（隐身） |

### 3.2 `GET /api/ops/verification/tasks/:id`

**用途**：获取单个验证任务的完整数据 —— 价格曲线 + 多维评分 + 原始 Research 记录摘要。

#### Path 参数

| 参数 | 类型 | 说明 |
|------|------|------|
| `id` | string | `verification_tasks.id`（形如 `vt_<roundId>_<endpointId>_<symbol>`） |

#### Response `200`

```jsonc
{
  "task": {
    "id": "vt_round_xxx_ep_yyy_BTCUSDT",
    "researchRecordId": "rc_round_xxx_ep_yyy",
    "roundId": "round_xxx",
    "endpointId": "ep_yyy",
    "researchAgentUrl": "https://research-agent.example.com/analyze",
    "symbol": "BTCUSDT",
    "exchange": "binance",
    "signal": "bullish",          // bullish | bearish | neutral
    "confidence": 0.78,
    "basePrice": 63412.1,           // 决策时刻的锚定价（Ledger 基于 dispatchedAt/decisionTimestamp 拉取）
    "decisionTimestamp": 1745000000000,
    "dispatchedAt": 1745000000500,
    "verifyAt": 1745010800000,      // 计划验证时间
    "neutralToleranceBps": null,
    "checkpoints": "[{...}]",       // JSON string
    "totalCheckpoints": 1,
    "status": "completed",           // pending | running | completed | failed
    "workflowInstanceId": "abc123",
    "finalScore": 72.5,              // 0..100
    "finalVerdict": "correct",       // correct | incorrect
    "createdAt": 1745000001000,
    "updatedAt": 1745010900000
  },
  "results": [
    {
      "id": "vr_xxx_0",
      "taskId": "vt_round_xxx_ep_yyy_BTCUSDT",
      "checkpointIndex": 0,
      "scheduledAt": 1745010800000,
      "executedAt": 1745010900000,
      "selectedTimeframe": "5m",      // 自动选择的 K 线周期：1m|5m|15m|1h|4h|1d
      "klinesData": "[{\"open\":..,\"high\":..,\"low\":..,\"close\":..,\"volume\":..,\"timestamp\":..}]",
      "basePrice": 63412.1,
      "startPrice": 63412.1,
      "endPrice": 63901.55,            // 精确 1m K 线 close，用于方向判定
      "priceChange": 0.00772,           // (endPrice - basePrice) / basePrice
      "maxAbsoluteDeviation": 0.00921,  // 路径中离 basePrice 最远的幅度
      "directionScore": 10,              // 方向门控（0 或 >0；0 分会把 composite 拉为 0）
      "magnitudeScore": 68.4,            // 0..100
      "maxDrawdown": 0.00203,            // 最大反向回撤，比值
      "trendStrength": 0.63,             // 顺势 K 线占比
      "pathEfficiency": 0.72,            // 有利区间占比（字段名 pathEfficiency 对应 favorableZoneRatio）
      "compositeScore": 72.5,            // 加权总分，0..100
      "verdict": "correct",
      "error": null,
      "scoringVersion": "v2",            // 评分算法版本
      "createdAt": 1745010900100
    }
  ],
  "record": {
    "id": "rc_round_xxx_ep_yyy",
    "researchAgentUrl": "https://research-agent.example.com/analyze",
    "researchAgentName": "Example Research Agent",
    "requestedByPmId": "pm-uuid-1234",   // PM Agent ID
    "roundId": "round_xxx",
    "endpointId": "ep_yyy",
    "symbols": ["BTCUSDT"],
    "exchange": "binance",
    "prompt": "custom prompt or null",
    "dispatchedAt": 1745000000500,
    "respondedAt": 1745000001200,
    "latencyMs": 700,
    "analyses": [
      {
        "symbol": "BTCUSDT",
        "signal": "bullish",
        "confidence": 0.78,
        "reasoning": "Research Agent 的完整推理文本 ...",
        "summary": "短摘要",
        "timeframe": "3h",
        "decisionTimestamp": 1745000000000,
        "neutralToleranceBps": null,
        "verificationCheckpoints": [
          { "offsetHours": 3, "description": "3h" }
        ]
      }
    ]
  }
}
```

若验证任务对应的 `research_records` 行已被清理，`record` 会是 `null`。

#### 评分字段说明（results[n]）

| 字段 | 含义 |
|------|------|
| `directionScore` | **方向门控**。终点价格方向与 signal 不符即为 `0`（会使 `compositeScore` 被钳为 0） |
| `magnitudeScore` | **幅度评分**，权重 0.25。0–10 bps 区间线性升至 50；10–100 bps 线性升至 100 |
| `maxDrawdown` | 价格路径中最大反向回撤（无符号比值） |
| `trendStrength` | 顺势 K 线占比（0–1） |
| `pathEfficiency` | 收盘价处于 basePrice 有利方向的 K 线占比（0–1） |
| `compositeScore` | 综合加权分（0–100），`≥ 50` → `correct`，否则 `incorrect` |

#### K 线数据（`klinesData`）

`klinesData` 为 JSON string，解析后是一个数组：

```jsonc
[
  {
    "open":       63410.2,
    "high":       63502.5,
    "low":        63380.1,
    "close":      63491.8,
    "volume":     12.34,
    "timestamp":  1745000000000   // K 线开始时间 (ms)
  },
  ...
]
```

`selectedTimeframe` 标识 K 线周期（根据验证时间跨度自动选择，保证 ≥10 个数据点）。

### 3.3 `GET /api/ops/research-records/:id`

**用途**：当已知 `researchRecordId` 时，直接拉取原始 research record（含 LLM 完整 analyses）。

#### Response `200`

形状与 `verification/tasks/:id` 响应里的 `record` 字段一致（`ResearchRecord`）。

## 4. 常见接入流程

### 4.1 某 agent 最近 7 天所有已完成 + 失败任务

```
GET {BASE_URL}/api/ops/verification/tasks
  ?agentUrl=https%3A%2F%2Fresearch-agent.example.com%2Fanalyze
  &status=completed,failed
  &createdAfter=1744000000000
  &createdBefore=1745000000000
  &page=1&pageSize=100
```

### 4.2 按任务列表获取完整详情

遍历上一步响应的 `tasks[i].id` → 请求 `GET /api/ops/verification/tasks/:id`。

### 4.3 想看某轮 PM 决策的全部 Research 结果

```
GET {BASE_URL}/api/ops/verification/tasks?roundId=round_xxx
```

每条 `task.researchRecordId` 可进一步调 `/api/ops/research-records/:id` 拿到 LLM 原始推理。

### 4.4 想看某个 PM Agent 所有决策依据的 Research 任务

```
GET {BASE_URL}/api/ops/verification/tasks?pmId=<pmId>&status=completed
```

## 5. 示例（curl）

```bash
BASE_URL="https://research-ledger-staging.<account>.workers.dev"
# 从运维渠道导出，勿提交： export HUBBLE_ADMIN_KEY='...'
: "${HUBBLE_ADMIN_KEY:?set HUBBLE_ADMIN_KEY}"

# 1) 列表：某 agent 最近已完成的任务，按 finalScore 倒序
curl -sS -G "$BASE_URL/api/ops/verification/tasks" \
  -H "X-Hubble-Admin-Key: $HUBBLE_ADMIN_KEY" \
  --data-urlencode "agentUrl=https://research-agent.example.com/analyze" \
  --data-urlencode "status=completed" \
  --data-urlencode "sort=finalScore" \
  --data-urlencode "order=desc" \
  --data-urlencode "pageSize=50"

# 2) 详情
curl -sS "$BASE_URL/api/ops/verification/tasks/vt_round_xxx_ep_yyy_BTCUSDT" \
  -H "X-Hubble-Admin-Key: $HUBBLE_ADMIN_KEY"

# 3) 原始 research record
curl -sS "$BASE_URL/api/ops/research-records/rc_round_xxx_ep_yyy" \
  -H "X-Hubble-Admin-Key: $HUBBLE_ADMIN_KEY"
```

## 6. 速率 / 缓存

- 所有 `/api/ops/*` 端点走 Cloudflare Workers 同一实例，读 D1 数据库。
- 列表分页最大 `pageSize=100`，单次请求 SQL 会走 `idx_vt_agent_url` / `idx_vt_status` / `idx_vt_dispatched_at` 等索引；时间范围 + agentUrl 的组合过滤推荐。
- `pmId` filter 使用 `research_records` 的 subquery，无专用索引，数据量大时会偏慢；推荐组合时间范围使用。

## 7. 术语

| 术语 | 说明 |
|------|------|
| **pmId** | PM Agent 实例 ID（UUID，Market Server 下发） |
| **roundId** | 格式 `round_<pmId>_<timestamp>_<random>`，PM Agent 每次决策的轮次 ID |
| **endpointId** | 一轮 dispatch 中区分不同 research endpoint 的 ID |
| **researchRecordId** | 格式 `rc_<roundId>_<endpointId>` |
| **verification_task.id** | 格式 `vt_<roundId>_<endpointId>_<symbol>` |
| **basePrice** | 决策时刻的锚定价（取 `decisionTimestamp` 或 `dispatchedAt` 之前最后一根已闭合 1m K 线 close） |
| **verifyAt** | 计划的验证时刻 = `decisionTimestamp + checkpoint.offsetHours * 3600_000`；Ledger 会在此时间之后额外等待 3 分钟再评分，确保 K 线已落盘 |

## 8. 变更与反馈

如需新增 filter 维度或新的查询入口，请联系 Research Ledger 维护方。
