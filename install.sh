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
# Skills now reference each other by name, not path — no path rewriting needed.
# Never overwrites the user's own AGENTS.md prose or any docs/ content.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-}"

if [ -z "$TARGET" ] || [ "$TARGET" = "-h" ] || [ "$TARGET" = "--help" ]; then
  sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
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

echo "Installing Run‑the‑Line skills into: $TARGET"
echo "  (skills home: $SKILLS_HOME)"

# 1) skills — clean old install, copy new skills verbatim
# Remove new-style skills/ directory
rm -rf "$INSTALL/skills"
# Remove old-style flat skill directories (from installs before skills/ wrapper)
for old_skill in delegate field-return inspect make-tasks plan-parts project-loop refactor run-task setup-line systematic-debugging work-order; do
  rm -rf "$INSTALL/$old_skill"
done
mkdir -p "$INSTALL"
cp -R "$SRC/skills" "$INSTALL/"
echo "  ✓ skills/ ($(find "$INSTALL/skills" -name 'SKILL.md' | wc -l | tr -d ' ') skills)"

# 2) tools — copy verbatim
rm -rf "$INSTALL/tools"
cp -R "$SRC/tools" "$INSTALL/"
echo "  ✓ tools/ (check-line.sh + test)"

# 3) docs/tutorial-python.md
mkdir -p "$INSTALL/docs"
if [ -f "$SRC/docs/tutorial-python.md" ]; then
  cp "$SRC/docs/tutorial-python.md" "$INSTALL/docs/tutorial-python.md"
  echo "  ✓ docs/tutorial-python.md"
fi

# 3b) Pi sub-agent definitions — project-loop needs these to spawn run-task + inspect
mkdir -p "$TARGET/.pi/agents"
for agent in run-task inspect; do
  if [ -f "$SRC/.pi/agents/${agent}.md" ]; then
    cp "$SRC/.pi/agents/${agent}.md" "$TARGET/.pi/agents/${agent}.md"
  fi
done
echo "  ✓ .pi/agents/ (run-task + inspect sub-agent config)"

# 4) README.md — methodology + install guide
if [ -f "$SRC/README.md" ]; then
  cp "$SRC/README.md" "$INSTALL/README.md"
  echo "  ✓ README.md (methodology + install guide)"
fi

# 4b) README.skills.md — user guide reference
if [ -f "$SRC/README.skills.md" ]; then
  cp "$SRC/README.skills.md" "$INSTALL/README.skills.md"
  echo "  ✓ README.skills.md (user guide)"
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
\`${SKILLS_HOME}/skills/field-return/SKILL.md\` for the procedure.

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
_rules_tmp="${TMPDIR:-/tmp}/.rtl-rules.$$"
awk '
  /<!-- run-the-line:start -->/ && s==0 { print; s=1; next }
  /<!-- run-the-line:end -->/ && s==1 { print; s=0; next }
  s==1 { print }
' "$SRC/AGENTS.md" > "$_rules_tmp"

if [ ! -f "$TARGET/AGENTS.md" ]; then
  # First install: write the full source AGENTS.md
  cp "$SRC/AGENTS.md" "$TARGET/AGENTS.md"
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
  # No marker blocks yet: append rules only (project-profile already exists from setup-line or project template)
  printf '\n' >> "$TARGET/AGENTS.md"
  cat "$_rules_tmp" >> "$TARGET/AGENTS.md"
  if ! grep -q '<!-- project-profile:start -->' "$TARGET/AGENTS.md"; then
    extract_profile "$TARGET/AGENTS.md" >> "$TARGET/AGENTS.md"
  fi
  echo "  ✓ $TARGET/AGENTS.md (rules appended; your existing content kept)"
fi
rm -f "$_rules_tmp"

# 8) Verify the installed skills line
echo "Verifying installed line..."
if (cd "$INSTALL" && bash tools/check-line.sh); then
  echo
  echo "Done.  Next steps in the target repo:"
  echo "  1. Load setup-line — confirm isolation + install hooks."
  echo "  2. Load work-order to start the first work order."
  echo "  (tutorial: $SKILLS_HOME/docs/tutorial-python.md)"
  echo "  (methodology: $SKILLS_HOME/README.md)"
else
  echo "warning: self-check did not pass — inspect the output above." >&2
  exit 1
fi
