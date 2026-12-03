#!/usr/bin/env bash
# Tests for the arch-check.sh template. Each test builds a throwaway Flutter-like
# project, copies the script into its scripts/ folder, and runs it.
set -u
SCRIPT="${ARCH_CHECK:-$(cd "$(dirname "$0")/.." && pwd)/skills/flutter-keel/references/templates/arch-check.sh}"
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
failures=0

new_project() {
  proj=$(mktemp -d "$root/p.XXXXXX")
  mkdir -p "$proj/scripts" "$proj/lib"
  cp "$SCRIPT" "$proj/scripts/arch-check.sh"
  chmod +x "$proj/scripts/arch-check.sh"
}
put() { mkdir -p "$(dirname "$proj/$1")"; printf '%s\n' "$2" > "$proj/$1"; }
run() { out=$("$proj/scripts/arch-check.sh" "$@" 2>&1); status=$?; }
expect() { # expect DESCRIPTION COMMAND...
  desc=$1; shift
  if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; echo "${out:-}" | sed 's/^/     | /'; failures=$((failures + 1)); fi
}
has() { printf '%s\n' "$out" | grep -qF -- "$1"; }
lacks() { ! has "$1"; }
status_is() { [ "$status" -eq "$1" ]; }
count_is() { grep -qx "$1=$2" "$proj/.arch-baseline"; }
baseline_lacks() { ! grep -qF -- "$1" "$proj/.arch-baseline"; }
listed() { grep -qxE -- "$1:$(printf '%s' "$2" | sed 's/[][\\.*^$/+?(){}|]/\\&/g')(=[0-9]+)?" "$proj/.arch-baseline"; }
recorded() { grep -qxF -- "$1:$2=$3" "$proj/.arch-baseline"; }

# --- setup errors -----------------------------------------------------------
new_project; rmdir "$proj/lib"; run
expect "no lib/ exits 2" status_is 2
expect "no lib/ explains" has "no lib/ directory"

new_project; run
expect "missing baseline exits 2" status_is 2
expect "missing baseline says how to create it" has "--update"

new_project; run --bogus
expect "unknown flag exits 2" status_is 2

# --- FA01 UI imports data layer ---------------------------------------------
new_project
put lib/ui/profile/widgets/profile_screen.dart "import 'package:app/data/repositories/user_repository.dart';"
put lib/feature/cart/cart_page.dart "import '../../data/repository/cart_repository.dart';"
put lib/ui/profile/view_models/profile_view_model.dart "import 'package:app/data/repositories/user_repository.dart';"
put lib/feature/cart/bloc/cart_bloc.dart "import '../../../data/repository/cart_repository.dart';"
put lib/ui/home/widgets/home_screen.dart "// import 'package:app/data/services/api_client.dart';
/* import 'package:dio/dio.dart';
   still a comment */
final url = 'https://example.com/services/x'; // services/ in a string"
put lib/ui/cart/widgets/cart_screen.dart "import 'package:app/services/locator.dart';
import 'package:app/services/navigation_service.dart';"
put lib/ui/order/widgets/order_screen.dart "import 'package:app/data/services/api_client.dart';"
run --update
expect "FA01 counts repository and API client imports, not locator or navigation services" count_is FA01 3
expect "FA01 lists the page" listed FA01 'lib/feature/cart/cart_page.dart'
expect "FA01 ignores view models and blocs" baseline_lacks "FA01:lib/ui/profile/view_models/profile_view_model.dart"
expect "FA01 ignores commented imports" baseline_lacks "FA01:lib/ui/home/widgets/home_screen.dart"

# --- FA01 broader UI coverage (validation findings) ---------------------------
new_project
put lib/widgets/app_base_state.dart "import '../data/repository/user_repository.dart';"
put lib/feature/checkout/checkout_confirm_sheet.dart "import '../../data/repository/checkout_repository.dart';"
put lib/feature/checkout/checkout_dialog.dart "import '../../data/database/note_db.dart';"
put lib/feature/checkout/bloc/checkout_state.dart "class CheckoutState {}"
run --update
expect "FA01 counts widget State bases, sheets, dialogs, and local DB access" count_is FA01 3

# --- FA02 state class uses BuildContext -------------------------------------
new_project
put lib/feature/a/bloc/a_bloc.dart "void go(BuildContext context) => Navigator.of(context).pop();"
put lib/feature/a/bloc/b_cubit.dart "class BCubit {}"
put lib/feature/a/a_page.dart "Widget build(BuildContext context) => Text('');"
put lib/feature/b/cubit.dart "void done() => locator<NavigationService>().navigatorKey.currentState!.pop();"
run --update
expect "FA02 counts the bloc with BuildContext and a bare cubit.dart using a navigator key" count_is FA02 2

# --- FA03 domain imports ----------------------------------------------------
new_project
put lib/domain/models/user.dart "import 'package:flutter/material.dart';"
put lib/domain/models/booking.dart "import 'package:flutter/foundation.dart';"
put lib/domain/use_cases/checkout.dart "import 'package:app/data/services/api_client.dart';"
put lib/domain/use_cases/place_order.dart "import 'package:app/data/repositories/order/order_repository.dart';"
run --update
expect "FA03 counts material and data imports, not foundation" count_is FA03 2
expect "FA03 allows use cases to depend on repositories" baseline_lacks "FA03:lib/domain/use_cases/place_order.dart"

# --- FA04 construction outside DI -------------------------------------------
new_project
put lib/feature/a/a_page.dart "final repo = UserRepository();"
put lib/feature/b/bloc/b_bloc.dart "BBloc() : super(Init()) { _api = new ApiService(); }"
put lib/data/repositories/user_repository.dart "class UserRepository {
  UserRepository({required ApiService api}) : _api = api;
  final ApiService _api;
}"
put lib/config/dependencies.dart "final r = UserRepository(api: ApiService());"
put lib/main.dart "void main() => runApp(App(repo: UserRepository()));"
put lib/feature/c/bloc/c_bloc.dart "final h = await InvoiceRepository().list();"
put lib/feature/d/bloc/d_bloc.dart "    SettingsRepository().save(value);"
put lib/feature/e/bloc/e_bloc.dart "_repo = repo ?? CatalogRepository();"
run --update
expect "FA04 counts page and bloc, not the class itself, DI file or main" baseline_lacks "FA04:lib/data/repositories/user_repository.dart"
expect "FA04 counts await, statement-start, and ?? constructions" count_is FA04 5

# --- FA05 repository imports repository -------------------------------------
new_project
put lib/data/repositories/auth_repository_impl.dart "import 'package:app/domain/repositories/auth_repository.dart';"
put lib/data/repositories/order_repository.dart "import 'user_repository.dart';"
put lib/data/repositories/user_repository.dart "import '../services/api_client.dart';"
put lib/data/repositories/booking/booking_repository_remote.dart "import 'booking_repository.dart';"
put lib/data/repositories/booking/booking_repository_local.dart "import 'booking_repository.dart';
import '../user/user_repository_local.dart';"
run --update
expect "FA05 counts order_repository and the local repo importing another repo" count_is FA05 2
expect "FA05 allows _remote/_local implementations to import their own interface" baseline_lacks "FA05:lib/data/repositories/booking/booking_repository_remote.dart"
expect "FA05 catches imports of another repository's implementation" listed FA05 'lib/data/repositories/booking/booking_repository_local.dart'
expect "FA05 names order_repository" listed FA05 'lib/data/repositories/order_repository.dart'

# --- FA06 long files --------------------------------------------------------
new_project
mkdir -p "$proj/lib/data/repository"
awk 'BEGIN { for (i = 0; i < 801; i++) print "// line" }' > "$proj/lib/data/repository/big_repository.dart"
awk 'BEGIN { for (i = 0; i < 800; i++) print "// line" }' > "$proj/lib/data/repository/ok_repository.dart"
mkdir -p "$proj/lib/feature/x"
awk 'BEGIN { for (i = 0; i < 801; i++) print "// line" }' > "$proj/lib/feature/x/cubit.dart"
run --update
expect "FA06 counts files over 800 lines, including a bare cubit.dart" count_is FA06 2

# --- generated files, spaces, CRLF ------------------------------------------
new_project
put lib/feature/a/a_page.g.dart "import '../../data/repository/x_repository.dart';"
put "lib/feature/my feature/my_page.dart" "import '../../data/repository/x_repository.dart';"
printf "import '../../data/repository/x_repository.dart';\r\n" > "$proj/lib/feature/a/crlf_page.dart"
run --update
expect "generated skipped; spaced path and CRLF counted" count_is FA01 2

# --- empty files and empty lib ---------------------------------------------
new_project
: > "$proj/lib/empty_page.dart"
put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';"
run --update
expect "empty dart file causes no errors" lacks "No such file"
expect "empty dart file still counts the real violation" count_is FA01 1

new_project
run --update
expect "empty lib/ records zero counts" count_is FA01 0

# --- review findings: string literals, class name suffixes ------------------
new_project
put lib/ui/a/widgets/a_screen.dart "final h = {'Accept': '*/*'};
import 'package:dio/dio.dart';"
put lib/ui/b/widgets/b_screen.dart "final type = 'image/*';
final r = OrderRepository();"
put lib/ui/c/widgets/c_screen.dart "/* real block comment
import 'package:dio/dio.dart'; */
class C {}"
put lib/ui/d/widgets/d_screen.dart "final r = AuthRepositoryRemote(api);
final c = ApiClient();"
put lib/ui/e/widgets/e_screen.dart "Widget build(BuildContext context) => MultiRepositoryProvider(providers: [], child: x);"
run --update
expect "'*/*' in a string does not hide a later import" listed FA01 'lib/ui/a/widgets/a_screen.dart'
expect "'image/*' in a string does not hide a later construction" listed FA04 'lib/ui/b/widgets/b_screen.dart'
expect "a real block comment still hides its content" baseline_lacks "FA01:lib/ui/c/widgets/c_screen.dart"
expect "FA04 counts XRepositoryRemote() and ApiClient()" listed FA04 'lib/ui/d/widgets/d_screen.dart'
expect "FA04 ignores MultiRepositoryProvider" baseline_lacks "FA04:lib/ui/e/widgets/e_screen.dart"

# --- review findings: unreadable or hand-edited baselines -------------------
new_project
put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';"
printf '# old\r\nFA01=0\r\n' > "$proj/.arch-baseline"
run
expect "a CRLF baseline still fails when a count rises" status_is 1
printf 'FA01 = 0  # hand edit\n' > "$proj/.arch-baseline"
run
expect "a hand-edited 'FA01 = 0  # note' baseline still fails when a count rises" status_is 1
printf 'FA01=lots\n' > "$proj/.arch-baseline"
run
expect "a non-numeric baseline value exits 2" status_is 2
expect "a non-numeric baseline value is explained" has "not a number"

# --- v1.0 gaps ---------------------------------------------------------------
new_project
put lib/data/repositories/order_repository.dart "import 'base_repository.dart';
import 'abstract_repository.dart';"
put lib/domain/use_cases/sync.dart "import '../../features/sync/data/sync_remote_service.dart';"
put lib/domain/models/invoice.dart "import 'invoice_response.dart';"
put lib/ui/x/widgets/x_screen.dart "import 'api_client.dart';"
put lib/ui/y/widgets/y_screen.gen.dart "import 'package:dio/dio.dart';"
put lib/l10n/app_localizations_en.dart "import 'package:dio/dio.dart';"
put lib/ui/z/widgets/z=odd_screen.dart "import 'package:dio/dio.dart';"
run --update
expect "FA05 ignores shared base and abstract repository imports" count_is FA05 0
expect "FA03 counts domain imports of services and API responses by file name" count_is FA03 2
expect "FA01 counts a bare relative api_client.dart import" listed FA01 'lib/ui/x/widgets/x_screen.dart'
expect "generated .gen.dart and app_localizations files are skipped" sh -c "! grep -qE 'FA01:lib/(ui/y|l10n)/' '$proj/.arch-baseline'"
expect "a file name containing = is read as a file" listed FA01 'lib/ui/z/widgets/z=odd_screen.dart'

# --- 1.1 gaps found by the public-app audits ------------------------------------
new_project
put lib/domain/use_cases/share.dart "import 'package:material_ui/material_ui.dart';"
put lib/domain/use_cases/format.dart "import '../../ui/core/ui/date_format.dart';"
put lib/ui/cart/widgets/greeting_card.dart "class GreetingCard {
  final make = () =>
      AccountRepository(
        client: buildClient(token),
      );
}"
put lib/data/repositories/user_repository.dart "class UserRepository {
  UserRepository(
    this._client,
  );
}"
put lib/ui/m/widgets/m_screen.mapper.dart "import 'package:dio/dio.dart';"
put lib/ui/gallery/widgets/gallery_screen.dart "import 'package:photos/db/files.dart';"
run --update
expect "FA03 counts material_ui and imports of the ui/ folder" count_is FA03 2
expect "FA04 counts a construction split across lines after =>" listed FA04 'lib/ui/cart/widgets/greeting_card.dart'
expect "FA04 ignores a multi-line constructor declaration" baseline_lacks "FA04:lib/data/repositories/user_repository.dart"
expect "generated .mapper.dart files are skipped" baseline_lacks "lib/ui/m/widgets/m_screen.mapper.dart"
expect "FA01 counts imports from a db/ folder" listed FA01 'lib/ui/gallery/widgets/gallery_screen.dart'

# --- ratchet ----------------------------------------------------------------
new_project
put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';"
put lib/feature/b/b_page.dart "import '../../data/repository/b_repository.dart';"
run --update
expect "update exits 0" status_is 0
run
expect "unchanged project passes" status_is 0
expect "unchanged prints ok" has "FA01  2  ok"

put lib/feature/c/c_page.dart "import '../../data/repository/c_repository.dart';"
run
expect "new violation fails" status_is 1
expect "new violation shows the count" has "FA01  2 -> 3  UP +1"
expect "new violation names the file" has "new: lib/feature/c/c_page.dart"
run --update
expect "update refused when a count went up" status_is 1
expect "baseline unchanged after refusal" count_is FA01 2

put lib/feature/c/c_page.dart "class C {}"
put lib/feature/b/b_page.dart "class B {}"
run
expect "fewer violations pass" status_is 0
expect "fewer violations hint at --update" has "down 1"
run --update
expect "update after improvement lowers baseline" count_is FA01 1

# swap: fix one, break another -> same count, passes (count semantics)
put lib/feature/a/a_page.dart "class A {}"
put lib/feature/b/b_page.dart "import '../../data/repository/b_repository.dart';"
run
expect "swapping one violation for another keeps the count and passes" status_is 0
expect "a swap names the newly breaking file" has "new: lib/feature/b/b_page.dart"
expect "a swap prints a warning" has "warning:"

# --- per-file counts (1.3.0) --------------------------------------------------
new_project
put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';
import '../../data/repository/b_repository.dart';"
put lib/feature/b/b_page.dart "import '../../data/repository/c_repository.dart';"
mkdir -p "$proj/lib/data/repository"
awk 'BEGIN { for (i = 0; i < 801; i++) print "// line" }' > "$proj/lib/data/repository/big_repository.dart"
run --update
expect "baseline records matching lines per file" recorded FA01 lib/feature/a/a_page.dart 2
expect "a file with one match records 1" recorded FA01 lib/feature/b/b_page.dart 1
expect "the file count is unchanged by per-file counts" count_is FA01 2
expect "FA06 lists the file without a count" grep -qx 'FA06:lib/data/repository/big_repository.dart' "$proj/.arch-baseline"

put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';
import '../../data/repository/b_repository.dart';
import '../../data/repository/d_repository.dart';"
run
expect "a new violation inside a listed file fails" status_is 1
expect "it says which rule got deeper" has "FA01  2  DEEPER in 1 file(s)"
expect "it names the file and both numbers" has "deeper: lib/feature/a/a_page.dart 2 -> 3"
expect "it explains the formatting case" has "If only formatting changed"
run --update
expect "update is refused when a file got deeper" status_is 1
expect "the file's number is unchanged after refusal" recorded FA01 lib/feature/a/a_page.dart 2

put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';"
run
expect "fewer violations inside a file pass" status_is 0
expect "fewer violations inside a file are shown" has "fewer: lib/feature/a/a_page.dart 2 -> 1"
expect "fewer violations hint at --update" has "Some counts went down"
run --update
expect "update lowers the file's number" recorded FA01 lib/feature/a/a_page.dart 1

# moving code around inside a file does not change its number
put lib/feature/b/b_page.dart "class B {}
import '../../data/repository/c_repository.dart';"
run
expect "moving a matching line within a file passes" status_is 0
expect "moving a matching line prints no per-file change" lacks "deeper:"

# a renamed file keeps the file-count rule: warning, not failure
mv "$proj/lib/feature/b/b_page.dart" "$proj/lib/feature/b/b_screen.dart"
run
expect "a renamed file with the same violations passes" status_is 0
expect "a renamed file is named with a warning" has "new: lib/feature/b/b_screen.dart"

# a baseline written before 1.3.0 has no per-file numbers
new_project
put lib/feature/a/a_page.dart "import '../../data/repository/a_repository.dart';
import '../../data/repository/b_repository.dart';"
printf '# FA01 old\nFA01=1\nFA01:lib/feature/a/a_page.dart\n' > "$proj/.arch-baseline"
run
expect "an old baseline without numbers still passes" status_is 0
expect "an old baseline is not compared per file" lacks "deeper:"
run --update
expect "update fills in the numbers of an old baseline" recorded FA01 lib/feature/a/a_page.dart 2

# FA05 counts each offending import
new_project
put lib/data/repositories/order_repository.dart "import 'user_repository.dart';
import 'cart_repository.dart';"
run --update
expect "FA05 records one per imported repository" recorded FA05 lib/data/repositories/order_repository.dart 2

# baseline from an older version without a rule
new_project
put lib/feature/a/a_page.dart "class A {}"
printf '# old\nFA01=0\n' > "$proj/.arch-baseline"
run
expect "rule missing from baseline does not fail" status_is 0
expect "rule missing from baseline is reported" has "new rule, not in baseline"

# runs from another working directory
new_project
put lib/feature/a/a_page.dart "class A {}"
(cd / && "$proj/scripts/arch-check.sh" --update >/dev/null 2>&1)
expect "works when called from another directory" test -f "$proj/.arch-baseline"

echo
if [ "$failures" -eq 0 ]; then echo "all arch-check tests passed"; else echo "$failures arch-check test(s) failed"; exit 1; fi
