#!/usr/bin/env zsh
#=============================================================================
# End-to-End Behavioral Eval Runner
#
# Spawns a headless agent with the skill, captures output, auto-grades,
# optionally spawns LLM grader, aggregates. Zero human touch.
#
# Usage: zsh eval/run-eval.sh <skill> [test-prompt-file]
#        zsh eval/run-eval.sh --all           # run all 8 skills
#        zsh eval/run-eval.sh --dry <skill>   # print what would run, don't run
#
# Prerequisites:
#   - AGENT_CMD env var or 'agent' on PATH (configurable below)
#   - Agent must accept: --skill <path> --prompt <file> --output <dir>
#=============================================================================
set -euo pipefail

SKILLS_DIR="${SKILLS_DIR:-skills}"
ASSERTIONS_DIR="${ASSERTIONS_DIR:-eval/assertions}"
AGENT_CMD="${AGENT_CMD:-agent}"  # override with your agent CLI
OUTPUT_DIR="${OUTPUT_DIR:-eval/runs}"
GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

mkdir -p "$OUTPUT_DIR"

# ── Agent protocol ─────────────────────────────────────────────────────────
# Your agent CLI must support this interface.
# If it doesn't, set AGENT_CMD to a wrapper script.
#
# Interface:
#   $AGENT_CMD run \
#     --skill <path-to-SKILL.md> \
#     --prompt <path-to-prompt.md> \
#     --output-dir <dir> \
#     --headless
#
# Expected output in <dir>/:
#   transcript.md  — full conversation
#   output.md      — final output (or whatever the skill produces)
#   timing.json    — {total_tokens, duration_ms}

check_agent() {
  if ! command -v "${AGENT_CMD%% *}" &>/dev/null; then
    echo -e "${RED}Agent CLI not found: ${AGENT_CMD}${NC}"
    echo "Set AGENT_CMD env var to your headless agent command."
    echo ""
    echo "Examples:"
    echo "  export AGENT_CMD='claude --headless'"
    echo "  export AGENT_CMD='python3 eval/agent-runner.py'"
    echo "  export AGENT_CMD='pi run --sub-agent'"
    exit 1
  fi
}

# ── Dry run: show what would happen ────────────────────────────────────────
dry_run() {
  local skill=$1
  local prompt_file="${2:-eval/test-prompts/${skill}.md}"

  echo -e "${BOLD}DRY RUN: ${skill}${NC}"
  echo ""
  echo "Would run:"
  echo "  \$AGENT_CMD run \\"
  echo "    --skill skills/${skill}/SKILL.md \\"
  echo "    --prompt ${prompt_file} \\"
  echo "    --output-dir ${OUTPUT_DIR}/${skill}/"
  echo ""
  echo "Then auto-grade:"
  echo "  zsh eval/grade.sh ${skill} ${OUTPUT_DIR}/${skill}/"
  echo ""

  python3 -c "
import json, os
f = 'eval/assertions/${skill}.json'
d = json.load(open(f))
auto = sum(1 for a in d['assertions'] if a.get('grader')=='auto')
llm = sum(1 for a in d['assertions'] if a.get('grader')=='llm')
print(f'Assertions: {auto} auto-grade, {llm} LLM-grade (spawn grader sub-agent)')
" 2>/dev/null
}

# ── Run one eval ───────────────────────────────────────────────────────────
run_one() {
  local skill=$1
  local prompt_file="${2:-eval/test-prompts/${skill}.md}"

  if [ ! -f "$prompt_file" ]; then
    echo -e "${RED}Prompt file not found: ${prompt_file}${NC}"
    echo "Create test prompts in eval/test-prompts/<skill>.md"
    return 1
  fi

  local run_dir="${OUTPUT_DIR}/${skill}"

  echo "============================================"
  echo -e " ${BOLD}Running: ${skill}${NC}"
  echo " Agent:  ${AGENT_CMD}"
  echo " Output: ${run_dir}"
  echo "============================================"

  # 1. Spawn agent
  echo ""
  echo -e "${BOLD}[1/3] Spawning agent...${NC}"
  mkdir -p "$run_dir"

  ${=AGENT_CMD} run \
    --skill "skills/${skill}/SKILL.md" \
    --prompt "$prompt_file" \
    --output-dir "$run_dir" \
    --headless 2>&1 | tee "${run_dir}/agent.log"

  # Verify output
  if [ ! -f "${run_dir}/transcript.md" ]; then
    echo -e "${RED}Agent did not produce transcript.md${NC}"
    echo "Check ${run_dir}/agent.log"
    return 1
  fi

  # 2. Auto-grade
  echo ""
  echo -e "${BOLD}[2/3] Auto-grading...${NC}"
  zsh eval/grade.sh "$skill" "$run_dir" 2>&1 | tee "${run_dir}/auto-grade.log"

  # 3. LLM-grade (spawn grader sub-agent)
  echo ""
  echo -e "${BOLD}[3/3] Spawning LLM grader sub-agent...${NC}"

  # Generate grader prompt
  local grader_prompt_file="${run_dir}/grader-prompt.md"
  zsh eval/grade.sh "$skill" "$run_dir" 2>&1 | \
    awk '/--- CUT HERE ---/{found=1; next} /--- END PROMPT ---/{exit} found' \
    > "$grader_prompt_file"

  if [ -s "$grader_prompt_file" ]; then
    local grader_output="${run_dir}/llm-grades.json"

    ${=AGENT_CMD} run \
      --prompt "$grader_prompt_file" \
      --output-dir "${run_dir}/grader" \
      --headless 2>&1 | tee "${run_dir}/grader.log"

    # Extract JSON from grader output
    grep -A9999 '```json' "${run_dir}/grader/output.md" 2>/dev/null | \
      grep -B9999 '```' | head -n -1 > "$grader_output" 2>/dev/null || true

    if [ -s "$grader_output" ]; then
      # 4. Aggregate
      echo ""
      echo -e "${BOLD}Aggregating final score...${NC}"
      zsh eval/aggregate-grade.sh "$skill" "$run_dir" "$grader_output"
    else
      echo -e "${YELLOW}LLM grader did not produce valid JSON. Using auto-only score.${NC}"
      zsh eval/aggregate-grade.sh "$skill" "$run_dir"
    fi
  else
    echo -e "${GREEN}All assertions are auto-gradable. No LLM grader needed.${NC}"
    zsh eval/aggregate-grade.sh "$skill" "$run_dir"
  fi
}

# ── Main ──
case "${1:-}" in
  --dry)
    skill="${2:-}"
    [ -z "$skill" ] && { echo "Usage: $0 --dry <skill>"; exit 1; }
    dry_run "$skill"
    ;;
  --all)
    check_agent
    local total=0 passed=0
    for f in "$ASSERTIONS_DIR"/*.json; do
      skill=$(basename "$f" .json)
      prompt="eval/test-prompts/${skill}.md"
      if [ -f "$prompt" ]; then
        run_one "$skill" "$prompt"
        total=$((total+1))
      else
        echo -e "${YELLOW}Skip ${skill}: no test prompt (create eval/test-prompts/${skill}.md)${NC}"
      fi
    done
    echo ""
    echo "Ran ${total} evals. Results in ${OUTPUT_DIR}/"
    ;;
  *)
    skill="${1:-}"
    [ -z "$skill" ] && {
      echo "Usage: zsh eval/run-eval.sh <skill> [prompt-file]"
      echo "       zsh eval/run-eval.sh --all"
      echo "       zsh eval/run-eval.sh --dry <skill>"
      echo ""
      echo "Set AGENT_CMD to your headless agent command."
      exit 1
    }
    check_agent
    run_one "$skill" "${2:-}"
    ;;
esac
