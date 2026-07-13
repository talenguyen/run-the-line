#!/usr/bin/env bash
# install.sh — drop the Run‑the‑Line skills into another project.
#
# Usage:
#   bash install.sh /path/to/target-repo
#
# Installs skills into .agents/skills/run-the-line/ (AgentSkills‑standard
# directories + tools + README.md + docs/tutorial-python.md), scaffolds
# docs/{specs,plans,tasks} and docs/field-returns.md at the project root,
# and inserts two marker‑delimited blocks into the target's AGENTS.md:
#   1. <!-- run-the-line:start/end --> — rules (replaced on upgrade)
#   2. <!-- project-profile:start/end --> — state (preserved on upgrade)
#
# All skill paths are rewritten from skills/xxx to
# .agents/skills/run-the-line/skills/xxx so the agent can resolve them
# from the project root.  Never overwrites the user's own AGENTS.md prose
# or any docs/ content.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-}"

if [ -z "$TARGET" ] || [ "$TARGET" = "-h" ] || [ "$TARGET" = "--help" ]; then
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi
if [ ! -d "$TARGET" ]; then
  echo "error: target '$TARGET' is not a directory (create it first)." >&2
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"
if [ "$TARGET" = "$SRC" ]; then
  echo "error: target is the source repo itself." >&2
  exit 1
fi

# Where the skills live inside the target project
SKILLS_HOME=".agents/skills/run-the-line"
INSTALL="$TARGET/$SKILLS_HOME"
SKILLS_PREFIX="$SKILLS_HOME/skills"  # e.g. .agents/skills/run-the-line/skills

# --- helpers -----------------------------------------------------------

# Extract the project-profile block from target AGENTS.md, or use source placeholder
extract_profile() {
  local agents="$1"
  if [ -f "$agents" ] && grep -q '<!-- project-profile:start -->' "$agents"; then
    awk '/<!-- project-profile:start -->/{p=1} p{print} /<!-- project-profile:end -->/{p=0}' "$agents"
  else
    awk '/<!-- project-profile:start -->/{p=1} p{print} /<!-- project-profile:end -->/{p=0}' "$SRC/AGENTS.md"
  fi
}

# Rewrite skills/ paths to the installed location (only when preceded by backtick or space)
rewrite_paths() {
  sed -e "s|\`skills/|\`.agents/skills/run-the-line/skills/|g" \
      -e "s| skills/| .agents/skills/run-the-line/skills/|g"
}

echo "Installing Run‑the‑Line skills into: $TARGET"
echo "  (skills home: $SKILLS_HOME)"

# 1) skills — copy each skill directory, rewriting cross-references
rm -rf "$INSTALL/skills"
mkdir -p "$INSTALL/skills"

for skill_dir in "$SRC"/skills/*/; do
  skill_name="$(basename "$skill_dir")"
  mkdir -p "$INSTALL/skills/$skill_name"

  # Copy SKILL.md, rewriting skills/ paths
  if [ -f "$skill_dir/SKILL.md" ]; then
    rewrite_paths < "$skill_dir/SKILL.md" > "$INSTALL/skills/$skill_name/SKILL.md"
  fi

  # Copy LICENSE.txt verbatim
  [ -f "$skill_dir/LICENSE.txt" ] && cp "$skill_dir/LICENSE.txt" "$INSTALL/skills/$skill_name/"

  # Copy reference/ directory — these files may contain skills/ paths too
  if [ -d "$skill_dir/reference" ]; then
    mkdir -p "$INSTALL/skills/$skill_name/reference"
    for ref in "$skill_dir"/reference/*; do
      [ -e "$ref" ] || continue
      # Only rewrite .md files; copy binaries/scripts verbatim
      case "$ref" in
        *.md) rewrite_paths < "$ref" > "$INSTALL/skills/$skill_name/reference/$(basename "$ref")" ;;
        *)    cp "$ref" "$INSTALL/skills/$skill_name/reference/" ;;
      esac
    done
  fi
done
echo "  ✓ skills/ ($(find "$INSTALL/skills" -name 'SKILL.md' | wc -l | tr -d ' ') skills)"

# 2) tools — copy and rewrite paths
rm -rf "$INSTALL/tools"
mkdir -p "$INSTALL/tools"
for f in "$SRC"/tools/*; do
  [ -e "$f" ] || continue
  # check-line.sh needs path rewriting — it validates skills/ dir
  if [ "$(basename "$f")" = "check-line.sh" ] || [ "$(basename "$f")" = "check-line.test.sh" ]; then
    rewrite_paths < "$f" > "$INSTALL/tools/$(basename "$f")"
  else
    cp "$f" "$INSTALL/tools/"
  fi
  if [ -x "$f" ]; then
    chmod +x "$INSTALL/tools/$(basename "$f")"
  fi
done
echo "  ✓ tools/ (check-line.sh + test)"

# 3) docs/tutorial-python.md — copy with path rewriting
mkdir -p "$INSTALL/docs"
if [ -f "$SRC/docs/tutorial-python.md" ]; then
  rewrite_paths < "$SRC/docs/tutorial-python.md" > "$INSTALL/docs/tutorial-python.md"
  echo "  ✓ docs/tutorial-python.md"
fi

# 4) README.md — copy the user guide with path rewriting
if [ -f "$SRC/README.skills.md" ]; then
  rewrite_paths < "$SRC/README.skills.md" > "$INSTALL/README.md"
  echo "  ✓ README.md (user guide)"
fi

# 5) Project-level docs scaffold
for d in specs plans tasks; do
  mkdir -p "$TARGET/docs/$d"
  [ -e "$TARGET/docs/$d/.gitkeep" ] || : > "$TARGET/docs/$d/.gitkeep"
done
echo "  ✓ $TARGET/docs/{specs,plans,tasks}/ scaffold"

# 6) Project-level field-returns.md — Station 5 log (stub only if absent)
if [ ! -f "$TARGET/docs/field-returns.md" ]; then
  cat > "$TARGET/docs/field-returns.md" <<FR
# Field Returns — escaped defects, upstream fixes, and metrics

Station 5 log. One entry per defect that escaped past review or into production; name the
station that should have caught it and the upstream check you added. See
\`${SKILLS_PREFIX}/field-return/SKILL.md\` for the procedure.

## Metrics
Reviewed at 30 / 60 / 90 days. Hook-bypass target is zero.

| Date | Plan-rejection rate | Escaped defects (S4 / S5) | Hook bypasses |
|------|---------------------|---------------------------|---------------|
|      |                     |                           |               |

## Entries
_(none yet)_

## Debt (skipped gates, logged so they stay visible)
_(none yet)_
FR
  echo "  ✓ $TARGET/docs/field-returns.md (stub created)"
else
  echo "  ✓ $TARGET/docs/field-returns.md (kept existing log)"
fi

# 7) AGENTS.md — inject rules block + project-profile block at project root
#    Write the rules block to a temp file (awk can't handle multi-line -v args).
_rules_tmp="${TMPDIR:-/tmp}/.rtl-rules.$$"
awk '
  /<!-- run-the-line:start -->/ && s==0 { print; s=1; next }
  /<!-- run-the-line:end -->/ && s==1 { print; s=0; next }
  s==1 { print }
' "$SRC/AGENTS.md" | rewrite_paths > "$_rules_tmp"

if [ ! -f "$TARGET/AGENTS.md" ]; then
  # First install: write the full source AGENTS.md with rewritten paths
  rewrite_paths < "$SRC/AGENTS.md" > "$TARGET/AGENTS.md"
  echo "  ✓ $TARGET/AGENTS.md (created with rules + project profile)"
elif grep -q '<!-- run-the-line:start -->' "$TARGET/AGENTS.md"; then
  # Reinstall: replace rules block, preserve project-profile block, keep user prose
  _pf="$(mktemp)"
  extract_profile "$TARGET/AGENTS.md" > "$_pf"
  awk -v rf="$_rules_tmp" -v pf="$_pf" '
    /<!-- run-the-line:start -->/ && rs==0 { while ((getline l < rf) > 0) print l; close(rf); rs=1; next }
    /<!-- run-the-line:end -->/ && rs==1 { rs=0; next }
    rs==1 { next }
    /<!-- project-profile:start -->/ && ps==0 { while ((getline l < pf) > 0) print l; close(pf); ps=1; next }
    /<!-- project-profile:end -->/ && ps==1 { ps=0; next }
    ps==1 { next }
    { print }
  ' "$TARGET/AGENTS.md" > "$TARGET/AGENTS.md.tmp"
  mv "$TARGET/AGENTS.md.tmp" "$TARGET/AGENTS.md"
  rm -f "$_pf"
  echo "  ✓ $TARGET/AGENTS.md (rules updated, project profile preserved)"
else
  # No marker blocks yet: append rules, then profile
  printf '\n' >> "$TARGET/AGENTS.md"
  cat "$_rules_tmp" >> "$TARGET/AGENTS.md"
  extract_profile "$TARGET/AGENTS.md" >> "$TARGET/AGENTS.md"
  echo "  ✓ $TARGET/AGENTS.md (rules + profile appended; your existing content kept)"
fi
rm -f "$_rules_tmp"

# 8) Verify the installed skills line
echo "Verifying installed line..."
if (cd "$INSTALL" && bash tools/check-line.sh); then
  echo
  echo "Done.  Next steps in the target repo:"
  echo "  1. Load $SKILLS_PREFIX/setup-line/SKILL.md — confirm isolation + install hooks."
  echo "  2. Load $SKILLS_PREFIX/work-order/SKILL.md to start the first work order."
  echo "  (reference: $SKILLS_HOME/docs/tutorial-python.md for a full walkthrough.)"
  echo "  (user guide: $SKILLS_HOME/README.md)"
else
  echo "warning: self-check did not pass — inspect the output above." >&2
  exit 1
fi
