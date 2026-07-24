#!/usr/bin/env bash
# Test harness for tools/check-line.sh — TDD driver.
# Builds fixtures, mutates them, asserts exit code + message.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CHECKER="$SCRIPT_DIR/check-line.sh"

pass=0
fail=0

seed_task() {
  cat > "$1/docs/tasks/$2.md" <<TASK
---
id: $2
title: "seed $2"
depends_on: $3
status: todo
---
## Task: seed $2
TASK
}

# make_fixture: creates a dir with skills/, docs/, README.md (like source repo structure)
make_fixture() {
  local d
  d="$(mktemp -d)"
  # Copy skills from source
  cp -R "$REPO_ROOT/skills" "$d/skills"
  # Create README.md with all skill references (for doc-freshness check)
  printf '# Test Pipeline\n\n' > "$d/README.md"
  for s in "$d/skills"/*/; do
    [ -d "$s" ] || continue
    name="$(basename "$s")"
    printf '`%s`\n' "$name" >> "$d/README.md"
  done
  # Create minimal tutorial
  mkdir -p "$d/docs"
  echo "# Tutorial" > "$d/docs/tutorial-python.md"
  mkdir -p "$d/docs/tasks"
  seed_task "$d" T-001 "[]"
  seed_task "$d" T-002 "[T-001]"
  echo "$d"
}

assert() {
  local kind="$1" name="$2" needle="${3:-}"
  local ok=1
  if [ "$kind" = "zero" ] && [ "$rc" -ne 0 ]; then ok=0; fi
  if [ "$kind" = "nonzero" ] && [ "$rc" -eq 0 ]; then ok=0; fi
  if [ -n "$needle" ] && ! printf '%s' "$out" | grep -q -- "$needle"; then ok=0; fi
  if [ "$ok" -eq 1 ]; then
    pass=$((pass + 1)); printf 'ok   - %s\n' "$name"
  else
    fail=$((fail + 1))
    printf 'FAIL - %s (rc=%s, wanted %s%s)\n' "$name" "$rc" "$kind" \
      "${needle:+, needle=\"$needle\"}"
    printf '       output: %s\n' "$out"
  fi
}

run() { out="$(bash "$CHECKER" "$1" 2>&1)"; rc=$?; }

# === Case 1 — healthy fixture ===
f="$(make_fixture)"; run "$f"; assert zero "healthy repo exits 0" "PASS"; rm -rf "$f"

# === Case 2 — missing skills/ dir ===
f="$(make_fixture)"; rm -rf "$f/skills"; run "$f"
assert nonzero "missing skills dir fails" "skills/"; rm -rf "$f"

# === Case 3 — empty skills/ dir ===
f="$(make_fixture)"; rm -rf "$f/skills/"*; run "$f"
assert nonzero "empty skills dir fails" "empty"; rm -rf "$f"

# === Case 4 — skill missing SKILL.md ===
f="$(make_fixture)"; rm "$f/skills/setup-line/SKILL.md"; run "$f"
assert nonzero "missing SKILL.md fails" "setup-line"; rm -rf "$f"

# === Case 5 — SKILL.md missing frontmatter ===
f="$(make_fixture)"; printf '# no fm\n' > "$f/skills/setup-line/SKILL.md"; run "$f"
assert nonzero "missing frontmatter fails" "frontmatter"; rm -rf "$f"

# === Case 6 — name doesn't match directory ===
f="$(make_fixture)"
cat > "$f/skills/setup-line/SKILL.md" <<'EOF'
---
name: wrong-name
description: does something
---
# body
EOF
run "$f"; assert nonzero "name mismatch fails" "does not match"; rm -rf "$f"

# === Case 7 — consecutive hyphens in name ===
f="$(make_fixture)"
cat > "$f/skills/run-task/SKILL.md" <<'EOF'
---
name: run--task
description: does something
---
# body
EOF
run "$f"; assert nonzero "consecutive hyphens fails" "consecutive"; rm -rf "$f"

# === Case 8 — leading hyphen in name ===
f="$(make_fixture)"
cat > "$f/skills/setup-line/SKILL.md" <<'EOF'
---
name: -setup-line
description: does something
---
# body
EOF
run "$f"; assert nonzero "leading hyphen fails" "start or end"; rm -rf "$f"

# === Case 9 — name > 64 chars ===
f="$(make_fixture)"
LONG_NAME="$(printf 'a%.0s' $(seq 1 65))"
mkdir -p "$f/skills/$LONG_NAME"
cat > "$f/skills/$LONG_NAME/SKILL.md" <<EOF
---
name: $LONG_NAME
description: does something
---
# body
EOF
run "$f"; assert nonzero "name > 64 chars fails" "exceeds 64"; rm -rf "$f"

# === Case 10 — missing description ===
f="$(make_fixture)"
cat > "$f/skills/setup-line/SKILL.md" <<'EOF'
---
name: setup-line
---
# body
EOF
run "$f"; assert nonzero "missing description fails" "description"; rm -rf "$f"

# === Case 11 — missing README.md ===
f="$(make_fixture)"; rm "$f/README.md"; run "$f"
assert nonzero "missing README.md fails" "README.md"; rm -rf "$f"

# === Case 12 — missing tutorial ===
f="$(make_fixture)"; rm "$f/docs/tutorial-python.md"; run "$f"
assert nonzero "missing tutorial fails" "tutorial-python.md"; rm -rf "$f"

# === Case 13 — dangling cross-reference ===
f="$(make_fixture)"
printf '\nProceed to `ghost-skill`.\n' >> "$f/skills/setup-line/SKILL.md"
run "$f"; assert nonzero "dangling cross-ref fails" "ghost-skill"; rm -rf "$f"

# === Case 14 — missing relative reference file ===
f="$(make_fixture)"
printf '\nRead reference/missing-file.md.\n' >> "$f/skills/setup-line/SKILL.md"
run "$f"; assert nonzero "missing relative ref fails" "missing-file"; rm -rf "$f"

# === Case 15 — unknown dep task id ===
f="$(make_fixture)"; seed_task "$f" T-003 "[T-777]"; run "$f"
assert nonzero "unknown dep task id fails" "T-777"; rm -rf "$f"

# === Case 16 — self-dependency / cycle ===
f="$(make_fixture)"; seed_task "$f" T-009 "[T-009]"; run "$f"
assert nonzero "self-dependency detected as cycle" "cycle"; rm -rf "$f"

# === Case 17 — malformed task frontmatter ===
f="$(make_fixture)"
printf -- '---\ntitle: "no id"\ndepends_on: []\nstatus: todo\n---\n## body\n' > "$f/docs/tasks/T-bad.md"
run "$f"; assert nonzero "malformed task frontmatter fails" "frontmatter"; rm -rf "$f"

# === Case 18 — wrong directory ===
f="$(mktemp -d)"; run "$f"; assert nonzero "empty dir fails" "skills/"; rm -rf "$f"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
