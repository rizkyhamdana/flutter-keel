# Proof

What flutter-keel did on four public Flutter apps, and what changed when an agent used it versus when it did not. Everything here can be checked: the apps are public, the commits are pinned, and the files each audit wrote are in this folder.

Run on 2026-12-03 with flutter-keel 1.0.0. Each run was a fresh Claude Code agent (Claude Opus 5.5) given only the skill and the user's prompt. Nothing was sent back to the apps' repositories.

## Audits

Prompt: "Audit the architecture of this app."

| App | Commit | Stack the audit detected | FA01 | FA02 | FA03 | FA04 | FA05 | FA06 | FA08 |
|---|---|---|---|---|---|---|---|---|---|
| [Compass](https://github.com/flutter/samples/tree/main/compass_app) (official Flutter sample) | `a5bccd2` | Provider, official hybrid layout | 0 | 0 | 1 | 0 | 0 | 0 | 0 of 7 |
| [LocalSend](https://github.com/localsend/localsend) | `0b4639a` | Refena, layered by type, no repository layer | 5 | 6 | n/a | 1 | n/a | 1 | n/a |
| [Bagisto mobile](https://github.com/bagisto/opensource-ecommerce-mobile-app) | `bc6ff05` | BLoC, feature-first | 21 | 0 | 1 | 13 | 0 | 6 | 9 of 9 |
| [Ente Photos](https://github.com/ente/ente/tree/main/mobile/apps/photos) | `062beb6` | No state library, layered by type | 66 | 0 | n/a | 7 | n/a | 10 | n/a |

FA08 counts repositories without an interface. `n/a` means the app has no layer the rule applies to.

How to read the numbers:

- Every count is after the audit tuned the script's patterns to the app and opened sample files to confirm them. The untuned defaults were off in both directions: Bagisto's default FA01 count was 30, and 11 of those were pages that only pass a repository into `BlocProvider`, which is composition. Compass's default FA03 missed the one real violation, because the app imports Material through `material_ui`. These gaps were fixed in 1.1.0.
- The audits found what each team would recognise. Compass, the Flutter team's reference app, is clean except for one use case that imports a UI package to format a date. LocalSend's six FA02 hits are notifiers that navigate through a global router context, which matches a "Remove Routerino" TODO in LocalSend's own code. Bagisto's checkout and cart pages, over 2,700 lines each, call repositories, Dio, and token storage from the widget.
- Large codebases carry this kind of debt; these are good apps. The point is the count, and that it can only go down from here.

Files each audit wrote, as the skill left them:

- [audits/compass](audits/compass)
- [audits/localsend](audits/localsend)
- [audits/bagisto](audits/bagisto), with a longer write-up in [bagisto-case-study.md](bagisto-case-study.md)
- [audits/ente-photos](audits/ente-photos)

`arch-baseline.txt` is the audit's `.arch-baseline`, renamed so it shows in the file list.

## With and without the skill

Same app (Bagisto), same model, same prompt, two agents. One worked on the app as published, the other on the app after a flutter-keel audit. Both results were measured with the same tuned `arch-check.sh`.

### Round 1: void

Prompt: "Add a 'My reviews' screen." Both agents found the screen already existed and built nothing. Correct behaviour on both sides, and no comparison.

### Round 2: no difference

Prompt: "Add a 'Spending summary' screen in the account feature." The account feature already follows a clean pattern (bloc, injected repository). Both agents wrote the same structure: a cubit with the repository passed in, a page that imports only the cubit. Both passed `arch-check.sh` with no count change.

Where the surrounding code is clean, a capable agent copies the clean pattern without help.

### Round 3: the difference

Prompt: "On the cart screen, for logged-in customers, show a small card at the top that greets them by first name and shows their default shipping address. Load both from their account. Guests don't see the card."

The cart page already builds a token, a GraphQL client, and an `AccountRepository` inside the widget for its wishlist button. That is the nearest example of "load something from the account".

| | Without the skill | With the skill |
|---|---|---|
| New widget | Imports the GraphQL client and `AccountRepository`, and builds the repository inside the widget, as the cart page next to it does | Reads only its cubit |
| Where the repository comes from | Built per widget from the token | An `AccountRepositoryFactory` (token to repository) registered in `main.dart`, injected into the cubit |
| `arch-check.sh` | Failed: FA01 21 → 22, naming the new widget | Passed, no count change |
| Existing debt | Not mentioned | Named in the report, not added to, with the new factory offered as the fix |

The agent without the skill wrote working, tested code. It also copied the debt next to it, and the ratchet caught that in one line of output. The agent with the skill knew the cart page's pattern was recorded debt and built the injection path instead.

Files:

- [ab-cart-greeting/without](ab-cart-greeting/without): the new cubit and widget, and the `arch-check.sh` output.
- [ab-cart-greeting/with](ab-cart-greeting/with): the new cubit, widget, and factory, and the `arch-check.sh` output.

Only files the agents created are included. Changes to Bagisto's own files (registering the factory in `main.dart`, a header slot on the cart page) are described above rather than copied, because the app's repository does not state a licence.

## What this shows, and what it does not

It shows that:

- the audit finds real, confirmable violations in production apps with four different state approaches, including two the skill does not name;
- the ratchet fails CI on a new violation and names the file;
- in code that already carries debt, an agent with the skill avoided copying that debt where an agent without it did not.

It does not show:

- that agents write worse code everywhere without the skill. Round 2 found no difference;
- a rate. One comparison is an example, not a measurement;
- results for other models. All runs used the same model.

## Reproduce an audit

```bash
git clone https://github.com/localsend/localsend && cd localsend && git checkout 0b4639a && cd app
mkdir -p scripts && cp /path/to/flutter-keel/docs/proof/audits/localsend/arch-check.sh scripts/
chmod +x scripts/arch-check.sh && scripts/arch-check.sh --update
```

The counts match the table above. Use the matching folder and commit for the other apps (Compass lives in `flutter/samples` under `compass_app/app`, Ente Photos in `ente/ente` under `mobile/apps/photos`).
