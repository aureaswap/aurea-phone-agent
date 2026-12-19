#!/bin/sh
REAL="$(xcrun --find swiftc)"
LOG="$(mktemp)"
"$REAL" "$@" 2>"$LOG"
CODE=$?
cat "$LOG" >&2
if [ $CODE -ne 0 ] && grep -q "error:" "$LOG"; then
  (
    cd "$SRCROOT" 2>/dev/null || cd "$(dirname "$0")/.."
    grep -E "error:" "$LOG" | head -n 60 > build-errors.txt
    git config user.email "ci@local" ; git config user.name "ci"
    git checkout -B build-errors >/dev/null 2>&1
    git add build-errors.txt >/dev/null 2>&1
    git commit -m "build errors [skip ci]" >/dev/null 2>&1
    git push -f origin build-errors >/dev/null 2>&1
  )
fi
rm -f "$LOG"
exit $CODE
