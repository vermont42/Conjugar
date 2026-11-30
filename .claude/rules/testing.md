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

## The shared helper, `QuizTestSupport.swift`

Build a test's quiz with `Quiz.test(...)` (level, region, tú or vos, or whole `settings:`; `seed:`;
`shouldShuffle:`; `now:`), which gives it a `PracticeStore.test()` of its own, its own
`QuizAbandonment` store, and its own `SplitMix64`, and dates it `TestDate.today` (noon, 24 November
2026, in GMT). Count days with `TestDate.daysAgo(_:)` and `TestDate.calendar`, and move time with
`TestClock`. A seeded generator belongs to one test: declare `var generator = SplitMix64(seed:)`
inside the test, never as a `static var` that the suite's tests share, since what each draws would
then depend on which ran before. Drive a quiz with `answerAsked(rightly:)` and `finishRound(...)`,
which answer each kind of question as the app's learner would (a choice by choosing, Name the Form by
naming, the rest by typing into the field), and read a spy's signals with `parameters(of:)`.

A test that would pass by chance with its guarantee deleted (a "distinct", "new", or "never twice
running" over one seed and a pool large enough to oblige) loops over a hundred seeds or shrinks the
pool. A count tied to today's verb list says in its comment that it is a tripwire.

## The language

The scheme's test action runs in English (`language = "en"`, `region = "US"`), so the tests that
read English text pass whatever language the simulator is in.

