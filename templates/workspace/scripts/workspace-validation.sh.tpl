#!/bin/bash
# workspace-validation.sh - Enforce workspace structure compliance

set -e

WORKSPACE="{{WORKSPACE_DIR}}"
OBSIDIAN="{{OBSIDIAN_VAULT}}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

echo "════════════════════════════════════════════════════════════════"
echo "WORKSPACE STRUCTURE VALIDATION"
echo "════════════════════════════════════════════════════════════════"
echo ""

APPROVED_CORE=(
  "AGENTS.md"
  "SOUL.md"
  "POLICIES.md"
  "IDENTITY.md"
  "USER.md"
  "MEMORY.md"
  "ARCHIVE.md"
  "DECISIONS.md"
  "TEAM.md"
  "TEAM-SUMMARY.md"
)

# OpenClaw 2026.9 does not read these. Doctor archives them.
RETIRED_CORE=(
  "HEARTBEAT.md"
  "TOOLS.md"
)

# Created later by dreaming or the operator. Not required at seed time.
OPTIONAL_CORE=(
  "DREAMS.md"
)

APPROVED_FOLDERS=(
  "memory"
  "_archived"
  "scripts"
  "skills"
)

IGNORED_FOLDERS=(
  ".git"
  ".secrets"
  ".clawhub"
  ".openclaw"
  ".tmp"
  ".obsidian"
)

echo "CHECK 1: Verify core files exist"
for file in "${APPROVED_CORE[@]}"; do
  if [ -f "$WORKSPACE/$file" ]; then
    echo "  OK $file"
  else
    echo "  MISSING: $file"
    ERRORS=$((ERRORS + 1))
  fi
done
echo ""

echo "CHECK 1b: Retired bootstrap files"
for file in "${RETIRED_CORE[@]}"; do
  if [ -f "$WORKSPACE/$file" ]; then
    echo "  WARNING: $file is retired. Run: openclaw doctor --fix"
    WARNINGS=$((WARNINGS + 1))
  else
    echo "  OK $file absent"
  fi
done
echo ""

echo "CHECK 2: No extra MD files in workspace root"
EXTRA_COUNT=0
while IFS= read -r -d '' file; do
  BASENAME=$(basename "$file")
  found=0
  for approved in "${APPROVED_CORE[@]}" "${RETIRED_CORE[@]}" "${OPTIONAL_CORE[@]}"; do
    if [ "$BASENAME" = "$approved" ]; then
      found=1
      break
    fi
  done
  if [ $found -eq 0 ]; then
    echo "  UNAUTHORIZED: $BASENAME"
    ERRORS=$((ERRORS + 1))
    EXTRA_COUNT=$((EXTRA_COUNT + 1))
  fi
done < <(find "$WORKSPACE" -maxdepth 1 -name "*.md" -type f -print0)

if [ $EXTRA_COUNT -eq 0 ]; then
  echo "  OK No extra MD files in root"
fi
echo ""

echo "CHECK 3: Verify only approved folders exist"
if [ -d "$WORKSPACE" ]; then
  for dir in "$WORKSPACE"/*/; do
    [ -d "$dir" ] || continue
    item=$(basename "$dir")
    ignored=0
    for skip in "${IGNORED_FOLDERS[@]}"; do
      if [ "$item" = "$skip" ]; then
        ignored=1
        break
      fi
    done
    if [ $ignored -eq 1 ]; then
      echo "  skip $item/ (ignored)"
      continue
    fi
    found=0
    for approved in "${APPROVED_FOLDERS[@]}"; do
      if [ "$item" = "$approved" ]; then
        found=1
        break
      fi
    done
    if [ $found -eq 1 ]; then
      echo "  OK $item/"
    else
      echo "  UNAUTHORIZED FOLDER: $item/"
      ERRORS=$((ERRORS + 1))
    fi
  done
fi
echo ""

echo "CHECK 4: Obsidian structure doc exists"
if [ -f "$OBSIDIAN/Operations/openclaw-workspace-structure.md" ]; then
  echo "  OK Operations/openclaw-workspace-structure.md"
else
  echo "  WARNING: Missing Obsidian structure reference"
  WARNINGS=$((WARNINGS + 1))
fi
echo ""

echo "════════════════════════════════════════════════════════════════"
if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
  echo -e "${GREEN}WORKSPACE STRUCTURE COMPLIANT${NC}"
  exit 0
elif [ $ERRORS -eq 0 ]; then
  echo -e "${YELLOW}OK (with $WARNINGS warning(s))${NC}"
  exit 0
else
  echo -e "${RED}NONCOMPLIANT ($ERRORS error(s), $WARNINGS warning(s))${NC}"
  exit 1
fi
