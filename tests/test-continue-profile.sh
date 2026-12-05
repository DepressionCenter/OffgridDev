#!/usr/bin/env bash
# This file is part of OffgridDev.
# Summary: Verify Continue profile publication in isolated directories.
# Copyright © 2026 The Regents of the University of Michigan. GNU GPL v3 or later.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/bin" "$fixture/profile"
# Exercise the publication block without starting Docker or accessing a personal profile.
sed -n '/^# Preserve either supported profile/,/^echo "Continue config written to:"/p' \
  "$root/scripts/offgriddev-start.sh" > "$fixture/publish.sh"
test -s "$fixture/publish.sh"
export CONTINUE_DIR="$fixture/profile"
export CONTINUE_CONFIG="$CONTINUE_DIR/config.yaml" CONTINUE_TEMP="$fixture/generated"
export PATH="$fixture/bin:$PATH"
printf '#!/bin/sh\nexit 1\n' > "$fixture/bin/ln"
chmod +x "$fixture/bin/ln"
publish() {
  printf 'models: []\n' > "$CONTINUE_TEMP"
  bash -e "$fixture/publish.sh"
}
publish
grep -qx 'models: \[\]' "$CONTINUE_CONFIG"
printf 'custom: true\n' > "$CONTINUE_CONFIG"
publish
grep -qx 'custom: true' "$CONTINUE_CONFIG"
grep -qx 'models: \[\]' "$CONTINUE_DIR/offgriddev.config.yaml"
rm "$CONTINUE_CONFIG"
printf '{"models":[]}\n' > "$CONTINUE_DIR/config.json"
publish
test ! -e "$CONTINUE_CONFIG"
grep -Fqx '{"models":[]}' "$CONTINUE_DIR/config.json"
rm "$CONTINUE_DIR/config.json"
mkdir "$CONTINUE_CONFIG"
if publish; then exit 1; fi
test -d "$CONTINUE_CONFIG"
rmdir "$CONTINUE_CONFIG"
# A failed copy must not leave a partial profile that masks subsequent first runs.
printf '#!/bin/sh\nprintf partial\nexit 1\n' > "$fixture/bin/cat"
chmod +x "$fixture/bin/cat"
if publish; then exit 1; fi
test ! -e "$CONTINUE_CONFIG"
