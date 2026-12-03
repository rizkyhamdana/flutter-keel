#!/usr/bin/env bash
# Structural checks for the flutter-keel repo: manifests, versions, language,
# privacy, and that the skill's files agree with each other.
set -u
cd "$(dirname "$0")/.." || exit 2
SK=skills/flutter-keel
failures=0
ok() { echo "ok   $1"; }
fail() { echo "FAIL $1"; failures=$((failures + 1)); }
check() { desc=$1; shift; if "$@" >/dev/null 2>&1; then ok "$desc"; else fail "$desc"; fi; }

# --- manifests ----------------------------------------------------------------
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json .codex-plugin/plugin.json \
         .agents/plugins/marketplace.json .cursor-plugin/plugin.json .cursor-plugin/marketplace.json; do
  check "$f is valid JSON" jq -e . "$f"
done
version=$(sed -nE 's/^## \[([0-9]+\.[0-9]+\.[0-9]+)\].*/\1/p' CHANGELOG.md | head -n 1)
check "CHANGELOG.md has a version entry" test -n "$version"
for f in .claude-plugin/plugin.json .codex-plugin/plugin.json .cursor-plugin/plugin.json; do
  check "$f name is flutter-keel" test "$(jq -r .name "$f")" = flutter-keel
  check "$f version matches CHANGELOG ($version)" test "$(jq -r .version "$f")" = "$version"
done
check ".claude-plugin/marketplace.json version matches CHANGELOG" \
  test "$(jq -r '.plugins[0].version' .claude-plugin/marketplace.json)" = "$version"

# --- language and privacy -------------------------------------------------------
# Common Indonesian function words; the repo ships in English only.
if grep -rnwiE 'yang|dengan|untuk|tidak|adalah|tetapi|sudah|belum' --include='*.md' --include='*.sh' --include='*.json' --exclude=lint.sh --exclude-dir=.git --exclude-dir=.superpowers . >/dev/null 2>&1; then
  fail "no Indonesian text in the repo"
  grep -rnwiE 'yang|dengan|untuk|tidak|adalah|tetapi|sudah|belum' --include='*.md' --include='*.sh' --include='*.json' --exclude=lint.sh --exclude-dir=.git --exclude-dir=.superpowers . | head -n 5
else
  ok "no Indonesian text in the repo"
fi
# Client terms live outside the repo so the list itself never leaks.
if [ -n "${KEEL_DENYLIST:-}" ]; then
  if [ -f "$KEEL_DENYLIST" ] && grep -rniEf "$KEEL_DENYLIST" --exclude-dir=.git --exclude-dir=.superpowers . >/dev/null 2>&1; then
    fail "no deny-listed client terms in the repo"
    grep -rniEf "$KEEL_DENYLIST" --exclude-dir=.git --exclude-dir=.superpowers . | head -n 5
  else
    ok "no deny-listed client terms in the repo"
  fi
fi

# --- principles, detection, structure --------------------------------------------
for id in FA01 FA02 FA03 FA04 FA05 FA06 FA07 FA08; do
  check "principles.md has a section for $id" grep -qE "^## $id " "$SK/references/principles.md"
done
check "principles.md links the official guide" grep -qF 'https://docs.flutter.dev/app-architecture/guide' "$SK/references/principles.md"
check "principles.md links the recommendations page" grep -qF 'https://docs.flutter.dev/app-architecture/recommendations' "$SK/references/principles.md"
for id in FA01 FA02 FA03 FA04 FA05 FA06; do
  check "arch-check.sh defines $id" grep -qE "^  rule $id " "$SK/references/templates/arch-check.sh"
done
check "detection.md exists" test -s "$SK/references/detection.md"
check "structure.md covers both layouts" sh -c "grep -qi 'hybrid' '$SK/references/structure.md' && grep -qi 'feature-first' '$SK/references/structure.md'"

# --- state management and legacy ---------------------------------------------------
for f in bloc riverpod provider; do
  for s in '## Mapping' '## Rules in this library' '## Common mistakes'; do
    check "state/$f.md has '$s'" grep -qF "$s" "$SK/references/state/$f.md"
  done
done
check "legacy.md covers GetX" grep -qF '## GetX' "$SK/references/legacy.md"
check "legacy.md covers mixed projects" grep -qF '## Mixed projects' "$SK/references/legacy.md"
check "legacy.md never recommends GetX for new code" grep -qiF 'do not recommend or introduce getx' "$SK/references/legacy.md"

# --- audit, refactor, template ------------------------------------------------------
for id in FA01 FA02 FA03 FA04 FA05 FA06 FA07 FA08; do
  check "audit.md covers $id" grep -qF "$id" "$SK/references/audit.md"
  check "refactor.md has a recipe for $id" grep -qE "^## $id " "$SK/references/refactor.md"
done
for s in '## Stack' '## Structure' '## Decisions' '## Intentional exceptions' '## Known debt'; do
  check "ARCHITECTURE.md template has '$s'" grep -qF "$s" "$SK/references/templates/ARCHITECTURE.md"
done
check "audit.md names all three outputs" sh -c "grep -qF 'ARCHITECTURE.md' '$SK/references/audit.md' && grep -qF '.arch-baseline' '$SK/references/audit.md' && grep -qF 'scripts/arch-check.sh' '$SK/references/audit.md'"

# --- SKILL.md ----------------------------------------------------------------------
S="$SK/SKILL.md"
check "SKILL.md exists" test -s "$S"
check "SKILL.md name is flutter-keel" grep -qx 'name: flutter-keel' "$S"
desc_len=$(sed -n 's/^description: //p' "$S" | tr -d '\n' | wc -c | tr -d ' ')
check "SKILL.md description is 1..1024 chars ($desc_len)" test "$desc_len" -ge 1 -a "$desc_len" -le 1024
check "SKILL.md is at most 250 lines" test "$(wc -l < "$S" | tr -d ' ')" -le 250
for ref in $(grep -oE 'references/[A-Za-z0-9_./-]+\.(md|sh)' "$S" | sort -u); do
  check "SKILL.md link $ref exists" test -f "$SK/$ref"
done
for f in $(cd "$SK" && find references -type f | sort); do
  check "$f is referenced from SKILL.md" grep -qF "$f" "$S"
done

# --- README and CONTRIBUTING ----------------------------------------------------------
check "README has the skills.sh install command" grep -qF 'npx skills add rizkyhamdana/flutter-keel' README.md
check "README explains the ratchet" grep -qF 'scripts/arch-check.sh' README.md
check "README credits the official skill" grep -qF 'flutter-apply-architecture-best-practices' README.md
for link in $(grep -oE '\]\(\./[^)#]+' README.md CONTRIBUTING.md | sed -E 's/.*\]\(\.\///' | sort -u); do
  check "relative link ./$link exists" test -e "$link"
done
check "CONTRIBUTING explains how to add a state library" grep -qi 'state library' CONTRIBUTING.md

# --- command skills ---------------------------------------------------------------
for c in keel-audit keel-check keel-fix keel-init; do
  F="skills/$c/SKILL.md"
  check "$c exists" test -s "$F"
  check "$c name matches its folder" grep -qx "name: $c" "$F"
  check "$c is user-invoked only" grep -qx 'disable-model-invocation: true' "$F"
  check "$c description names /$c" sh -c "sed -n 's/^description: //p' '$F' | grep -qF '/$c'"
  check "$c loads the flutter-keel skill" grep -qF '../flutter-keel/SKILL.md' "$F"
  check "$c says how to install flutter-keel if missing" grep -qF 'npx skills add rizkyhamdana/flutter-keel' "$F"
  check "$c is listed in the main SKILL.md" grep -qF "/$c" "$SK/SKILL.md"
  check "$c is listed in the README" grep -qF "/$c" README.md
  check "$c stays short (<= 40 lines)" test "$(wc -l < "$F" | tr -d ' ')" -le 40
done

# --- frontmatter parses as YAML ------------------------------------------------------
# Skill installers skip a SKILL.md whose frontmatter is not valid YAML, for
# example an unquoted description containing ": ".
for f in skills/*/SKILL.md; do
  check "$f frontmatter is valid YAML with name and description" ruby -ryaml -e '
    text = File.read(ARGV[0])
    m = text.match(/\A---\n(.*?)\n---\n/m) or exit 1
    data = YAML.safe_load(m[1])
    exit 1 unless data.is_a?(Hash) && data["name"].is_a?(String) && data["description"].is_a?(String)
  ' "$f"
done

# --- summary --------------------------------------------------------------------
echo
if [ "$failures" -eq 0 ]; then echo "all lint checks passed"; else echo "$failures lint check(s) failed"; exit 1; fi
