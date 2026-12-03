#!/usr/bin/env bash
# flutter-keel ratchet check.
# Counts files under lib/ that break each architecture rule and fails when a
# count rises above the numbers recorded in .arch-baseline. For each listed
# file it also records how many lines break the rule, and fails when a file
# that already breaks a rule gets more of them.
#
# Usage (from anywhere; the script works on the project that contains it):
#   scripts/arch-check.sh            compare against .arch-baseline
#   scripts/arch-check.sh --update   record current counts (refused if any went up)
#
# Exit codes: 0 ok, 1 a count went up, 2 setup or usage error.
#
# The rule paths below are defaults for the official Flutter layout and for
# feature-first projects. A flutter-keel audit tunes them to this project.
set -u

# rule ID KIND INCLUDE_PATH_ERE EXCLUDE_PATH_ERE ARGUMENT DESCRIPTION
#   match         a file breaks the rule when a comment-stripped line matches ARGUMENT
#   lines         a file breaks the rule when it has more than ARGUMENT lines
#   cross-import  a file breaks the rule when it imports another file named
#                 *ARGUMENT.dart or *ARGUMENT_<suffix>.dart (_impl, _remote, _local...)
#                 that is not its own interface or a shared base_/abstract_ class
rules() {
  rule FA01 match \
    '(^|/)(ui|presentation|pages?|screens?|views?|widgets?)/|_(page|screen|view|sheet|dialog|widget)\.dart$' \
    '(^|/)(view_?models?|blocs?|cubits?|notifiers?|providers?|controllers?)/|(^|/|_)(bloc|cubit|notifier|view_?model|provider|controller)\.dart$' \
    '^[[:space:]]*import[[:space:]].*(/repositor(y|ies)/|/data_?sources?/|/databases?/|/db/|_repository(_impl)?\.dart|_data_?source\.dart|_(dao|db)\.dart|(^|[^A-Za-z0-9])api_(client|service)\.dart|package:dio/|package:http/)' \
    'UI imports a repository, data source, local database, API client, or HTTP client'
  rule FA02 match \
    '(^|/|_)(bloc|cubit|notifier|view_?model|controller)\.dart$' \
    '' \
    'BuildContext|Navigator\.|navigatorKey|showDialog|showModalBottomSheet|ScaffoldMessenger' \
    'State class uses BuildContext, navigation, or dialogs'
  rule FA03 match \
    '(^|/)domain/' \
    '' \
    '^[[:space:]]*import[[:space:]].*(package:flutter/(material|widgets|cupertino|services|painting|rendering)\.dart|package:dio/|package:http/|package:(material_ui|cupertino_ui)/|(/|\.\./)ui/|/data/(services?|models?|data_?sources?|api)/|(_service|_data_?source|_dto|_api_model|_response)\.dart)' \
    'Domain imports Flutter UI, the ui/ folder, an HTTP client, or data-layer services or API models'
  rule FA04 match \
    '.' \
    '(^|/)(di|injection|injector|locator|service_locator|dependencies)(/|[^/]*\.dart$)|(^|/)main[^/]*\.dart$|_providers?\.dart$|(^|/)providers?/' \
    '(=|=>|return|\(|,|:|\?\?|await)[[:space:]]*(new[[:space:]]+)?(const[[:space:]]+)?([A-Z][A-Za-z0-9]*)?(Repository(Impl|Remote|Local|Memory|Dev)?|Service(Impl)?|ApiClient)\(|(^|[[:space:];{])(new[[:space:]]+)?([A-Z][A-Za-z0-9]*)?(Repository(Impl|Remote|Local|Memory|Dev)?|Service(Impl)?|ApiClient)\([^()]*\)\.' \
    'Repository or service constructed outside the DI setup'
  rule FA05 cross-import \
    '(^|/)repositor(y|ies)/|_repository(_impl)?\.dart$' \
    '' \
    '_repository' \
    'Repository imports another repository'
  rule FA06 lines \
    '_(repository|repository_impl|notifier|view_?model)\.dart$|(^|/|_)(bloc|cubit)\.dart$' \
    '' \
    '800' \
    'Repository or state file longer than 800 lines'
}

GENERATED_RE='\.(g|freezed|mocks|gr|config|gen|mapper|pb|pbenum|pbjson|pbserver|pbgrpc|chopper)\.dart$|(^|/)app_localizations[^/]*\.dart$'
BASELINE=.arch-baseline

cd "$(dirname "$0")/.." || exit 2

update=0
case "${1:-}" in
  --update) update=1 ;;
  '') ;;
  *) echo "usage: scripts/arch-check.sh [--update]" >&2; exit 2 ;;
esac

if [ ! -d lib ]; then
  echo "arch-check: no lib/ directory in $(pwd)" >&2
  exit 2
fi
if [ ! -f "$BASELINE" ] && [ "$update" -eq 0 ]; then
  echo "arch-check: no $BASELINE yet. Run scripts/arch-check.sh --update to record the current counts." >&2
  exit 2
fi

tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT
find lib -type f -name '*.dart' | grep -Ev "$GENERATED_RE" | LC_ALL=C sort > "$tmp/files"

# Writes a comment-stripped copy of every file to $tmp/src, in one awk pass.
# A // or /* only starts a comment at the start of a line or after whitespace,
# so 'https://', '*/*' and 'image/*' in strings survive. Carriage returns are
# dropped. A line ending in => is joined with the next one, so a construction
# formatted onto its own line (`() =>` then `XRepository(`) is still seen.
mkdir "$tmp/src"
if [ -s "$tmp/files" ]; then
  sed 's#/[^/]*$##' "$tmp/files" | LC_ALL=C sort -u | tr '\n' '\0' | (cd "$tmp/src" && xargs -0 mkdir -p)
  # awk writes nothing for an empty file, so create every copy first.
  tr '\n' '\0' < "$tmp/files" | (cd "$tmp/src" && xargs -0 touch)
  tr '\n' '\0' < "$tmp/files" | xargs -0 awk -v dest="$tmp/src" '
    function emit(text) {
      if (text ~ /=>[ \t]*$/) { held = held text " "; return }
      print held text > outfile; held = ""
    }
    FNR == 1 {
      if (outfile != "") { if (held != "") print held > outfile; close(outfile) }
      outfile = dest "/" FILENAME; inblock = 0; held = ""
    }
    END { if (outfile != "" && held != "") print held > outfile }
    {
      sub(/\r$/, "")
      line = $0; out = ""
      while (1) {
        if (inblock) {
          i = index(line, "*/")
          if (i == 0) { line = ""; break }
          line = substr(line, i + 2); inblock = 0
        }
        b = match(line, /(^|[ \t])\/\*/) ? RSTART : 0
        if (b > 0) b = b - 1 + index(substr(line, b), "/*")
        c = match(line, /(^|[ \t])\/\//) ? RSTART : 0
        if (c > 0 && (b == 0 || c < b)) { out = out substr(line, 1, c - 1); break }
        if (b > 0) { out = out substr(line, 1, b - 1); line = substr(line, b + 2); inblock = 1; continue }
        out = out line; break
      }
      emit(out)
    }'
fi

# violators KIND INCLUDE EXCLUDE ARGUMENT: prints each file that breaks the
# rule, a tab, and how many lines break it (empty for 'lines' rules, where a
# file either breaks the rule or not).
violators() {
  grep -E "$2" "$tmp/files" | {
    if [ -n "$3" ]; then grep -Ev "$3"; else cat; fi
  } > "$tmp/candidates"
  [ -s "$tmp/candidates" ] || return 0
  case $1 in
    match)
      # -H keeps the name even for one file; the count follows the last ':'.
      ( cd "$tmp/src" && tr '\n' '\0' < "$tmp/candidates" | xargs -0 grep -EcH -- "$4" ) \
        | awk '{ i = match($0, /:[0-9]+$/); n = substr($0, i + 1) + 0; if (n > 0) print substr($0, 1, i - 1) "\t" n }' ;;
    lines)
      while IFS= read -r f; do
        [ "$(wc -l < "$f" | tr -d ' ')" -gt "$4" ] && printf '%s\t\n' "$f"
      done < "$tmp/candidates" ;;
    cross-import)
      while IFS= read -r f; do
        own=$(basename "$f" .dart | sed -E "s/($4)_[a-z0-9]+$/\\1/")
        n=$(sed -nE "s#^[[:space:]]*import[[:space:]]+['\"]([^'\"]*/)?([A-Za-z0-9_]*$4)(_[a-z0-9]+)?\\.dart['\"].*#\\2#p" "$tmp/src/$f" \
          | grep -vxF "$own" | grep -Ev '^(base|abstract)_' | grep -c .)
        [ "$n" -gt 0 ] && printf '%s\t%s\n' "$f" "$n"
      done < "$tmp/candidates" ;;
  esac
  return 0
}

# Baseline lines are read leniently: CRLF endings, spaces around '=', and a
# trailing '# note' are allowed, because people edit this file by hand.
baseline_count() {
  [ -f "$BASELINE" ] || return 0
  tr -d '\r' < "$BASELINE" | sed -E -n "s/[[:space:]]*#.*$//; s/^$1[[:space:]]*=[[:space:]]*//p" | head -n 1
}
# baseline_entries ID: prints 'path<TAB>count' for each 'ID:path=count' line.
# A line without '=count' (written before 1.3.0, or by a 'lines' rule) prints
# an empty count, which is never compared.
baseline_entries() {
  [ -f "$BASELINE" ] || return 0
  tr -d '\r' < "$BASELINE" | awk -v id="$1:" '
    index($0, id) == 1 {
      p = substr($0, length(id) + 1); n = ""
      if (match(p, /=[0-9]+$/)) { n = substr(p, RSTART + 1); p = substr(p, 1, RSTART - 1) }
      print p "\t" n
    }'
}

went_up=0
went_down=0
: > "$tmp/new"

rule() {
  id=$1 kind=$2 include=$3 exclude=$4 arg=$5 desc=$6
  violators "$kind" "$include" "$exclude" "$arg" | LC_ALL=C sort > "$tmp/$id.counts"
  cut -f1 "$tmp/$id.counts" | LC_ALL=C sort > "$tmp/$id.now"
  now=$(wc -l < "$tmp/$id.now" | tr -d ' ')
  was=$(baseline_count "$id")
  case $was in
    *[!0-9]*)
      echo "arch-check: $BASELINE has '$id=$was', which is not a number. Fix the line so the check can compare." >&2
      exit 2 ;;
  esac

  {
    echo "# $id $desc"; echo "$id=$now"
    awk -F '\t' -v id="$id" '{ if ($2 == "") print id ":" $1; else print id ":" $1 "=" $2 }' "$tmp/$id.counts"
  } >> "$tmp/new"

  if [ -z "$was" ]; then
    printf '%s  %s  new rule, not in baseline  %s\n' "$id" "$now" "$desc"
    return
  fi

  # Files that break the rule now but are not in the baseline. When the count
  # did not rise, these are swaps (one file fixed, another broken) or renames:
  # named so a reviewer sees them, but not a failure.
  baseline_entries "$id" > "$tmp/$id.wascounts"
  cut -f1 "$tmp/$id.wascounts" | LC_ALL=C sort > "$tmp/$id.was"
  LC_ALL=C comm -13 "$tmp/$id.was" "$tmp/$id.now" > "$tmp/$id.new"

  # Files listed in both, with a recorded count on each side, whose count moved.
  awk -F '\t' '
    NR == FNR { if ($2 != "") was[$1] = $2; next }
    ($1 in was) && $2 != "" && $2 + 0 != was[$1] + 0 {
      print ($2 + 0 > was[$1] + 0 ? "deeper" : "fewer") "\t" $1 "\t" was[$1] "\t" $2
    }' "$tmp/$id.wascounts" "$tmp/$id.counts" > "$tmp/$id.moved"
  deeper=$(grep -c '^deeper' "$tmp/$id.moved")
  grep -q '^fewer' "$tmp/$id.moved" && went_down=1

  if [ "$now" -gt "$was" ]; then
    went_up=1
    printf '%s  %s -> %s  UP +%s  %s\n' "$id" "$was" "$now" "$((now - was))" "$desc"
  elif [ "$deeper" -gt 0 ]; then
    went_up=1
    [ "$now" -lt "$was" ] && went_down=1
    printf '%s  %s  DEEPER in %s file(s)  %s\n' "$id" "$now" "$deeper" "$desc"
  elif [ "$now" -lt "$was" ]; then
    went_down=1
    printf '%s  %s -> %s  down %s  %s\n' "$id" "$was" "$now" "$((was - now))" "$desc"
  else
    printf '%s  %s  ok  %s\n' "$id" "$now" "$desc"
  fi
  sed 's/^/    new: /' "$tmp/$id.new"
  awk -F '\t' '{ print "    " $1 ": " $2 " " $3 " -> " $4 }' "$tmp/$id.moved"
  if [ "$deeper" -gt 0 ]; then
    echo "    note: a file's number is the lines in it that break $id. If only formatting changed, raise that number in $BASELINE by hand so it shows in review."
  fi
  if [ "$now" -le "$was" ] && [ -s "$tmp/$id.new" ]; then
    echo "    warning: these files newly break $id while others were fixed or renamed; the count did not rise, so this passes."
  fi
}

rules

if [ "$update" -eq 1 ]; then
  if [ "$went_up" -eq 1 ]; then
    echo "arch-check: refusing to update $BASELINE because a count went up. Fix the new violations, or raise the number in $BASELINE by hand so the change shows in review." >&2
    exit 1
  fi
  { echo "# flutter-keel baseline. Counts may go down, never up. Update with scripts/arch-check.sh --update"; cat "$tmp/new"; } > "$BASELINE"
  echo "arch-check: $BASELINE updated."
  exit 0
fi

if [ "$went_up" -eq 1 ]; then
  echo "arch-check: FAILED. New architecture violations above. See ARCHITECTURE.md for how to fix them."
  exit 1
fi
if [ "$went_down" -eq 1 ]; then
  echo "arch-check: passed. Some counts went down; run scripts/arch-check.sh --update to lock them in."
else
  echo "arch-check: passed."
fi
exit 0
