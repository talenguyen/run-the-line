#!/usr/bin/env python3
"""
Reference agent runner — calls LLM API directly with a skill as system prompt.

Usage:
  python3 eval/agent-runner.py run \
    --skill skills/work-order/SKILL.md \
    --prompt eval/test-prompts/work-order.md \
    --output-dir eval/runs/work-order/

Supports: Anthropic (ANTHROPIC_API_KEY) or OpenAI (OPENAI_API_KEY).
Set MODEL env var to override (default: claude-sonnet-4-20250514).
"""
import argparse, json, os, sys, time

def load_file(path):
    with open(path) as f:
        return f.read()

def call_anthropic(system_prompt, user_prompt, model):
    import anthropic
    client = anthropic.Anthropic(api_key=os.environ["ANTHROPIC_API_KEY"])
    
    t0 = time.time()
    messages = [{"role": "user", "content": user_prompt}]
    
    # For multi-turn, we'd loop here. For now, single-turn eval.
    response = client.messages.create(
        model=model,
        max_tokens=16000,
        system=system_prompt,
        messages=messages,
    )
    duration_ms = int((time.time() - t0) * 1000)
    
    output = response.content[0].text
    tokens = response.usage.input_tokens + response.usage.output_tokens
    
    return output, tokens, duration_ms

def call_openai(system_prompt, user_prompt, model):
    import openai
    client = openai.OpenAI(api_key=os.environ["OPENAI_API_KEY"])
    
    t0 = time.time()
    response = client.chat.completions.create(
        model=model,
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt},
        ],
        max_tokens=16000,
    )
    duration_ms = int((time.time() - t0) * 1000)
    
    output = response.choices[0].message.content
    tokens = response.usage.total_tokens
    
    return output, tokens, duration_ms

def run(args):
    skill_path = args.skill
    prompt_path = args.prompt
    output_dir = args.output_dir
    model = args.model or os.environ.get("MODEL", "claude-sonnet-4-20250514")
    
    os.makedirs(output_dir, exist_ok=True)
    
    system_prompt = load_file(skill_path)
    user_prompt = load_file(prompt_path)
    
    print(f"Running: {os.path.basename(os.path.dirname(skill_path))}")
    print(f"Model: {model}")
    print(f"Output: {output_dir}")
    
    # Detect provider
    if "claude" in model.lower():
        output, tokens, duration_ms = call_anthropic(system_prompt, user_prompt, model)
    else:
        output, tokens, duration_ms = call_openai(system_prompt, user_prompt, model)
    
    # Write transcript
    transcript = f"# Transcript\n\n"
    transcript += f"Model: {model}\n"
    transcript += f"Skill: {skill_path}\n\n"
    transcript += f"## User\n{user_prompt}\n\n"
    transcript += f"## Agent\n{output}\n"
    
    with open(os.path.join(output_dir, "transcript.md"), "w") as f:
        f.write(transcript)
    
    # Write output
    with open(os.path.join(output_dir, "output.md"), "w") as f:
        f.write(output)
    
    # Write timing
    timing = {
        "total_tokens": tokens,
        "duration_ms": duration_ms,
        "total_duration_seconds": round(duration_ms / 1000, 1),
    }
    with open(os.path.join(output_dir, "timing.json"), "w") as f:
        json.dump(timing, f, indent=2)
    
    print(f"Done. {tokens} tokens, {duration_ms}ms")
    print(f"Transcript: {output_dir}/transcript.md")

def main():
    parser = argparse.ArgumentParser(description="Headless agent runner for skill evals")
    sub = parser.add_subparsers(dest="command")
    
    run_parser = sub.add_parser("run")
    run_parser.add_argument("--skill", required=True)
    run_parser.add_argument("--prompt", required=True)
    run_parser.add_argument("--output-dir", required=True)
    run_parser.add_argument("--model", default=None)
    run_parser.add_argument("--headless", action="store_true", default=True)
    
    args = parser.parse_args()
    
    if args.command == "run":
        run(args)
    else:
        parser.print_help()

if __name__ == "__main__":
    main()
