#!/usr/bin/env bash
# This file is part of OffgridDev. Regression checks for model-settings preflight.
# Copyright © 2026 The Regents of the University of Michigan. GNU GPL v3 or later.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture"/{bin,config,scripts}
cp "$root/scripts/offgriddev-start.sh" "$fixture/scripts/"
cp "$root/config/supported-model-settings.txt" "$fixture/config/"
printf '#!/bin/sh\ntouch "$DOCKER_CALLED"\nexit 1\n' > "$fixture/bin/docker"
chmod +x "$fixture/bin/docker"
export DOCKER_CALLED="$fixture/docker-called"
export PATH="$fixture/bin:$PATH"

check_rejection() {
  if bash "$fixture/scripts/offgriddev-start.sh" > "$fixture/log" 2>&1; then return 1; fi
  grep -Fq -- "$1" "$fixture/log"
  test ! -e "$DOCKER_CALLED"
}

mkdir "$fixture/config/models.env"
check_rejection "Cannot read model settings"
rmdir "$fixture/config/models.env"
printf '# Test\r\nENABLE_GEMMA3_1BB=1\r\n' > "$fixture/config/models.env"
check_rejection "Unknown model setting ENABLE_GEMMA3_1BB at $fixture/config/models.env:2"

# The two launchers and the allowlist must describe the same model switches.
for launcher in "$root/scripts/offgriddev-start.sh" "$root/scripts/offgriddev-start.ps1"; do
  grep -Eo '\$ENABLE_[A-Z0-9_]+' "$launcher" | cut -c2- | sort -u > "$fixture/flags"
  sort "$fixture/config/supported-model-settings.txt" | diff - "$fixture/flags"
done
