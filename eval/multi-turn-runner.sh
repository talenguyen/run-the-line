#!/usr/bin/env zsh
#=============================================================================
# Multi-Turn Agent Runner — drives pi through a conversation until done
#
# Usage: zsh eval/multi-turn-runner.sh run \
#          --skill skills/work-order/SKILL.md \
#          --prompt "Add rate limiting..." \
#          --answers eval/test-prompts/work-order-answers.md \
#          --output-dir eval/runs/work-order/
#
# Answers file format (one per line):
#   Q_PATTERN|ANSWER
#
# Example:
#   Which API|The Express.js API in ~/projects/api-service
#   per.user|Per-user for authenticated
#   sliding|Sliding window
#   off.limit|Don't touch auth middleware
#   anything else|That covers it
#
# The script feeds the prompt, reads agent output, matches against
# Q_PATTERNs, feeds answer, repeats. Stops when:
#   - Agent no longer asks a question (output doesn't end with "?")
#   - Agent explicitly says "stop for approval", "approve?", etc.
#   - All answers exhausted
#   - Max turns reached (default: 10)
#=============================================================================
set +u

PI="${PI:-pi}"
MAX_TURNS="${MAX_TURNS:-10}"
GREEN='\033[0;32m'; YELLOW='\033[0;33m'; DIM='\033[2m'; NC='\033[0m'

skill=""; prompt=""; answers_file=""; output_dir=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    run) shift ;;
    --skill)       skill="$2"; shift 2 ;;
    --prompt)      prompt="$2"; shift 2 ;;
    --answers)     answers_file="$2"; shift 2 ;;
    --output-dir)  output_dir="$2"; shift 2 ;;
    *) echo "Unknown: $1"; exit 1 ;;
  esac
done

if [ -z "$skill" ] || [ -z "$prompt" ] || [ -z "$answers_file" ] || [ -z "$output_dir" ]; then
  echo "Usage: zsh eval/multi-turn-runner.sh run \\"
  echo "  --skill <path> --prompt <text> --answers <file> --output-dir <dir>"
  exit 1
fi

mkdir -p "$output_dir"
session_id="eval-$(date +%s)-$(python3 -c 'import uuid; print(str(uuid.uuid4())[:8])')"

# Load answers
unset ANSWERS 2>/dev/null || true
typeset -gA ANSWERS
while IFS='|' read -r pattern answer; do
  [[ -z "$pattern" || "$pattern" == \#* ]] && continue
  # Strip any quotes from the key (zsh adds display quotes to associative array keys)
  pattern=$(echo "$pattern" | tr -d '"')
  ANSWERS[$pattern]="$answer"
done < "$answers_file"

# Also load prompt from file if it's a path
if [ -f "$prompt" ]; then
  prompt=$(cat "$prompt")
fi

echo "============================================"
echo " Multi-Turn Agent Runner"
echo " Skill:     $(basename $(dirname $skill))"
echo " Session:   ${session_id}"
echo " Max turns: ${MAX_TURNS}"
echo " Answers:   ${#ANSWERS[@]} patterns loaded"
echo " Output:    ${output_dir}"
echo "============================================"

# Full transcript
transcript="${output_dir}/transcript.md"
{
  echo "# Multi-Turn Transcript"
  echo ""
  echo "Skill: $skill"
  echo "Answers file: $answers_file"
  echo "Session: ${session_id}"
  echo ""
} > "$transcript"

# ── Turn 1: initial prompt ──
echo ""
echo -e "${GREEN}[Turn 1]${NC} Initial prompt"
echo ""

current_output=$($PI --print \
  --session-id "$session_id" \
  --append-system-prompt "$skill" \
  "$prompt" 2>&1 || true)

{
  echo "## Turn 1 (user)"
  echo '```'
  echo "$prompt"
  echo '```'
  echo ""
  echo "## Turn 1 (agent)"
  echo '```'
  echo "$current_output"
  echo '```'
  echo ""
} >> "$transcript"

echo -e "${DIM}$current_output${NC}"

# ── Detect if agent is asking a question ──
has_question() {
  local text="$1"
  # Last non-empty line ends with a question mark
  echo "$text" | sed '/^$/d' | tail -1 | grep -q '\?$'
  return $?
}

# ── Find matching answer ──
find_answer() {
  local text="$1"
  # Only search the LAST non-empty line (the actual question)
  local last_line=$(echo "$text" | sed '/^$/d' | tail -1)
  for key in "${(@k)ANSWERS}"; do
    local pattern=$(echo "$key" | tr -d '"')
    if grep -qi "$pattern" <<< "$last_line"; then
      echo "${ANSWERS[$pattern]}"
      return 0
    fi
  done
  return 1
}

# ── Agent finished (produced deliverable, not asking) ──
is_finished() {
  local text="$1"
  local last_line=$(echo "$text" | sed '/^$/d' | tail -1)
  # FIRST: if agent is asking a question, definitely not done
  # Check for question mark anywhere in last few lines
  local last_few=$(echo "$text" | sed '/^$/d' | tail -3)
  if echo "$last_few" | grep -qiE '\?|clarif|question for you|before I (continue|proceed|draft)'; then
    return 1
  fi
  # THEN: check if agent produced a deliverable
  if echo "$text" | grep -qiE 'work order|please review and approve|Done When|stop for approval|proceed to .skills/'; then
    return 0
  fi
  # Has multiple section headers?
  local sections=$(echo "$text" | grep -cE '^(##|###) ' 2>/dev/null || echo 0)
  sections=${sections:-0}
  [ "$sections" -ge 3 ] 2>/dev/null && return 0
  return 1
}

turn=1
used_answers=()

while [ $turn -lt $MAX_TURNS ]; do
  # Check if agent is done
  if is_finished "$current_output"; then
    echo ""
    echo -e "${GREEN}Agent finished at turn ${turn}${NC}"
    break
  fi

  # Find matching answer (redirect to avoid subshell issues with associative arrays)
  find_answer "$current_output" > /tmp/mt-answer.txt 2>/dev/null
  answer=$(cat /tmp/mt-answer.txt 2>/dev/null)
  if [ -z "$answer" ]; then
    echo ""
    echo -e "${YELLOW}No matching answer found for agent question. Stopping.${NC}"
    echo "Agent asked:"
    echo "$current_output" | tail -5
    echo ""
    echo "Available patterns:"
    for p in "${(@k)ANSWERS}"; do
      echo "  $p"
    done
    break
  fi

  # Check if this answer was already used
  if [[ " ${used_answers[@]} " == *" ${answer} "* ]]; then
    echo ""
    echo -e "${YELLOW}Answer already used. Stopping to avoid loop.${NC}"
    break
  fi
  used_answers+=("$answer")

  turn=$((turn + 1))
  echo ""
  echo -e "${GREEN}[Turn ${turn}]${NC} Answer: ${answer}"

  # Feed answer, get next agent output
  current_output=$($PI --print \
    --continue \
    "$answer" 2>&1 || true)

  {
    echo "## Turn ${turn} (user)"
    echo '```'
    echo "$answer"
    echo '```'
    echo ""
    echo "## Turn ${turn} (agent)"
    echo '```'
    echo "$current_output"
    echo '```'
    echo ""
  } >> "$transcript"

  echo -e "${DIM}$current_output${NC}"
done

# ── Write output.md (final agent response) ──
echo "$current_output" > "${output_dir}/output.md"

# ── Write timing ──
python3 -c "
import json, os
char_count = len(open('${output_dir}/transcript.md').read())
json.dump({
    'total_turns': ${turn},
    'total_chars': char_count,
    'total_tokens_estimate': char_count // 4,
}, open('${output_dir}/timing.json', 'w'), indent=2)
"

echo ""
echo "============================================"
echo " Complete: ${turn} turns"
echo " Transcript: ${output_dir}/transcript.md"
echo " Output:     ${output_dir}/output.md"
echo "============================================"
