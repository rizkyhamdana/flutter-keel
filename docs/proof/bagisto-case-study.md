# Case study: Bagisto mobile app

What a flutter-keel audit found in the [Bagisto open-source e-commerce mobile app](https://github.com/bagisto/opensource-ecommerce-mobile-app), what it means, and what I would change first.

- App: Bagisto mobile, commit `bc6ff05` (2026-11-27). This was still the head of `main` on 2026-12-04, so the findings describe the current code.
- Size: 215 Dart files and about 115,000 lines under `lib/`, with 81 test files.
- Audit: flutter-keel 1.0.0, 2026-12-03. Per-file counts were added with flutter-keel 1.3.0 on 2026-12-04, on the same commit.
- Files the audit wrote: [audits/bagisto](audits/bagisto). The comparison between an agent with and without the skill is in the [proof README](README.md#with-and-without-the-skill).

Nothing was sent to Bagisto's repository. The app's repository does not state a licence, so this page names files and line numbers and describes the code instead of copying it.

## Summary

Bagisto is a well-organised app. It is feature-first, uses BLoC throughout, maps errors in the repositories, and keeps navigation and `BuildContext` out of its blocs. The debt it carries sits in a few places and comes from one pattern repeated in many screens: a widget builds its own GraphQL client and repository instead of getting them from the setup in `main.dart`.

That pattern accounts for most of the findings, and one small change in `main.dart` removes most of it. The rest is six large files that should stop growing, and two decisions the team has not written down yet.

## What is already good

These rules came back at zero, which is rare in an app this size:

| Rule | Result | What it means |
|---|---|---|
| FA02 State class uses `BuildContext`, navigation or dialogs | 0 | Blocs and cubits only hold state. Screens decide what to show and where to go. |
| FA05 Repository imports another repository | 0 | Repositories do not depend on each other, so each one can change on its own. |

Other things the audit found that are worth keeping:

- **One layout, everywhere.** Every feature has the same `data/`, `domain/` and `presentation/` folders, so a new developer, or an AI agent, knows where code goes.
- **Composition is done right in most screens.** Pages like `orders_page.dart` read a repository from context and pass it to `BlocProvider`. The audit counts this as correct and tuned its rules so it is not reported.
- **Errors are mapped once.** Repositories turn API errors into `AccountException` and `AuthException`, and blocs turn those into failure states.
- **The account feature is a good model to copy.** In the comparison test, both agents (with and without the skill) built a new account screen the same clean way, because the code around it was clean.

## What the audit found

Counts are files. The second number is matching lines in those files, from 1.3.0.

| Rule | Files | Lines | Where |
|---|---|---|---|
| FA01 UI calls or builds the data layer | 21 | 58 | Pages and widgets in account, cart, checkout, home, product and search |
| FA04 Repository or service built outside the DI setup | 13 | 21 | 12 widgets and `WishlistCubit` |
| FA06 Repository or state file over 800 lines | 6 | | Account and checkout repositories, four blocs |
| FA03 Domain imports local storage | 1 | 1 | `auth/domain/services/auth_storage.dart` |
| FA08 Repository without an interface | 9 of 9 | | All repositories are concrete classes |

### 1. Widgets build their own repositories

This is the main finding. In 8 files, a widget or cubit reads the access token, asks `GraphQLClientProvider` for an authenticated client, and builds an `AccountRepository` from it:

| File | Lines that break FA01 |
|---|---|
| `checkout/presentation/pages/checkout_page.dart` (3,345 lines) | 6 |
| `cart/presentation/pages/cart_page.dart` (2,795 lines) | 5 |
| `product/presentation/widgets/product_attributes_section.dart` | 5 |
| `auth/presentation/pages/account_page.dart` | 3 |
| `account/presentation/pages/add_review_page.dart` | 3 |
| `product/presentation/widgets/product_reviews_section.dart` | 3 |
| `checkout/presentation/pages/thankyou_page.dart` | 2 |
| `core/wishlist/wishlist_cubit.dart` (3 places, counted under FA04) | |

There is a reason for it. Account endpoints need a client that carries the customer's token, and the token changes when the customer logs in or out, so a single `AccountRepository` created at startup does not fit. Building it where it is needed is the quickest way around that.

The cost is that the widget now owns things it should not:

- **Testing.** A test cannot give these widgets a fake repository, because each one builds the real one. The app already has 81 test files; these code paths are the ones they cannot reach without a network.
- **Changes.** If the way a client is built changes (a new header, a refresh-token flow), it has to change in 8 places.
- **Copying.** New code copies the nearest example. In the comparison test, an agent asked to add a small card to the cart screen built its repository inside the widget, as the cart page does, and the check failed: FA01 21 → 22.

The other FA01 files follow the same idea with different parts: `search_page.dart` imports three data services and builds an `ImageSearchRepository`, `product_attributes_section.dart` imports Dio directly, and two account sheets and the channel logo widget read `SharedPreferences` directly.

### 2. Six files are too large to change safely

| File | Lines |
|---|---|
| `checkout/presentation/pages/checkout_page.dart` | 3,345 (page, not counted by FA06) |
| `cart/presentation/pages/cart_page.dart` | 2,795 (page, not counted by FA06) |
| `account/data/repository/account_repository.dart` | 2,033 |
| `checkout/presentation/bloc/checkout_bloc.dart` | 2,007 |
| `cart/presentation/bloc/cart_bloc.dart` | 1,125 |
| `checkout/data/repository/checkout_repository.dart` | 978 |
| `product/presentation/bloc/product_detail_bloc.dart` | 977 |
| `category/presentation/bloc/product_list_bloc.dart` | 855 |

`AccountRepository` covers profile, addresses, orders, reviews, wishlist, compare, downloads and invoices. That is why so many screens need it, and why it is built in so many places.

### 3. One storage class sits in the domain layer

`auth/domain/services/auth_storage.dart` wraps `SharedPreferences`. The domain layer should not know how data is stored. It is one file and it is easy to fix.

### 4. Two decisions are open

The audit wrote these into `ARCHITECTURE.md` as "Not decided", because the code does not show an answer:

- **Repository interfaces.** No repository has one (FA08). This matters as soon as the team wants widget or bloc tests with fakes.
- **`GraphQLClientProvider` outside `main.dart`.** The code documents it as the way to get a client, and it is called from widgets. If it is meant only for `main.dart`, that should be written down.

## Recommendations

In order of value for effort.

### 1. Register one `AccountRepositoryFactory` in `main.dart`

A factory is a function from a token to a repository:

```dart
typedef AccountRepositoryFactory =
    AccountRepository Function(String accessToken);
```

Register it once in `main.dart`, next to the other repositories, and inject it into the blocs and cubits that need account data. Widgets then read only their bloc.

This is what the agent with the skill built in the comparison test. The files are in [ab-cart-greeting/with](ab-cart-greeting/with), including the factory and a cubit that uses it.

It fixes the token problem in one place, lets tests pass a fake, and gives each of the 8 files above a clear way out. The files do not need to move at once: each one can switch to the factory the next time someone works on it.

### 2. Add the check to CI before fixing anything

```yaml
- run: scripts/arch-check.sh
```

The script and baseline from the audit work on Bagisto as it is today. With them in CI, the numbers above can only go down. This matters more than any single fix, because without it new code copies the old pattern faster than the team removes it.

### 3. Move `auth_storage.dart` to `auth/data/services/`

One file moves, and the 10 files that import it change one import line. FA03 goes to 0.

### 4. Stop the large files from growing

Do not split them in one big refactor. Put new account features (a new endpoint, a new screen) in a new repository instead of `AccountRepository`, and new checkout steps in their own bloc. The FA06 count holds, and over time the large files shrink as parts move out.

### 5. Write down the two open decisions

A short answer in `ARCHITECTURE.md` for each one is enough. Agents and new developers read that file before they change code, so a decision written there is followed.

## Try it on Bagisto

The tuned script and baseline from the audit:

```bash
git clone https://github.com/bagisto/opensource-ecommerce-mobile-app && cd opensource-ecommerce-mobile-app
mkdir -p scripts
cp /path/to/flutter-keel/docs/proof/audits/bagisto/arch-check.sh scripts/
cp /path/to/flutter-keel/docs/proof/audits/bagisto/arch-baseline.txt .arch-baseline
cp /path/to/flutter-keel/docs/proof/audits/bagisto/ARCHITECTURE.md .
chmod +x scripts/arch-check.sh && scripts/arch-check.sh
```

It prints the counts above and passes. To get the per-file line counts from 1.3.0, install the skill and run the audit again:

```bash
npx skills add rizkyhamdana/flutter-keel
```

Then `/keel-audit` in your agent.

## Limits

- The counts come from patterns, and the audit checked samples by hand, not every line. A few hits may be borderline. `ARCHITECTURE.md` lists the cases the audit decided were allowed.
- Line counts measure how deep a pattern goes, not how many separate problems there are. One problem can count as two lines, for example an import of `graphql_client.dart` and the repository call that uses it. The file counts are the better measure of how widespread a problem is.
- One finding is open to debate. `checkout_access_guard.dart` is a helper, not a widget, and it calls the cart bloc's repository directly. It is counted because it reaches past the bloc, but the team may have a reason for it.
- FA07 (API models used directly in widgets, about 62 files) is listed as known debt but not counted, because the team has not decided whether it wants domain models.
- The comparison test is one example with one model, not a measurement.
