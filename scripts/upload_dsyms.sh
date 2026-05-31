#!/usr/bin/env bash
# 上传 dSYM 到 Sentry 以符号化崩溃栈。
# 前置：brew install getsentry/tools/sentry-cli
# 环境变量：SENTRY_ORG / SENTRY_PROJECT / SENTRY_AUTH_TOKEN
# 用法：scripts/upload_dsyms.sh <path-to-.xcarchive 或 dSYMs 目录>
set -euo pipefail

DSYM_PATH="${1:-}"
if [[ -z "$DSYM_PATH" ]]; then
  echo "用法: $0 <path-to-.xcarchive 或 dSYMs 目录>" >&2
  exit 1
fi
: "${SENTRY_ORG:?需设置 SENTRY_ORG}"
: "${SENTRY_PROJECT:?需设置 SENTRY_PROJECT}"
: "${SENTRY_AUTH_TOKEN:?需设置 SENTRY_AUTH_TOKEN}"

sentry-cli debug-files upload --include-sources \
  -o "$SENTRY_ORG" -p "$SENTRY_PROJECT" "$DSYM_PATH"
