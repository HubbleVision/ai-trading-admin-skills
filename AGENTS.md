# ai-trading-research-debug-skills

## Skills 布局

| 运行时 | 目录 | 典型安装位置 |
|--------|------|----------------|
| Claude Code | `cc/skills/research-ledger-debug/` | `~/.claude/skills/` |
| OpenClaw | `openclaw/skills/research-ledger-debug/` | `~/.openclaw/workspace/skills/` |

两处 `SKILL.md` 应与 [docs/ops-api.md](docs/ops-api.md) 同步；差异仅工具表述（Bash vs bash）。

## 约束

禁止将 `HUBBLE_ADMIN_KEY` 写入仓库或对话全文。

## 校验

- PR 前：`bash scripts/check-skills.sh`
- 可选联机：`bash scripts/smoke-api.sh`（需环境变量）
