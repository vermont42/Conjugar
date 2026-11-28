# Fix the Verbs Tab's Truncated Search Prompt

Written 2026-11-28 by the Konjugieren session that fixed the same bug there. Run this in a fresh
Conjugar session.

## The bug

Josh's screenshot, `~/Downloads/s1.jpg`, shows the Verbs tab on his iPhone with the text size at
XXXL, the largest size below the accessibility sizes. The search field's prompt reads "Verb,
conjugation, or Engli…". The phone is 375 points wide, the width of an iPhone 12 mini, 13 mini,
or SE.

**In Spanish, the bug is worse than the screenshot shows.** "Verbo, conjugación o significado en
inglés" is 320 points wide at the default text size (L). On a 375-point phone, the field has 296
points for text, so Spanish users of those phones see a truncated prompt at the default size.

Josh does not want the prompt shortened for everyone. He wants the full prompt wherever it fits,
and a shorter one only where it would truncate.

## What Konjugieren learned (read before starting)

Konjugieren fixed this in commit `08457b7`. Read these three files before writing code:

- `../Konjugieren/Konjugieren/Utils/SearchPrompt.swift`: the fitting logic, about 50 lines.
- `../Konjugieren/KonjugierenTests/Utils/SearchPromptTests.swift`: its parameterized test.
- `../Konjugieren/docs/blog_notes.md`, the entry "The Search Prompt That Lost Three Points
  (2026-11-28)": what was tried, what failed, and why.

The facts that entry rests on were measured on the iOS 26.3 simulators with a temporary probe that
read the live `UISearchTextField`. They are facts about UIKit, not about Konjugieren, so they hold
here:

1. **The `prompt:` of `.searchable` is a UIKit placeholder, not a SwiftUI view.**
   `minimumScaleFactor` and `ViewThatFits` cannot reach it.
2. **The field's font is exactly `UIFont.preferredFont(forTextStyle: .body)`** at every size. The
   field does not use Conjugar's serif. `s1.jpg` shows the system font.
3. **Geometry.** The field sits 16 points from each edge of the content in compact width and 20
   in regular width. Its text area ends 7 points before the field's trailing edge. It begins past
   the magnifying glass, at a leading inset that grows with the text size:

   | Size | XS | S | M | L | XL | XXL | XXXL | AX1 | AX2 | AX3 | AX4 | AX5 |
   |---|---|---|---|---|---|---|---|---|---|---|---|---|
   | Inset (pt, rounded up) | 36 | 37 | 39 | 40 | 42 | 45 | 47 | 52 | 58 | 57 | 63 | 69 |

   AX3's inset is smaller than AX2's. That dip is real, not a typo.
4. **UIKit already shrinks the placeholder at the five accessibility sizes.** There, the private
   `UISearchBarTextFieldLabel` has `adjustsFontSizeToFitWidth` on and `minimumScaleFactor` set to
   14 divided by the font size, so the prompt shrinks to fit down to 14 points. From XS through
   XXXL it is off, and a long prompt truncates.
5. **Shrinking at every size cannot be done cleanly.** An appearance proxy for
   `adjustsFontSizeToFitWidth` is silently ignored, because the property is not a
   `UI_APPEARANCE_SELECTOR`. Both `UISearchTextField.appearance()` and
   `UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self])` were tried. Setting it
   once on the live field did not stick either. Do not retry these. Josh chose the shorter-prompt
   ladder below over a view-hierarchy hack.

## How Conjugar differs from Konjugieren

**The prompts are longer.** Widths measured in the system font, which matches UIKit to within half
a point:

| Prompt | M (16 pt) | L (17) | XL (19) | XXL (21) | XXXL (23) | 14 pt |
|---|---|---|---|---|---|---|
| Verb, conjugation, or English meaning | 274 | 287 | 318 | 342 | 370 | 244 |
| Verbo, conjugación o significado en inglés | 305 | 320 | 355 | 382 | 414 | 272 |

The text area on a 375-point phone is 297 points at M, 296 at L, and 289 at XXXL. On the
402-point "Conjugar iPhone 17" simulator, it is 323 at L and 316 at XXXL.

**At accessibility sizes, measure at 14 points instead of returning the full prompt.** Konjugieren
returns its full prompt at every accessibility size, because its longest prompt fits even at
UIKit's 14-point floor. Conjugar's Spanish prompt does not. At AX5 on a 375-point phone, the text
area is 267 points, and the prompt needs 272 even at 14 points. So at an accessibility size,
measure each candidate in a 14-point system font, which is the smallest UIKit will shrink it to.
This also needs the AX rows of the inset table above.

**Only the Verbs tab needs it.** The Models tab's "Search models" and "Buscar modelos" are 148 and
160 points at XXXL, and they never truncate. Leave `ModelBrowseView` alone.

## Steps

### 1. Strings

Add two shorter rungs for the Verbs prompt. Proposed wording (Josh may revise the Spanish):

| Key | en | es |
|---|---|---|
| `BrowseVerbs.searchPromptVerbConjugationOrMeaning` (exists) | Verb, conjugation, or English meaning | Verbo, conjugación o significado en inglés |
| `BrowseVerbs.searchPromptShort` | Verb, conjugation, or meaning | Verbo, conjugación o significado |
| `BrowseVerbs.searchPromptShortest` | Verb or meaning | Verbo o significado |

Konjugieren's ladder ends in "Search". Conjugar's does not need that rung. The shortest rung is at
most 190 points at XXXL and fits any width down to about 280 points, below which there is no iPhone
or iPad layout. `longestFitting` returns the last rung even when nothing fits, so a ladder needs no
rung that is guaranteed to fit.

Add the accessors to `Conjugar/Supporting/L.swift` and the entries to
`Conjugar/Supporting/Localizable.xcstrings`. Follow `.claude/rules/localization.md`, which loads
when you touch either file. In particular, keep the keys sorted ignoring case, and mark both `en`
and `es` `"translated"`. Then validate the JSON, and confirm with `git diff --stat` that the
catalog shows insertions only.

### 2. `Conjugar/Utils/SearchPrompt.swift`

Port Konjugieren's file with the accessibility change. Use Conjugar's file-header style (see
`Conjugar/Views/VerbBrowseView.swift`).

```swift
import SwiftUI
import UIKit

enum SearchPrompt {
  private static let trailingInset: CGFloat = 7
  // UIKit shrinks the placeholder to fit at accessibility sizes, but no smaller than the field's
  // 14-point minimumFontSize. Below those sizes it truncates.
  private static let accessibilityFloor: CGFloat = 14

  static func longestFitting(
    _ candidates: [String],
    containerWidth: CGFloat,
    dynamicTypeSize: DynamicTypeSize,
    sizeClass: UserInterfaceSizeClass?
  ) -> String {
    let longest = candidates.first ?? ""
    guard containerWidth > 0 else {
      return longest
    }
    let font = dynamicTypeSize.isAccessibilitySize
      ? UIFont.systemFont(ofSize: accessibilityFloor)
      : UIFont.preferredFont(
        forTextStyle: .body,
        compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
      )
    let fieldMargin: CGFloat = sizeClass == .regular ? 20 : 16
    let available = containerWidth - 2 * fieldMargin - leadingInset(dynamicTypeSize) - trailingInset
    return candidates.first { width(of: $0, in: font) <= available } ?? candidates.last ?? longest
  }

  private static func width(of prompt: String, in font: UIFont) -> CGFloat {
    ceil((prompt as NSString).size(withAttributes: [.font: font]).width)
  }

  // Where UISearchTextField's text begins, past the magnifying glass, as measured on iOS 26.3.
  private static func leadingInset(_ dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    switch dynamicTypeSize {
    case .xSmall:
      return 36
    case .small:
      return 37
    case .medium:
      return 39
    case .large:
      return 40
    case .xLarge:
      return 42
    case .xxLarge:
      return 45
    case .xxxLarge:
      return 47
    case .accessibility1:
      return 52
    case .accessibility2:
      return 58
    case .accessibility3:
      return 57
    case .accessibility4:
      return 63
    case .accessibility5:
      return 69
    @unknown default:
      return 69
    }
  }
}
```

A width of 0 means the view has not been measured yet. Returning the longest prompt then avoids a
flash of a shorter one on launch.

### 3. Wire it into `VerbBrowseView`

In `Conjugar/Views/VerbBrowseView.swift`, add:

```swift
@Environment(\.dynamicTypeSize) private var dynamicTypeSize
@Environment(\.horizontalSizeClass) private var horizontalSizeClass
@State private var searchFieldContainerWidth: CGFloat = 0

private var searchPrompt: String {
  SearchPrompt.longestFitting(
    [
      L.BrowseVerbs.searchPromptVerbConjugationOrMeaning,
      L.BrowseVerbs.searchPromptShort,
      L.BrowseVerbs.searchPromptShortest
    ],
    containerWidth: searchFieldContainerWidth,
    dynamicTypeSize: dynamicTypeSize,
    sizeClass: horizontalSizeClass
  )
}
```

The view has no `horizontalSizeClass` yet. Check that no extension already declares one before
adding it. Then, in the modifier chain on the `VStack(spacing: 0)` inside the `NavigationStack`
(line 136), add `.onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
searchFieldContainerWidth = $0 }` just before `.searchable(`. Replace `prompt:
L.BrowseVerbs.searchPromptVerbConjugationOrMeaning` (line 234) with `prompt: searchPrompt`. The
`VStack`'s width is the content width the field's 16- and 20-point margins are measured from.

### 4. Tests: `ConjugarTests/Utils/SearchPromptTests.swift`

Write it in Swift Testing, as `.claude/rules/testing.md` requires. Port Konjugieren's test. Two
traps it hit:

- `@Test(arguments:)` is evaluated outside the suite's main actor, so a static ladder the
  arguments read must be `nonisolated private static let`. The rules file says the same.
- An untyped tuple such as `(402, .xxxLarge)` infers `Int`, not `CGFloat`. Konjugieren uses a
  small `Field` struct instead.

Pass the ladders as literal strings, so the test does not depend on the simulator's language.
Cases, computed from the widths above. Each leaves at least 3 points of margin, so a half-point
difference between macOS and iOS measurements cannot flip one:

| Ladder | Width | Size | Expected |
|---|---|---|---|
| en | 375 | XXXL | Verb or meaning (Josh's screenshot) |
| en | 375 | XL | Verb, conjugation, or meaning |
| en | 375 | L | full |
| en | 402 | XXXL | Verb, conjugation, or meaning |
| es | 375 | S | full |
| es | 375 | M | Verbo, conjugación o significado (the default-size bug) |
| es | 375 | L | Verbo, conjugación o significado |
| es | 402 | L | full |
| es | 402 | XXXL | Verbo o significado |
| es | 375 | AX1 | full (272 fits in 284 at 14 pt) |
| es | 375 | AX5 | Verbo, conjugación o significado (272 does not fit in 267 at 14 pt) |
| en | 834, regular | XXXL | full |
| en | 0 | XXXL | full (not yet measured) |
| en | 100 | XXXL | Verb or meaning (nothing fits, so the last rung) |

Leave out es at AX4 on 375 points. The full prompt fits there by 1 point, and that is closer than
the measurement can promise.

### 5. Verify on the simulator

Use "Conjugar iPhone 17" (`6318CA93-7FB5-4E19-B318-915010531F76`, 402 points wide). Never use
another app's device, and name the UDID in every `simctl` command. Set each size with `xcrun simctl
ui <UDID> content_size <size>` (`large`, `extra-large`, `extra-extra-large`,
`extra-extra-extra-large`, `accessibility-medium`, `accessibility-extra-extra-extra-large`). Then
relaunch the app, because changing the size live can leave stale geometry. Screenshot each with
`xcrun simctl io <UDID> screenshot`, and run once in Spanish with `xcrun simctl launch <UDID>
biz.joshadams.Conjugar -AppleLanguages "(es)"`. Expected on 402 points:

| Size | English | Spanish |
|---|---|---|
| L | full | full |
| XL | full | Verbo, conjugación o significado |
| XXL | Verb, conjugation, or meaning | Verbo, conjugación o significado |
| XXXL | Verb, conjugation, or meaning | Verbo o significado |
| AX-M, AX5 | full, shrunk by UIKit | full, shrunk by UIKit |

If the review prompt or onboarding gates the launch, uninstall the app for a clean start. Set the
size back to `large` at the end.

If a screenshot still truncates, Conjugar's field geometry differs from Konjugieren's, and the
inset table needs re-measuring. Konjugieren's journal entry describes the probe: a timer that
walks the window for the `UISearchTextField` and logs its frame, `textRect(forBounds:)`, font, and
the placeholder `UILabel`'s frame and `adjustsFontSizeToFitWidth`. Delete it afterward.

### 6. Finish

- Run the whole suite. Read the run's test count, not just its exit status.
- Add `Utils/SearchPrompt.swift` and `Utils/SearchPromptTests.swift` to
  `docs/project_structure.md`.
- Run `swiftlint` from the repo root.
- Append a `docs/blog_notes.md` entry that points to Konjugieren's for the measurements rather
  than repeating them, and says what was different here: the Spanish prompt that truncated at the
  default size, and the 14-point rule.
- **Do not commit.** Per `CLAUDE.md`, leave the changes in the working tree on `master` for Josh's
  `/commit-and-push`.
