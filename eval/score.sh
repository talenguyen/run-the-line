#!/usr/bin/env zsh
#=============================================================================
# Skill Scoring Tool — 3 dimensions, 17 criteria, 80/100 auto points
# Usage: ./eval/score.sh                # score all skills
#        ./eval/score.sh skill-name     # score one skill
#=============================================================================
set -euo pipefail

SKILLS_DIR="${SKILLS_DIR:-skills}"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

# ── Helpers ────────────────────────────────────────────────────────────────
count_matches() {
  grep -ciE "$1" "$2" 2>/dev/null | head -1 | tr -d '[:space:]' || echo 0
}
has_match() { grep -qiE "$1" "$2" 2>/dev/null; }

# Extract frontmatter field
fm_field() {
  awk -v f="$1" 'BEGIN{m=0} /^---$/{m++; next} m==1 && $0 ~ "^"f":"{gsub("^"f": *",""); print; exit}' "$2"
}

# Pretty print helpers (to stderr so they don't pollute function return values)
_pass()  { echo "  ${GREEN}PASS${NC} $1" >&2; }
_fail()  { echo "  ${RED}FAIL${NC} $1 — $2" >&2; }
_warn()  { echo "  ${YELLOW}WARN${NC} $1 — $2" >&2; }
_info()  { echo "  ${DIM}INFO${NC} $1" >&2; }

# ── Dimension A: Intra-skill Quality (per file) ───────────────────────────
# Returns score via echo: "a_pass a_fail a_score has_done_when"
score_intra() {
  local file=$1
  local a_pass=0 a_fail=0

  # A1: Actionability — imperative sentence ratio
  local imp=$(count_matches '^\s*(Do |Run |Check |Write |Read |Create |Set |Add |Use |Make |Start |Stop |Copy |Open |Close |Verify |Confirm |Present |Append |Scan |Pick |Compute |Load |Merge |Update |Delete |Install |Split |Record |Classify |State |Declare |List |Fill |Draft |Produce |Follow |Ensure |Keep |Never |Spawn |Wait |Seed |Report |Give )' "$file")
  local total_sent=$(count_matches '^[A-Z]' "$file")
  total_sent=$(( total_sent > 0 ? total_sent : 1 ))
  local ratio=$(( imp * 100 / total_sent ))
  if [ "$ratio" -ge 25 ]; then
    _pass "A1: Actionability — ${ratio}% imperative (≥25%)"
    a_pass=$((a_pass+1))
  else
    _fail "A1: Actionability — ${ratio}% imperative (need ≥25%)" "Rewrite descriptive sentences as commands"
    a_fail=$((a_fail+1))
  fi

  # A2: No noise — philosophy + metaphor + reasoning
  local n1=$(count_matches '\b(fundamentally|essentially|in essence|at its core|the philosophy)\b' "$file")
  local n2=$(count_matches '\b(like a |think of it as|imagine |picture this)\b' "$file")
  local n3=$(count_matches '\b(because |therefore,? |thus,? |this means |the reason is)\b' "$file")
  local noise=$(( n1 + n2 + n3 ))
  if [ "$noise" -eq 0 ]; then
    _pass "A2: No noise — 0 philosophy/metaphor/reasoning words"
    a_pass=$((a_pass+1))
  else
    _fail "A2: No noise — ${noise} noise word(s)" "Remove philosophy, metaphors, reasoning (because/therefore)"
    a_fail=$((a_fail+1))
  fi

  # A3: Constraints first — Guardrails/Constraints before Procedure
  local guard_line=$(grep -n -iE '^## (Guardrails|Constraints|Rules)\b' "$file" 2>/dev/null | head -1 | cut -d: -f1)
  guard_line=${guard_line:-0}
  local proc_line=$(grep -n -iE '^## (Procedure|Steps|Instructions?)\b' "$file" 2>/dev/null | head -1 | cut -d: -f1)
  proc_line=${proc_line:-9999}
  if [ "$guard_line" -gt 0 ] && [ "$guard_line" -lt "$proc_line" ]; then
    _pass "A3: Constraints before procedure"
    a_pass=$((a_pass+1))
  elif [ "$guard_line" -gt 0 ]; then
    _fail "A3: Procedure (line $proc_line) before constraints (line $guard_line)" "Move constraints section above procedure"
    a_fail=$((a_fail+1))
  else
    _warn "A3: No explicit Guardrails/Constraints section" "Consider adding one"
  fi

  # A4: Entry explicit — "Use when/after" in frontmatter description
  local desc=$(fm_field "description" "$file")
  if echo "$desc" | grep -qiE 'Use (when|after|once|at the)'; then
    _pass "A4: Entry explicit — description states when to use"
    a_pass=$((a_pass+1))
  else
    _fail "A4: Entry not explicit" "Add 'Use when...' or 'Use after...' to frontmatter description"
    a_fail=$((a_fail+1))
  fi

  # A5: Exit explicit — "Done when" section
  local has_dw=0
  if grep -q '^## Done when' "$file" 2>/dev/null; then
    local done_items=$(awk '/^## Done when/{found=1; next} found && /^## /{exit} found{print}' "$file" 2>/dev/null | grep -c '^- ' || echo 0)
    _pass "A5: Exit explicit — 'Done when' with ~${done_items} item(s)"
    a_pass=$((a_pass+1))
    has_dw=1
  else
    _fail "A5: No 'Done when' section" "Add '## Done when' with verifiable conditions"
    a_fail=$((a_fail+1))
  fi

  # A6: Error recovery
  if has_match 'fail|error|reject|blocked|missing|ambiguous|gate failure' "$file"; then
    _pass "A6: Error recovery — mentions failure/error handling"
    a_pass=$((a_pass+1))
  else
    _warn "A6: No error recovery guidance" "Add: what to do when a step fails"
  fi

  # A7: No weak language
  local weak=$(count_matches '\b(consider |maybe |perhaps |you could |try to )\b' "$file")
  weak=$((weak + $(count_matches '\b(if you want|if you prefer|optionally|feel free to)\b' "$file")))
  local ambig=$(count_matches '\b(appropriate|reasonable|proper|enough|generally|basically|typically|usually|normally|somewhat)\b' "$file")
  if [ "$weak" -eq 0 ] && [ "$ambig" -le 2 ]; then
    _pass "A7: No weak language — 0 soft words, ${ambig} vague words"
    a_pass=$((a_pass+1))
  elif [ "$weak" -gt 0 ]; then
    _fail "A7: ${weak} soft phrase(s) found" "Replace 'consider/maybe/optionally' with direct commands"
    a_fail=$((a_fail+1))
  else
    _fail "A7: ${ambig} vague word(s) (appropriate, reasonable, enough...)" "Tighten language"
    a_fail=$((a_fail+1))
  fi

  local a_score=$(( a_pass * 40 / 7 ))
  echo "  ${BOLD}A-score: ${GREEN}${a_pass} pass${NC} / ${RED}${a_fail} fail${NC} / 7 checks → ${a_score}/40${NC}" >&2
  echo "${a_pass} ${a_fail} ${a_score} ${has_dw}"
}

# ── Dimension C: Execution Reliability (per file) ─────────────────────────
# Returns score via echo: "c_pass c_fail c_score"
score_execution() {
  local file=$1 skill=$2
  local c_pass=0 c_fail=0

  # C1: Human approval checkpoint
  case "$skill" in
    work-order|make-tasks|run-task|plan-parts)
      if has_match 'Stop for.*(approval|confirmation|human)|stop\.$' "$file"; then
        _pass "C1: Checkpoint — has human approval stop"
        c_pass=$((c_pass+1))
      else
        _fail "C1: Checkpoint — missing human approval stop" "Add 'Stop for approval' before proceeding"
        c_fail=$((c_fail+1))
      fi ;;
    *)
      _info "C1: Checkpoint — not required for $skill"
      c_pass=$((c_pass+1)) ;;
  esac

  # C2: Evidence required
  case "$skill" in
    run-task|inspect|setup-line)
      if has_match 'paste.*output|show.*evidence|show.*command|paste the|capture the' "$file"; then
        _pass "C2: Evidence — requires pasting command output"
        c_pass=$((c_pass+1))
      else
        _fail "C2: Evidence — should require pasting output" "Add 'Paste the output' or 'Show the command and exit code'"
        c_fail=$((c_fail+1))
      fi ;;
    *)
      _info "C2: Evidence — not critical for $skill"
      c_pass=$((c_pass+1)) ;;
  esac

  # C3: Gate-failure loop
  case "$skill" in
    run-task|setup-line)
      if has_match 'read.*error.*fix.*(re-run|rerun).*green|read.*error.*fix.*issue.*re-run' "$file"; then
        _pass "C3: Gate-failure loop present"
        c_pass=$((c_pass+1))
      else
        _fail "C3: Gate-failure loop missing" "Add: read error → fix exact issue → re-run → proceed when green"
        c_fail=$((c_fail+1))
      fi ;;
    *)
      _info "C3: Gate-failure loop — not critical for $skill"
      c_pass=$((c_pass+1)) ;;
  esac

  # C4: Verifiability of Done When
  if has_match '^## Done when' "$file"; then
    _pass "C4: Verifiability — has 'Done when' section (see A5 for quality)"
    c_pass=$((c_pass+1))
  else
    _info "C4: Verifiability — no 'Done when' section (see A5)"
    c_pass=$((c_pass+1))
  fi

  local c_score=$(( c_pass * 25 / 4 ))
  echo "  ${BOLD}C-score: ${GREEN}${c_pass} pass${NC} / ${RED}${c_fail} fail${NC} / 4 checks → ${c_score}/25${NC}" >&2
  echo "${c_pass} ${c_fail} ${c_score}"
}

# ── Dimension B: Cross-skill Coherence ────────────────────────────────────
score_cross() {
  echo "" >&2
  echo "════════════════════════════════════════════" >&2
  echo -e "${BOLD}═══ B: Cross-skill Coherence ═══${NC}" >&2
  echo "════════════════════════════════════════════" >&2

  local b_pass=0 b_fail=0

  # Collect next-skill references from each file
  # We use simple variables: NEXT_skillname=referenced_skill
  local NEXT_setup_line="" NEXT_work_order="" NEXT_plan_parts="" NEXT_make_tasks=""
  local NEXT_project_loop="" NEXT_run_task="" NEXT_inspect="" NEXT_field_return=""

  for skill in setup-line work-order plan-parts make-tasks project-loop run-task inspect field-return; do
    local file="skills/${skill}/SKILL.md"
    # Try old path format first, then new agentskills format
    local ref=$(grep -oE 'skills/[a-z-]+/SKILL\.md' "$file" 2>/dev/null | head -1 | sed 's|skills/||;s|/SKILL\.md||')
    if [ -z "$ref" ]; then
      # New format: "Proceed to \`<name>\`" or "Proceed to '<name>'" or "Proceed to \"<name>\""
      ref=$(grep -i 'proceed to' "$file" 2>/dev/null | head -1 | grep -oE '\b[a-z][a-z-]*[a-z]\b' | grep -v 'proceed\|to\|skills\|the\|next' | tail -1 || true)
    fi
    eval "NEXT_${skill//-/_}=\"${ref:-}\""
  done

  # B1: Chain continuity
  echo "" >&2
  echo -e "${BOLD}── B1: Chain continuity ──${NC}" >&2

  check_chain() {
    local skill=$1 expected=$2 actual_var=$3
    local actual=$(eval echo "\$$actual_var")
    if [ "$actual" = "$expected" ]; then
      _pass "B1: $skill → $actual"
      return 0
    elif [ -n "$actual" ]; then
      _fail "B1: $skill → '$actual' (expected '$expected')" "Fix chain reference"
      return 1
    else
      _fail "B1: $skill → NO CHAIN (expected '$expected')" "Add 'Proceed to \`$expected\`' or 'Proceed to skills/$expected/SKILL.md'"
      return 1
    fi
  }

  local chain_ok=0 chain_bad=0
  check_chain "setup-line" "work-order" "NEXT_setup_line" && chain_ok=$((chain_ok+1)) || chain_bad=$((chain_bad+1))
  check_chain "work-order" "plan-parts" "NEXT_work_order" && chain_ok=$((chain_ok+1)) || chain_bad=$((chain_bad+1))
  check_chain "plan-parts" "make-tasks" "NEXT_plan_parts" && chain_ok=$((chain_ok+1)) || chain_bad=$((chain_bad+1))
  check_chain "make-tasks" "project-loop" "NEXT_make_tasks" && chain_ok=$((chain_ok+1)) || chain_bad=$((chain_bad+1))

  # project-loop: delegates to run-task AND inspect (path or name-based)
  local pl_file="skills/project-loop/SKILL.md"
  if { grep -qE 'run-task' "$pl_file" && grep -qE 'inspect' "$pl_file"; }; then
    _pass "B1: project-loop delegates to run-task + inspect"
    chain_ok=$((chain_ok+1))
  else
    _fail "B1: project-loop should delegate to both run-task and inspect" "Add both references"
    chain_bad=$((chain_bad+1))
  fi

  # run-task: should reference inspect or project-loop
  local rt_file="skills/run-task/SKILL.md"
  if has_match 'inspect|project-loop' "$rt_file"; then
    _pass "B1: run-task → references inspect or project-loop"
    chain_ok=$((chain_ok+1))
  else
    _warn "B1: run-task — no reference to inspect or project-loop" "Add 'return to project-loop for inspect'"
    chain_bad=$((chain_bad+1))
  fi

  # inspect: should reference project-loop or declare terminal
  local ins_file="skills/inspect/SKILL.md"
  if has_match 'project-loop|terminal|After merge' "$ins_file"; then
    _pass "B1: inspect — references return path or terminal"
    chain_ok=$((chain_ok+1))
  else
    _warn "B1: inspect — no return path" "Add 'Return to project-loop' after merge"
    chain_bad=$((chain_bad+1))
  fi

  # field-return: should chain to work-order
  local fr_file="skills/field-return/SKILL.md"
  if has_match 'skills/work-order|normal line|route the fix|work-order' "$fr_file"; then
    _pass "B1: field-return — chains back to line"
    chain_ok=$((chain_ok+1))
  else
    _warn "B1: field-return — no explicit chain back" "Specify: 'Proceed to \`work-order\`' or 'Proceed to skills/work-order/SKILL.md'"
    chain_bad=$((chain_bad+1))
  fi

  # B1 score: proportional to checks passed (10 pts total)
  local b1_score=$(( chain_ok * 10 / (chain_ok + chain_bad) ))
  echo "" >&2
  echo -e "  ${BOLD}B1 partial: ${chain_ok}/$((chain_ok + chain_bad)) checks → ${b1_score}/10${NC}" >&2

  # B2: Handoff explicit
  echo "" >&2
  echo -e "${BOLD}── B2: Handoff explicit ──${NC}" >&2
  local handoff_ok=0 handoff_bad=0

  for skill in setup-line work-order plan-parts make-tasks; do
    local f="skills/${skill}/SKILL.md"
    if has_match 'proceed to .skills/|Proceed to' "$f"; then
      _pass "B2: $skill — explicit handoff to next skill"
      handoff_ok=$((handoff_ok+1))
    else
      _fail "B2: $skill — no explicit handoff" "Add 'Proceed to \`next-skill\`' or 'Proceed to skills/next/SKILL.md'"
      handoff_bad=$((handoff_bad+1))
    fi
  done

  if { has_match 'Load .skills/|Load skill|Spawn a sub-agent|subagent' "$pl_file"; } && { has_match 'inspect/SKILL|inspect' "$pl_file"; }; then
    _pass "B2: project-loop — delegates to run-task + inspect"
    handoff_ok=$((handoff_ok+1))
  else
    _fail "B2: project-loop — no explicit delegate" "Reference run-task and inspect with sub-agent or Load"
    handoff_bad=$((handoff_bad+1))
  fi

  if has_match 'project-loop|hand off' "$rt_file"; then
    _pass "B2: run-task — has handoff"
    handoff_ok=$((handoff_ok+1))
  else
    _warn "B2: run-task — handoff unclear"
    handoff_bad=$((handoff_bad+1))
  fi

  if has_match 'project-loop|After merge|Return to' "$ins_file"; then
    _pass "B2: inspect — has return path"
    handoff_ok=$((handoff_ok+1))
  else
    _warn "B2: inspect — no explicit return path"
    handoff_bad=$((handoff_bad+1))
  fi

  if has_match 'skills/work-order|normal line|route the fix' "$fr_file"; then
    _pass "B2: field-return — has chain-back path"
    handoff_ok=$((handoff_ok+1))
  else
    _warn "B2: field-return — chain-back is vague"
    handoff_bad=$((handoff_bad+1))
  fi

  local b2_score=$(( handoff_ok * 5 / (handoff_ok + handoff_bad) ))
  echo -e "  ${BOLD}B2 partial: ${handoff_ok}/$((handoff_ok + handoff_bad)) checks → ${b2_score}/5${NC}" >&2

  # B3: Term consistency
  echo "" >&2
  echo -e "${BOLD}── B3: Term consistency ──${NC}" >&2
  local term_issues=0

  # "artifact" used differently
  if has_match 'task artifact' "$rt_file" && has_match 'concrete artifact|artifact.*test.*rule.*hook' "$fr_file"; then
    _fail "B3: 'artifact' means 'task file' in run-task but 'test/check' in field-return" "Use different words"
    term_issues=$((term_issues+1))
  fi

  # "work order" → "part" → "task" hierarchy
  local wo_f="skills/work-order/SKILL.md"
  local pp_f="skills/plan-parts/SKILL.md"
  local mt_f="skills/make-tasks/SKILL.md"
  if has_match 'work order' "$wo_f" && has_match '\bpart\b' "$pp_f" && has_match '\btask\b' "$mt_f"; then
    _pass "B3: work-order → part → task hierarchy is consistent"
  fi

  # "ledger" consistent
  if has_match 'ledger' "$pl_file" && has_match 'ledger' "$rt_file"; then
    _pass "B3: 'ledger' used consistently in project-loop + run-task"
  fi

  local b3_score=5
  [ "$term_issues" -ge 2 ] && b3_score=0
  [ "$term_issues" -eq 1 ] && b3_score=2
  echo -e "  ${BOLD}B3 partial: ${term_issues} issue(s) → ${b3_score}/5${NC}" >&2

  # B4-B6: Manual checks
  echo "" >&2
  echo -e "${BOLD}── Manual checks (B4-B6) ──${NC}" >&2
  _info "B4: No conflicts — check: run-task self-loop ('next ready task') vs project-loop orchestration (inspect first)"
  _info "B4: No conflicts — check: inspect 'Reject' actions have clear recovery path"
  _info "B4: No conflicts — check: plan-parts 'Run parts one at a time' vs make-tasks task creation patterns"
  _info "B5: Pipeline coverage — all phases covered? (setup→req→plan→tasks→exec→review→defects→retro)"
  _info "B6: Entry/Exit alignment — does skill A's exit match skill B's entry for each handoff?"

  local b_score=$(( b1_score + b2_score + b3_score ))
  echo "" >&2
  echo -e "  ${BOLD}B-score: B1=${b1_score}/10 + B2=${b2_score}/5 + B3=${b3_score}/5 = ${b_score}/20 (auto)${NC}" >&2
  echo "${b_score}"  # return for final summary (stdout)
}

# ── Main ───────────────────────────────────────────────────────────────────
main() {
  echo "============================================"
  echo " Skill Scoring Report — $(date '+%Y-%m-%d %H:%M')"
  echo " Rubric: eval/RUBRIC.md (3D, 17 criteria, 80/100 auto)"
  echo "============================================"

  # Collect skill names
  local skills=()
  for f in "$SKILLS_DIR"/*/SKILL.md; do
    [ -f "$f" ] || continue
    skills+=($(basename "$(dirname "$f")"))
  done

  echo ""
  echo "Found ${#skills[@]} skills: ${skills[*]}"

  local all_a_pass=0 all_a_fail=0 all_c_pass=0 all_c_fail=0
  local a_total=0 c_total=0 count=0

  # Score each skill
  for skill in "${skills[@]}"; do
    local file="skills/${skill}/SKILL.md"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e " ${BOLD}Skill: ${skill}${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    # A: Intra-skill
    echo ""
    echo -e "${BOLD}── A: Intra-skill Quality ──${NC}"
    local a_result=($(score_intra "$file"))
    local a_pass=${a_result[1]} a_fail=${a_result[2]} a_score=${a_result[3]}
    all_a_pass=$((all_a_pass + a_pass))
    all_a_fail=$((all_a_fail + a_fail))

    # C: Execution Reliability
    echo ""
    echo -e "${BOLD}── C: Execution Reliability ──${NC}"
    local c_result=($(score_execution "$file" "$skill"))
    local c_pass=${c_result[1]} c_fail=${c_result[2]} c_score=${c_result[3]}
    all_c_pass=$((all_c_pass + c_pass))
    all_c_fail=$((all_c_fail + c_fail))

    local combined=$(( a_score + c_score ))
    count=$((count + 1))
    a_total=$((a_total + a_score))
    c_total=$((c_total + c_score))

    echo ""
    echo -e "  ${BOLD}${skill}: A=${a_score}/40 + C=${c_score}/25 = ${combined}/65${NC}"
  done

  # B: Cross-skill
  local b_score=$(score_cross)

  # Final summary
  local avg_a=$(( a_total / count ))
  local avg_c=$(( c_total / count ))
  local auto_total=$(( avg_a + b_score + avg_c ))
  local max_auto=85  # A:40 + B:20 + C:25

  echo ""
  echo "============================================"
  echo -e " ${BOLD}FINAL SCORE (auto only)${NC}"
  echo "============================================"
  echo ""
  echo -e "  Dimension A (Intra-skill avg):  ${GREEN}${avg_a}${NC} / 40"
  echo -e "  Dimension B (Cross-skill):      ${GREEN}${b_score}${NC} / 20"
  echo -e "  Dimension C (Execution avg):    ${GREEN}${avg_c}${NC} / 25"
  echo "                                  ─────────"
  echo -e "  ${BOLD}TOTAL (auto):                 ${GREEN}${auto_total}${NC} / ${max_auto}${NC}"
  echo ""
  echo "  + Manual checks (B4, B5, B6): up to 20 additional points"
  echo ""
  echo "============================================"
  echo " Per-skill detail:"
  for skill in "${skills[@]}"; do
    local file="skills/${skill}/SKILL.md"
    local dw="✗"
    has_match '^## Done when' "$file" && dw="✓"
    local ref=$(grep -oE 'skills/[a-z-]+/SKILL\.md' "$file" 2>/dev/null | head -1 | sed 's|skills/||;s|/SKILL\.md||')
    if [ -z "$ref" ]; then
      ref=$(grep -i 'proceed to' "$file" 2>/dev/null | head -1 | grep -oE '\b[a-z][a-z-]*[a-z]\b' | grep -v 'proceed\|to\|skills\|the\|next' | tail -1 || true)
    fi
    ref=${ref:-"—"}
    printf "  %-16s  DoneWhen=%s  Next=%s\n" "$skill" "$dw" "$ref"
  done
  echo "============================================"
  echo ""
  echo "Next: fix FAIL items, re-run to verify improvement."
}

main "$@"
