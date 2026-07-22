#!/usr/bin/env zsh
#=============================================================================
# Aggregate Behavioral Grades — combines auto + LLM grades into final score
#=============================================================================
set -euo pipefail

ASSERTIONS_DIR="${ASSERTIONS_DIR:-eval/assertions}"

skill="${1:-}"
run_dir="${2:-}"
llm_grades_file="${3:-}"

if [ -z "$skill" ] || [ -z "$run_dir" ]; then
  echo "Usage: zsh eval/aggregate-grade.sh <skill> <run-dir> [llm-grades.json]"
  exit 1
fi

project_root=$(cd "$(dirname "$0")" && pwd)
assertions_file="${project_root}/assertions/${skill}.json"

cat > /tmp/aggregate-grade.py << ENDPY
import json, os, subprocess, sys

assertions_file = sys.argv[1]
run_dir = sys.argv[2]
llm_grades_file = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] else None
project_root = sys.argv[4] if len(sys.argv) > 4 else os.path.dirname(run_dir)

with open(assertions_file) as f:
    data = json.load(f)

llm_grades = {}
if llm_grades_file and os.path.exists(llm_grades_file):
    with open(llm_grades_file) as f:
        lg = json.load(f)
    for g in lg.get('grades', []):
        llm_grades[g['id']] = g

results = []
auto_pass = 0
auto_fail = 0
auto_total = 0

for a in data['assertions']:
    aid = a['id']
    name = a['name']
    grader = a.get('grader', 'llm')
    
    if grader == 'auto':
        auto_total += 1
        cmd = a.get('auto_check', 'true')
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, cwd=run_dir, env={**os.environ, 'PROJECT_ROOT': project_root})
        passed = result.returncode == 0
        if passed:
            auto_pass += 1
        else:
            auto_fail += 1
        results.append({
            'id': aid, 'name': name,
            'grade': 'PASS' if passed else 'FAIL',
            'grader': 'auto',
            'reason': '' if passed else (result.stderr.strip()[:100] if result.stderr else 'check failed')
        })
    elif grader == 'llm' and aid in llm_grades:
        g = llm_grades[aid]
        results.append({
            'id': aid, 'name': name,
            'grade': g.get('grade', 'UNGRADED'),
            'grader': 'llm',
            'reason': g.get('reason', '')
        })
    elif grader == 'llm':
        results.append({
            'id': aid, 'name': name,
            'grade': 'UNGRADED', 'grader': 'llm',
            'reason': 'LLM grades not provided'
        })

total = len(results)
graded = [r for r in results if r['grade'] != 'UNGRADED']
passed = [r for r in graded if r['grade'] == 'PASS']
failed = [r for r in graded if r['grade'] == 'FAIL']

score = (len(passed) * 100 // len(graded)) if graded else 0
auto_score = (auto_pass * 100 // auto_total) if auto_total > 0 else 0

print('============================================')
print(f' Behavioral Grade: {data["skill"]}')
print(f' Run dir: {run_dir}')
print('============================================')
print()
print('-- Results --')
print()
for r in results:
    symbol = 'PASS' if r['grade'] == 'PASS' else ('FAIL' if r['grade'] == 'FAIL' else '?')
    tag = f'[{r["grader"]}]'
    print(f'  {symbol} {tag} {r["id"]}: {r["name"]}')
    if r['reason']:
        print(f'       {r["reason"]}')
print()
print('-- Summary --')
print(f'  Total assertions:  {total}')
print(f'  Graded:            {len(graded)}')
print(f'  Passed:            {len(passed)}')
print(f'  Failed:            {len(failed)}')
print(f'  Ungraded (LLM):    {total - len(graded)}')
print(f'  Auto score:        {auto_score}% ({auto_pass}/{auto_total})')
print(f'  Combined score:    {score}% ({len(passed)}/{len(graded)})')
print()

results_file = os.path.join(run_dir, 'behavioral-results.json')
with open(results_file, 'w') as f:
    json.dump({
        'skill': data['skill'],
        'run_dir': run_dir,
        'total': total,
        'graded': len(graded),
        'passed': len(passed),
        'failed': len(failed),
        'score_pct': score,
        'auto_score_pct': auto_score,
        'results': results
    }, f, indent=2)

print(f'  Results saved to: {results_file}')
print('============================================')
ENDPY

# Auto-detect llm-grades.json in run_dir if not explicitly provided
if [ -z "${llm_grades_file:-}" ]; then
  if [ -f "${run_dir}/llm-grades.json" ]; then
    llm_grades_file="${run_dir}/llm-grades.json"
  fi
fi

python3 /tmp/aggregate-grade.py "$assertions_file" "$run_dir" "${llm_grades_file:-}" "$project_root"
