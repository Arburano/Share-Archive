#!/usr/bin/env bash
# Runs a command; on failure, re-emits the tail of its output as a GitHub
# error annotation so the reason is visible in the check-run without logs.
# Usage: run-step.sh "<title>" <command> [args...]
set -uo pipefail
title="$1"
shift
log="$(mktemp)"
"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if [ "$status" -ne 0 ]; then
  msg="$(tail -n 40 "$log" | sed -e 's/%/%25/g' | sed -e ':a;N;$!ba;s/\n/%0A/g')"
  echo "::error title=${title} failed::${msg}"
fi
exit "$status"
