#!/usr/bin/env python3
"""
LLM Grader — calls pi to grade behavioral assertions that require LLM judgment.

Usage: python3 eval/llm-grader.py <skill> <run-dir>
Reads:  eval/assertions/<skill>.json, <run-dir>/transcript.md, <run-dir>/output.md
Writes: <run-dir>/llm-grades.json
"""
import json
import os
import subprocess
import sys


MAX_CONTENT_CHARS = 12000


def read_file(path: str) -> str:
    with open(path) as f:
        return f.read()


def build_grader_prompt(skill: str, llm_assertions: list[dict], transcript: str, output: str) -> str:
    transcript_snippet = transcript[:MAX_CONTENT_CHARS]
    output_snippet = output[:MAX_CONTENT_CHARS]
    if len(transcript) > MAX_CONTENT_CHARS:
        transcript_snippet += "\n[... truncated ...]"
    if len(output) > MAX_CONTENT_CHARS:
        output_snippet += "\n[... truncated ...]"

    prompt = f"""Grade behavioral assertions for the "{skill}" skill. Read the transcript and output, then grade each assertion PASS or FAIL with a one-sentence reason.

## Transcript
```
{transcript_snippet}
```

## Output
```
{output_snippet}
```

## Assertions to grade

"""
    for i, a in enumerate(llm_assertions, 1):
        prompt += f"{i}. [{a['id']}] {a['name']}\n   Check: {a['check']}\n\n"

    prompt += f"""## Instructions
1. Read the transcript and output above carefully.
2. For each assertion, grade PASS or FAIL with a one-sentence reason referencing specific evidence from the transcript/output.
3. Output ONLY valid JSON inside a ```json fence. No other text outside the fence.

```json
{{
  "skill": "{skill}",
  "grades": [
"""
    for a in llm_assertions:
        prompt += f'    {{"id": "{a["id"]}", "name": "{a["name"]}", "grade": "PASS", "reason": "..."}},\n'
    prompt += """  ]
}
```"""
    return prompt


def extract_json(text: str) -> dict:
    """Extract JSON from pi output, handling markdown fences or raw JSON."""
    text = text.strip()
    if "```json" in text:
        text = text.split("```json")[1].split("```")[0].strip()
    elif "```" in text:
        parts = text.split("```")
        # Find first JSON-like block
        for part in parts[1::2]:
            part = part.strip()
            if part.startswith("{"):
                text = part
                break
    return json.loads(text)


def main():
    if len(sys.argv) < 3:
        print("Usage: python3 eval/llm-grader.py <skill> <run-dir>")
        sys.exit(1)

    skill = sys.argv[1]
    run_dir = sys.argv[2]

    # Resolve paths relative to project root
    project_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    assertions_file = os.path.join(project_root, "eval", "assertions", f"{skill}.json")
    transcript_file = os.path.join(run_dir, "transcript.md")
    output_file = os.path.join(run_dir, "output.md")

    if not os.path.exists(assertions_file):
        print(f"Assertions file not found: {assertions_file}")
        sys.exit(1)

    with open(assertions_file) as f:
        data = json.load(f)

    llm_assertions = [a for a in data["assertions"] if a.get("grader") == "llm"]

    if not llm_assertions:
        print("All assertions are auto-gradable. No LLM grader needed.")
        # Write empty grades file for aggregate
        grades_path = os.path.join(run_dir, "llm-grades.json")
        with open(grades_path, "w") as f:
            json.dump({"skill": skill, "grades": []}, f)
        print(f"Written: {grades_path}")
        return

    print(f"Grading {len(llm_assertions)} LLM assertions for '{skill}' with pi...")

    transcript = read_file(transcript_file) if os.path.exists(transcript_file) else "(no transcript)"
    output = read_file(output_file) if os.path.exists(output_file) else "(no output)"

    prompt = build_grader_prompt(skill, llm_assertions, transcript, output)

    pi = os.environ.get("PI", "pi")
    result = subprocess.run(
        [pi, "--print", prompt],
        capture_output=True,
        text=True,
        timeout=180,
        cwd=run_dir,
    )

    if result.returncode != 0:
        print(f"pi exited with code {result.returncode}")
        print(f"stderr: {result.stderr[:500]}")
        sys.exit(1)

    response = result.stdout.strip()

    try:
        grades = extract_json(response)
    except (json.JSONDecodeError, IndexError) as e:
        print(f"Failed to parse pi output as JSON: {e}")
        print(f"Raw output (first 2000 chars):\n{response[:2000]}")
        sys.exit(1)

    # Validate structure
    if "grades" not in grades:
        print(f"Missing 'grades' key in response. Got keys: {list(grades.keys())}")
        print(f"Raw output (first 2000 chars):\n{response[:2000]}")
        sys.exit(1)

    grades_path = os.path.join(run_dir, "llm-grades.json")
    with open(grades_path, "w") as f:
        json.dump(grades, f, indent=2)

    passed = sum(1 for g in grades["grades"] if g.get("grade") == "PASS")
    failed = sum(1 for g in grades["grades"] if g.get("grade") == "FAIL")

    print(f"  PASS: {passed}  FAIL: {failed}  TOTAL: {len(grades['grades'])}")
    for g in grades["grades"]:
        symbol = "✓" if g.get("grade") == "PASS" else "✗"
        print(f"  {symbol} [{g['id']}] {g.get('reason', '')}")
    print(f"Written: {grades_path}")


if __name__ == "__main__":
    main()
