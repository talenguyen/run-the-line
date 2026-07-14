#!/usr/bin/env zsh
#=============================================================================
# Behavioral Scoring Tool
# Usage: zsh eval/behavioral-score.sh <skill-name>
#        zsh eval/behavioral-score.sh --all
#
# Loads behavioral assertions for a skill and presents them as a
# checklist for human review after an agent run.
#=============================================================================
set -euo pipefail

ASSERTIONS_DIR="${ASSERTIONS_DIR:-eval/assertions}"
GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

score_behavioral() {
  local skill=$1
  local file="${ASSERTIONS_DIR}/${skill}.json"

  if [ ! -f "$file" ]; then
    echo "No assertions found for skill: $skill"
    echo "Available: $(ls ${ASSERTIONS_DIR}/*.json 2>/dev/null | xargs -n1 basename | sed 's/.json//' | tr '\n' ' ')"
    return 1
  fi

  echo "============================================"
  echo -e " ${BOLD}Behavioral Score: ${skill}${NC}"
  echo "============================================"
  echo ""

  # Parse assertions from JSON (simple grep-based, no jq dependency)
  local names=()
  local checks=()
  local types=()

  # Extract assertion names
  while IFS= read -r line; do
    names+=("$line")
  done < <(grep '"name":' "$file" | sed 's/.*"name": "//;s/"[,\s]*$//')

  # Extract checks
  while IFS= read -r line; do
    checks+=("$line")
  done < <(grep '"check":' "$file" | sed 's/.*"check": "//;s/"[,\s]*$//')

  # Extract types
  while IFS= read -r line; do
    types+=("$line")
  done < <(grep '"type":' "$file" | sed 's/.*"type": "//;s/"[,\s]*$//')

  local total=${#names[@]}
  local pass=0 fail=0

  echo "Review the agent run output and mark each assertion:"
  echo "  [y] = PASS   [n] = FAIL   [s] = SKIP (not applicable)"
  echo ""

  for i in {1..$total}; do
    local idx=$((i-1))
    echo -e "${BOLD}[${i}/${total}]${NC} ${names[$idx]}"
    echo -e "  ${DIM}Check: ${checks[$idx]}${NC}"
    echo -e "  ${DIM}Type: ${types[$idx]}${NC}"
    echo -n "  PASS? [y/n/s]: "
    read -r answer
    case "$answer" in
      y|Y) echo -e "  ${GREEN}→ PASS${NC}"; pass=$((pass+1)) ;;
      n|N) echo -e "  ${RED}→ FAIL${NC}"; fail=$((fail+1)) ;;
      *)   echo -e "  ${YELLOW}→ SKIP${NC}" ;;
    esac
    echo ""
  done

  local scored=$((pass + fail))
  local score=0
  [ "$scored" -gt 0 ] && score=$(( pass * 100 / scored ))

  echo "============================================"
  echo -e " ${BOLD}Behavioral Score: ${skill}${NC}"
  echo "  Pass:  ${GREEN}${pass}${NC}"
  echo "  Fail:  ${RED}${fail}${NC}"
  echo "  Skip:  $((total - pass - fail))"
  echo "  Score: ${score}% (${pass}/${scored} graded)"
  echo "============================================"
}

print_checklist() {
  local skill=$1
  local file="${ASSERTIONS_DIR}/${skill}.json"

  if [ ! -f "$file" ]; then
    echo "No assertions found for skill: $skill"
    return 1
  fi

  echo "## Behavioral Assertions: ${skill}"
  echo ""

  local count=0
  while IFS= read -r line; do
    count=$((count+1))
    local name=$(echo "$line" | sed 's/.*"name": "//;s/"[,\s]*$//')
    echo "- [ ] ${count}. ${name}"
  done < <(grep '"name":' "$file")

  echo ""
  echo "Read full check descriptions in: ${ASSERTIONS_DIR}/${skill}.json"
}

# ── Main ──
case "${1:-}" in
  --all)
    echo "# Behavioral Assertions — All Skills"
    echo ""
    for f in ${ASSERTIONS_DIR}/*.json; do
      skill=$(basename "$f" .json)
      print_checklist "$skill"
      echo ""
    done
    echo "---"
    echo "Run 'zsh eval/behavioral-score.sh <skill>' for interactive scoring."
    ;;
  --checklist)
    skill="${2:-}"
    [ -z "$skill" ] && { echo "Usage: $0 --checklist <skill>"; exit 1; }
    print_checklist "$skill"
    ;;
  *)
    skill="${1:-}"
    [ -z "$skill" ] && { echo "Usage: zsh eval/behavioral-score.sh <skill>"; echo "       zsh eval/behavioral-score.sh --all"; echo "       zsh eval/behavioral-score.sh --checklist <skill>"; exit 1; }
    score_behavioral "$skill"
    ;;
esac
