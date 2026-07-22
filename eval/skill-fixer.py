#!/usr/bin/env python3
"""
Skill Fixer — calls LLM API to fix failing behavioral assertions.
Outputs corrected SKILL.md ready to write.

Usage:
  python3 eval/skill-fixer.py fix \
    --skill skills/work-order/SKILL.md \
    --results eval/runs/work-order-opt/iter-0/behavioral-results.json \
    --output skills/work-order/SKILL.md.fixed

Uses the same provider as pi (checks PI_PROVIDER env or defaults to anthropic).
Set ANTHROPIC_API_KEY or OPENAI_API_KEY.
"""
import argparse, json, os, subprocess, sys


def load_file(path):
    with open(path) as f:
        return f.read()

def get_provider():
    """Detect which provider to use, including pi's auth.json."""
    # Check environment first
    if os.environ.get("ANTHROPIC_API_KEY"):
        return "anthropic"
    if os.environ.get("OPENAI_API_KEY"):
        return "openai"
    
    # Check pi's auth.json
    auth_file = os.path.expanduser("~/.pi/agent/auth.json")
    if os.path.exists(auth_file):
        with open(auth_file) as f:
            auth = json.load(f)
        # Try providers in preference order
        for provider in ["openai-codex", "opencode-go", "openrouter", "deepseek"]:
            if provider in auth:
                cred = auth[provider]
                if cred.get("type") == "api_key":
                    os.environ["OPENAI_API_KEY"] = cred["key"]
                    return "openai"
                elif cred.get("type") == "oauth":
                    os.environ["OPENAI_API_KEY"] = cred.get("access", "")
                    return "openai"
    
    return None

def call_llm(system_prompt, user_prompt, model=None):
    provider = get_provider()
    if not provider:
        print("ERROR: No API key found. Set ANTHROPIC_API_KEY or OPENAI_API_KEY.")
        sys.exit(1)
    
    if provider == "anthropic":
        import anthropic
        model = model or os.environ.get("MODEL", "claude-sonnet-4-20250514")
        client = anthropic.Anthropic(api_key=os.environ["ANTHROPIC_API_KEY"])
        response = client.messages.create(
            model=model, max_tokens=8000,
            system=system_prompt,
            messages=[{"role": "user", "content": user_prompt}],
        )
        return response.content[0].text
    else:
        import openai
        model = model or os.environ.get("MODEL", "gpt-4o")
        client = openai.OpenAI(api_key=os.environ["OPENAI_API_KEY"])
        response = client.chat.completions.create(
            model=model, max_tokens=8000,
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
        )
        return response.choices[0].message.content

def extract_skill(text):
    """Extract SKILL.md content from LLM response.
    
    Tries: 1) ```markdown block, 2) ``` block, 3) raw text from --- to end.
    """
    lines = text.split('\n')
    
    # Method 1: Find ````markdown ... ```` block (4 backticks)
    in_block = False
    block_lines = []
    for line in lines:
        if line.strip().startswith('````markdown') or line.strip().startswith('````md'):
            in_block = True
            continue
        if in_block and line.strip() == '````':
            break
        if in_block:
            block_lines.append(line)
    
    if block_lines and block_lines[0].strip() == '---':
        return '\n'.join(block_lines)
    
    # Method 2: Find ```markdown ... ``` block (3 backticks)
    in_block = False
    block_lines = []
    for line in lines:
        if line.strip().startswith('```markdown') or line.strip().startswith('```md'):
            in_block = True
            continue
        if in_block and line.strip() == '```':
            break
        if in_block:
            block_lines.append(line)
    
    if block_lines and block_lines[0].strip() == '---':
        return '\n'.join(block_lines)
    
    # Method 3: Find ``` ... ``` block
    in_block = False
    block_lines = []
    for line in lines:
        if line.strip() == '```' and not in_block:
            in_block = True
            continue
        if in_block and line.strip() == '```':
            break
        if in_block:
            block_lines.append(line)
    
    if block_lines and block_lines[0].strip() == '---':
        return '\n'.join(block_lines)
    
    # Method 3: Find from --- to end
    for i, line in enumerate(lines):
        if line.strip() == '---':
            return '\n'.join(lines[i:])
    
    # Fallback: return raw text
    return text

def fix(args):
    skill_path = args.skill
    results_path = args.results
    output_path = args.output
    
    skill_content = load_file(skill_path)
    results = json.load(open(results_path))
    
    # Get failing assertions
    failing = [r for r in results.get('results', []) if r['grade'] == 'FAIL']
    
    if not failing:
        print("No failing assertions. Nothing to fix.")
        return
    
    print(f"Fixing {skill_path}")
    print(f"Failing assertions: {len(failing)}")
    for f in failing:
        print(f"  [{f['id']}] {f['name']}")
        if f.get('reason'):
            print(f"       {f['reason']}")
    
    # Build prompt
    failing_text = '\n'.join(
        f"- [{f['id']}] {f['name']}: {f.get('reason', 'check failed')}"
        for f in failing
    )
    
    prompt = f"""Fix this skill file to pass the behavioral assertions listed below.

FAILING ASSERTIONS:
{failing_text}

CURRENT SKILL.md:
````markdown
{skill_content}
````

RULES:
1. Make MINIMAL changes — only what's needed to fix the failures above.
2. Keep the skill concise. Prefer deleting over adding.
3. If an assertion fails because the output format is wrong, make the format requirement clearer in the skill.
4. If an assertion fails because of missing content, add only what's needed.
5. Do NOT change the YAML frontmatter name or description unless directly relevant.

Output the COMPLETE corrected SKILL.md inside a ````markdown code block (4 backticks). The SKILL.md itself may contain 3-backtick fences, so use exactly 4 backticks for the outer wrapper."""
    
    via_pi = getattr(args, 'via_pi', False)

    if via_pi:
        print("\nSending to pi...")
        pi = os.environ.get("PI", "pi")
        full_prompt = f"""You are an expert at writing SKILL.md files for AI coding agents. Output the corrected file inside a ````markdown block (4 backticks). The content may contain 3-backtick fences so the outer wrapper must use 4.

{prompt}"""
        result = subprocess.run(
            [pi, "--print", full_prompt],
            capture_output=True, text=True, timeout=300,
        )
        if result.returncode != 0:
            print(f"pi exited with code {result.returncode}")
            print(f"stderr: {result.stderr[:500]}")
            sys.exit(1)
        response = result.stdout.strip()
    else:
        print("\nSending to LLM...")
        system = "You are an expert at writing SKILL.md files for AI coding agents. Output only the corrected file content inside a ```markdown block."
        response = call_llm(system, prompt)

    # Extract clean SKILL.md
    fixed = extract_skill(response)
    
    if not fixed or len(fixed) < 50:
        print("ERROR: Could not extract valid SKILL.md from response.")
        print("Raw response (first 500 chars):")
        print(response[:500])
        sys.exit(1)
    
    with open(output_path, 'w') as f:
        f.write(fixed)
    
    print(f"\nFixed SKILL.md written to: {output_path}")
    print(f"Lines: {len(fixed.splitlines())}")

def main():
    parser = argparse.ArgumentParser(description="Skill Fixer")
    sub = parser.add_subparsers(dest="command")
    
    fix_parser = sub.add_parser("fix")
    fix_parser.add_argument("--skill", required=True)
    fix_parser.add_argument("--results", required=True)
    fix_parser.add_argument("--output", required=True)
    fix_parser.add_argument("--via-pi", action="store_true", default=False)
    
    args = parser.parse_args()
    
    if args.command == "fix":
        fix(args)
    else:
        parser.print_help()

if __name__ == "__main__":
    main()
