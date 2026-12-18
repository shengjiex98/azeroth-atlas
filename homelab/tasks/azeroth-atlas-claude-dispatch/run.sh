#!/usr/bin/env bash
# Homelab's wrapper holds the flags, so both servers stay defined once. The
# deploy digest covers only this directory: after an edit to that wrapper,
# restart this unit by hand.
set -euo pipefail
exec bash "$STACK_DIR/tasks/claude-dispatch/run.sh"
