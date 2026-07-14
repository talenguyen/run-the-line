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
# Usage: zsh eval/optimize-loop.sh <skill> [--max-iters N] [--target-score N]
#=============================================================================
set +u
PI="${PI:-pi}"
SKILLS_DIR="${SKILLS_DIR:-skills}"
MAX_ITERS="${MAX_ITERS:-5}"
TARGET_SCORE="${TARGET_SCORE:-100}"

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; NC='\033[0m'

skill="${1:-}"
[ -z "$skill" ] && { echo "Usage: zsh eval/optimize-loop.sh <skill>"; exit 1; }

skill_file="${SKILLS_DIR}/${skill}/SKILL.md"
[ ! -f "$skill_file" ] && { echo "Skill not found: $skill_file"; exit 1; }

prompt_file="eval/test-prompts/${skill}.md"
answers_file="eval/test-prompts/${skill}-answers.txt"
run_dir="eval/runs/${skill}-opt"

echo "============================================"
echo -e " ${BOLD}Autonomous Optimizer: ${skill}${NC}"
echo " Max iterations: ${MAX_ITERS}"
echo " Target: ${TARGET_SCORE}% behavioral pass"
echo "============================================"

# ── Helpers ──
run_behavioral() {
  local iter=$1
  local rd="${run_dir}/iter-${iter}"
  mkdir -p "$rd"

  echo -e "  ${BOLD}Running behavioral eval...${NC}"

  if [ -f "$answers_file" ]; then
    zsh eval/multi-turn-runner.sh run \
      --skill "$skill_file" \
      --prompt "$(cat "$prompt_file" 2>/dev/null || echo 'Run the skill.')" \
      --answers "$answers_file" \
      --output-dir "$rd" 2>&1 | tail -3
  else
    zsh eval/pi-runner.sh run \
      --skill "$skill_file" \
      --prompt "$prompt_file" \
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
print(d.get('auto_score_pct', 0))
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

# ── Generate fix prompt ──
generate_fix_prompt() {
  local iter=$1
  local failing_file="${run_dir}/iter-${iter}/failing.txt"

  get_failing_assertions "$iter" > "$failing_file"

  cat <<PROMPT
You are fixing a skill file to pass behavioral assertions.

## Skill to fix
${skill_file}

## Current static score
$(get_static_score)/85

## Failing behavioral assertions
$(cat "$failing_file")

## Current SKILL.md
\`\`\`markdown
$(cat "$skill_file")
\`\`\`

## Instructions
1. Read the current SKILL.md above.
2. For each failing assertion, make the MINIMAL change to fix it.
3. Keep the skill concise — prefer deleting over adding.
4. Do NOT wrap output in markdown code blocks. Do NOT add any explanation.
5. Output ONLY the corrected SKILL.md text, starting from the YAML frontmatter (---).
PROMPT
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

prev_score=$baseline_score
best_score=$baseline_score
total_improvement=0

for iter in $(seq 1 $MAX_ITERS); do
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo -e " ${BOLD}ITERATION ${iter}${NC}"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # Generate fix prompt, have pi output corrected SKILL.md, extract and apply
  fix_prompt_file="${run_dir}/fix-prompt-${iter}.md"
  latest=$((iter-1)); while [ ! -f "${run_dir}/iter-${latest}/behavioral-results.json" ] && [ $latest -ge 0 ]; do latest=$((latest-1)); done; generate_fix_prompt $latest > "$fix_prompt_file"

  echo -e "  ${BOLD}Asking pi to fix...${NC}"

  # pi --print outputs a text completion with the fixed SKILL.md
  local fix_output="${run_dir}/fix-output-${iter}.md"
  $PI --print \
    --append-system-prompt "You are fixing a SKILL.md file. Output ONLY the corrected SKILL.md text starting with ---. No markdown code blocks, no explanations, just the raw SKILL.md content." \
    "$(cat "$fix_prompt_file")" \
    > "$fix_output" 2>&1

  # Extract the fixed SKILL.md — find from YAML frontmatter start (---) to end
  local new_skill="${run_dir}/fixed-${iter}.md"
  # Find the first --- line and take everything from there
  awk '/^---$/{found=1} found{print}' "$fix_output" > "$new_skill" 2>/dev/null

  # If extraction empty, use the raw output as fallback (strip any non-SKILL.md prefix)
  if [ ! -s "$new_skill" ]; then
    # Check if output itself looks like SKILL.md (starts with ---)
    if head -1 "$fix_output" | grep -q '^---$'; then
      cp "$fix_output" "$new_skill"
    fi
  fi

  # If extraction produced something, check if it's different
  if [ -s "$new_skill" ] && ! diff -q "$skill_file" "$new_skill" > /dev/null 2>&1; then
    cp "$skill_file" "${skill_file}.bak"
    prev_lines=$(wc -l < "$skill_file" 2>/dev/null || echo 9999)
    cp "$new_skill" "$skill_file"
    echo -e "  ${GREEN}Applied fix ($(wc -l < "$skill_file") lines)${NC}"
  else
    echo -e "  ${YELLOW}pi did not produce a valid fix. Skipping.${NC}"
    continue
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
