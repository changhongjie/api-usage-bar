#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="$ROOT_DIR/.build/model-checks"

export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX15.4.sdk}"
export CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/clang-module-cache"

swiftc \
  -parse-as-library \
  "$ROOT_DIR/Sources/APIUsageBar/Models/ProviderID.swift" \
  "$ROOT_DIR/Sources/APIUsageBar/Models/ProviderConfiguration.swift" \
  "$ROOT_DIR/Sources/APIUsageBar/Models/UsageMetric.swift" \
  "$ROOT_DIR/Sources/APIUsageBar/Models/UsageSnapshot.swift" \
  "$ROOT_DIR/Sources/APIUsageBar/Support/BillingCycle.swift" \
  "$ROOT_DIR/Tests/ModelChecks/main.swift" \
  -o "$OUTPUT"

"$OUTPUT"
