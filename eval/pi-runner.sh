#!/usr/bin/env zsh
#=============================================================================
# Pi Agent Runner — adapts pi CLI to the eval agent protocol
#
# Usage: zsh eval/pi-runner.sh run --skill <path> --prompt <path> --output-dir <dir>
#
# Uses pi in --print mode (non-interactive) with the skill as system prompt.
#=============================================================================
set -euo pipefail

PI="${PI:-pi}"
skill=""
prompt=""
output_dir=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    run) shift ;;
    --skill)    skill="$2"; shift 2 ;;
    --prompt)   prompt="$2"; shift 2 ;;
    --output-dir) output_dir="$2"; shift 2 ;;
    --headless) shift ;;  # pi --print is always headless
    *) echo "Unknown: $1"; exit 1 ;;
  esac
done

if [ -z "$skill" ] || [ -z "$prompt" ] || [ -z "$output_dir" ]; then
  echo "Usage: zsh eval/pi-runner.sh run --skill <path> --prompt <path> --output-dir <dir>"
  exit 1
fi

mkdir -p "$output_dir"

skill_name=$(basename $(dirname "$skill"))
prompt_text=$(cat "$prompt")
skill_text=$(cat "$skill")

echo "Pi Runner: $skill_name"
echo "Skill: $skill"
echo "Prompt: $prompt"
echo "Output: $output_dir"

# Record start time
start=$(python3 -c "import time; print(int(time.time()*1000))")

# Run pi with skill as appended system prompt, prompt as message
$PI --print \
    --append-system-prompt "$skill" \
    "$prompt_text" \
    > "${output_dir}/transcript.md" 2>&1

# Record end time
end=$(python3 -c "import time; print(int(time.time()*1000))")
duration=$((end - start))

# Estimate tokens (rough: 1 token ≈ 4 chars)
char_count=$(wc -c < "${output_dir}/transcript.md" | tr -d ' ')
token_estimate=$((char_count / 4))

# Write output.md (same as transcript for single-turn)
cp "${output_dir}/transcript.md" "${output_dir}/output.md"

# Write timing
python3 -c "
import json
json.dump({
    'total_tokens': ${token_estimate},
    'duration_ms': ${duration},
    'total_duration_seconds': round(${duration}/1000, 1)
}, open('${output_dir}/timing.json', 'w'), indent=2)
"

echo "Done in ${duration}ms (~${token_estimate} tokens)"
echo "Transcript: ${output_dir}/transcript.md"
