# ai-trading-research-debug-skills

Research **验证链排障**用的 Agent Skill：**`research-ledger-debug`**（调用 Research Ledger 只读 **`/api/ops/*`**）。

**OpenClaw** 与 **Claude Code（Claude）** 各有一份变体，目录不同、语义一致；详见下文「二者区别」。

| 文档 / 入口 | 说明 |
|-------------|------|
| [docs/ops-api.md](docs/ops-api.md) | HTTP 认证、参数、响应、示例 |
| [OPENCLAW.md](OPENCLAW.md) | OpenClaw 安装与环境变量 |
| `cc/skills/research-ledger-debug/SKILL.md` | **Claude Code** |
| `openclaw/skills/research-ledger-debug/SKILL.md` | **OpenClaw** |

## OpenClaw 与 Claude Code 有什么区别？

- **安装路径不同**：OpenClaw 一般为 `~/.openclaw/workspace/skills/`；Claude Code 一般为 `~/.claude/skills/`。
- **SKILL.md 几乎相同**：本仓库里 OpenClaw 版多写了「用 bash 工具跑 curl」等提示，避免运行时工具名不一致；**调用的 API 与环境变量相同**。
- 若你只维护一份文件，请以 **`docs/ops-api.md`** 为契约，两处 `SKILL.md` 同步更新。

## 安装：OpenClaw（优先）

见 **[OPENCLAW.md](OPENCLAW.md)**。

```bash
mkdir -p ~/.openclaw/workspace/skills
ln -sfn "/path/to/ai-trading-research-debug-skills/openclaw/skills/research-ledger-debug" \
  ~/.openclaw/workspace/skills/research-ledger-debug
```

## 安装：Claude Code（Claude）

```bash
mkdir -p ~/.claude/skills
ln -sfn "/path/to/ai-trading-research-debug-skills/cc/skills/research-ledger-debug" \
  ~/.claude/skills/research-ledger-debug
```

## 安装：Cursor（可选）

少数人在 Cursor 里用项目/全局 skills 时，可与 **Claude Code 同源**链同一条：

```bash
mkdir -p ~/.cursor/skills
ln -sfn "/path/to/ai-trading-research-debug-skills/cc/skills/research-ledger-debug" \
  ~/.cursor/skills/research-ledger-debug
```

## 环境变量

```bash
export RESEARCH_LEDGER_BASE_URL="https://research-ledger-staging.<account>.workers.dev"
export HUBBLE_ADMIN_KEY="..."
```

版本见 [VERSION](VERSION)。
