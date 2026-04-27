#!/usr/bin/env bash
# 本地 / CI：校验 Skill 文件存在、frontmatter、与 VERSION 约定一致。无需 API 密钥。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CC_SKILL="cc/skills/research-ledger-debug/SKILL.md"
OC_SKILL="openclaw/skills/research-ledger-debug/SKILL.md"
DOCS="docs/ops-api.md"
VERSION_FILE="VERSION"

err() { echo "check-skills: $*" >&2; exit 1; }

[[ -f "$CC_SKILL" ]] || err "missing $CC_SKILL"
[[ -f "$OC_SKILL" ]] || err "missing $OC_SKILL"
[[ -f "$DOCS" ]] || err "missing $DOCS"
[[ -f "$VERSION_FILE" ]] || err "missing $VERSION_FILE"

ver="$(tr -d ' \t\r\n' <"$VERSION_FILE")"
[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || err "VERSION must be semver x.y.z, got: $ver"

for f in "$CC_SKILL" "$OC_SKILL"; do
  head -n 5 "$f" | grep -q '^---$' || err "$f: missing YAML frontmatter opener"
  grep -q '^name: research-ledger-debug$' "$f" || err "$f: expected name: research-ledger-debug"
  grep -q '^description:' "$f" || err "$f: missing description:"
done

# 两条变体都应覆盖三条路由（与 docs/ops-api 一致）
for f in "$CC_SKILL" "$OC_SKILL"; do
  grep -q '/api/ops/verification/tasks' "$f" || err "$f: missing tasks list path"
  grep -q '/api/ops/research-records/' "$f" || err "$f: missing research-records path"
done

# ops-api 文档应仍指向本仓库 skill 布局
grep -q 'cc/skills' "$DOCS" || err "$DOCS: mention cc/skills for Claude Code"
grep -q 'openclaw/skills' "$DOCS" || err "$DOCS: mention openclaw/skills for OpenClaw"

echo "check-skills: OK (version $ver)"
