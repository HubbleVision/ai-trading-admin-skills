# OpenClaw 安装说明

本仓库的 OpenClaw 变体位于 **`openclaw/skills/`**。与 **Claude Code** 使用的 **`cc/skills/`** 内容对齐，仅表述上适配 OpenClaw（例如强调 `bash` 工具）；**接口与环境变量一致**。

## 环境变量（必填）

```bash
export RESEARCH_LEDGER_BASE_URL="https://research-ledger-staging.<account>.workers.dev"
export HUBBLE_ADMIN_KEY="..."   # 勿提交、勿打印
```

## 安装 skill（推荐 symlink）

OpenClaw 通常从运行用户下加载 skills：

```bash
mkdir -p ~/.openclaw/workspace/skills
cd /path/to/ai-trading-research-debug-skills
ln -sfn "$(pwd)/openclaw/skills/research-ledger-debug" \
  ~/.openclaw/workspace/skills/research-ledger-debug
```

若以 **root** 或其它用户运行 OpenClaw，把目标目录换成该用户下的 `~/.openclaw/workspace/skills/`。

## 验证

```bash
BASE="${RESEARCH_LEDGER_BASE_URL%/}"
curl -sS --fail-with-body -G "$BASE/api/ops/verification/tasks" \
  -H "X-Hubble-Admin-Key: $HUBBLE_ADMIN_KEY" \
  --data-urlencode "pageSize=1"
```

更多字段与错误码见 [docs/ops-api.md](docs/ops-api.md)。
