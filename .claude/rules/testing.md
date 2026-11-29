---
paths:
  - "ConjugarTests/**"
---

# ConjugarTests

## XCTest + MainActor: the isolated-deinit crash (write new tests in Swift Testing)

> **Landmine (Xcode 26.3).** Under `SWIFT_DEFAULT_ACTOR_ISOLATION =
> MainActor`, every pure-Swift `@MainActor` class gets an *isolated deinit*, and this
> toolchain's `swift_task_deinitOnExecutorImpl` **double-frees** (`malloc: pointer being
> freed was not allocated` → SIGABRT) when **XCTest** deallocates such an object at
> teardown. It fires mostly through `World.deinit` releasing its `@MainActor` service
> members when a test reassigns `Current` in `setUp`. It is **test-only** — the shipping
> app never deallocates `World` (a `Current` singleton) — and **Swift Testing does not
> trigger it** (Konjugieren's all–Swift Testing suite is why it never hit this).
>
> **Convention: write new tests as Swift Testing** (`@Suite`/`@Test`/`#expect`), not
> XCTest. Add `@MainActor` to a suite that touches MainActor types; leave engine suites
> nonisolated (they touch only the nonisolated engine). `@Test(arguments:)` collections
> are evaluated *outside* the suite's isolation, so any static data they reference must
> be `nonisolated`.
>
> No XCTest suite remains: the last four (`DisplayTenseTests`, `DisplayPersonNumberTests`,
> `IntExtensionTests`, `RatingsFetcherTests`) were converted on 2026-11-29. The rule still
> stands, since MainActor default isolation remains: a new pure-Swift `@MainActor` object
> deallocated by XCTest will hit the same double-free, so **write new tests in Swift Testing.**
>
> **A suite that needs a service hands it in rather than setting `Current`.** Swift Testing
> runs suites in parallel, and `.serialized` orders only the tests within one suite, so a
> write to the global `Current` races every suite that reads it. `RatingsFetcherTests` was
> kept on XCTest for that reason until `RatingsFetcher.ratingsDescription(session:)` took
> the session as a parameter.

## Give a test's `Quiz` and `PracticeStore` their own state

`Current` is one global, shared by every suite in the run. A `Quiz` built without
`practice:` records its answers in `Current.practice`, from which any later ranked quiz draws due
items, so every test that builds a `Quiz` passes `practice: PracticeStore(getterSetter:
GetterSetterFake())`, or a store it means to inspect. A test that counts days on a
`PracticeStore` gives it a fixed calendar (`calendar:`) and a fixed date (`at:`) rather than
counting back from `Date.now`, which is off by one near a daylight-saving change.
