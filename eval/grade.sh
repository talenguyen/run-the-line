#!/usr/bin/env zsh
#=============================================================================
# Behavioral Auto-Grader + LLM Grader Prompt Generator
#
# Usage: zsh eval/grade.sh <skill> <run-dir>
#   run-dir must contain: transcript.md, output.md (or whatever the skill produces)
#
# Runs auto-grade checks, then outputs an LLM grader prompt for the rest.
#=============================================================================
set -euo pipefail

ASSERTIONS_DIR="${ASSERTIONS_DIR:-eval/assertions}"
GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

skill="${1:-}"
run_dir="${2:-}"

if [ -z "$skill" ] || [ -z "$run_dir" ]; then
  echo "Usage: zsh eval/grade.sh <skill> <run-dir>"
  echo "  run-dir must contain transcript.md + any output files"
  echo ""
  echo "Available skills:"
  ls "$ASSERTIONS_DIR"/*.json 2>/dev/null | xargs -n1 basename | sed 's/.json//' | sort
  exit 1
fi

assertions_file="${ASSERTIONS_DIR}/${skill}.json"
if [ ! -f "$assertions_file" ]; then
  echo "No assertions found for: $skill"
  exit 1
fi

if [ ! -d "$run_dir" ]; then
  echo "Run directory not found: $run_dir"
  exit 1
fi

cd "$run_dir"

echo "============================================"
echo -e " ${BOLD}Behavioral Grade: ${skill}${NC}"
echo " Run dir: $run_dir"
echo "============================================"
echo ""

# ── Auto-grade ──
echo -e "${BOLD}── AUTO checks ──${NC}"
echo ""

auto_pass=0
auto_fail=0
auto_total=0

# Extract auto assertions and run checks
python3 -c "
import json, subprocess, sys, os

with open('${assertions_file}') as f:
    data = json.load(f)

for a in data['assertions']:
    if a.get('grader') != 'auto':
        continue
    
    aid = a['id']
    name = a['name']
    check_cmd = a.get('auto_check', 'true')
    
    # Run the check
    result = subprocess.run(check_cmd, shell=True, capture_output=True, text=True)
    passed = result.returncode == 0
    
    status = 'PASS' if passed else 'FAIL'
    detail = ''
    if not passed:
        detail = result.stderr.strip()[:100] if result.stderr else '(check returned non-zero)'
    
    print(f'  {status} {aid}: {name}')
    if detail:
        print(f'       {detail}')
    
    # Signal pass/fail via exit code accumulation
    if passed:
        sys.stdout.write('PASS\n')
    else:
        sys.stdout.write('FAIL\n')
" 2>&1 | while IFS= read -r line; do
  case "$line" in
    PASS) auto_pass=$((auto_pass+1)); auto_total=$((auto_total+1)) ;;
    FAIL) auto_fail=$((auto_fail+1)); auto_total=$((auto_total+1)) ;;
    *)    echo "$line" ;;
  esac
done

echo ""
auto_score=0
[ "$auto_total" -gt 0 ] && auto_score=$(( auto_pass * 100 / auto_total ))
echo -e "  ${BOLD}Auto score: ${auto_pass}/${auto_total} = ${auto_score}%${NC}"
echo ""

# ── LLM Grader Prompt ──
echo -e "${BOLD}── LLM Grader Prompt ──${NC}"
echo ""
echo "Copy the prompt below and give it to a grader agent."
echo "The grader agent reads the transcript/output and grades each assertion PASS or FAIL."
echo ""
echo "--- CUT HERE ---"
echo ""

python3 -c "
import json

with open('${assertions_file}') as f:
    data = json.load(f)

llm_assertions = [a for a in data['assertions'] if a.get('grader') == 'llm']

print(f'You are a grader agent. Grade the following behavioral assertions for the \"{data[\"skill\"]}\" skill.')
print()
print('## Context')
print(f'Skill: {data[\"skill\"]}')
print(f'Description: {data[\"description\"]}')
print()
print('## Files to read')
print(f'- Transcript: {run_dir}/transcript.md')
print(f'- Output: {run_dir}/output.md (or equivalent output file)')
print()
print('## Assertions to grade')
print()
for i, a in enumerate(llm_assertions, 1):
    print(f'{i}. [{a[\"id\"]}] {a[\"name\"]}')
    print(f'   Check: {a[\"check\"]}')
    print()
print('## Instructions')
print('1. Read the transcript and output files.')
print('2. For each assertion above, grade PASS or FAIL.')
print('3. For each FAIL, include a one-sentence reason and quote evidence from the transcript.')
print('4. Output as JSON:')
print()
print('```json')
print('{')
print('  \"skill\": \"' + data['skill'] + '\",')
print('  \"grades\": [')
for a in llm_assertions:
    print(f'    {{\"id\": \"{a[\"id\"]}\", \"name\": \"{a[\"name\"]}\", \"grade\": \"PASS|FAIL\", \"reason\": \"...\"}},')
print('  ]')
print('}')
print('```')
"

echo ""
echo "--- END PROMPT ---"
echo ""

# ── Combined score estimate ──
total_llm=$(python3 -c "import json; d=json.load(open('${assertions_file}')); print(len([a for a in d['assertions'] if a.get('grader')=='llm']))")
echo -e "${BOLD}Summary:${NC}"
echo "  Auto-graded: ${auto_total} assertions (${auto_pass} pass, ${auto_fail} fail)"
echo "  LLM-graded:  ${total_llm} assertions (run grader prompt)"
echo ""
echo "After LLM grading, run:"
echo "  zsh eval/aggregate-grade.sh ${skill} ${run_dir} <llm-grades.json>"
