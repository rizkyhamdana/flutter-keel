#!/usr/bin/env bash
# flutter-keel ratchet check.
# Counts files under lib/ that break each architecture rule and fails when a
# count rises above the numbers recorded in .arch-baseline.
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
  # Tuned for LocalSend (Refena). UI = lib/pages, lib/widget. State classes =
  # Refena notifiers in lib/provider plus page view models (*_vm.dart,
  # *_controller.dart). Services = PersistenceService (persistence_provider),
  # HttpClientCollection (http_provider), the localsend_isolates isolate and
  # Rust API layer, shared_preferences. Composition root = lib/main.dart,
  # lib/config/init.dart, and the provider declarations in lib/provider.
  rule FA01 match \
    '(^|/)(ui|presentation|pages?|screens?|views?|widgets?)/|_(page|screen|view|sheet|dialog|widget)\.dart$' \
    '(^|/)(view_?models?|blocs?|cubits?|notifiers?|providers?|controllers?)/|(^|/|_)(bloc|cubit|notifier|view_?model|provider|controller|vm)\.dart$' \
    '^[[:space:]]*import[[:space:]].*(/repositor(y|ies)/|/data_?sources?/|/databases?/|_repository(_impl)?\.dart|_data_?source\.dart|_(dao|db)\.dart|(^|[^A-Za-z0-9])api_(client|service)\.dart|package:dio/|package:http/|/provider/(persistence|http)_provider\.dart|package:localsend_isolates/isolate\.dart|package:localsend_isolates/rust/api/(http|server|discovery|webrtc|crypto|stream)\.dart|package:shared_preferences|/util/shared_preferences/)' \
    'UI imports a data service (persistence, HTTP client, isolate/Rust networking API, shared_preferences) or a repository'
  rule FA02 match \
    '(^|/)provider/.*\.dart$|_(vm|controller)\.dart$|(^|/|_)(bloc|cubit|notifier|view_?model|controller)\.dart$' \
    '' \
    'BuildContext|Navigator\.|navigatorKey|showDialog|showModalBottomSheet|ScaffoldMessenger|NavigateAction|navigationProvider|Routerino\.(context|navigatorKey)|pushBottomSheet' \
    'State class (Refena notifier or page view model) uses BuildContext, navigation, or dialogs'
  rule FA03 match \
    '(^|/)domain/' \
    '' \
    '^[[:space:]]*import[[:space:]].*(package:flutter/(material|widgets|cupertino|services|painting|rendering)\.dart|package:dio/|package:http/|/data/(services?|models?|data_?sources?|api)/|(_service|_data_?source|_dto|_api_model|_response)\.dart)' \
    'Domain imports Flutter UI, an HTTP client, or data-layer services or API models'
  rule FA04 match \
    '.' \
    '(^|/)(di|injection|injector|locator|service_locator|dependencies)(/|[^/]*\.dart$)|(^|/)main[^/]*\.dart$|(^|/)config/init\.dart$' \
    '(=|\(|,|:|\?\?|await)[[:space:]]*(new[[:space:]]+)?(const[[:space:]]+)?(PersistenceService|WindowDimensionsController|HttpClientCollection|([A-Z][A-Za-z0-9]*)?(Repository(Impl|Remote|Local|Memory|Dev)?|Service(Impl)?|ApiClient))\(|(^|[[:space:];{])(new[[:space:]]+)?(PersistenceService|WindowDimensionsController|HttpClientCollection|([A-Z][A-Za-z0-9]*)?(Repository(Impl|Remote|Local|Memory|Dev)?|Service(Impl)?|ApiClient))\([^()]*\)\.' \
    'Service or repository constructed outside a provider declaration or the DI setup'
  rule FA05 cross-import \
    '(^|/)repositor(y|ies)/|_repository(_impl)?\.dart$' \
    '' \
    '_repository' \
    'Repository imports another repository'
  rule FA06 lines \
    '(^|/)provider/.*\.dart$|_(vm|controller)\.dart$|_(repository|repository_impl|notifier|view_?model)\.dart$|(^|/|_)(bloc|cubit)\.dart$' \
    '' \
    '800' \
    'Provider, repository, or state file longer than 800 lines'
}

GENERATED_RE='\.(g|freezed|mapper|mocks|gr|config|gen|pb|pbenum|pbjson|pbserver|pbgrpc|chopper)\.dart$|(^|/)app_localizations[^/]*\.dart$'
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
# dropped.
mkdir "$tmp/src"
if [ -s "$tmp/files" ]; then
  sed 's#/[^/]*$##' "$tmp/files" | LC_ALL=C sort -u | tr '\n' '\0' | (cd "$tmp/src" && xargs -0 mkdir -p)
  # awk writes nothing for an empty file, so create every copy first.
  tr '\n' '\0' < "$tmp/files" | (cd "$tmp/src" && xargs -0 touch)
  tr '\n' '\0' < "$tmp/files" | xargs -0 awk -v dest="$tmp/src" '
    FNR == 1 { if (outfile != "") close(outfile); outfile = dest "/" FILENAME; inblock = 0 }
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
      print out > outfile
    }'
fi

# violators KIND INCLUDE EXCLUDE ARGUMENT: prints each file that breaks the rule.
violators() {
  grep -E "$2" "$tmp/files" | {
    if [ -n "$3" ]; then grep -Ev "$3"; else cat; fi
  } > "$tmp/candidates"
  [ -s "$tmp/candidates" ] || return 0
  case $1 in
    match)
      ( cd "$tmp/src" && tr '\n' '\0' < "$tmp/candidates" | xargs -0 grep -El -- "$4" ) ;;
    lines)
      while IFS= read -r f; do
        [ "$(wc -l < "$f" | tr -d ' ')" -gt "$4" ] && printf '%s\n' "$f"
      done < "$tmp/candidates" ;;
    cross-import)
      while IFS= read -r f; do
        own=$(basename "$f" .dart | sed -E "s/($4)_[a-z0-9]+$/\\1/")
        sed -nE "s#^[[:space:]]*import[[:space:]]+['\"]([^'\"]*/)?([A-Za-z0-9_]*$4)(_[a-z0-9]+)?\\.dart['\"].*#\\2#p" "$tmp/src/$f" \
          | grep -vxF "$own" | grep -Ev '^(base|abstract)_' | grep -q . && printf '%s\n' "$f"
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
baseline_files() { [ -f "$BASELINE" ] && tr -d '\r' < "$BASELINE" | sed -n "s/^$1://p"; }

went_up=0
went_down=0
: > "$tmp/new"

rule() {
  id=$1 kind=$2 include=$3 exclude=$4 arg=$5 desc=$6
  violators "$kind" "$include" "$exclude" "$arg" | LC_ALL=C sort > "$tmp/$id.now"
  now=$(wc -l < "$tmp/$id.now" | tr -d ' ')
  was=$(baseline_count "$id")
  case $was in
    *[!0-9]*)
      echo "arch-check: $BASELINE has '$id=$was', which is not a number. Fix the line so the check can compare." >&2
      exit 2 ;;
  esac

  { echo "# $id $desc"; echo "$id=$now"; sed "s/^/$id:/" "$tmp/$id.now"; } >> "$tmp/new"

  if [ -z "$was" ]; then
    printf '%s  %s  new rule, not in baseline  %s\n' "$id" "$now" "$desc"
    return
  fi

  # Files that break the rule now but are not in the baseline. When the count
  # did not rise, these are swaps (one file fixed, another broken) or renames:
  # named so a reviewer sees them, but not a failure.
  baseline_files "$id" | LC_ALL=C sort > "$tmp/$id.was"
  LC_ALL=C comm -13 "$tmp/$id.was" "$tmp/$id.now" > "$tmp/$id.new"

  if [ "$now" -gt "$was" ]; then
    went_up=1
    printf '%s  %s -> %s  UP +%s  %s\n' "$id" "$was" "$now" "$((now - was))" "$desc"
  elif [ "$now" -lt "$was" ]; then
    went_down=1
    printf '%s  %s -> %s  down %s  %s\n' "$id" "$was" "$now" "$((was - now))" "$desc"
  else
    printf '%s  %s  ok  %s\n' "$id" "$now" "$desc"
  fi
  sed 's/^/    new: /' "$tmp/$id.new"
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
