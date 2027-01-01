#!/usr/bin/env bash
# Writes .github/copilot-instructions.md from AGENTS.md. Copilot's instructions file cannot import
# another file, so it holds a copy. Run this after every change to AGENTS.md; check-docs.sh fails
# when the two differ.
#
#   sync-agent-instructions.sh           write the file
#   sync-agent-instructions.sh --print   print what it should hold
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
generate() {
  echo "<!-- Generated from AGENTS.md by .github/scripts/sync-agent-instructions.sh. Edit AGENTS.md, not this file. -->"
  echo
  # Links in AGENTS.md start at the repository root; this file is one directory down.
  sed -E 's#\]\(([^)#:/][^):]*)\)#](../\1)#g' AGENTS.md
}
if [ "${1:-}" = --print ]; then generate; else generate > .github/copilot-instructions.md; fi
