#!/bin/sh
REAL="$(xcrun --find swiftc)"
LOG="$(mktemp)"
"$REAL" "$@" 2>"$LOG"
CODE=$?
cat "$LOG" >&2
if [ $CODE -ne 0 ]; then
  grep -E "error:" "$LOG" | head -n 40 | while IFS= read -r l; do echo "::error::$l"; done
fi
rm -f "$LOG"
exit $CODE
