#!/usr/bin/env zsh
#=============================================================================
# Autonomous Skill Optimizer — full closed loop
#
# 1. Run behavioral eval → get failing assertions
# 2. Spawn pi sub-agent to fix the SKILL.md
# 3. Run static score → verify no regression
# 4. Run behavioral eval again → check improvement
# 5. Keep (commit) if better, revert if not
# 6. Repeat until all assertions pass or max iterations
#
# Usage: zsh eval/optimize-loop.sh <skill> [--auto] [--max-iters=N] [--target-score=N]
#=============================================================================
set +u
PI="${PI:-pi}"
SKILLS_DIR="${SKILLS_DIR:-skills}"
MAX_ITERS="${MAX_ITERS:-5}"
TARGET_SCORE="${TARGET_SCORE:-100}"

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; NC='\033[0m'

AUTO_MODE="${AUTO_MODE:-0}"

# Parse flags
skill=""
for arg in "$@"; do
  case "$arg" in
    --auto) AUTO_MODE=1 ;;
    --max-iters=*) MAX_ITERS="${arg#*=}" ;;
    --target-score=*) TARGET_SCORE="${arg#*=}" ;;
    *) [ -z "$skill" ] && skill="$arg" ;;
  esac
done

[ -z "$skill" ] && { echo "Usage: zsh eval/optimize-loop.sh <skill> [--auto] [--max-iters=N] [--target-score=N]"; exit 1; }

skill_file="${SKILLS_DIR}/${skill}/SKILL.md"
[ ! -f "$skill_file" ] && { echo "Skill not found: $skill_file"; exit 1; }

# Resolve project root (parent of eval/)
project_root=$(cd "$(dirname "$0")" && pwd)

prompt_file="eval/test-prompts/${skill}.md"
answers_file="eval/test-prompts/${skill}-answers.txt"
run_dir="eval/runs/${skill}-opt"

echo "============================================"
echo -e " ${BOLD}Autonomous Optimizer: ${skill}${NC}"
echo " Max iterations: ${MAX_ITERS}"
echo " Target: ${TARGET_SCORE}% behavioral pass"
echo "============================================"

# ── Helpers ──
# Skills that need a target project fixture
NEEDS_FIXTURE="setup-line run-task inspect make-tasks"

prepare_fixture() {
  local rd=$1
  local fixture="${project_root}/fixtures/minimal-project"
  if [ -d "$fixture" ]; then
    cp -r "$fixture"/* "$rd"/ 2>/dev/null || true
    cp -r "$fixture"/.gitignore "$rd"/ 2>/dev/null || true
    (cd "$rd" && git init -q && git add -A && git commit -q -m "initial fixture" 2>/dev/null || true)
  fi
}

run_behavioral() {
  local iter=$1
  local rd="${run_dir}/iter-${iter}"
  mkdir -p "$rd"

  echo -e "  ${BOLD}Running behavioral eval...${NC}"

  # Prepare fixture for skills that need a target project
  if echo "$NEEDS_FIXTURE" | grep -qw "$skill"; then
    prepare_fixture "$rd"
    echo "  Fixture prepared: $rd"
  fi

  # Expand ${PROJECT_DIR} in prompt
  local prompt_text
  if [ -f "$prompt_file" ]; then
    prompt_text=$(cat "$prompt_file" | sed "s|\${PROJECT_DIR}|$rd|g")
  else
    prompt_text="Run the skill."
  fi

  if [ -f "$answers_file" ]; then
    zsh eval/multi-turn-runner.sh run \
      --skill "$skill_file" \
      --prompt "$prompt_text" \
      --answers "$answers_file" \
      --output-dir "$rd" 2>&1 | tail -3
  else
    # Write prompt to temp file so pi-runner can read it
    local tmp_prompt="${rd}/_prompt.txt"
    echo "$prompt_text" > "$tmp_prompt"
    zsh eval/pi-runner.sh run \
      --skill "$skill_file" \
      --prompt "$tmp_prompt" \
      --output-dir "$rd" 2>&1 | tail -3
  fi
}

get_behavioral_score() {
  local rd="${run_dir}/iter-${1}"
  local results_file="${rd}/behavioral-results.json"

  # Run grade + aggregate if results don't exist
  if [ ! -f "$results_file" ]; then
    zsh eval/grade.sh "$skill" "$rd" > /dev/null 2>&1
    zsh eval/aggregate-grade.sh "$skill" "$rd" > /dev/null 2>&1
  fi

  if [ -f "$results_file" ]; then
    python3 -c "
import json
d = json.load(open('$results_file'))
print(d.get('score_pct', d.get('auto_score_pct', 0)))
" 2>/dev/null || echo "0"
  else
    echo "0"
  fi
}

get_static_score() {
  zsh eval/score.sh 2>&1 | grep 'TOTAL (auto)' | sed 's/\x1b\[[0-9;]*m//g' | grep -oE '[0-9]+' | head -1 || echo "0"
}

get_failing_assertions() {
  local rd="${run_dir}/iter-${1}"
  local results_file="${rd}/behavioral-results.json"

  if [ ! -f "$results_file" ]; then
    echo "No results yet"
    return
  fi

  python3 -c "
import json
d = json.load(open('$results_file'))
for r in d.get('results', []):
    if r['grade'] == 'FAIL':
        print(f\"  [{r['id']}] {r['name']}\")
        if r.get('reason'):
            print(f\"       Reason: {r['reason']}\")
" 2>/dev/null
}

# ── Main Loop ──
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " ITERATION 0: BASELINE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Run baseline
run_behavioral 0
zsh eval/grade.sh "$skill" "${run_dir}/iter-0" > /dev/null 2>&1

baseline_score=$(get_behavioral_score 0)
static_before=$(get_static_score)

echo ""
echo "Baseline behavioral: ${baseline_score}%"
echo "Baseline static:     ${static_before}/85"
echo ""
echo "Failing assertions:"
get_failing_assertions 0

# Save initial backup
cp "$skill_file" "${skill_file}.bak" 2>/dev/null || true

prev_score=$baseline_score
best_score=$baseline_score
total_improvement=0

for iter in $(seq 1 $MAX_ITERS); do
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo -e " ${BOLD}ITERATION ${iter}${NC}"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # Show failing assertions from last run
  local latest=$((iter-1))
  while [ ! -f "${run_dir}/iter-${latest}/behavioral-results.json" ] && [ $latest -ge 0 ]; do
    latest=$((latest-1))
  done

  echo ""
  echo -e " ${BOLD}Failing assertions (from iter-${latest}):${NC}"
  get_failing_assertions $latest
  echo ""
  
  # Save backup for potential revert
  cp "$skill_file" "${skill_file}.bak"
  prev_lines=$(wc -l < "$skill_file" 2>/dev/null || echo 9999)

  if [ "$AUTO_MODE" -eq 1 ]; then
    # Auto-fix using skill-fixer.py via pi
    local results_file="${run_dir}/iter-${latest}/behavioral-results.json"

    if [ ! -f "$results_file" ]; then
      echo -e "  ${YELLOW}No behavioral results to fix from. Skipping.${NC}"
      continue
    fi

    echo -e "  ${BOLD}Auto-fixing with pi...${NC}"
    local fixed_file="${skill_file}.fixed"
    python3 "${project_root}/skill-fixer.py" fix \
      --skill "$skill_file" \
      --results "$results_file" \
      --output "$fixed_file" \
      --via-pi 2>&1 | tail -5

    if [ ! -f "$fixed_file" ] || [ ! -s "$fixed_file" ]; then
      echo -e "  ${RED}Skill fixer produced empty output. Skipping.${NC}"
      rm -f "$fixed_file"
      continue
    fi

    # Replace the skill file with the fixed version
    mv "$fixed_file" "$skill_file"
    echo -e "  ${GREEN}Auto-fix applied.${NC}"
  else
    echo -e " ${YELLOW}>>> Fix these in ${skill_file} now. Press Enter when done.${NC}"
    read -r _

    # Check if file actually changed
    if [ ! -f "${skill_file}.bak" ] || diff -q "$skill_file" "${skill_file}.bak" > /dev/null 2>&1; then
      echo -e "  ${YELLOW}No changes detected. Skipping iteration.${NC}"
      continue
    fi
    echo -e "  ${GREEN}Changes detected.${NC}"
  fi

  # Verify static score didn't regress
  static_after=$(get_static_score)
  if [ "$static_after" -lt "$static_before" ]; then
    echo -e "  ${RED}Static score regressed: ${static_before} → ${static_after}. Reverting.${NC}"
    mv "${skill_file}.bak" "$skill_file"
    continue
  fi
  rm "${skill_file}.bak"

  # Run behavioral eval again
  run_behavioral "$iter"
  zsh eval/grade.sh "$skill" "${run_dir}/iter-${iter}" > /dev/null 2>&1
  new_score=$(get_behavioral_score "$iter")

  echo ""
  echo -e "  Behavioral: ${prev_score}% → ${new_score}%"

  if [ "$new_score" -gt "$prev_score" ]; then
    delta=$((new_score - prev_score))
    total_improvement=$((total_improvement + delta))
    echo -e "  ${GREEN}IMPROVED +${delta}%${NC}"

    git add "$skill_file"
    git commit -m "opt-${skill}-iter${iter}: fix behavioral assertions (+${delta}%, now ${new_score}%)" \
      > /dev/null 2>&1

    prev_score=$new_score
    [ "$new_score" -gt "$best_score" ] && best_score=$new_score
  elif [ "$new_score" -eq "$prev_score" ]; then
    # Simpler code with same score = keep
    local new_lines=$(wc -l < "$skill_file" 2>/dev/null || echo 9999)
    if [ "$new_lines" -lt "$prev_lines" ] 2>/dev/null; then
      echo -e "  ${GREEN}Simpler (same score). Keeping.${NC}"
      git add "$skill_file"
      git commit -m "opt-${skill}-iter${iter}: simplify (same score ${new_score}%)" > /dev/null 2>&1
    else
      echo -e "  ${YELLOW}No improvement. Reverting.${NC}"
      git checkout -- "$skill_file"
    fi
  else
    echo -e "  ${RED}Regressed. Reverting.${NC}"
    git checkout -- "$skill_file"
    prev_score=$new_score  # don't update — keep previous best
  fi

  # Check if all assertions pass
  if [ "$new_score" -ge "$TARGET_SCORE" ]; then
    echo ""
    echo -e "  ${GREEN}Target reached: ${new_score}% ≥ ${TARGET_SCORE}%${NC}"
    break
  fi

  # No improvement for 2 iterations → stop
  if [ "$iter" -ge 3 ] && [ "$total_improvement" -eq 0 ]; then
    echo ""
    echo -e "  ${YELLOW}Stuck — no improvement in 3 iterations. Stopping.${NC}"
    break
  fi
done

echo ""
echo "============================================"
echo -e " ${BOLD}OPTIMIZATION COMPLETE: ${skill}${NC}"
echo " Baseline: ${baseline_score}%"
echo " Best:     ${best_score}%"
echo " Delta:    +$((best_score - baseline_score))%"
echo " Iterations: ${iter}"
echo "============================================"
