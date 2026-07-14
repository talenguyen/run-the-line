#!/usr/bin/env zsh
#=============================================================================
# Behavioral Auto-Grader + LLM Grader Prompt Generator
#
# Usage: zsh eval/grade.sh <skill> <run-dir>
#   run-dir must contain: transcript.md, output.md
#=============================================================================
set -euo pipefail

ASSERTIONS_DIR="${ASSERTIONS_DIR:-eval/assertions}"
GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

skill="${1:-}"
run_dir="${2:-}"

if [ -z "$skill" ] || [ -z "$run_dir" ]; then
  echo "Usage: zsh eval/grade.sh <skill> <run-dir>"
  exit 1
fi

# Resolve absolute paths
project_root=$(cd "$(dirname "$0")" && pwd)
assertions_file="${project_root}/assertions/${skill}.json"
run_dir=$(cd "$run_dir" 2>/dev/null && pwd || echo "$run_dir")

if [ ! -f "$assertions_file" ]; then
  echo "No assertions found for: $skill"
  echo "Looked in: $assertions_file"
  exit 1
fi

if [ ! -d "$run_dir" ]; then
  echo "Run directory not found: $run_dir"
  exit 1
fi

echo "============================================"
echo -e " ${BOLD}Behavioral Grade: ${skill}${NC}"
echo " Run dir: $run_dir"
echo "============================================"
echo ""

# ── Auto-grade using Python ──
echo -e "${BOLD}── AUTO checks ──${NC}"
echo ""

python3 << PYEOF
import json, subprocess, sys, os

assertions_file = '${assertions_file}'
run_dir = '${run_dir}'

with open(assertions_file) as f:
    data = json.load(f)

auto_pass = 0
auto_fail = 0

for a in data['assertions']:
    if a.get('grader') != 'auto':
        continue
    
    aid = a['id']
    name = a['name']
    check_cmd = a.get('auto_check', 'true')
    
    result = subprocess.run(check_cmd, shell=True, capture_output=True, text=True, cwd=run_dir)
    passed = result.returncode == 0
    
    status = 'PASS' if passed else 'FAIL'
    print(f'  {status} {aid}: {name}')
    
    if not passed:
        detail = result.stderr.strip()[:120] if result.stderr else '(check returned non-zero)'
        print(f'       {detail}')
    
    if passed:
        auto_pass += 1
    else:
        auto_fail += 1

auto_total = auto_pass + auto_fail
auto_score = (auto_pass * 100 // auto_total) if auto_total > 0 else 0
print()
print(f'  Auto score: {auto_pass}/{auto_total} = {auto_score}%')
print()

# Save for aggregate
with open(os.path.join(run_dir, 'auto-grades.json'), 'w') as f:
    json.dump({
        'pass': auto_pass,
        'fail': auto_fail,
        'total': auto_total,
        'score_pct': auto_score
    }, f)

PYEOF

# ── LLM Grader Prompt ──
echo ""
echo -e "${BOLD}── LLM Grader Prompt ──${NC}"
echo ""

cat > /tmp/grade-llm-prompt.py << 'ENDPY'
import json, sys

assertions_file = sys.argv[1]
run_dir = sys.argv[2]

with open(assertions_file) as f:
    data = json.load(f)

llm_assertions = [a for a in data['assertions'] if a.get('grader') == 'llm']

if not llm_assertions:
    print("All assertions are auto-gradable. No LLM grader needed.")
else:
    print("Copy the prompt below and give it to a grader sub-agent.")
    print()
    print("--- CUT HERE ---")
    print()
    print(f'You are a grader agent. Grade behavioral assertions for the "{data["skill"]}" skill.')
    print()
    print('## Files to read')
    print(f'- Transcript: {run_dir}/transcript.md')
    print(f'- Output: {run_dir}/output.md')
    print()
    print('## Assertions to grade')
    print()
    for i, a in enumerate(llm_assertions, 1):
        print(f'{i}. [{a["id"]}] {a["name"]}')
        print(f'   {a["check"]}')
        print()
    print('## Instructions')
    print('1. Read the transcript and output files.')
    print('2. For each assertion, grade PASS or FAIL with one-sentence reason.')
    print('3. Output as JSON:')
    print()
    print('```json')
    print('{')
    print(f'  "skill": "{data["skill"]}",')
    print('  "grades": [')
    for a in llm_assertions:
        print(f'    {{"id": "{a["id"]}", "name": "{a["name"]}", "grade": "PASS|FAIL", "reason": "..."}},')
    print('  ]')
    print('}')
    print('```')
    print()
    print("--- END PROMPT ---")
ENDPY

python3 /tmp/grade-llm-prompt.py "$assertions_file" "$run_dir"

echo ""
total_llm=$(python3 -c "import json; d=json.load(open('${assertions_file}')); print(len([a for a in d['assertions'] if a.get('grader')=='llm']))")
echo -e "${BOLD}Summary:${NC} ${total_llm} assertions need LLM grader."
echo "Run: zsh eval/aggregate-grade.sh ${skill} ${run_dir} [llm-grades.json]"
