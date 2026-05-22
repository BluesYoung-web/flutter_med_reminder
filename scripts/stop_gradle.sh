#!/usr/bin/env bash
# 释放 Gradle 构建锁（多个 flutter/gradlew 同时跑时会冲突）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ANDROID_DIR="$ROOT/android"

echo "停止 Gradle Daemon..."
(cd "$ANDROID_DIR" && ./gradlew --stop) || true

# 结束仍占用本项目 android/.gradle 的进程
if command -v lsof >/dev/null 2>&1; then
  PIDS=$(lsof -t "$ANDROID_DIR/.gradle" 2>/dev/null | sort -u || true)
  if [[ -n "${PIDS:-}" ]]; then
    echo "结束占用 .gradle 的进程: $PIDS"
    kill $PIDS 2>/dev/null || kill -9 $PIDS 2>/dev/null || true
  fi
fi

rm -f "$ANDROID_DIR/.gradle/noVersion/buildLogic.lock" 2>/dev/null || true
echo "完成。请只保留一个构建命令再执行 flutter build appbundle"
