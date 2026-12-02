# Refactor

Pay down recorded debt one small, safe step at a time.

The loop:

1. Pick one recipe below and one file (or one feature) it applies to.
2. Make the change.
3. Verify: `flutter analyze`, the existing tests, and `scripts/arch-check.sh`.
4. If the counts went down, run `scripts/arch-check.sh --update` to lock them in.

Stop and ask the user when a step would change behavior, change a public API used outside the app, or touch more files than the user agreed to.

## FA01 Move data access out of the UI

**Preconditions:** the screen has a state class, or one can be added next to it following the project's pattern.

**Steps:**
1. Add the data call to the screen's state class as an event (Bloc), a method (Cubit, notifier, view model).
2. Give the state class the repository through its constructor; register or reuse it in the DI setup.
3. Make the screen dispatch the event or call the method, and render the resulting state.
4. Delete the repository, data source, or HTTP import from the screen.

**Verify:** the screen file no longer appears under FA01 in `scripts/arch-check.sh`; the screen still loads and shows errors as before.

**Stop when:** the data call is entangled with widget lifecycle code that you cannot move without changing behavior. Record it and ask.

## FA02 Move side effects out of the state class

**Preconditions:** the state class has a `BuildContext` parameter or calls navigation, dialogs, or snackbars.

**Steps:**
1. Add a state field or status value that describes the outcome (`saved`, `failed`, `needsConfirmation`).
2. Replace the navigation or dialog call with an emit or state change.
3. In the widget, react to that state in `BlocListener`, `ref.listen`, or a listener on the view model.
4. Remove the `BuildContext` parameter.

**Verify:** the state class compiles without `package:flutter/material.dart` UI calls; the navigation still happens once.

**Stop when:** the dialog's result feeds back into the state class mid-method. Split that method into two steps first, and ask if the flow changes.

## FA03 Make the domain pure

**Preconditions:** a domain file imports Flutter UI, an HTTP client, a service, or an API model.

**Steps:**
1. Replace UI types (`Color`, `IconData`, `TextStyle`) with domain values (enums, plain strings).
2. Map those values to UI types in the widget layer.
3. Replace service or API model usage with a repository method that returns domain models.
4. Remove the imports.

**Verify:** the file is gone from FA03; widgets still look the same.

**Stop when:** the domain model is also used as an API model. Fix FA07 for it first.

## FA04 Inject instead of construct

**Preconditions:** a class constructs a repository or service (`XRepository()`).

**Steps:**
1. Register the repository once in the DI setup file, if it is not there yet.
2. Add a constructor parameter of the repository's type to the class.
3. Replace the construction with the injected field.
4. Update the places that create the class to pass the dependency from DI.
5. In its tests, pass a fake.

**Verify:** the file is gone from FA04; the app starts; tests pass.

**Stop when:** the repository holds per-screen state that relied on a fresh instance. Move that state into the state class first, or ask.

## FA05 Untangle repositories

**Preconditions:** a repository imports another repository.

**Steps:**
1. Find what the importing repository needs from the other one.
2. Move that combination into a use case that takes both repositories, or into the view model that already uses both.
3. Make both repositories independent again.
4. Delete the import.

**Verify:** the file is gone from FA05; the combined behavior is covered by a test of the use case or view model.

**Stop when:** the two repositories own the same data. Merging them is a design decision; ask.

## FA06 Split a large file

**Preconditions:** a repository or state file is over the line limit.

**Steps:**
1. Group the methods by the data type or flow they serve.
2. Create one new class per group following the project's naming.
3. Keep the original class as a facade that delegates to the new classes, so callers do not change.
4. In later steps, move callers to the new classes one feature at a time, then delete the facade.

**Verify:** each new file is under the limit; callers compile unchanged after step 3.

**Stop when:** methods share private mutable state that does not split cleanly. Ask before restructuring that state.

## FA07 Map data models at the repository

**Preconditions:** a widget or state class uses an API model or a database model.

**Steps:**
1. Add a domain model with only the fields the UI needs.
2. Map the API model to it inside the repository.
3. Change the state class and widgets to use the domain model.

**Verify:** no UI file imports the API model; the screen renders the same values.

**Stop when:** the API model is also sent back to the server from the UI. Map in both directions in the repository, and ask if the request shape changes.

## FA08 Add a repository interface

**Preconditions:** callers depend on a concrete repository class.

**Steps:**
1. Extract `abstract interface class XRepository` with the public methods callers use.
2. Rename the concrete class to the project's implementation name (for example `XRepositoryImpl` or `XRepositoryRemote`) and make it implement the interface.
3. Register the interface type in the DI setup, bound to the implementation.
4. Add a fake implementation for tests.

**Verify:** callers compile against the interface; tests can use the fake.

**Stop when:** the class is used through static members. Convert those to instance members first, and ask if it changes call sites outside the feature.
