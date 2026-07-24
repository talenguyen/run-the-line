#!/usr/bin/env bash
# check-line.sh — verify the installed Run‑the‑Line skills line is consistent.
# Usage: check-line.sh [ROOT]
#
# ROOT defaults to the parent of this script's directory (the skills install
# dir, e.g. .agents/skills/run-the-line/).
#
# Validates:
#   - skills/ directory exists with SKILL.md in each subdir
#   - Every SKILL.md has valid YAML frontmatter (name, description)
#   - name in frontmatter matches directory name (per AgentSkills spec)
#   - README.md exists
#   - docs/tutorial-python.md exists
#   - Cross‑references between SKILL.md files resolve
#   - Cross‑references to reference/xxx.md files resolve within each skill
set -u

ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
# Detect if running from source repo (skills/ subdir) or install (flat)
if [ -d "$ROOT/skills" ] && [ -n "$(ls "$ROOT/skills"/*/SKILL.md 2>/dev/null | head -1)" ]; then
  # Source repo: skills live in skills/ subdirectory
  SKILLS_SOURCE="$ROOT/skills"
  DOC_ROOT="$ROOT"
else
  # Install: skills are flat under ROOT
  SKILLS_SOURCE="$ROOT"
  DOC_ROOT="$ROOT"
fi

SKILLS_DIR="$SKILLS_SOURCE"
TASKS_DIR="$ROOT/docs/tasks"

fails=0
fail() { printf 'FAIL: %s\n' "$1"; fails=$((fails + 1)); }

# --- helpers -----------------------------------------------------------

frontmatter_field() {
  local file="$1" key="$2"
  awk '/^---$/{if(++c==2) exit; next} c==1 && $0 ~ /^'"$key"':/{
    sub(/^'"$key"':[[:space:]]*/,""); print; exit
  }' "$file"
}

has_frontmatter() {
  head -c4 "$1" | grep -q '^---$'
}

# Resolve a cross-reference. Paths are either:
#   1. Absolute from project root (e.g. .agents/skills/run-the-line/skills/xxx/SKILL.md)
#      → strip the known install prefix, resolve within ROOT
#   2. Relative within this skill (e.g. reference/xxx.md)
#      → resolved by the caller against the skill's directory
resolve_ref() {
  local ref="$1" skill_dir="$2"
  # Absolute path: starts with a dot or slash
  if printf '%s' "$ref" | grep -qE '^\.'; then
    # Strip common install prefix patterns to get the relative path
    local stripped
    stripped="$(printf '%s' "$ref" | sed 's|^\.agents/skills/[a-z0-9-]*/||')"
    if [ -f "$ROOT/$stripped" ]; then
      return 0
    fi
    # Also try the raw path from ROOT
    if [ -f "$ROOT/../$ref" ]; then  # ROOT is install dir, go up to project root
      return 0
    fi
    return 1
  fi
  # skills/ prefix (from source repo structure, strip for flat install)
  if printf '%s' "$ref" | grep -q '^skills/'; then
    local flat_ref="$(printf '%s' "$ref" | sed 's|^skills/||')"
    [ -f "$ROOT/$flat_ref" ] && return 0
    return 1
  fi
  return 1
}

# --- check 0: prerequisites exist ------------------------------------
if [ ! -d "$SKILLS_DIR" ]; then
  fail "install directory not found: $SKILLS_DIR"
  printf '\n%s problem(s) found.\n' "$fails"
  exit 1
fi

actual_skill_dirs="$(for d in "$SKILLS_DIR"/*/; do [ -e "$d" ] || continue; name="$(basename "$d")"; [ "$name" = "docs" ] && continue; [ "$name" = "tools" ] && continue; [ "$name" = "eval" ] && continue; [ "$name" = "skills" ] && continue; [ "${name#.}" != "$name" ] && continue; echo "$name"; done | sort)"

if [ -z "$actual_skill_dirs" ]; then
  fail "skills/ directory is empty"
  printf '\n%s problem(s) found.\n' "$fails"
  exit 1
fi

# --- check 1: every skill directory has a SKILL.md --------------------
for skill_name in $actual_skill_dirs; do
  smd="$SKILLS_DIR/$skill_name/SKILL.md"
  if [ ! -f "$smd" ]; then
    fail "skill directory '$skill_name' is missing SKILL.md"
  fi
done

# --- check 2: frontmatter validation for every SKILL.md ----------------
for skill_name in $actual_skill_dirs; do
  smd="$SKILLS_DIR/$skill_name/SKILL.md"
  [ ! -f "$smd" ] && continue

  if ! has_frontmatter "$smd"; then
    fail "skills/$skill_name/SKILL.md must start with YAML frontmatter (---)"
    continue
  fi

  fm_name="$(frontmatter_field "$smd" "name")"
  if [ -z "$fm_name" ]; then
    fail "skills/$skill_name/SKILL.md: missing required 'name' in frontmatter"
  else
    if [ "${#fm_name}" -gt 64 ]; then
      fail "skills/$skill_name/SKILL.md: name exceeds 64 chars (${#fm_name})"
    fi
    if [ "$fm_name" != "$(printf '%s' "$fm_name" | tr '[:upper:]' '[:lower:]')" ]; then
      fail "skills/$skill_name/SKILL.md: name '$fm_name' must be lowercase"
    fi
    if printf '%s' "$fm_name" | grep -q '\-\-'; then
      fail "skills/$skill_name/SKILL.md: name cannot contain consecutive hyphens (--)"
    fi
    if printf '%s' "$fm_name" | grep -qE '^-|-$'; then
      fail "skills/$skill_name/SKILL.md: name cannot start or end with a hyphen"
    fi
    if printf '%s' "$fm_name" | grep -qE '[^a-z0-9-]'; then
      fail "skills/$skill_name/SKILL.md: name contains invalid characters (only a-z, 0-9, - allowed)"
    fi
    if [ "$fm_name" != "$skill_name" ]; then
      fail "skills/$skill_name/SKILL.md: name '$fm_name' does not match directory '$skill_name'"
    fi
  fi

  fm_desc="$(frontmatter_field "$smd" "description")"
  if [ -z "$fm_desc" ]; then
    fail "skills/$skill_name/SKILL.md: missing required 'description' in frontmatter"
  elif [ "${#fm_desc}" -gt 1024 ]; then
    fail "skills/$skill_name/SKILL.md: description exceeds 1024 chars (${#fm_desc})"
  fi
done

# --- check 3: README.md exists ----------------------------------------
[ -f "$ROOT/README.md" ] || fail "README.md not found at $ROOT"

# --- check 4: docs/tutorial-python.md exists -------------------------
[ -f "$ROOT/docs/tutorial-python.md" ] || fail "docs/tutorial-python.md not found at $ROOT/docs/"

# --- check 5: cross-references in SKILL.md files resolve ---------------
# Two forms:
#   a) Name-based: Proceed to `xxx` or proceed to `xxx` (skill name)
#   b) reference/xxx.md  (relative within this skill's directory)
for skill_name in $actual_skill_dirs; do
  smd="$SKILLS_DIR/$skill_name/SKILL.md"
  [ ! -f "$smd" ] && continue

  # Name-based cross-refs: match "Proceed to `skill-name`." (case-insensitive)
  xrefs="$(grep -oiE '[Pp]roceed to `[-a-z0-9]+`' "$smd" 2>/dev/null | sed 's/.*`\([^`]*\)`.*/\1/' | sort -u)"
  if [ -n "$xrefs" ]; then
    while IFS= read -r ref; do
      [ -z "$ref" ] && continue
      # Verify the referenced skill exists in skills/ directory
      if ! printf '%s\n' "$actual_skill_dirs" | grep -qx "$ref"; then
        fail "skills/$skill_name/SKILL.md references '$ref' but no such skill exists"
      fi
    done <<REFEOF
$xrefs
REFEOF
  fi

  # Relative refs: reference/xxx.md
  rel_refs="$(grep -oE 'reference/[-a-zA-Z0-9_]+\.md' "$smd" 2>/dev/null | sort -u)"
  if [ -n "$rel_refs" ]; then
    while IFS= read -r ref; do
      [ -z "$ref" ] && continue
      if [ ! -f "$SKILLS_DIR/$skill_name/$ref" ]; then
        fail "skills/$skill_name/SKILL.md references '$ref' but file is missing at skills/$skill_name/$ref"
      fi
    done <<REFEOF
$rel_refs
REFEOF
  fi
done

# --- check 6: task files — frontmatter + acyclic dep graph ------------
ids_nl=""
graph=""
if [ -d "$TASKS_DIR" ]; then
  for f in "$TASKS_DIR"/*.md; do
    [ -e "$f" ] || continue
    base="$(basename "$f")"
    id="$(grep -m1 '^id:' "$f" 2>/dev/null | sed 's/^id:[[:space:]]*//; s/[[:space:]]*$//' | tr -d '"'\''')"
    has_dep=0; grep -q '^depends_on:' "$f" 2>/dev/null && has_dep=1
    has_status=0; grep -q '^status:' "$f" 2>/dev/null && has_status=1
    if [ -z "$id" ]; then fail "task $base has no 'id:' in frontmatter"; continue; fi
    [ "$has_dep" -eq 1 ] || fail "task $base ($id) has no 'depends_on:' in frontmatter"
    [ "$has_status" -eq 1 ] || fail "task $base ($id) has no 'status:' in frontmatter"
    dep_raw="$(grep -m1 '^depends_on:' "$f" 2>/dev/null | sed 's/^depends_on:[[:space:]]*//')"
    deps="$(printf '%s' "$dep_raw" | sed 's/[][,]/ /g')"
    ids_nl="${ids_nl}${id}"$'\n'
    graph="${graph}${id} ${deps}"$'\n'
  done

  while read -r node rest; do
    [ -z "$node" ] && continue
    for d in $rest; do
      printf '%s\n' "$ids_nl" | grep -qx "$d" \
        || fail "task $node depends on '$d', which is not a known task id"
    done
  done <<EOF
$graph
EOF

  remaining="$ids_nl"
  changed=1
  while [ "$changed" -eq 1 ] && [ -n "$(printf '%s' "$remaining" | tr -d '[:space:]')" ]; do
    changed=0
    newremaining=""
    while IFS= read -r node; do
      [ -z "$node" ] && continue
      deps="$(printf '%s\n' "$graph" | sed -n "s/^$node //p")"
      removable=1
      for d in $deps; do
        if printf '%s\n' "$remaining" | grep -qx "$d"; then removable=0; break; fi
      done
      if [ "$removable" -eq 1 ]; then changed=1; else newremaining="${newremaining}${node}"$'\n'; fi
    done <<EOF
$remaining
EOF
    remaining="$newremaining"
  done
  leftover="$(printf '%s' "$remaining" | tr '\n' ' ' | sed 's/[[:space:]]\{1,\}/ /g; s/^ //; s/ $//')"
  [ -z "$leftover" ] || fail "dependency cycle (or self-dependency) among tasks: $leftover"
fi

# --- check 7: doc freshness — pipeline tables reference every skill -----
# Only checks docs that exist (some only exist in the source repo)
for doc in "$DOC_ROOT/README.md" "$DOC_ROOT/README.skills.md"; do
  [ -f "$doc" ] || continue
  for skill_name in $actual_skill_dirs; do
    if ! grep -q "\`$skill_name\`" "$doc" 2>/dev/null; then
      fail "$(basename "$doc"): skill '$skill_name' not found in pipeline table"
    fi
  done
done
# Also check SKILL.md if it exists (source repo only)
if [ -f "$DOC_ROOT/SKILL.md" ]; then
  for skill_name in $actual_skill_dirs; do
    if ! grep -q "\`$skill_name\`" "$DOC_ROOT/SKILL.md" 2>/dev/null; then
      fail "SKILL.md: skill '$skill_name' not found in pipeline table"
    fi
  done
fi

# --- report ------------------------------------------------------------
if [ "$fails" -eq 0 ]; then
  skill_count="$(printf '%s\n' "$actual_skill_dirs" | grep -c .)"
  printf 'PASS: line is consistent (%s skills, frontmatter valid, cross-refs resolve, README + tutorial present, task graph acyclic).\n' \
    "$skill_count"
  exit 0
fi
printf '\n%s problem(s) found.\n' "$fails"
exit 1
