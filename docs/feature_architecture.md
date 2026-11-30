# Feature Architecture

How the features of [`plans/browse_and_verb_implementation.md`](../plans/browse_and_verb_implementation.md)
and [`plans/pedagogy_implementation.md`](../plans/pedagogy_implementation.md) fit together: what
each piece is, where it lives, and the rules that keep it true. Work that changes a piece described
here updates its section, and a new piece adds its own. The code is the final authority; this
document is a map of it.

## Analytics

`Analytics/Analytics.swift` holds every signal name (`AnalyticsName`), parameter key
(`ParameterKey`), and parameter value (`AnalyticsSource`, `SearchOutcome`, `SearchMatchKind`,
`VerbPageSection`, and the bands in `AnalyticsBand`). A raw value is a wire name: renaming a case
orphans its history on the dashboard, so `AnalyticsTests` and `LookupSignalsTests` pin them.
`AnalyticsReal` sends through TelemetryDeck; `AnalyticsSpy` records in the simulator and under
tests. `.claude/rules/analytics.md` has the plumbing's gotchas.

**No signal carries a verb or any typed text,** because the privacy policy promises that. Counts
and durations go out in bands, never as exact numbers. `LookupSignalsTests` checks that no
`finishSearch` parameter can echo the query. **`AnalyticsAllowList`** (`Analytics/`) lists every key
each signal may carry and every value each may take, integers as a pattern, and `AnalyticsSpy`
checks each signal against it. Under tests the spy finds `AnalyticsViolationRecorder`
(`ConjugarTests/Analytics/`) by its Objective-C name and records an issue, so any test that drives a
quiz, a search, or a page fails if a signal steps outside the list. A new key or value goes into the
list once its policy lines are staged.

**A new signal, parameter, or value stages its policy lines** in English and Spanish in
[`privacy_policy_pending.md`](privacy_policy_pending.md), never straight into
`privacy_policy3.txt`, because no release can ship before 2027 and the policy may be deployed at any
time.

### Lookup signals

| Signal | Parameters | Sent |
|---|---|---|
| `viewVerbView` | `source` (below) | When a verb page appears: on arrival, and again with `source` `resume` after the page returns from another tab, a pushed page, a sheet of its own, or the background |
| `leaveVerbView` | `deepestSection` (`header`, `simple`, `compound`, `etymology`, `example`, `related`), `dwell` (`0-5s`, `5-15s`, `15-60s`, `60s+`) | Exactly once for each `viewVerbView`: when the page leaves the screen, opens a sheet over itself, or the app goes to the background |
| `finishSearch` | `source` (where the search began: `tab`, `control`, `quickAction`, `deeplink`, or `lookup`), `outcome` (`opened`, `abandoned`, `noResult`), `queryLength` (`1-2`, `3-5`, `6-9`, `10+`), `resultCount` (`0`, `1`, `2-10`, `11+`), `matchKind` (below), `resultPosition` (`1`, `2-5`, `6+`, `none`) | Once per search of the verb list: when a result or the guess is opened, the field is cleared, or the app goes to the background with text in the field |

**A visit** (`Models/VerbVisit.swift`, `VerbVisit`) is one stretch of a verb page on screen,
uncovered, with the app in the foreground. `VerbVisitTracker` (`Models/VerbVisitTracker.swift`)
decides when each begins and ends, and `VerbView` reports to it and sends the signals it returns. A
visit begins when the page appears, when the app returns to the foreground, and when a sheet over
the page closes, if the page is then on screen and uncovered; it ends when the page disappears,
when the app goes to the background, and when the page opens a sheet over itself (a tense's
article, Test Me). A page's first visit reports the `source` it was pushed with; every later one
reports `resume`, so arrivals are the views whose source is not `resume`, and neither background
time nor time under a sheet counts as reading. A resumed visit starts from the deepest section
already on screen. A system alert,
such as the simulator's "Open in Conjugar?", makes the app inactive but not backgrounded, and ends
nothing.

**Reaching a section** means a third of its first card on screen (`onScrollVisibilityChange`,
threshold 0.3): the header needs nothing; `simple` is the first simple tense's card (Presente de
Indicativo); `compound` is the first compound tense's card (Perfecto de Indicativo); then the
etymology card, the examples card, and the Related Verbs card. `VerbView.section(markedBy:)` reads
the first of each block from `ConjugationTable` (§ Verb Page), the page's own order, so a reordering
moves the marks with it. On an iPhone the Presente card shows without scrolling, so `header` alone
will be rare, except on a page opened on a marked form: what the landing scroll shows is not
reached, until the learner scrolls (`onScrollPhaseChange`, the phase `interacting`).

**A search** (`Models/SearchReport.swift`, `SearchTracker` and `SearchReport`) begins with the
first non-blank letter in the Verbs tab's field and ends once. Returning to the results and opening
a second verb without editing sends no second `finishSearch`, though the page still reports
`search`; editing the text begins a new search. An abandoned search's `matchKind` is that of the
top result it passed over. Opening the guess reports `opened`, `resultCount` `0`, `matchKind`
`guess`, and position `1`, and the page reports `searchGuess`. Return and the arrow keys on a
hardware keyboard count as ordinary opens. `VerbBrowseSearch` (`Models/VerbBrowseSearch.swift`)
owns the tracker and sends every `finishSearch`; an ended search's report reads the results it
already holds. The Models tab's search sends nothing.

**Where a search began** is the surface that opened the field: `SearchTracker.fieldOpened(from:)`
records it when the Find a Verb control, the quick action, or a `search` link opens the field, and
the first letter typed (or a link's own text) begins a search with that source. A search in
progress when another surface opens the field ends there. A field that closes with nothing typed
forgets the surface, so a later search typed into it is `tab`, as is any search begun in the tab,
Command-F included.

`matchKind` values are `VerbSearch.MatchKind`'s eleven cases by name (`exactInfinitive`,
`exactFoldedInfinitive`, `exactGlossSense`, `conjugation`, `foldedConjugation`,
`infinitivePrefix`, `wholeWordGloss`, `infinitiveSubstring`, `foldedInfinitivePrefix`,
`foldedInfinitiveSubstring`, `glossSubstring`), plus `guess` and `none`. The mapping
(`MatchKind.analyticsValue`) is an exhaustive switch, so a new match kind cannot go unnamed.
`conjugation` and `foldedConjugation` are a form of the verb (§ Reverse Lookup); a guess made from
a form is still `guess`. Rows and verbs correspond one to one, so `resultCount` and
`resultPosition` are counted in verbs.

### Other verb-page signals

| Signal | Parameters | Sent |
|---|---|---|
| `tapTenseArticle` | None | When the ⓘ beside a tense's heading on a verb page opens that tense's article. The article itself also sends `viewInfoView`. It does not say which tense or which verb |
| `tapShareVerb` | None | On each tap of the share button in a verb page's navigation bar, whether or not the learner then shares. It does not say which verb. Copying a form, by a long press or from the share sheet, sends nothing |
| `tapStarVerb` | `starred` (`true` or `false`) | On each tap of the star in a verb page's navigation bar. `starred` is the state after the tap, since a count of taps alone cannot tell starring from unstarring. It does not say which verb |

### Review-card signals

| Signal | Parameters | Sent |
|---|---|---|
| `viewReviewCard` | None | Once for each review card shown above the verb list: at most once per opening of the app, however often the list redraws. It does not say which verb |
| `tapRevealReviewCard` | None | When a tap reveals a card's key conjugations, once per card. With `viewReviewCard` it gives the reveals per card shown. A dismissal sends nothing; it is a `viewReviewCard` with no reveal |
| `tapResetPractice` | None | When the learner confirms Reset Practice in Settings. Nothing says what the record held |

### Collection signals

| Signal | Parameters | Sent |
|---|---|---|
| `viewCollection` | `collection` (a key: `top100`, `goVerbs`, `strongPreterite`, `irregularFuture`, `irregularParticiple`, or `model-<class>`), `source` (`tab`, `verbPage`, `quizCorrection`, `sharedLink`, or `deeplink`) | Once for each opening of a featured collection's page or of a model's page, whose bar makes it a collection. A return from one of its verb pages sends nothing. When `source` is `quizCorrection`, `collection` is left out: a correction follows a wrong answer, so the key would say which model was missed, and for a model of one verb, such as ser's, which verb |
| `tapShareCollection` | `collection`: a fixed list's key, or `model` for any model; none on a page a correction opened | On each tap of a collection bar's Share button, whether or not the learner then shares. The bar carries its page's `source` for that rule |

**What `collection` says is `VerbCollection.signalValue(for:source:)`'s alone**, so no call site reads
`key` for a signal. Twenty-nine models hold one verb, so a model's key can be a verb: `startQuiz`
and `tapShareCollection` send `model` for any model, and only `viewCollection` names the model. A
fixed list is always its key. Nothing is sent of a collection reached from `quizCorrection`. A
collection's quiz, a custom quiz or a practice set over a collection, and a model's practice add
`collection` to `startQuiz`.

### The `source` vocabulary

`AnalyticsSource` is one vocabulary for every signal that carries `source`: `viewVerbView`;
`finishSearch`, where it names the surface that opened the search field; and `startQuiz`,
`quitQuiz`, `completeQuiz`, and `abandonQuiz` (§ Quiz).

| Value | Sent today? | Meaning |
|---|---|---|
| `browse` | Yes | A row of the verb list with the search field empty |
| `challenge` | Yes | The quiz signals: the Daily Challenge, from its row on the Quiz tab. `tapShareChallenge` carries `level` and no `source` |
| `challengeLink` | Yes | The quiz signals: a daily challenge opened from the link in a shared result |
| `challengeWidget` | Yes | The quiz signals: the day's challenge, opened by a tap on the quiz widget beside its answers |
| `control` | Yes | The Random Verb control in Control Center (`OpenRandomVerbControlIntent`); for `finishSearch`, the Find a Verb control (`OpenVerbSearchIntent`) |
| `custom` | Yes | The quiz signals: a custom quiz begun from the Quiz tab's Custom segment |
| `daily` | Yes | The quiz signals: the Daily Session, from the first row of the Quiz tab's From Your Practice section, or from its results' Another Session |
| `deeplink` | Yes | A `conjugar://` link with no recognized `source` query item; for `finishSearch`, a `search` link; for the quiz signals, a `quiz` link, which the Quick Quiz control and the Start a Quiz shortcut send; for `viewCollection`, a `list` link that names no source |
| `infoLink` | No | Reserved for a link from an Info article to a verb |
| `list` | Yes | A verb opened from a featured collection's page (a verb opened from a model's page stays `model`); for the quiz signals, a collection's quiz |
| `mistakes` | Yes | The quiz signals: Practice My Mistakes, from the Quiz tab's From Your Practice section |
| `lookup` | Yes | The Look Up a Verb shortcut: for `viewVerbView`, the page it opened when one verb answered; for `finishSearch`, the search it opened otherwise |
| `model` | Yes | A verb row on a model's page, in the Models tab or reached from a verb page's pill |
| `modelAlone` | Yes | The quiz signals: a verb model's practice alone, from its card on the model's page or in the Quiz tab's Verb Models list |
| `modelMixed` | Yes | The quiz signals: a verb model's practice mixed with the known models, from the same card |
| `myVerbs` | Yes | A row of My Verbs, the verb list's third segment; for the quiz signals, a quiz over My Verbs begun from the Quiz tab |
| `qrCode` | Yes | `viewPracticeSet` and the quiz signals: a practice set opened from its QR code |
| `quickAction` | Yes | `finishSearch` only: a search begun from the Find a Verb Home Screen quick action |
| `quizCorrection` | Yes | A link on a quiz's held correction: for `viewVerbView`, the verb's page; for `viewCollection`, its model's page, which then sends no `collection` |
| `recent` | Yes | A recent verb, listed while the search field is focused and empty |
| `recognition` | Yes | The quiz signals: Name the Form, from the Quiz tab's Exercises section |
| `related` | Yes | A chip on a verb page's Related Verbs card, or a row of the full list it opens |
| `reminder` | Yes | The quiz signals: a daily session started by tapping the daily reminder, whose link is `conjugar://quiz/daily?source=reminder` |
| `resume` | Yes | A page that came back after another tab, a pushed page, or the background |
| `review` | Yes | The quiz signals: Review, from the Quiz tab's From Your Practice section |
| `reviewCard` | Yes | The review card above the verb list, tapped after its reveal |
| `search` | Yes | A result of a search that found something |
| `searchGuess` | Yes | The closest verb offered by a search that found nothing |
| `sentences` | Yes | The quiz signals: Complete the Sentence, from the Quiz tab's Exercises section |
| `sharedLink` | Yes | `viewCollection`: a collection's shared link, which carries `source=sharedLink`. `viewPracticeSet` and the quiz signals: a practice set's shared link, which is what any set's link that does not say `qrCode` reports |
| `shortcut` | Yes | Open Random Verb run from the Shortcuts app or Siri (`OpenRandomVerbIntent`, offered as the Random Verb shortcut) |
| `speedRound` | Yes | The quiz signals: the Speed Round, from the Quiz tab's Exercises section, without counts |
| `spotlight` | Yes | A tap on a verb's Spotlight entry |
| `tab` | Yes | `finishSearch`: a search begun in the Verbs tab itself, Command-F included. The quiz signals: a quiz over every verb begun with the Quiz tab's Start. `viewCollection`: a collection or a model opened from the Models tab's list. `tapViewLeaderboard`: a leaderboard opened from the Quiz tab. `tapViewAchievements`: the achievements opened from the Quiz tab |
| `verbEssentials` | Yes | The quiz signals: Verb Essentials, from the Quiz tab's Exercises section |
| `verbPage` | Yes | The quiz signals: Test Me's three questions on a verb's page. `viewCollection`: a model's page opened from a verb page's model pill |
| `widget` | Yes | A tap on any widget: Verb of the Day, the quiz widget once answered, or a Lock Screen accessory. The quiz widget's question sends `challengeWidget` |

**How the source travels.** Every stack that shows verb pages pushes a `VerbDestination`
(infinitive plus source, and any cells to mark) rather than a bare infinitive, and `VerbView(verb:source:)` takes it. The verb list's rows
are buttons, not `NavigationLink`s, so that an open can send `finishSearch` before it pushes.

**Links carry `source` as a query item** (`conjugar://verb/hablar?source=widget`), because a widget
or an intent can hand the app only a URL. `AppRouter.handle(url:)` reads it through
`URL.analyticsSource` and falls back to `deeplink` when it is missing or unknown.
`WidgetDeeplink.verb(_:)` adds `source=widget`; `OpenRandomVerbIntent` stashes
`conjugar://verb/random?source=shortcut`, `OpenRandomVerbControlIntent` `…?source=control`, and
`OpenVerbSearchIntent` `conjugar://search?source=control`. § Deeplinks has the grammar.

**A verb link may name a pronominal verb with its "se"** (`conjugar://verb/arrepentirse`), which
opens the bare infinitive the map keys on. The widgets name a reflexive-only verb
that way, because they show it as the app does.

**The control has its own intent.** An intent cannot tell whether the control or a shortcut ran
it, so the Random Verb control runs `OpenRandomVerbControlIntent` (`Shared/`, hidden from
Shortcuts with `isDiscoverable = false`, sharing the title key), and `OpenRandomVerbIntent` is
left to the Shortcuts app and Siri.

**Any new way to reach a verb page** sets its `source` value (adding it here and to the enum if it
is new) and stages a policy line if its kind of surface is not already named.

## Conjugation Map

The reverse lookup (§ Reverse Lookup) reads the map, and the pedagogy plan's grading calls
`ConjugationMatch`.

**What it is.** `ConjugationMap` (`Models/ConjugationMap.swift`) maps every one-word form of every
verb to the verbs and cells it belongs to: fue → ir and ser, each in the pretérito (él). A cell is a
`ConjugationCell`, a `DisplayTense` and a `DisplayPersonNumber`, so a result names itself in the
verb page's own vocabulary. The one-word cells (`ConjugationMap.oneWordCells`, 72 of them) are the
infinitive, the gerund, the participle, the nine simple tenses in all seven persons (vos included),
and the imperativo positivo's six. Compound tenses and the imperativo negativo have no entries,
because their last word (a participle, a subjunctive) does. Forms are the engine's bare forms,
lowercased (the uppercase irregularity marking is highlighting), accents as written: "hablo" finds
only hablar's presente (yo), never habló. A reflexive-only verb is stored bare (arrepiento), so
the reverse lookup strips a pronoun before looking up. 254,328 forms, 293 of them shared by two
verbs.

**How it is built.** `ConjugationMapTool` is a macOS command-line target that compiles the engine
from the app's own sources (listed as membership exceptions on the `Models` folder in
`project.pbxproj`) plus `ConjugationMap.swift`. The app target depends on it, so an iOS build builds
it for the Mac first, and the app's "Generate Conjugation Map" Run Script phase (after Resources)
runs it, writing `ConjugationMap.lzfse` straight into the app bundle. Nothing generated is
committed. The phase's inputs are `verbModelMap.xml` and the tool's executable, which stands in
for every engine source: an engine code change relinks the tool and reruns the phase; a
comment-only change recompiles without relinking and does not. An unchanged build skips the phase.
Judge that by the timestamps of the tool and the map, not by the build log. The tool reads
`verbModelMap.xml` through `VerbMap.resourceURLOverride`, since it has no bundle. It is built
optimized even in Debug (2.9 seconds to run, against 9.8 unoptimized) and with code coverage off,
because an instrumented tool writes a `default.profraw` into the repository each time the phase
runs it.

**The file** is one line per verb: the infinitive, then each cell's form as a delta from it (the
letters to drop from its end, then the letters to add: hablar's hablo is `2o`, ir's voy is `2voy`),
"-" for a defective verb's empty slot. Every regular verb of a conjugation writes the same line,
so 1.8 MB of text compresses to 43 KB. One line per form came to 1.4 MB. Loading inverts the
paradigms into the form index; `ConjugationMap.bundled` is a `nonisolated static let`, which the
reverse lookup's `ConjugationIndex.bundled` touches from a background task when the Verbs tab
appears.

**Which cells of a verb a text is** is `ConjugationMatch.cells(of:equalTo:accents:)`
(`Models/ConjugationMatch.swift`). It conjugates every displayed cell of the one verb rather than
reading the map, so compounds ("ha hablado") and negative commands ("no hables") match too. It is
exact by default; `.folded` ignores acute accents and the diaeresis but keeps ñ, so the quiz can tell
an accent slip from an accent that marks another tense (hablo for habló is the presente, a real
error). Case and runs of spaces never count, a reflexive-only verb matches with its pronoun or
without, and a verb not in `VerbMap` matches nothing. It makes about 150 engine calls, so call it to
judge an answer, not per keystroke. The one exception is search's several-word queries ("he
hablado"), which call it for the one or two verbs whose form the last word is, a few milliseconds.

**The corpus files.** The same tool writes `corpus/working/forms.json` (the 1,000 most common verbs)
and `forms_all.json` for the Python pipelines, through `scripts/write_forms_json.sh`. It replaced
the disabled `CorpusFormsDumpTests` harness, whose last `forms_all.json` it reproduced byte for
byte.

**Tests.** `ConjugationMapTests` compares the bundled map with a fresh in-process build of every
verb, which catches an engine dependency the tool does not compile, and measures the map against
`ExampleUses.json`.

## Reverse Lookup

A form typed into the Verbs tab's search finds its verb, and each result names what it matched.

**The pieces.** `ConjugationIndex` (`Models/ConjugationIndex.swift`) indexes the conjugation map by
folded spelling (so "hablo" also reaches habló, "sueno" sueño) and by first letter and length (for
the guess). `ConjugationIndex.bundled` took 6.0 to 6.2 seconds to build at first touch in a Debug
build in the simulator (2026-11-26), so `ConjugarApp.init` starts building it in a detached task
at launch, and `VerbBrowseView` waits for it off the main actor and hands it to `VerbBrowseSearch`. Until then a search matches infinitives and glosses only, never
waiting for the index on the main actor, and a failure shows a spinner rather than "No verbs found".
When the index arrives the current query runs again, and a failure that stays one plays the sad
trombone then. `FormLookup.forms(for:)` (`Models/FormLookup.swift`) returns,
for each verb, the `MatchedForm`s a query is: the form as the app spells it, its cells in page order,
and whether it matched only after folding. `VerbSearch.matches(for:in:index:)` calls it and gives
each such verb the kind `conjugation` (some form matched as written) or `foldedConjugation`, with
its forms in `Match.forms`, literal ones first. `VerbSearch.guess(for:in:index:)` gives the empty
state's guess. Both are `nonisolated` and take the entries to search, so `VerbLookup` calls them
from outside the view (§ App Shortcuts and Spotlight).

**What a query may be.** One word is looked up as written and folded; with up to two enclitic
pronouns split off a command, gerund, or infinitive (dímelo, levántate, diciéndole, vámonos,
levantaos, idos, decírselo), each candidate rejoined through `ReflexivePronoun.enclitic` and kept
only if it gives back the word and its first pronoun agrees with the cell
(`ReflexivePronoun.encliticAgrees`). On a command, te, os, and se must be the person's own
pronoun, so hablase is only the imperfecto de subjuntivo and levantaos only the vosotros command;
me and nos, which are also objects (dime, dinos), and a pronoun followed by lo, la, los, or las
(dáselo) are free, as is anything on the gerund and the infinitive. The whole text of several words
is confirmed as written, else with accents folded, else with ñ's tilde folded too ("he ensenado");
and as a participle with a feminine or plural ending (hecha, rotos,
dichas), only if the -o form is a participle cell. Several words: a leading subject pronoun is
dropped and narrows the persons ("ella hable"); the whole text is confirmed by `ConjugationMatch`
for the verbs whose form the last word is ("he hablado", "no hables", "me arrepiento"); failing
that, a leading "no" and object pronouns are dropped ("se lo dije", "me levanto"); failing that, a
non-finite last word finds its verb ("estoy hablando", "voy a comer").

**Ranking.** The two conjugation kinds sit after `exactGlossSense` and before `infinitivePrefix`.
"come" gives the verbs glossed "come" first (llegar, venir, acudir) and then comer, ahead of
comenzar; "listen" finds escuchar before listar; "ve" finds ir and ver before venir and verter.
`foldedConjugation` comes right after `conjugation` rather than below every literal kind, so "de",
"se", and "esta" find dar, saber and ser, and estar before the hundreds of verbs that begin with
those letters.

**Naming.** `MatchedForm.line(hiding:)` gives "hablo: Presente de Indicativo (yo)", groups joined by
" · ", in the page's Spanish tense names, with a command's third persons as usted and ustedes. Where
tú and vos share a form in one tense, the person the browse setting hides is left out
(`shownCells(hiding:)`), and a folded form all of whose cells are hidden is dropped when another form
remains (`MatchedForm.shown(_:hiding:)`). A vos-only form (hablás, or "tenes") always shows.

**Landing.** `VerbDestination.marks` carries the shown cells. `VerbView` builds its cards with the
marked rows tinted (VoiceOver reads "Matches your search" as the value), and on first appearance
scrolls to the first card, in its own `sections` order, that holds a marked row, so a reordering
cannot misdirect it. The names a result row gives follow `ConjugationMatch.allCells`, which derives
from `ConjugationTable`, so they list tenses in the page's order too. A page opened for a vos form
shows vos as well as tú whatever the setting, and likewise tú for a learner who chose vos. The
gerund and participle in the header are tinted when marked; the infinitive has nothing to tint.

**Tests.** `ReverseLookupTests` pins the lookup examples, the naming, the ranking, the enclitic
rules forward, the guess, and that every `ExampleUses.json` token finds its verb through search
(1,340 of 1,340).

## Verb Page

**The title wraps.** The verb page, a model's page, a collection's page, and Settings put their
title in the scroll content as a `WrappingTitle` (`Utils/Modifiers.swift`), large and bold, where a
long one wraps, and keep the bar inline with `wrappingTitleBar`, which shows the title in the bar
only once the content's title has scrolled away, as a large title does, so that neither the eye nor
VoiceOver meets it twice. The system's large title neither wraps nor shrinks: "Irregular
Participles" read "Irregular Particip…" at a large text size on a 375-point iPhone, and Settings'
"Configuración" truncated at the largest accessibility size (2026-11-27). The other tab roots keep
the system's large title, since theirs fit. A verb's and an exemplar's title are tagged Spanish.

**`ConjugationTable`** (`Models/ConjugationTable.swift`) owns the verb page's cards: their order,
each tense's Info article (`articleKey`, an `Info.stableKey`), and the names that article lists. The page
builds its cards from `ConjugationTable.all`; `VerbView.section(markedBy:)` and
`ConjugationMatch.allCells` read it, so the landing scroll, the `leaveVerbView` marks, and a search
row's names all follow the page. Nothing else uses this order: Info, the quiz, the Models grid, the
widgets, and the conjugation map keep `DisplayTense.conjugatedTenses`, which the map's file format
depends on.

**The order** is by corpus frequency within each block, simple tenses first, with the two
imperatives together at the end of the simple block. [`tense_frequency.md`](tense_frequency.md) has
the counts and the method, and `scripts/count_tenses.py` reproduces them from
`ConjugationMapTool --cells-json`. `ConjugationTableTests` pins the order; change the doc and the
script first.

**A tense's other names** live in its Info article, not on the verb page, whose cards show only
the heading and the ⓘ (until 2026-11-27 a line under each heading said "also preterite ·
pretérito perfecto simple"). `InfoView` looks the article up with
`ConjugationTable.table(forArticle:)` and draws `articleNames(spanishInterface:)` between the
heading and the three-dot rule. An English article shows "English: preterite", then "Other names:"
with the RAE's name where it differs from the heading and Andrés Bello's where there is one
("pretérito perfecto simple · pretérito indefinido"). A Spanish article shows only "Otros nombres:"
and the same Spanish names, never an English one. Presente de Indicativo and Presente de
Subjuntivo have no Spanish names, so their English articles show the English line alone and their
Spanish articles show nothing. The four Tenses articles that no card opens (Participio, Gerundio,
Raíz Futura, Perífrasis Verbales) have no table and no names. Each line is one `Text` to the eye,
but its `accessibilityRepresentation` gives VoiceOver each name as its own element in its own
language, with the label read before the first. The heading itself is tagged Spanish.

**The ⓘ button** at the right of a heading opens that tense's article in a sheet over the page
(`TenseArticleSheet`, private to `VerbView.swift`), so closing it returns to the same verb. A
`%…%` link inside the article pushes the linked article within the sheet. The glyph is 17 points;
`Layout.tapTargetInset` grows its hit area to about 47 without moving the heading. It sends
`tapTenseArticle`.

**The tips** (`Models/ConjugarTips.swift`) are inline `TipView`s between the header and the first
card, and obey `TipDisplay.tipsEnabled`. `RedLettersTip` appears only where the verb itself has a
red letter (`VerbPageForms.hasRedLetters`: a form of a simple tense, or a header form, with an
uppercase letter), so hablar's page shows none; every page's compound tenses mark the auxiliary
(hE hablado), and they do not count. A spelling change counts, since the engine marks it (busQUé).
`ScrollToBottomTip` appears only on a page with an etymology or an example
(`ScrollToBottomTip.hasTarget(onPageOf:)`). It waits on a
persisted `@Parameter`, `isUnlocked`, which the next such page to appear sets once the red-letter
tip is closed, so the two never appear one straight after the other. Reaching the etymology or the
examples unprompted, not by the landing scroll, invalidates it. Each, once closed, never returns.

**The iPad grid** (`BrowseLayout.detailColumns`) aligns its cells to the top, so that a five-row
imperative beside a seven-row tense starts level with it.

### Ways between verbs

**The pill** that names a verb's model ("Regular AR ›", "Irreg. ☛ tener ›") opens that model's page
(`ModelInfo.row(for:)`, which folds the alias classes 29-2, 30-1, 31-1, and 32-1 into their parents).
VoiceOver reads "Irreg. ☛ tener" as "Irregular, like tener", with tener tagged Spanish
(`VerbView.spokenTypeOrParent`), since it would read the abbreviation and the glyph aloud.

**The Related Verbs card** (`Views/RelatedVerbsView.swift`) sits at the bottom of the page, below the
examples. It has up to two rows of chips, six verbs each:

- **Built on tener**: the verbs that share the page's root, the root first, then by frequency. "All
  N" opens `RelatedVerbListView`, every verb of the root with a Frequency/Alphabetical control,
  Frequency first.
- **Conjugated like cantar**: one verb per other root among the model's verbs, by frequency (the root
  verb when it uses the model, else the model's most frequent verb built on it). "All N" opens the
  model's page, and appears whenever the model has verbs the row does not show
  (`RelatedVerbs.modelHasMore`), so a model of twelve verbs over four roots has one. The row is absent when every verb of the model shares the page's root, as for tener.

**The relation** is `VerbRelations` (`Models/RelatedVerbs.swift`), computed once from the verb map. A
verb's base is the longest verb of the map that ends it after a known Spanish prefix and whose class
number has the same leading number (contener 31-1 on tener 31; predecir 28-1 on decir 28). Its root
follows bases inward (desaparecer → aparecer → parecer). Bases must be verbs: tails such as -ducir
and -scribir would also join esperar with operar, and their verbs already share a model.
`falseCompounds` lists 62 verbs that look built on a verb but are not (trabajar on bajar, escapar
on capar), read from the 2,000 most frequent verbs, so a few false pairs remain among rarer ones.
"Built on" is a claim about etymology: contemplar (*templum*) is not on templar, impedir (*pes*) not
on pedir, transpirar (*spirare*) not on pirar, while a true pair stays however opaque to a learner
(acercar on cercar, preparar on parar).
973 verbs have a base; 604 roots have at least one other verb built on them.

**Navigation.** A verb page is pushed from three stacks, the Verbs tab, the Models tab, and the
quiz's (from a held correction, in the tab or in `QuizSheet`). Each injects
`VerbPagePush` (an environment action that appends to its own path, through `pushesVerbPages(onto:)`)
and registers the destinations `verbPageDestinations()` names (`VerbDestination` with its marks,
`ModelInfo`, and `RelatedVerbListDestination`; `Views/VerbPageNavigation.swift`), so every stack
builds a verb page alike and the pill and the card work in each, and a learner who arrived from a widget reaches a model's page without switching
tabs. `ModelView` pushes its verbs through the same action.

**A model's page** has a Frequency/Alphabetical control above its verb list, Alphabetical by default
and not stored. The control, the count, and the list are a `SortableVerbList`, which a
collection's page (Frequency by default) and the full related list share. Its `VerbEntryList`, an
`AdaptiveRows` of `VerbRowLabel`s like every browse list, is lazy in both size classes, since the cantar model holds 2,968 verbs. Each page sorts its verbs into
both orders once, as it opens (`VerbSort.sortedLists(of:)`).

### Copy and share

**The key conjugations** are `KeyConjugation` (`Models/KeyConjugation.swift`): four, each the stem a
family of tenses is built on. The yo presente (tengo) stands for the presente de subjuntivo and the
usted, nosotros, ustedes, and negative imperatives; the yo pretérito (tuve) for the imperfectos and
futuro de subjuntivo, which follow the pretérito's third-person plural (tuvieron), so that a verb
whose stem changes only in the third person parts from yo there (dormí but durmiera, pedí but
pidiera, leí but leyera); the yo futuro (tendré) for the condicional; the participio (tenido) for
every compound tense. Each case names its cell (`tense`, `personNumber`), so the pedagogy plan can map
practice items onto it. `forms(of:)` returns them mixed case, as the engine writes them (tenGo,
tUVE, tenDré, tenido), for a caller that shows red letters; `line(for:)` gives the lowercased
"tengo · tuve · tendré · tenido". A reflexive-only verb's forms carry their pronoun (me arrepiento ·
me arrepentí · me arrepentiré · arrepentido). A form the engine cannot produce is left out, so abolir
has three: abolí · aboliré · abolido. Both are `nonisolated`, for Spotlight and the widget
extension; the share text is MainActor because `L` is. Nothing calls the set "principal parts", in
the interface or in code.

**The share button** sits in the verb page's navigation bar and presents `ShareSheet`
(`Utils/ShareSheet.swift`), a `UIActivityViewController` with an `LPLinkMetadata` header (the verb's
citation form and the learner's chosen app icon) and Copy kept. It is not a `ShareLink`, which
reports no tap in a toolbar, and whose `SharePreview` drops Copy. On iPad the popover hangs from the
button, found by its label (`L.Verb.share`) among the visible bar items. The text, in the learner's
language, is the verb and its gloss, the key conjugations, and the App Store link (`URL.appStore`,
no storefront), with no `conjugar://` link:

```
tener, “have”
tengo · tuve · tendré · tenido

Every conjugation of tener is in Conjugar:
https://apps.apple.com/app/conjugar/id1236500467
```

In Spanish the gloss sits in «», as the app's other Spanish strings quote, and the line reads
"Todas las conjugaciones de tener están en Conjugar:".

**A long press** on a form, or a right-click on a Mac, opens a context menu with Copy
(`copyOnLongPress` in `Utils/Modifiers.swift`); a tap still speaks. It copies the form alone,
lowercased, without the subject pronoun or an imperative's ¡…!, so ¡TEN! copies "ten"; a
reflexive-only verb's form keeps its reflexive pronoun ("me arrepiento"). The participio and
gerundio copy; the raíz futura (tendr-) does not, since a stem is not a word, and a dash copies
nothing. The infinitive is the page's title, which takes no menu, so it does not copy.
VoiceOver gets a "Copy" / "Copiar" action beside "Speak". The modifier pads the row before the menu
and takes the padding back after, so the lifted preview does not crop the first and last letters.

## Deeplinks

The app opens `conjugar://` links from widgets, controls, intents, the Home Screen quick action,
and `simctl openurl`. There is no web domain, so there are no universal links.

### Grammar

Every route follows one shape:

```
conjugar://<route>[/<target>][?<item>=<value>&…]
```

- **The route** is the host. It names the kind of place: a verb, the search, an article.
- **The target** is at most one path segment, percent-encoded, naming one thing of that kind: an
  infinitive, a stable key. A route that needs no target takes none, and the `search` route
  refuses one.
- **Text travels in query items, never in the path**, because it can hold spaces and slashes ("he
  hablado"). Query items modify a route; unknown ones are ignored.
- **`source`** may follow any route that leads to a verb page, a search, or a quiz. It
  names the surface that built the link, from `AnalyticsSource`, because a widget or an intent can
  hand the app nothing but a URL. A missing or unknown value counts as `deeplink`.
- **Builders, not literals.** App code builds links with `URL.verbDeeplink(_:source:match:cells:)`,
  `URL.searchDeeplink(text:source:)`, `URL.infoDeeplink(stableKey:)`, and
  `URL.listDeeplink(key:source:)`, `URL.dailySessionDeeplink(source:)`, and
  `URL.challengeDeeplink(_:source:)`
  (`Utils/URLExtension.swift`), which percent-encode. The grammar's constants and the raw builder
  they all call, `URL.deeplink(host:target:queryItems:)`, are in `Shared/DeeplinkGrammar.swift`,
  where the widget extension sees them too. `WidgetDeeplink` (`Shared/`) and the intents in
  `Shared/` build from them, and write only their `source` as a literal, since they cannot see
  `AnalyticsSource`; `AppRouterTests` pins each link whole and routes it to its source.
- **Case.** The scheme and the route are compared without regard to case, since iOS opens the app
  for `CONJUGAR://` too: `CONJUGAR://VERB/hablar` opens hablar. A target keeps its case, so
  `verb/HABLAR` opens nothing. A `+` in `q` stays a plus sign.

| Route | Target | Query items | Opens |
|---|---|---|---|
| `verb` | An infinitive, bare or with "se" (`arrepentirse` opens arrepentir), or `random` (drawn by `VerbDraw`; see [The Verb of the Day and Random Verbs](#the-verb-of-the-day-and-random-verbs)) | `source`; `match`, a form the page marks as it marks a search's match (`verb/ir?match=fue`); `cells`, the cells to mark by `ConjugationCell.code`, comma-separated, in place of every cell `match` is (`verb/levantar?match=levanta&cells=ioss`) | The Verbs tab's verb page, scrolled to the first marked card |
| `search` | None | `q`, the text; `source` | The Verbs tab's list with its search field. With text, the results show with the keyboard down; with none, or `q` empty, the field is cleared and focused for typing |
| `info` | A `stableKey`, or a position in `Info.infos` | None | The Info tab, with the article pushed |
| `quiz` | Any but `set`, `daily`, `challenge`, and `tab`, or none (`quiz/start` by convention) | `source` | The Quiz tab, starting a quiz over every verb at once, as the Quick Quiz control and the Start a Quiz shortcut expect, unless a quiz is under way, which the learner returns to. Results on screen give way to it. The link's `source` (or `deeplink`) goes to the quiz signals |
| `quiz` | `tab` | None | The Quiz tab alone, starting nothing: the quiz under way, or the results of one just finished. The Live Activity's link, since the activity lingers on the Lock Screen after its round |
| `quiz` | `set` | A custom quiz's stored form (`tenses`, and `verbs` or `infinitives`, at most 100); `level`, while a part is left to it; `source`, `qrCode`, or anything else read as `sharedLink` | A practice set in a sheet over whatever tab is open, with Start (see [Practice sets](#practice-sets)). A link that names nothing this version knows shows "Practice Set Not Found" |
| `quiz` | `daily` | `source`; the reminder sends `reminder` | The Quiz tab, starting a daily session unless a quiz is under way. Results on screen give way to it (see [Daily Session and Streak](#daily-session-and-streak)) |
| `quiz` | `challenge` | `date` (`yyyy-MM-dd`), `level`, `region` (`spain` or `latinAmerica`), `version` (`DailyChallenge.contentVersion`), `source`; shared text sends `challengeLink`, the quiz widget `challengeWidget` with no key and no version | The Quiz tab, starting that day's challenge unless a quiz is under way. A part left out or not understood is the learner's own: today, their level, their region. A challenge already taken opens the hub with a note giving its result; a day that has begun nowhere starts nothing, with a note; a link from another version notes that the questions may differ before it starts (see [Daily Challenge](#daily-challenge)) |
| `game` | None, `boss`, or `end` | None | The game, full screen over any tab (see `docs/game.md`) |
| `list` | A collection's key (`top100`, `goVerbs`, `model-31`, `model-4B`; see [Collections](#collections)) | `source`; a shared collection sends `sharedLink` | The Models tab, with the collection's page pushed, or for a model the model's page. An unknown key, or an alias class's (`model-31-1`), is ignored |

**`match`** goes through `MatchedForm.marks(of:on:hiding:)`: `ConjugationMatch.cells(of:equalTo:)`,
as written, else with accents folded, so several words ("he hablado") and compounds work. Where tú
and vos share the form in one tense (hablaste), the person that Settings' second-singular choice
hides is left out, as a search's marks leave it (`MatchedForm.shownCells(hiding:)`). A match that is
no form of the verb opens the page unmarked. The Look Up a Verb shortcut opens pages this way.

**`cells`** names the cells when `match` alone would mark more. levanta, the bare form that
levántate's link carries, is the presente's él as well as the imperativo's tú, so the lookup's link
adds `cells=ioss` and the page marks the command alone and lands on its card. When `cells` is present
and names at least one cell, `AppRouter` marks those (less the hidden person, as above) and ignores
`match`. Codes that are no cell are dropped; a `cells` with none left falls back to `match`. A link
without `cells` behaves as before.

**`info`** accepts a position as well as a key, but a position moves when the articles are
reordered, so app code always builds the key (`Info.info(deeplinkTarget:)`). The Info tab's own
cross-references go by heading inside `InfoView`, since they never leave it.

**A link replaces what another left pending:** a verb link clears a pending search and a search
link a pending verb, so the last link wins on a cold launch. Any link that resolves, but a practice
set's, clears a pending practice set, whose sheet would otherwise hide what the link opened. Any
link that resolves, but a `game` link, closes the game, so that its page does not open beneath the
game. A link that resolves to nothing (`verb/xyzzyq`, an unknown route) changes nothing: the
practice set and the game stay. Sheets that views own, Test Me and an article, are left alone.

**A link waits for a sheet's quiz.** While a `QuizSheet` is on screen (Test Me, a collection's
quiz, a model's practice, or a practice set's), `AppRouter.handle(url:)` keeps every link in
`heldLinks` rather than opening it, and opens them in order when the last such sheet closes, as
though they had arrived then. A link could otherwise pop or dismiss what hosts the sheet: a search
pops the Verbs tab to its list, taking Test Me's verb page with it; a quiz link resets the Quiz
tab's path, taking a model's practice from the hub with it; and any link clears a practice set,
whose sheet holds the set's quiz. `QuizSheet` reports itself with `sheetQuizAppeared(id:)` and
`sheetQuizClosed(id:)`. Command-F (`openSearch`) does nothing while such a sheet is up, since it
is a key pressed, not a link to keep.

### Architecture

| File | Purpose |
|------|---------|
| `Utils/URLExtension.swift` | The grammar's constants (routes, query-item names), `isDeeplink`, `deeplinkTarget`, `deeplinkQueryValue(named:)`, `analyticsSource`, and the builders |
| `Shared/DeeplinkGrammar.swift` | The routes, the targets, the query-item names, `isDeeplink`, `deeplinkRoute` (the host, lowercased), and the raw builder, shared with the widget extension |
| `Shared/WidgetDeeplink.swift` | The widgets' and the Live Activity's links: `verb(_:)` with `source=widget`, `quizTab`, and `challenge` with `source=challengeWidget` |
| `Shared/LinkStashingIntent.swift`, `Shared/PendingDeeplink.swift` | The intents' one `perform()`, and the dated stash it writes and announces (below) |
| `Views/AppRouter.swift` | `handle(url:)` parses a link and sets the tab and a one-shot request: `pendingVerb` (with its marks), `pendingSearch` (a `SearchRequest`: text and source), `pendingInfo`, `pendingCollection` (a `CollectionRequest`), `pendingQuizStart`, `pendingDailySession`, `pendingChallenge` (a `DailyChallengeRequest`), `pendingPracticeSet` (a `PracticeSetRequest`), or the game's flags, or keeps the link in `heldLinks` while a sheet's quiz is on screen (`sheetQuizIDs`). It also owns the game's and the tour's covers (`showGame`, `showOnboarding`, and `reshowOnboarding()` for Settings), so that a link can close the game whoever opened it. `openSearch(text:source:)` is the search route's effect, which Command-F, the control, and the quick action share. `AppRouter.shared` is the one instance, so that the quick action's scene delegate can reach it |
| `Views/VerbBrowseView.swift` | Consumes `pendingVerb` and `pendingSearch` with `onChange(initial: true)`, since a link can arrive before the tab first appears. A verb goes through the tab's one `push(_:)`. A search request goes to `VerbBrowseSearch.request(_:)`, then pops to the list, waiting out the pop before it focuses |
| `Views/InfoBrowseView.swift` | Consumes `pendingInfo` the same way |
| `Views/ModelBrowseView.swift` | Consumes `pendingCollection` (a `CollectionRequest`: collection and source) the same way, pushing it onto the Models tab's stack |
| `Views/MainTabView.swift` | Receives URLs via `.onOpenURL`, and drains a stashed link when the scene becomes active and when an intent announces one. Presents the game and the tour, and shows a practice set's sheet through `AppRouter.presentablePracticeSet`, which holds the set back while the onboarding tour or the game covers the tabs |
| `Supporting/QuickAction.swift` | The Home Screen quick action and the scene delegate that receives it (below) |

### Examples

```
conjugar://verb/hablar                          → hablar's page
conjugar://verb/ir?match=fue&source=lookup      → ir's page at the Pretérito, fue marked
conjugar://verb/levantar?match=levanta&cells=ioss → levantar's page at the Imperativo, its tú marked
conjugar://verb/arrepentirse?source=widget      → arrepentir's page (shown as arrepentirse)
conjugar://search?q=he%20hablado                → the verb list searched for "he hablado"
conjugar://search?source=control                → the verb list with an empty, focused field
conjugar://info/voseo                           → the Voseo article
conjugar://info/1                               → the article at position 1 (Terminology, today)
conjugar://quiz/start                           → the Quiz tab, a quiz started
conjugar://quiz/tab                             → the Quiz tab, as it was
conjugar://quiz/set?tenses=preterito&verbs=goVerbs&source=sharedLink
                                                → a practice set: the -go verbs in the pretérito
conjugar://list/goVerbs?source=sharedLink       → the Models tab, the -go verbs' page
conjugar://list/model-31                        → the Models tab, tener's model page
```

### Control Center controls

Three controls, in `ConjugarWidget/`: **Quick Quiz** (`QuickQuizControl`), **Random Verb**
(`RandomVerbControl`), and **Find a Verb** (`FindVerbControl`), which opens the verb search empty
and focused. Each runs an intent from `Shared/` (`OpenQuizIntent`, `OpenRandomVerbControlIntent`,
`OpenVerbSearchIntent`), compiled into both the app and the extension, with
`openAppWhenRun = true`. A control cannot navigate, so its intent is a `LinkStashingIntent`, whose
one `perform()` stashes its `link` (below). `OpenVerbSearchIntent` is hidden from Shortcuts (`isDiscoverable = false`),
because the Look Up a Verb shortcut covers this. Its title, "Find a Verb" / "Buscar un verbo", is
Command-F's, under the widget catalog's own keys (`Widget.findVerbName`, `Widget.intentFindVerb`,
also in the app's catalog for the intent's metadata).

### Home Screen quick actions

A long press on the app icon offers **Find a Verb** ("Buscar un verbo"), which routes
`conjugar://search?source=quickAction`: the same empty, focused search as the control and
Command-F. `Supporting/QuickAction.swift` installs the item at every launch
(`UIApplication.shortcutItems`, from `AppDelegate`) rather than declaring it in Info.plist, so its
title comes from the string catalog (`L.BrowseVerbs.findVerb`, Command-F's). SwiftUI has no hook
for quick actions, so `AppDelegate` names `QuickActionSceneDelegate` as the scene's delegate in
`application(_:configurationForConnecting:options:)`. A quick action that launches the app arrives
in `scene(_:willConnectTo:options:)`, before any view exists, and one that brings it forward in
`windowScene(_:performActionFor:completionHandler:)`. SwiftUI still owns the window, and
`.onOpenURL` still receives links (checked in the iOS 26.3 simulator with the app running and not
running).

## App Shortcuts and Spotlight

### Shortcuts

`Supporting/ConjugarShortcuts.swift` is the `AppShortcutsProvider`. Its phrases are English only;
its short titles are localized.

| Shortcut | Intent | Phrases | Opens |
|---|---|---|---|
| Look Up a Verb / Consultar un verbo | `LookUpVerbIntent` | "Look up a verb / a word / a conjugation with Conjugar" | Asks for a word, answers, then opens a page or a search (below) |
| Start a Quiz / Empezar un test | `OpenQuizIntent` (`Shared/`) | "Start a quiz with Conjugar", "Quiz me with Conjugar" | The Quiz tab, a quiz started (`conjugar://quiz/start`) |
| Random Verb / Verbo aleatorio | `OpenRandomVerbIntent` (`Shared/`) | "Show a random verb with Conjugar", "Random verb with Conjugar" | A random verb's page (`source=shortcut`) |

The two intents in `Shared/` stash their link, as the controls do.

**The stash.** `PendingDeeplink` (`Shared/PendingDeeplink.swift`) writes the link and the time it
was written under `WidgetConstants.pendingDeeplinkKey` in the App Group's defaults, and posts a Darwin
notification, which reaches every process. `MainTabView` drains the stash when the scene becomes
active and when the notification arrives, so a shortcut run while Conjugar is already in front, as
from Slide Over on iPad, opens at once. Whichever drain comes first routes the link, and the other
finds nothing. A stash more than a minute old (`PendingDeeplink.lifetime`) is removed unopened, as is
one without a date, which builds before 2026-11-26 wrote: a link the app missed must not open,
days later, a random verb or a quiz nobody asked for. The intent may run in the app's own process
or the extension's; the notification serves both, so neither routes directly.

### Look Up a Verb

A phrase can carry only an entity or an enum, not free text, so the shortcut asks "Which word should
Conjugar look up?", with autocorrection off. `LookUpVerbIntent.perform()` builds a `VerbLookup`
(`Models/VerbLookup.swift`) off the main actor and answers with `.result(opensIntent:dialog:)`,
naming the hidden `OpenLookupResultIntent`, which routes the lookup's link through
`AppRouter.shared`. A result can open the app only by naming another intent.

`VerbLookup` reads `VerbSearch.matches`. Its answers are the matches of kind `exactInfinitive`,
`exactGlossSense`, or `conjugation`, or failing those, `exactFoldedInfinitive` and
`foldedConjugation`. An exact English sense answers because the verb list ranks it above a form
("come"). Exact spelling wins: five pairs of infinitives differ only by ñ (acunar and acuñar,
empanar and empañar, ordenar and ordeñar, rebanar and rebañar, sonar and soñar), and each opens its
own page; "anadir" still answers with añadir, since nothing is spelled anadir. A homonym found by
an English sense is named by that sense ("apostar, “station”"), though its key conjugations stay the
first sense's, which the page shows too.

| Answers | Says | Opens |
|---|---|---|
| One verb, by infinitive or English sense | "tener, “have”: tengo · tuve · tendré · tenido" | `verb/tener?source=lookup` |
| One verb, by a form | "tuve: Pretérito (yo) of tener" | `verb/tener?source=lookup&match=tuve` |
| Several verbs | One line per verb, at most four ("fue: Pretérito (él) of ser", then of ir) | `search?q=fue&source=lookup` |
| None, but other matches | "Conjugar has no verb or conjugation spelled “habl”, but one verb matches: hablar, “speak”." | The search |
| None; the guess | "… Perhaps you meant tengo, of tener." | The search |
| Nothing | "Conjugar has no verb or conjugation spelled “xyzzyq”." | The search |

A form's line names only the spellings that matched as typed ("hablo" leaves out habló), and leaves
out the second-singular person the page hides. The link's `match` is the typed form when it is a
cell, and otherwise the bare form of its first cell (dímelo sends `di`), because the `verb` route
marks through `ConjugationMatch`, which reads cells only. Where that bare form is another cell too
(levántate's levanta, dámelo's da), the link also carries `cells`. The answer's strings are `L.Lookup`,
whose accessors are `nonisolated`.

### Spotlight

`Supporting/VerbSpotlight.swift` indexes one `VerbEntity` (`Supporting/VerbEntity.swift`, an
`AppEntity` and `IndexedEntity`) per verb into the named index `verbs`, from `MainTabView`'s
`.task`, off the main actor and at background priority. Building the entries takes about two seconds
and the indexing call about twenty in a Debug build on an Intel Mac, so a launch skips both when
nothing has changed: a stamp of the app's version, its build, and the verb count
(`VerbSpotlight.stamp(verbCount:)`) is kept with the indexed infinitives in
`Caches/spotlight_index.json`, written only once the index has taken the entries. When the stamp
matches the last run's, the launch does nothing. When it differs, the entries of verbs the map no
longer has are removed by identifier (`deleteAppEntities(identifiedBy:ofType:)`) and every verb is
indexed again (`VerbSpotlight.plan(last:stamp:infinitives:)`). Caches is left out of a backup, so an
app restored to a new device, whose index starts empty, indexes at its first launch; a purged
record costs only one run. A development build keeps its version and build, so a change to the
entries reaches the simulator's Spotlight only after the app is deleted.

| Field | Holds |
|---|---|
| `id` | The bare infinitive (arrepentir) |
| Title, subtitle | The citation form (arrepentirse) and the first gloss |
| `contentDescription` | The key conjugations, unlabeled: "tengo · tuve · tendré · tenido" |
| `alternateNames` | The glosses' phrases ("arrive", "come"), then the key conjugations |
| `keywords` | Every one-word form in the conjugation map, every gloss, and each phrase with and without "to" |

**Only titles matched** in the iOS 26.3 simulator: "aprender" finds its entry,
but "aprendimos", "learn", and "tuve" find nothing from Conjugar. `docs/release.md` asks for a
device check. A tap arrives as a `CSSearchableItemActionType` activity, which `MainTabView` routes
as `verb/<infinitive>?source=spotlight`; `VerbSpotlight.infinitive(fromActivityIdentifier:)` reads
the identifier bare or as "VerbEntity/<id>". `VerbEntityQuery` ranks a parameter picker's matches
with `VerbSearch` before cutting at 25; no shortcut takes a `VerbEntity` yet. Its methods are
`@concurrent`, as `LookUpVerbIntent`'s lookup is. Called through the protocol, as App Intents calls
them, they ran off the main actor even without it (measured 2026-11-26); called directly from the
main actor, a nonisolated async method runs there, and the first loads the map and the conjugation
index, 7.8 seconds cold in a Debug build in the simulator.

**For a future change:** deleting app entities by type empties every index of the app, the named
one included, so delete by identifier, or by type only before indexing, never after.

## The Learner's Record

**The record.** `LearnerVerbs` (`Shared/LearnerVerbs.swift`, `nonisolated`, Codable) holds one
`Entry` per verb, keyed by the bare infinitive the verb map uses (arrepentir, never arrepentirse):
first and last opened, `openCount`, and the date starred. Two questions are kept apart. A verb is
in My Verbs while it is starred or has a last open; it counts toward a collection
(`hasOpened(_:)`) once it has a first open. `recent` (the last 20 opened, the search field's
recents), `recentUnstarred` (the last 20 opened that are not starred, My Verbs' Recent), and
`starred` are newest first, ties broken by infinitive; `myVerbs` is `starred` then
`recentUnstarred`. `remove(_:)` forgets a verb's star and last open, and `clearRecents()` every
verb's last open, so either takes verbs out of My Verbs and leaves the collections' progress. Only
`forgetOpenHistory()`, which Settings' Reset Practice calls, forgets the first opens and the counts.
An entry is dropped when it has none of the three dates. None of these touches the practice record,
which keeps the review card's schedules (§ The Practice Record).

**Storage.** `Current.learnerVerbs` is a `LearnerVerbStore` (`Models/LearnerVerbStore.swift`,
`@Observable`), which saves the record as JSON after each change, under `LearnerVerbs.storageKey`,
through a `GetterSetterReal` given the App Group's defaults (`WidgetConstants.sharedDefaults`),
beside the practice record. The widget extension never reads it, though `LearnerVerbs.swift` is in
`Shared/`: the app hands My Verbs to `WidgetSnapshotWriter`, and the widget reads the snapshot. A
stored record that fails to decode is copied to `learnerVerbsUnreadable` before the store starts
empty, so that the first save cannot destroy the only copy. The unit and UI-test worlds
use a `GetterSetterFake`. The store answers in `VerbMapEntry`s and skips an infinitive the verb map
lacks. To read the record in the simulator: `xcrun simctl spawn <udid>
defaults read <group container>/Library/Preferences/group.biz.joshadams.Conjugar learnerVerbs`,
where the container comes from `xcrun simctl get_app_container <udid> biz.joshadams.Conjugar
groups`.

**Every field added to `Entry` later must be optional.** Synthesized decoding requires every
non-optional key, so a new non-optional field would make the record that the build before an app
upgrade wrote decode as nothing, and the learner's verbs would vanish silently. `LearnerVerbsTests` pins the decoding of an entry with
only its key and count.

**An open** is a verb page's arrival by any route, recorded in `VerbView.send(_:)` when
`VerbVisitTracker` reports a visit that began as the page's arrival (`.began(_, isArrival: true)`).
The same arrival is the practice record's lookup, which restarts the verb only when
`VerbDestination.restartsPractice` says so (§ The Practice Record). A page that comes back after
another tab, a pushed page, or the background is not a new open.

**Where it shows.**

- **Recents.** While the verb list's search field is focused and empty, the list shows "Recent" and
  the recent verbs in place of every verb (`VerbBrowseSearch.shown` is `.recents`), as rows the
  arrow keys and Return reach. They follow `VerbBrowseSearch.isEngaged`, which lets go of the focus
  0.7 seconds late; a focus regained meanwhile cancels the letting go. During those 0.7 seconds,
  with nothing typed, every push from the tab (a row, the guess, My Verbs, the review card, a
  link's verb) waits on `ViewControllerTransitions.waitUntilIdle()`, and at any other time it
  pushes at once. Both are because on iPad a tap outside an empty search field ends the search at
  touch-down, before the tap completes. A row opens with source `recent`.
- **My Verbs** is the third segment of the picker under the list (`VerbListMode`: Frequency,
  Alphabetical, My Verbs). Only a sort is saved in Settings, so the app opens on the full list. My
  Verbs is a `List` of its own, so that rows can be swiped: Starred, then Recent with a Clear
  button, and an empty state. A swipe (Remove) takes the verb out of My Verbs; a starred one asks
first. Clear asks too. Neither forgets that a verb was opened, which the collections count. Typing searches
  every verb, whatever the picker says. A row opens with source `myVerbs`.
- **The star** sits in the verb page's navigation bar beside Share, reads "Add to My Verbs" or
  "Remove from My Verbs", and sends `tapStarVerb` with `starred`.

## The Practice Record

**What it is.** The quiz's memory and the review card's schedule, one record (`PracticeRecord`,
`Shared/PracticeRecord.swift`, `nonisolated`, Codable): a box and a due date (`ReviewSchedule`) for
each item a quiz answer, a lookup, or the review card has touched, with the last answer, whether it
was right, and the last lookup. It is kept on the device in the App Group's defaults, under
`practiceRecord`, and sent nowhere. `Current.practice` is a `PracticeStore`
(`Models/PracticeStore.swift`, `@Observable`), which maps questions and lookups to items and saves
after each change; the unit-test worlds give it a `GetterSetterFake`, and `Quiz(practice:)` takes a
store of a test's own.

**The items** (`PracticeItem`, mapped in `Models/PracticeItemMapping.swift`). A question whose cell
is irregular, as `QuizDraw.isIrregular(_:in:)` judges it (a capital in the engine's form, so a
spelling change such as busqué or cojo too, and a compound by its participle), exercises the **key
conjugation** whose stem the cell is built on: `key:tener:yo_presente`. A question whose cell is
regular exercises a **pattern**, a tense, a person, and an ending shared by every verb regular in
that cell: `pattern:imperfecto_de_indicativo:fs:er`, so tener's tenía moves the same item as
comer's comía. Keys are built from permanent names (the custom quiz's tense keys, plus
`participio`; `DisplayPersonNumber` raw values; ar, er, ir) so that the widget, which has no verb
map, can read the record. `PracticeItemTests` pins them.

| Key conjugation | Irregular cells that map to it |
|---|---|
| yo presente (tengo) | the presente, every person (tienes, duerme); the presente de subjuntivo; both imperatives, every person (ten, tenga, no tengas); the imperfecto (era, iba, veía) |
| yo pretérito (tuve) | the pretérito, every person (pidió); both imperfectos de subjuntivo; the futuro de subjuntivo; the gerundio (durmiendo, built on durmió) |
| yo futuro (tendré) | the futuro; the condicional |
| participio (escrito) | the participio; every compound tense |

The presente's other persons, the tú and vos commands, the imperfecto, and the gerundio are not
built on their key's form, only near it, so a slip in tienes counts against tengo. A wrong answer in
any cell that maps to a key sends it back, but a right one moves it up only from a cell that shows
what the key shows (`PracticeItem.mayRaise(_:of:in:)`), judged from the letters the engine marks
irregular in the last word of each form: tenga shows tengo's g and tienes and ten do not; piensas
and empiece show pienso's ie; era does not show soy. A yo pretérito's stem is its marked letters but
the strong ending, so tuvo and tuviera show tuve, and diciendo does not show dije (hizo is refused
too, its z not being hice's c). A key whose own cell is regular, as dormí and pedí are, is raised by
any irregular cell built on it. A right answer that cannot raise an item still clears its miss.
Prefixed verbs
(mantener) and reflexive-only verbs (arrepentir, by its bare infinitive) have items of their own.

**Which key conjugations a verb has.** Only those that some irregular cell of the verb maps to
(`PracticeItem.keyConjugations(of:)`), since only such a cell's answer moves one: tener has three
(tenido is regular), pensar one, pedir two, escribir only its participle, and a regular verb none.
A review of a key conjugation asks, while a miss stands, the cell missed, and otherwise a cell drawn
from the irregular cells built on it that show it (`irregularCells(of:builtOn:)`, `mayRaise`): tengo
or tengamos, and pidió or pidieran for pedir's yo pretérito, since pedí is regular. That is what
makes a review move the item it was for. **The cell missed** is kept on the entry
(`PracticeRecord.Entry.lastMissedCell`, an optional `PracticeRecord.Cell` of permanent names, with
the verb for a pattern), so a miss on tengas is reviewed as tengas, on era as era, and on pensamos,
a pattern, as pensar's nosotros rather than another verb's. A right first answer clears it.

**The ladder.** Boxes of 1, 3, 7, 14, and 30 days, the last repeating; due dates fall at the start
of a calendar day, so an item missed at 23:58 is due at midnight. Mastery is the third box or
above (`MasteryState.masteredBox`), which only typed answers reach, since a reveal of the review
card stops at the second. A wrong answer starts an item over (box 0, due tomorrow). A right answer moves it up only
when it is due, so a pattern asked three times in an afternoon climbs one box. A new item answered
right enters box 1 (three days); answered wrong, box 0. How an answer was reached matters
(`PracticeRecord.Answer`, chosen by `Quiz.practiceAnswer(_:isReask:wasDiagnosed:)`):

| Answer | The box | My Mistakes |
|---|---|---|
| Right at the first attempt | Up when due, from a cell that shows the item | Off the list |
| Wrong | Back to the first | On the list |
| A slip's right repair | Up when due, from a cell that shows the item | Left as it was |
| A diagnosis's right repair | Back to the first | On the list |
| A right re-ask | Unchanged | Left as it was |

So a miss stays in My Mistakes through its own re-ask, three questions after its answer was shown,
and leaves only on a right first answer in a later question or in My Mistakes. "tení" then "tuve"
earns 5 points and starts the item over. The points are untouched by all of this.

**A lookup.** Only a search sends an irregular verb's key conjugations back to the first box: a
search's result (`search`), its guess (`searchGuess`), and the Look Up a Verb shortcut (`lookup`),
the routes that say the verb had to be looked up. Every other way in, a correction's link, My
Verbs, a related verb, a model or a collection, the widget, Spotlight, a link, or the review card,
only enters the verb's items that are new (box 0, due tomorrow) and leaves the rest where they
were, so Test Me's right answers on a page just opened can raise a due item.
`VerbDestination.restartsPractice(arrivingFrom:)` names the routes in one exhaustive switch, so a new
source, or one split in two, must be decided there; `PracticeStore.recordLookup(_:restarts:at:)`
takes the answer by name rather than comparing an `AnalyticsSource`.

**Recording.** `Quiz.process(proposedAnswer:)` records each final answer as it is given, in every
scope (the tab, My Verbs, Test Me, a collection, a custom quiz, a practice set), so a quiz quit after
six questions has practiced six. A slip's or a diagnosis's first attempt records nothing until the
second. Every read and write of the record goes by the quiz's injected clock (`Quiz(now:)`), as do
the session's duration and the results' date, so a test can answer on one day and review on the
next.

**Due items in the default quiz.** From Ten More on, each round of the default quiz
(`QuizScope.mixesDueItems`, the ranked scope) mixes in up to three due items
(`QuizDraw.dueQuestions`), the most overdue first, none the session has asked already. The first
round, the ranked one, mixes in none, so that every ranked round of a level asks the level's own
mix and a board's scores are not partly the learners' own weak points; the daily session and
Review ask the due items from the first question. A key conjugation asks the cell
missed while its miss stands, and otherwise a cell drawn from the irregular cells built on it that
show it and that the level asks (tú or vos, region, and the level's persons included), of its verb,
if the verb is in the band. A pattern asks the verb missed, if it is in the band, and otherwise its
cell of a regular verb of its ending from the band. An item the level does not ask, or a verb beyond the band, waits for a review
session. Due questions take slots of the round's mix (`QuizDraw.round(cells:band:placing:excluding:using:)`),
a slot of the role their verb would fill and that could have held their irregularity, so a round
with due items still asks exactly five irregular questions where the cells allow it. A scoped or
custom quiz asks only what was chosen.

**The migration.** On the first launch with no stored record, the store reads `LearnerVerbs`' old
per-verb `review` schedules (or, for an entry from before them, a start at its last open) and gives
each irregular verb's key conjugations that schedule. `LearnerVerbs` no longer has the field;
decoding ignores it. A stored record that fails to decode is not a first launch: the store copies
it to `practiceRecordUnreadable` and starts empty, without migrating.

**The store's other values** (the last result, the Speed Round's best, the level bests, the
streak, the challenges' results, and the review card's dismissal) are each stored as JSON under
its own key through one pair of helpers, `PracticeStore.load` and `store(_:at:)`. One that fails
to decode is copied to its key with `Unreadable` appended (`PracticeStore.unreadableKey(for:)`)
before the store starts without it, so that the next save does not destroy the only copy.
`PracticeStoreStorageTests` pins today's stored string of each, so that a change of format fails
a test rather than emptying a learner's record.

**Reset Practice** sits at the foot of Settings' quiz card while the record holds anything or any
verb counts as opened. An alert confirms it, and it sends `tapResetPractice`. The record is saved
empty rather than removed, so the next launch does not migrate the old schedules again. It erases
the copies of unreadable values too, an older form of what the learner asked to erase, but the
challenges' results' copy, since it keeps those results. A review card already on screen hides at
once, and the Verbs tab's next appearance chooses again (`PracticeStore.resetCount`). It also
calls `LearnerVerbStore.forgetOpenHistory()`, so the collections count no verb as looked up; My
Verbs keeps its starred and recent verbs.

**Seeding the record in the simulator.** As for the learner's record: `xcrun simctl spawn <udid>
defaults write <group container>/Library/Preferences/group.biz.joshadams.Conjugar practiceRecord
-string '<json>'`, with dates as seconds since 2001-01-01, while the app is not running.

## The Review Card

**What it offers.** The card reads the practice record (§ The Practice Record): an irregular verb
whose key conjugation is due, from a lookup or a quiz answer alike. Only irregular verbs, as the
verb page's pill counts them (`VerbMapEntry.isIrregular`, any class but 1, 2, and 3), so buscar's card
shows busqué's red letters. A regular verb's answers move patterns, which are never on the card.

**What moves it**:

- A search for the verb puts its key conjugations in box 0, or back there, since having to look
  a verb up suggests it was forgotten; any other open only enters new items (§ The Practice
  Record). A quiz answer moves its item as the ladder says.
- A reveal (`ReviewSchedule.revealed(at:calendar:)`) moves each due key conjugation of the verb to
  the second box at most: box 0 goes to box 1, due in three days, and an item already in box 1 or
  above stays in its box and waits that box's interval again. Recalling forms and then seeing them
  is weaker evidence than typing them, so only typed answers reach mastery, and a reveal reports no
  achievement. One not due keeps its place. An open from the card after the reveal counts as an
  open for My Verbs but leaves the schedule.
- The ✕ before a reveal is no review: the key conjugations stay due, for Review and the daily
  session alike, and the card offers nothing more that day, not even another verb
  (`PracticeStore.dismissCard(at:)`, which keeps the day under `reviewCardDismissal` in the App
  Group's defaults rather than in the items' due dates). The ✕ after a reveal only closes the
  card.
- Clear in My Verbs and a swipe that removes a verb leave the schedule; Reset Practice in Settings
  clears it.

**Which card.** `PracticeStore.cardOffer(at:)` takes the verb whose key conjugation is longest
overdue, ties broken by key, with each of its due key conjugations, and nothing on a day the card
was dismissed. `VerbBrowseReviewCard` (`Models/`) chooses once at launch and again at each return from the background,
so a reveal does not swap the card for the next verb due. The card hides while anything is typed
and while the recents show, and is absent from My Verbs, which is a list of its own. On iPad it
stops at 560 points rather than spanning the grid.

**The card** (`Views/ReviewCardView.swift`) shows "Looked up 3 days ago", or "Practiced 3 days
ago" when a quiz answer came after the last lookup ("yesterday" for one, counted in calendar days,
from the latest activity of any of the verb's key conjugations), the citation form (arrepentirse), the gloss, and the key conjugations
(`KeyConjugation.forms`) under a redacted placeholder, with "Recall its conjugations, then tap to
check." A tap anywhere reveals them with their red letters; a second tap opens the page, and a
chevron says so. A reflexive-only verb's forms carry their pronoun (me arrepiento). The card is one
`Button`, so that Full Keyboard Access reaches it, with the ✕ a second button beside it rather than
inside it. VoiceOver finds the card first, as one element: the infinitive and gloss, the caption,
and once revealed the forms, separated by commas rather than middle dots. The infinitive and the
forms are tagged Spanish (`ReviewCardView.accessibilityLabel`), and the hint is the prompt, or once
revealed that a tap opens the page. `ReviewCardHost` draws the card from `VerbBrowseReviewCard`,
which records the reveal and the dismissal and sends the two signals.

**Suppress Review Card** (`Settings.reviewCardSuppression`, `ReviewCardSuppression`, Off by
default) sits in the Settings card with Browse Tú and/or Vos. On hides a card at once and chooses
none at later openings; Off chooses one at once if none shows. The schedule keeps running
underneath. No signal is sent for the setting.

**Seeding a card in the simulator.** Write the record through `cfprefsd`, not into the plist file,
which `cfprefsd` would not reread: `xcrun simctl spawn <udid> defaults write <group
container>/Library/Preferences/group.biz.joshadams.Conjugar practiceRecord -string '<json>'`, with
dates as seconds since 2001-01-01, while the app is not running. Without `-string`, `defaults`
tries to parse the JSON as a plist and fails. A record of key conjugations due long ago, such as
`{"entries":{"key:tener:yo_presente":{"schedule":{"box":0,"due":0},"lastLookedUp":0}}}`, offers
tener. To keep the learner's record, read it first with `defaults read` and write it back after.
`defaults read` prints a non-ASCII letter as an old-style plist escape (sonreír as `sonre\355r`), which
is not JSON, so turn each escape back into its letter before writing.

## Quiz

The pedagogy plan reshapes the quiz and should extend this rather than replace it.

**Levels.** The learner chooses one of four levels in Settings (`Settings.quizLevel`, key
`quizLevel`; a new install starts at Beginner), and nothing unlocks. `QuizLevel`
(`Models/QuizLevel.swift`, `nonisolated`) lists each level's tenses written out in `pool`, so each
reads as a whole, and each adds to the one before:

| Level | Spanish | Roughly | Tenses added |
|---|---|---|---|
| Beginner | Inicial | A1 | presente; imperativo positivo of tú or vos, usted, and ustedes |
| Elementary | Elemental | A2 | pretérito; imperfecto; perfecto de indicativo; futuro; gerundio |
| Intermediate | Intermedio | B1 | presente de subjuntivo; imperativo negativo; imperativo positivo of nosotros and vosotros; condicional; pluscuamperfecto de indicativo |
| Advanced | Avanzado | B2 and above | futuro perfecto; both imperfectos de subjuntivo; perfecto de subjuntivo; both pluscuamperfectos de subjuntivo; condicional compuesto; futuro de subjuntivo; futuro perfecto de subjuntivo; pretérito anterior |

The ladder follows the *Plan curricular del Instituto Cervantes*'s inventories (section 9, El verbo)
but in two places. The PCIC's A1 has no imperative (the affirmative comes at A2, the negative at B1),
and Beginner asks the affirmative command, at a weight of 1, since a learner is given commands and
gives them from the start. The PCIC's futuro simple is B1, since its A2 says the future with the
presente and *ir a*, and Elementary asks it, as the corpus's fifth commonest tense. The PCIC puts the
futuro perfecto and the condicional compuesto at B2, and its C2 holds the futuro de subjuntivo and the
pretérito anterior, both marked disused in Hispanoamérica.

A `QuizPoolEntry` is a tense, the persons it leaves out (a beginner's commands leave out nosotros and
vosotros), and a weight, the same at every level and never changed by what the learner has done:
3 for the presente, pretérito, and imperfecto, the most used (`docs/tense_frequency.md` puts the
imperfecto above the pretérito); 2 for the futuro, the condicional, and the presente de subjuntivo;
1 for each command, which is about one verb word in a hundred and would otherwise be two Beginner
questions in five; 1 for each imperfecto de subjuntivo, one tense written two ways; and 1 for the
gerundio, every compound tense (haber, which the simple tenses already ask, and a participle that
never changes), and the futuro de subjuntivo, which is rare outside legal and literary prose. So a
Beginner round is one command in four, and the levels weigh 4, 14, 20, and 30 in all. A weight
belongs to a tense as a whole, whatever its number of persons. No tense is asked only of certain
verbs, but some commands are asked of no verb (**Commands nobody gives**, below). A stored Easy, Moderate, or Difficult (key `difficulty`) became Elementary,
Intermediate, or Advanced the first time the app ran without a level. The Info tab's filter keeps
its own three ratings, `InfoDifficulty`, which has nothing to do with the levels; since 2026-11-27 it
labels them Essential, Common, and All (Esenciales, Comunes, Todos), not E, E & M, and E, M, & D.

Every right answer scores 10 at every level, 5 on a second try or on a re-ask, and the score is
their sum: no normalization to fifty questions and no multiplier for the region or level.

**`QuizScope`** (`Models/QuizScope.swift`, `nonisolated`) says what a quiz asks about: the verbs
(nil for every verb, drawn from the level's frequency band; otherwise bare infinitives), the
question count, and the `source` its signals carry. `allVerbs` is the Quiz tab's quiz over every
verb, `allVerbs(source:)` the same begun by a `quiz` link, `myVerbs(_:)` a round over My Verbs,
`verbPage(_:)` Test Me's three, and `collection(_:title:)` a round over a collection, which also
carries a `title` for the sheet and the `collection`, which `startQuiz` names as
`VerbCollection.signalValue` says, and `custom(_:myVerbs:)` a
round of the learner's own choice (§ Custom quiz below), which carries a `custom`. A round is
`QuizScope.roundLength`, ten questions. `continues` (a round's length or more) decides whether the
results offer Ten More, so Test Me's three do not. Every scope names its `kind`
(`QuizScope.Kind`), one case per quiz the app can start, with a record session's, a model
practice's, and a challenge's details as the case's payload. `isRanked` is the `allVerbs` kind at a
round's length, and decides whether a session's first round posts to Game Center
(`Quiz.isRankedRound`), so a new mode is unranked unless it is the default quiz. No scoped or custom
quiz ranks. `Kind.runsInSheet`, an exhaustive switch, says which kinds run in `QuizSheet` (Test Me, a
collection, a model's practice, a practice set). `QuizScopeTests` pins every scope the app starts. `pool(level:)` and `band(level:)` give the tenses a quiz asks and the
band a quiz with nil `verbs` draws from: a custom quiz's choice, else the level's.

**The draw.** `Quiz.start(scope:)` defaults to `.allVerbs`, and returns false, changing nothing,
when the scope gives no question (an empty My Verbs). Every random choice goes through one
generator: `Quiz(randomSource:)` takes one (tests pass `SplitMix64`, so a seed draws the same quiz
in every process); without one, a shuffling quiz uses the system's, and an unshuffled one
(`shouldShuffle: false`, for tests and UI tests) a fixed seed.

- **Every verb** (`mixedQuestions(count:pool:band:)`) draws each question's tense from the pool by
  weight and its person from the tense's rotation, then hands the cells to `QuizDraw`
  (`Models/QuizDraw.swift`, `nonisolated`), which chooses the verbs from the band. See **Which
  verbs** below. `QuizDraw` keeps its per-band data by `FrequencyBand?` (nil for every verb), so a
  custom quiz over a band other than the level's is mixed the same way.
- **A round over chosen verbs** (My Verbs, a collection) draws tenses by weight the same way and
  puts the scope's verbs into them, a verb not already asked in that cell, then the verb asked
  least, then the next in turn, so a defective verb gets its share of the cells it has. A tense
  none of the verbs has is left out. No round asks a question twice (a question is its verb and
  cell, `QuizQuestion.Key`), so a scope with fewer distinct questions than ten asks a shorter round
  of what it has: ser's model at Beginner in Spain asks nine. Ten More passes the session's
  questions so far, so a later round takes turns with the earlier ones and asks none of their
  questions until the scope has no other left, then fills the round with them. `Quiz.canContinue`
  offers Ten More over chosen verbs only while one of their questions is unasked, so ser's model
  offers none.
- **Shorter** (Test Me) takes distinct cells one tense at a time, in an order drawn by weight, so the
  presente tends to come first. A beginner's three questions span its two tenses.
- **Each** skips a cell the engine does not give for that verb (a defective verb's), asks tú or vos
  by the quiz setting, no vosotros in the Latin America region, no yo in a command, and no person
  the level leaves out.

**Which verbs.** The default quiz draws its verbs from the level's frequency band
(`QuizLevel.band`): the 100 most frequent verbs at Beginner, 300 at Elementary, 1,000 at
Intermediate, and every verb at Advanced. No verb with an estimated count (`hitsAreProvisional`)
sits in the top 1,000. Within a band of 100, 300, or 1,000 the draw is uniform. Over every verb it
is weighted toward use: a fifth of the questions (`QuizDraw.beyondFrequentShare`, two of ten, one
of a challenge's five) ask a verb beyond the 1,000 most frequent and the rest a verb within them.
A uniform draw would ask nearly half of Advanced's questions of verbs beyond the 1,000
(desmoralizar, detraer, pormenorizar). A record's pattern, whose verb only
carries its ending, draws that verb from the 1,000 when the band is every verb
(`QuizDraw.regularVerbs(ending:in:)`). The draw is balanced:

- **Half the questions**, rounded down, ask a cell in which the verb is irregular. Irregularity is
  judged per cell, not per verb (`QuizDraw.isIrregular(_:in:)`): a cell is irregular when the
  engine's form marks a capital, as the verb page shows it in red, so a spelling change (llegué,
  cojo, creyó) counts. A compound tense is judged by its participle alone, since its haber is the
  same for every verb. A tense whose irregular verbs in the band come from fewer than five roots
  (the imperfecto: ser, ir, ver, and ver's compounds) asks at most one irregular question, and the
  other tenses make up the half, so a quiz does not repeat era, iba, and veía. A cell gets no more
  questions of one kind than it has verbs to give them: Beginner's presente has only sois and vais
  irregular for vosotros.
- **At least two questions** ask a core verb: ser, estar, haber, tener, ir, or hacer. haber is not
  core in a command cell, since its commands are not asked.
- **Prefixed compounds** (`VerbRelations.shared.baseByVerb`): a compound among the 300 most frequent
  verbs (mantener, conseguir) draws as freely as a base verb. Where the band reaches past them
  (Intermediate and Advanced), exactly one to three questions ask a rarer compound and no other
  question does; at Beginner and Elementary, at least one question asks a compound.
- **The regular questions** take the -ar, -er, and -ir endings in turn, so -er and -ir verbs are not
  drowned by a band's many -ar verbs. A round's turn starts at an ending it draws, and each regular
  slot takes, of the endings its cell has verbs of, the one used least, so a round's five regular
  questions split two, two, and one with the one falling to each ending in turn over rounds. When
  the turn began at -ar every round, -ir took 17 to 20 percent of regular questions; it now takes
  26 to 28, and -ar 31 to 43 (40 sessions of three rounds a level, 2026-11-29).

**Commands nobody gives.** No quiz asks a command of a verb on `QuizDraw.uncommandedVerbs`
(`Models/QuizUnaskedCommands.swift`), 45 verbs drawn from the 1,000 most frequent: the auxiliaries
and modals (haber, poder, deber, soler); verbs said of events and things (ocurrir, existir,
resultar, costar, durar); relations between things (parecer, significar, pertenecer, consistir);
gustar's kind (gustar, encantar, interesar, importar, doler); and states nobody chooses (nacer,
fallecer, merecer). saber and querer are not on it, since "sepan que…" and "quiéreme" are
commands people give. `QuizDraw.asks(_:in:)` answers for every draw: the default quiz's, Name the
Form's, a challenge's and so the widget's question (each cell's classes leave the verbs out), a
quiz over chosen verbs (`Quiz.canAsk`), a record's due items, Review, and My Mistakes
(`recordQuestions`, which reviews a missed command of haber in another cell built on its key),
and the Speed Round. The verb page and the tutor still show every form, since the forms exist.

The draw gives every slot its role (core, compound, free), its reach over every verb (within the
1,000 or beyond), and its irregularity before choosing any verb, so the counts are exact, not
likely, in every round of ten, the choice and any due items counted among the ten. The default round is one call, `QuizDraw.round(cells:band:placing:excluding:using:)`:
ten cells, and the round's choice and, from Ten More on, its due items as questions to place.
After the roles, each placed question takes a slot of its verb's role that could have held its
irregularity (else a free slot, else any, a core slot last), and its reach and irregularity count
toward the round's, so the half and the fifth are of all ten questions, the choice included, which
counts by its right sentence's verb and cell. No question of a round repeats another, and none
repeats one of `excluding`, the session's earlier rounds, while another fits its slot. A core,
compound, or rare-compound slot keeps its role and irregularity first, asking an earlier round's
question before it gives the role up, so Ten More keeps the two core verbs and the compounds as the
ranked round does; a free slot gives up its ending and reach before it repeats one. Before
2026-11-29 the exclusion came first, and about one Ten More round in a hundred lost a core verb or
its compound. A slot that no verb fits gives up its ending, its role, and its
reach, in that order, before its irregularity. A cell's room is counted by role, so a core slot and
a free one can both count on Beginner's two irregular vosotros forms, sois and vais; a slot that loses its
irregularity that way hands it to a regular free slot that can take one
(`handOnLostIrregularity`), so the half holds. To keep it cheap, it judges
each cell once per model class rather than per verb: a model's features are end-anchored, so a
class's verbs are irregular in the same cells, with rare exceptions (prever and entrever) that the
draw catches by judging the verb it chose with the engine. The judgments are cached for the
process; a quiz costs about 5 ms at Beginner and 20 ms at Advanced in a debug build. The
hand-curated lists in `VerbFamilies` now live in the test target, as the oracle that the engine's
judgment finds every verb a teacher would call irregular in a tense (`VerbFamiliesTests`).

The tab's plan draws each question's person from a rotation of that tense's own
(`Quiz.personNumber(for:)`), carried from one quiz to the next. A single rotation over every tense
fell into step with a quiz's length, so a tense asked once a quiz, a command above all, met the
same person every time.

A question is a `QuizQuestion` (`Quiz.Question`), which also grades. `acceptedAnswers` expands every
spelling the quiz takes rather than folding the learner's answer, since a fold applied to both sides
would accept misspellings: the written answer, a reflexive-only verb's bare form where the frame
supplies its pronoun (yo me [ ], ¡no te [ ]!) and in the gerundio, but never in the affirmative
command, whose pronoun the blank must hold (atreve is wrong for atrévete), and
`StandardVariants`, the RAE's standard doublets of a cell (frito beside freído, satisface beside
satisfaz, adecúo beside adecuo, the Río de la Plata's vos hablés beside hables, vayamos beside
ir's nosotros command vamos, and every alternate
the engine models in `Conjugator.conjugateAll`, which includes the spelling the 2010 *Ortografía*
retired, rió beside rio). `grade(_:)` reads the answer through `AnswerSpelling`, which ignores case,
runs of spaces, a leading que before a subjunctive tense (que hable, que yo hable), and a leading
subject pronoun of the asked person (yo hablo; tú or tu; él, el, ella, or usted), though never
before a command, a gerundio, or a participio. `QuizQuestion.answer(filling:)` drops the same
words before putting the frame's words in front, drops a final period with the frame's punctuation
(soy.), and does not repeat the frame's words that the learner typed in their order (no
arrepientas or te arrepientas in ¡no te [ ]!). `grade(_:)` gives
`.totalMatch` or `.noMatch`; accents count. The -ra and -se imperfect subjunctives never stand in for
each other.

**One more try.** A wrong first attempt that is a slip (`QuizQuestion.isSlip(_:)`, in
`AnswerSlip.swift`) earns one more: `Quiz.process(proposedAnswer:)` sets `Quiz.firstAttempt` and
returns nil, records nothing, and leaves the clock running. A slip differs from an accepted spelling
only in accents (a grave one included, sè for sé), the diaeresis, and ñ's tilde, however many and
at any length (cantaria, ire, ensenaria), or, where the blank's own letters number four or more, by
one insertion, deletion, substitution, or swap. The blank's letters are the right answer's, spaces
and the frame's supplied words excluded, so a compound's auxiliary counts and a negative command's
"no" does not (ds for no des is no slip). It is never another cell of the verb, compared through
`ConjugationMatch` with accents and tildes ignored (`.bare`) and the cells whose forms are right
answers left out: hablo for habló is the presente, hable for hablé the presente de subjuntivo, and
comio for comí is comió, the wrong person. An answer right but for its accents whose other cells
all lie in tenses the session does not ask (`Quiz.askedTenses`, the level's pool and the tenses of
the session's questions) is a slip after all: hablare for hablaré below Advanced, which never shows
the futuro de subjuntivo. The quiz shows "Almost! Try once more." under the field, which keeps the slip to
edit, with a pop and a light tap, and VoiceOver announces the line. A right second attempt scores
`.secondAttemptMatch`, 5 points, and is counted apart from `correctCount` (`secondAttemptCount`);
the answer's `AnsweredQuestion.firstAttempt` keeps the slip for the results, which show "Correct: 8 / 10 · Second Try: 1" and a
"First Try:" line on the row. A wrong second attempt, a second slip included, goes to the
correction. A second attempt the same as the first (a double tap on Check, or Return pressed
again), spacing and case aside, is no attempt: `process(proposedAnswer:)` returns nil, changing
nothing, and the view announces the line again. Name the Form's `processRecognition(_:)` does the
same for the same infinitive, tense, and person. One more try is all a question gets, whatever earns it. In the practice record a slip's
right repair moves the item as a right answer does but leaves a miss standing, and a diagnosis's
right repair counts as wrong (see **The ladder**).

**Naming the error.** Before the slip check, `Quiz.process(proposedAnswer:)` asks
`QuizQuestion.diagnosis(of:)` (`AnswerDiagnosis.swift`) what was wrong with a wrong first attempt.
A diagnosis earns the same one more try: `Quiz.firstAttemptDiagnosis` holds it beside
`firstAttempt`, and `Quiz.secondAttemptPrompt` is its line plus "Try once more." in place of
"Almost! Try once more.", in the same yellow line, sound, and announcement. The held correction
shows the diagnosis of the final answer (`QuizCorrection.diagnosis`) under the two answers with a
lightbulb, without "Try once more.", and VoiceOver reads it after the differing letters; a repair
wrong in a way nothing names gets no line. Every check is an exact construction compared with the
answer, never a resemblance, because a wrong diagnosis is worse than none. They run from the most
specific to the least and stop at the first that fits: a negative command written as the affirmative
or the indicative (no habla, no hablas); a spelling feature of the verb's model left out
(`StemFinalConsonant`: buscé, escogo; `IYHiatus`'s y: leió; `AbsorbIAfterPalatal`: bullió;
`AccentStem`: envio); a `StemVowel` left out (penso, sentió) or, in a cell whose right form has no
stem change, made anyway (piensamos, sintí); an ending made by analogy, each the right form with
one change: the i of a regular -ieron put back after a strong pretérito's j (dijieron,
trajiera; only where the infinitive has no j, so tejieron stays right), the s of the other
second-person forms on the tú or vos pretérito (hablastes), and an i between vowels where the verb
writes y (oies, huio; only where the infinitive has no y); the regular form, feature-less or with
only the spelling and stem-vowel features, said only where the verb is irregular in more than
spelling and stem vowel, so leer's leiste is not "the regular form" (tení, sabo, he hacido, whose
irregularity the line places in the participio, and dice, tiene, and viene for the tú command, as
hace for haz), and never of an answer right but for its accents (esta for está is a slip); and
another cell of the verb, exact, through `ConjugationMatch`, a reflexive-only verb's only with its
pronoun (atreve is not "the presente (él)"), and for an answer right but for its accents only in a
tense the session asks: the other imperfect subjunctive of the same person
("That is the -ra form. The -se form was asked."), then another person of the asked tense (tú's
vos form included, which the quiz does not accept), then another tense, whose persons are named
only when the asked one is not among them. The rules come before the cell match, since dice for
decir's di is both a regular construction but for its stem vowel and the presente (él), and the
first names the textbook error that the tú command is the él presente. The constructions use
`Conjugator.model(for:)` with a feature removed or replaced and
`TenseBridge.conjugate(infinitive:tense:personNumber:model:)`, which conjugates any displayed cell,
compounds included, against a given model. The engine writes such a construction as the 2010
*Ortografía* would (leió as leio), so the answer is compared in its current spelling too.

**The held correction.** A right answer advances at once. A wrong one holds the question:
`Quiz.process(proposedAnswer:)` stops the clock and sets `Quiz.correction` (a `QuizCorrection`, an
`AnswerDifference`), and
`continueAfterCorrection()` clears it, advances or finishes, and restarts the clock. A wrong last
answer therefore shows its correction before the results. `QuizCorrectionView` sits under the
answer field: Your Answer and Correct Answer, a link to the verb's page (scrolled to the asked cell
and marked) and to its model's page ("Verbs Like tener"), and Continue. The field keeps the
learner's answer and the keyboard, so Return continues; Return resigns a `TextField`, so the view
refocuses the field as the hold begins and again once Back returns from a linked page, clearing the
focus state first because setting it to the value it still holds does nothing. A Magic Tap also
continues. The links push onto the quiz's own stack (it injects `VerbPagePush` and registers
`QuizCorrectionModel` and `verbPageDestinations()`), report `quizCorrection`,
and leave the clock stopped, since it is stopped for the whole hold. The verb link is left out of a
quiz begun from that verb's page, and the model link out of a quiz over that model's verbs.
`isBeneathQuiz` hides Test Me and a model's Quiz button on the pages pushed while a quiz is in
progress, so there is no quiz inside a quiz.

**The marking.** `QuizQuestion.difference(from:)` shows the nearest of `shownSpellings` (the
written answer, irregularity-marked, winning a tie), so freido is corrected to freído, and drops a
leading subject pronoun as grading does. The answer it is given is the one the view composed
(`QuizQuestion.answer(filling:)`), the frame's own words included, so arepiento typed after
`yo me` is compared as me arepiento and corrected to me arrepiento.
`AnswerDifference.between(given:expected:)` aligns the two with `SpellingComparison.editDistance`'s costs
(a swap of neighbors costs one) and marks what the cheapest alignment leaves unmatched. An accent
is a letter of its own, so hablo against habló marks the o. Red letters already mean irregular, so
a difference is a tinted background instead: struck through in red in the learner's answer, and
underlined in green in the right one, whose red letters stay red. A missing letter has nothing to
mark in the learner's answer, so it shows only in the right one. Case is never a difference.
VoiceOver moves to the correction and reads "Incorrect. Your Answer: hablo. Correct Answer: habló.
Letters that differ: ó." (the letters only when three or fewer), the answers in Spanish. `SpanishLetterKeyRow` inserts at the answer field's cursor through a `TextSelection`
binding. On the iPhone it is a keyboard toolbar; iPadOS's keyboard shows no toolbar items, so on
the iPad it sits under the field. **The field stays clear of the keys** through
`QuizView.letterKeysPadding`: the scroll view's safe area ends at the keyboard but not at the top of
iOS 26's floating toolbar (on a 375-point iPhone it ended 32 points into the keys), so a
`scrollTo` that counted the field as visible left it under them. While the keyboard is shown, the
scroll view gets a bottom `safeAreaPadding` of that overlap plus 16 points, measured from the keys'
frame and the frame of the `ScrollViewReader` around the scroll view (the scroll view's own frame
changes with the padding, and measuring it fed back). Every reveal, the field's, a second attempt's
line, and a correction's Continue, then lands above the keys, and the learner can scroll the last
content above them by hand. The keyboard's arrival reveals what comes next
(`revealWhatComesNext`): Continue under a held correction, since the correction gives the field its
focus back and the keyboard's return used to scroll the field back into sight and Continue under
the keyboard. The question view takes the keyboard again as it appears, since a
quiz started by a link focuses the field before it is on screen and the row then never joins the
keyboard.

**Rounds and Ten More.** A session is rounds of ten. `Quiz.questionCount` counts the rounds'
questions so far, re-asks not included, and `score`, `correctCount`, `secondAttemptCount`,
`reaskCount`, and `reaskCorrectCount` are computed from `questions` and `results` rather than kept
alongside them. A round ends when the last question in `questions`, re-asks included, is answered.
The results then offer Ten More while `Quiz.canContinue` (a finished round, not a quit, of a scope
that `continues`, and over chosen verbs one with a question still unasked): `continueSession()`
appends a fresh draw of ten at the session's level, so every round has a first round's mix, and
the score, the clock, and the questions so far carry on. A round over a scope with fewer than ten
distinct questions is shorter, so `questionCount` can be below ten there.
`roundCount` counts the rounds. Only the first round of a ranked session posts, and only its own
questions' points (`firstRoundScore`, re-asks not counted), so every ranked score has the same
ceiling, 100. The results' counts ("Correct: 8 / 10 · Second Try: 1 · Asked Again: 1 / 2") and
pills wrap through `FlowLayout`. Ten More has no limit.

**Re-asks.** A wrong answer (`.noMatch`, after any second attempt) inserts the question again,
`QuizQuestion.reasked()`, `Quiz.reaskGap` (3) questions on, or at the round's end if that comes
first, so a question missed near the end returns before the results. A re-ask is asked once,
whatever its answer, and a right answer to it earns 5 on either attempt (`Quiz.points(at:)`); a slip
still earns its second attempt. The correction says "This question will come up again." when it
will, and VoiceOver reads the line with the correction. A re-ask's card shows an "Asked Again" pill,
which VoiceOver announces as the question comes, and its results row says so too. A test or a
fixture that walks a quiz by index must expect `questions` to grow.

**The quiz clock.** `Settings.quizClock` (`QuizClock`, key `quizClock`, default `hide`) decides
whether the question view, the results, and the Live Activity show the time. The clock counts
either way, and stops while a correction holds the question.

**A quiz left in progress.** `QuizAbandonment` keeps an entry in the defaults (key
`quizzesInProgress`) for each quiz under way, written as a round begins and at each question and
removed when it is quit or reaches its results, keyed by `Quiz.abandonmentID`, since a sheet's quiz
can run beside the tab's. `ConjugarApp.init` sends `abandonQuiz` for each entry the last run left
and clears them, before any view can start a quiz of its own. The defaults are `Current.getterSetter`'s unless the quiz was
built with an `abandonment:` store, which a test's quiz is (`Quiz.test`), so that a test that never
quits leaves nothing in the shared one.

**Test Me** is the clipboard (`pencil.and.list.clipboard`) first in a verb page's navigation bar,
before the star and Share, read by VoiceOver as "Test Me on This Verb". It opens `QuizSheet`
(`Views/QuizSheet.swift`), which owns a `Quiz` of its own, so a quiz in progress in the tab carries
on. The sheet is one of the quiz's two hosts, the tab's `QuizTab` the other; each shows `QuizView`,
the questions, only while its quiz is in progress. The sheet starts the quiz as it appears
(something must be on screen for `onAppear` to fire, hence a `Color.clear` before the start), shows
the results in place of the question with a Done button, closes on Quit, and cannot be swiped away
mid-quiz. A link waits until the sheet closes (see [Deeplinks](#deeplinks)), and should the sheet
go away mid-quiz all the same, `QuizSheet`'s `onDisappear` quits its quiz through
`Quiz.quit(reportingTo:)`, which sends `quitQuiz`, clears the `QuizAbandonment` entry, and stops
the clock. So every quiz the sheet starts ends with `quitQuiz` or `completeQuiz`, unless the app is
left during it, which the next launch reports as `abandonQuiz`. It skips
`viewQuizView`, the Game Center prompt, and the router's quiz links.

**What the tab does with a quiz link.** `QuizLinkAction.action(for:isQuizInProgress:isShowingResults:isChallengeTaken:now:)`
decides it for `quiz/start`, `quiz/daily`, and `quiz/challenge` alike: a quiz under way is returned
to and the request dropped; a challenge already taken shows the hub with a note giving that
challenge's result (`showChallengeResult`); a challenge of a day that has begun nowhere on Earth
starts nothing and says so (`challengeNotYet`); otherwise the quiz starts, popping the results first when
they are up, since they are pushed with `navigationDestination(isPresented:)`, apart from the tab's
path, and would stay over the new quiz. A challenge whose link came from another content version
starts only after a note says so (`notesAnotherVersion`). `QuizTab` shows the three notes as one
alert over `ChallengeNote`.

**The model keeps its own order.** `Quiz.process(proposedAnswer:)` takes an answer only while
`acceptsTypedAnswer`: the quiz under way, nothing held, and the question neither a choice nor Name
the Form. `processRecognition(_:)` refuses one while held or not under way. Either returns nil and
changes nothing then. `continueAfterCorrection()` says whether anything was held, and the view
reaches the results only when it was. A quit is `QuizState.quit`, apart from `finished`, so the
results and Ten More (`canContinue`) never mistake one for the other. `Quiz` stops its timer in
its `deinit`, so a quiz dropped without a quit leaves no clock ticking.

The Live Activity's attributes carry the level's raw value (`QuizActivityAttributes.level`), which
the widget does not show. Each round starts one, and its content state carries the session's
question reached and its questions so far, re-asks counted in neither, so a round reads "of 10"
however many answers were wrong, and the time only while the quiz clock shows it (`elapsedTime` is
optional). A finished round's activity shows "Quiz Finished" with a check (`isFinished`) and stays
for the system's usual while; a quit one is dismissed at once (`LiveActivities.end(_:immediately:)`).
Its link, on the Lock Screen and the Dynamic Island alike, is `conjugar://quiz/tab`, which opens the
Quiz tab and starts nothing. **A quiz shorter than a round** starts no
Live Activity, and does not count toward `ChangeLevelTip`, which only a first round's results
donate to. Nor does a collection's quiz start one, though it is a round, because it
runs in the sheet beside a quiz the tab may hold, and the Live Activity is one for the app
(`QuizScope.startsLiveActivity`, which reads `Kind.runsInSheet`; `Quiz.hasLiveActivity` keeps a sheet's quiz from ending the tab's).
Quiz.swift reaches the activity through `Current.liveActivities`: `LiveActivitiesReal` on device
and in the simulator World, and `LiveActivitiesSpy` under tests, which `QuizLiveActivityTests`
checks these rules against.
A collection's completed quiz does count toward the tip.

**The Quiz tab's start screen, the practice hub**, says what a session is before Start: a yellow
symbol for the scope (`books.vertical.fill`, or a star for My Verbs; 64 points on an iPhone, 180 on
an iPad), the scope's name ("4,811 verbs" or My Verbs) and a line on what the quiz asks, the
All Verbs / My Verbs / Custom picker, three tiles (10 Questions; 2–3 Minutes, a fixed estimate,
since showing the learner's own times would undo the hidden clock; and the level with its gauge),
for My Verbs the verbs as centered chips, up to twelve and "+N more" (`FlowLayout.centersRows`),
then Start, under which All Verbs shows the best at the level (see Personal Bests and
Achievements). The Custom segment shows its card in place of the tiles (below). Every segment then
has From Your Practice (the Daily Session, the Daily Challenge, Review, My Mistakes, Mastery, and,
once a round has finished, Last Quiz) and Exercises (Verb Essentials, Verb Models, Name the Form,
Complete the Sentence, and the Speed Round), each a `QuizPracticeRow`, and last, while signed in to
Game Center, small View Leaderboard and View Achievements buttons in a centered `FlowLayout`. The
hub is `QuizHubView` (`Views/QuizHubView.swift`), and its rows come from `QuizHubModel`
(`Models/QuizHubModel.swift`), which computes each row's line and what a tap does from the practice
store, the settings, and one date: Review and My Mistakes do nothing at 0, the Speed Round is locked
below five mastered items, and a taken challenge offers Share. `QuizTab` moves that date on as the
hub appears, as the app returns, and at midnight (`NSCalendarDayChanged`), and the challenge's row
reads today's challenge again at the tap. The
level tile is a menu of the four levels with a
chevron, setting the same `Settings.quizLevel` as Settings, where each level is a tile with a gauge
(`gauge.with.dots.needle.0percent` to `100percent`) whose needle rises with the level, since a
four-segment picker would truncate the names on an iPhone. A level's name is one word and cannot
wrap, so both places choose their columns by what fits, through `ViewThatFits` over
`EqualWidthRow` (`Utils/EqualWidthRow.swift`), a row of equal-width children whose ideal width is
the widest child's times their number. An `HStack` of `maxWidth: .infinity` tiles always claims to
fit, which is how "Elementary" and "Intermediate" came to truncate at a large text size on a
375-point iPhone (2026-11-27). The Quiz tab's tiles are a row of three, else Questions and Minutes
over a full-width level tile, else one tile per row. The level's name does not shrink: the tile is
a `Menu`'s label, which ignores `minimumScaleFactor`, so the old 0.7 never helped, and on the
iPhone 17 at the default size Intermediate now takes the full-width row. Settings' levels are a row of
four, else two rows of two, else one per row with the gauge beside the name, all four names at one
size. The region is no longer on the hub; it is in Settings. **Last Quiz** (`LastQuizResult`, `Models/LastQuizResult.swift`) is the last round's
results that appeared: written by `Quiz.finish()` for every scope, a verb page's three and a
collection's sheet included, so after Ten More it is the session so far; a quit writes nothing. It
keeps a kind and a subject (a verb, or a collection's key) rather than a title, so it reads in the
current language: "All Verbs · Elementary · today", then "Correct: 7 / 10 · Second Try: 1 · Score:
75". Review and My Mistakes keep no level. `PracticeStore` keeps it in the App Group under
`lastQuizResult`, sent nowhere; the row is absent until a round has finished, and Reset Practice
forgets it. `ChangeLevelTip` ("Choose Your Level") points at the hub's level tile once a first
round's results have appeared, attached only while the hub is on screen and nothing covers it
(`QuizHubView.isOnScreen`, `QuizTab.isHubCovered`), since a popover tip on a view that outlives the screen
would float over the results or another tab when the quiz finishing met its rule. A level chosen in
either place retires it. **The Game Center opt-in** (`GameCenterPrompt`) waits for the hub too: a
quiz under way, its results, a link's note, or a quiz link not yet handled makes it
`waitForHub`, and the tab asks again once the hub is uncovered, so neither the alert nor GameKit's
sign-in covers a first quiz that a link or the reminder started. Start is disabled while My Verbs is empty. The choice is not
stored. On iPad the symbol, type, and tiles are larger and Start is scaled up.

**Custom quiz.** The picker's third segment, Custom (Personalizado), shows `slider.horizontal.3`,
"Custom Quiz", a card summarizing the choice (Tenses, Verbs), and Choose or Change, which pushes
`CustomQuizEditor` (`Views/CustomQuizView.swift`) onto the tab's stack. Its Tenses section is "Set
by Your Level" and one row per tense in the order the levels add them, each saying the level that
adds it ("From Intermediate"); its Verbs section is "Set by Your Level", the three bands, All
Verbs, My Verbs (only while it has verbs or is the stored choice), the four pattern lists, and
Models, a further push of the Models tab's rows. Empty, the segment says what to choose and Start
is disabled, as it is when the choice names an empty My Verbs, and when it asks nothing
(`Quiz.hasQuestion(in:)`), such as the presente de subjuntivo over abolir's model, whose four
verbs have no form there; the segment then says "The quiz has nothing to ask of these verbs in
these tenses." The choice is `CustomQuiz`
(`Models/CustomQuiz.swift`, `nonisolated`): a set of tenses and an optional `QuizVerbSet` (`all`, a
`band`, a `collection`, or `myVerbs`). The tab still opens on All Verbs, so Custom is one tap from
Start and never the default.

- **A part left unchosen is the level's.** Tenses alone ask the level's band; a verb set alone asks
  the level's tenses.
- **A chosen tense is asked as Advanced asks it**, of every person, at any level, and any tense may
  be chosen, above the level or not.
- **A band or All Verbs is mixed** as the default quiz is (`QuizDraw`); a collection or My Verbs is
  a list, drawn as a scoped round is. The top 100 is offered only as its band. A pattern list asks
  the chosen or the level's tenses, not its pattern's, so -go verbs may be asked their pretérito.
- **Kept between launches** in `Settings.customQuiz` (key `customQuiz`), not shown in Settings, as
  `tenses=presente_de_indicativo,preterito&verbs=goVerbs`, a form a link's query can carry. A tense's
  key is its Info article's stable key (`ConjugationTable.articleKey`), or `gerundio`; a verb set's
  is `all`, `top100`, `top300`, `top1000`, `myVerbs`, or a collection's key. An unknown key is
  dropped alone. `CustomQuizTests` pins the form.
- **Never ranked**, with Ten More, a Live Activity (it runs on the tab, so a collection choice starts
  one too), and the tip donation, like any round.

### Practice sets

A custom quiz can be shared as a link or a QR code, so that a teacher can hand a class one practice
set without accounts or a server. While Start is enabled, the Custom segment shows Share beside
Change, a menu of Share Link (the system share sheet with a summary, the set's `conjugar://` link,
and the App Store link; there is no web domain, so no universal link) and Show QR Code
(`PracticeSetQRView`, full screen). Both are in `Views/PracticeSetView.swift`; the set is
`PracticeSet` (`Models/PracticeSet.swift`) and the code `QRCode` (`Utils/QRCode.swift`, Core
Image, made on the device).

- **The link** is `conjugar://quiz/set?` followed by the custom quiz's stored form, then `level`
  and `source`. `PracticeSetTests` pins its form, since shared links outlive the version that made
  them.
- **A shared My Verbs carries its starred verbs alone**, as `QuizVerbSet.list`, since the
  opener's My Verbs are their own, and a teacher who starred this week's verbs does not mean to
  hand the class the verbs they opened lately, which My Verbs also lists. The share menu's header
  says how many go ("Shares your 12 starred verbs"), and the set's summary names them "Starred
  Verbs". It travels as `infinitives=tener,a%C3%B1adir` in place of `verbs`, so that an infinitive
  is never read as a set's key. A link carries at most `PracticeSet.maximumListCount` (100), the
  most recently starred first, and a QR code the first `maximumQRCodeListCount` (30)
  (`PracticeSet.forQRCode`, which `deeplink(source: .qrCode)` applies itself). Thirty frequent verbs in
  one tense make a code about 63 modules a side, and the densest thirty, with every tense, about
  123. No starred verb
  leaves the verbs to the level. The editor lists a kept list only while it is the choice, since nothing there builds
  one. A link naming `verbs=myVerbs` drops that part.
- **The level travels only while a part is left to it**, so that every student is asked the same
  tenses and verbs whatever their own level. `QuizScope.level` asks at it without touching the
  learner's setting.
- **The length does not travel.** Every set is a round of ten, then Ten More.
- **Opening a set** shows `PracticeSetView` in a sheet over whatever tab is open, page-sized on
  iPad. It never starts a quiz unasked. A set that asks nothing disables Start and says so, with
  the Custom segment's line, which a sheet whose start fails shows too. Start runs the quiz in a `QuizSheet` over it, never ranked
  and with no Live Activity (the `practiceSet` kind, which `QuizScope.Kind.runsInSheet` names). Keep as My Custom Quiz replaces the
  learner's custom quiz, only when tapped; a kept set asks the learner's own level for any part left
  to the level. A list's verbs show as chips, as My Verbs' do.
- **A link that names nothing** this version knows shows "Practice Set Not Found" with a line that
  the link may be cut short or need a newer app. Unknown keys, unknown infinitives, and an unknown
  level are dropped and the rest kept. A list longer than 100, which no sharer's link holds, keeps
  its first 100. A set's `source` is `qrCode` when its link says so and `sharedLink` otherwise
  (`PracticeSetRequest.source(of:)`), so that a link edited to say `source=tab` cannot report the
  Quiz tab.
- **The QR view** draws dark modules on white in both appearances, since some scanners misread a
  light-on-dark code, keeps the screen awake, and shows the set's tenses and verbs beneath the
  code. Its link says `source=qrCode`; the shared text's says `sharedLink`. A list longer than the
  code carries is named as the code carries it, with a line that the code holds the first 30 and
  that the link sends them all. When no code can be made, the view says so and to share the link.

**Signals.** `startQuiz`, `quitQuiz`, `completeQuiz`, and `abandonQuiz` carry `level` (a
`QuizLevel` raw value, in place of the old `difficulty`) and `source`: `tab`, `myVerbs`, `list`,
`verbPage`, `custom`, a practice set's `sharedLink` or `qrCode`, or a `quiz` link's own (`deeplink` by default), so that three-question completions do
not raise a round's completion rate. There is no `tapTestVerb`: the sheet starts its quiz as it
opens, so `startQuiz` with `verbPage` counts the same taps. Ten More sends no signal of its own.

| Signal | Further parameters | Sent |
|---|---|---|
| `startQuiz` | `collection` for a collection's quiz, a custom quiz or a practice set over one, or a model's practice: a fixed list's key, or `model` for any model; `customChoice` (`tenses`, `verbs`, or `both`) for a custom quiz or a practice set, which says what kind of choice and never which | As a session starts |
| `tapSharePracticeSet` | `method` (`link` or `qrCode`) and `customChoice`, never which tenses or verbs | On Share Link or Show QR Code |
| `viewPracticeSet` | `outcome` (`opened`, or `invalid` for a link that names nothing) and `source` (`sharedLink` or `qrCode`) | Once for each practice-set sheet a link opens |
| `tapKeepPracticeSet` | None | On Keep as My Custom Quiz |
| `completeQuiz` | `duration` except for a record session; `questionCount` (10, 20, …, or 20, 40, … for Verb Essentials; below ten, or between the tens, for chosen verbs whose distinct questions run out, which says how small the scope is) except for a record session, a model's mixed practice, or the Speed Round; `streak` for a daily session | At each round's results, but for a record session only at its first |
| `quitQuiz` | `duration` except for a record session; `questionNumber` except for a record session, a model's mixed practice, or the Speed Round | On Quit |
| `abandonQuiz` | `questionNumber` except for a record session, a model's mixed practice, or the Speed Round | At the next launch, for each quiz the app was left during |

**`Quiz` builds the three signals' parameters** (`startParameters`, `completionParameters`,
`quitParameters`) and sends them (`reportStart(to:)`, `reportCompletion(to:)`,
`quit(reportingTo:)`), so that `QuizSignalsTests` can test what they carry without the view. What a
kind sends is decided by `QuizScope` switches over the kind with no default, so a new kind must
choose: `sendsQuestionCounts`, `sendsDuration`, and `reportsEveryRound`.

`duration` is wall-clock from the session's start, background included, in the bands of
`AnalyticsBand.quizDuration`: 0-3s, 3-15s, 15-40s, 40s-2m, and 2m+. It replaced the exact
`elapsedTime`. `questionNumber` is `Quiz.questionReached`, which counts no re-ask, since a re-ask
follows only a wrong answer and a count that included them would say how many answers were wrong.
**No quiz signal sends a score**, since a score is how well the learner did, and a score sent on a
quit would count the right answers before it. The score still goes to Game Center (below). **A record
session (Review or Practice My Mistakes) sends no counts** (`QuizScope.sendsQuestionCounts`): a
round shorter than ten is exactly as long as the learner's due or missed items, so its length would
count wrong answers. **Nor does it send `duration`** (`QuizScope.sendsDuration`), since it runs as
long as those items are many, **and it sends `completeQuiz` once**, at its first round
(`QuizScope.reportsEveryRound`): Ten More is offered only while the record holds items the first
round did not ask, so a second `completeQuiz` would say that more than ten were due or missed.
`QuizAbandonment.Entry.questionNumber` is optional for that reason.

**Game Center.** Each level has a leaderboard, `QuizLevel.leaderboardID` (`Utils/GameCenter.swift`):
`conjugar.level.beginner`, `.elementary`, `.intermediate`, and `.advanced`. App Store Connect never
lets an ID change, so `QuizLeaderboardTests` pins each literally. A ranked session posts
`firstRoundScore`, the first ten questions' points with second attempts' 5s and without re-asks, to
the board of the level it began at (`Quiz.lastLevel`), so every ranked score's ceiling is 100.
Nothing breaks ties at 100. `GameCenter.submitScore(_:level:)` returns at once (`GameCenterReal`
starts its own task), so a test sees the call through `GameCenterSpy`. The quiz's end shows no
leaderboard, and its results offer none: the leaderboard is beside the point of practice. While the
learner is signed in, the Quiz tab's hub ends with a small View Leaderboard button, which opens the
board of the learner's level (`showLeaderboard(level:)`), and Settings' Game Center card offers View
Leaderboards in place of Enable, which opens Game Center's list of the boards
(`showLeaderboards()`). Both send `tapViewLeaderboard`, the hub's with `level` and `source` `tab`. The live board the
shipped app posts to, `biz.joshadams.Conjugar.leaderboard`, is retired on release day.
`Conjugar/GameCenterResources.gamekit` is Xcode's local copy of the configuration. The App Store
Connect side, and how to test before release, are in [`game_center_setup.md`](game_center_setup.md).

### Review and Practice My Mistakes

**Where.** A From Your Practice (De tu práctica) section below the start screen's tiles, on every
segment, with one row each for Review (Repaso) and Practice My Mistakes (Practicar mis errores).
A row with questions shows their count and a play symbol, and a tap starts the session at once on
the tab. An empty row is not a button; it says why it is empty. Review gives the days to the next
due item it could ask (`Quiz.daysUntilNextReview()`, judged as the row's count is: "Nothing is due
today. The next review is tomorrow."), so a vosotros pattern missed in Spain promises nothing to a
learner now in Latin America; with nothing it could ask scheduled, it says
that quiz answers and irregular verbs looked up come due a day or more later. My Mistakes says that
a missed question waits there until answered right at the first attempt, its re-ask aside. The count is `Quiz.askableCount(for:)`, the
session's items the settings let it ask. On an iPhone 17 the Review row sits above the fold.

**What each asks** (`QuizRecordSession`, `Models/QuizRecordSession.swift`, and
`QuizDraw.sessionQuestions`). Review: the record's due items, the most overdue first. My Mistakes:
the items that stand missed, the most recently answered first (`PracticeRecord.missedItems()`).
Each asks the cell missed where the settings allow it, and a pattern the verb missed. Otherwise a key
conjugation asks a cell drawn from the irregular cells built on it that show it
(`PracticeItem.irregularCells`, `PracticeItem.mayRaise`), so pidió or pidieron for pedir's yo
pretérito, and a pattern asks its cell of a regular verb of its ending from the level's band. **Neither is held to the level's tenses or band**, so Review asks what
the default quiz's due items left out (a yo pretérito looked up at Beginner, a participio, a rare
verb looked up). The tú or vos setting and the region still apply (`QuizDraw.canAsk`), so a vosotros
pattern missed in Spain waits while the region is Latin America. A verb's key conjugations sit
together in the verb page's order, at the place of the first drawn; nothing is shuffled
(`QuizScope.shufflesQuestions`).

**Rounds.** Up to ten items, then Ten More while an askable item remains that the session has not
asked (`Quiz.canContinue` reads the record). Fewer than ten make a shorter round. Each round skips
the items the session has already asked, which Review hardly needs (an answered item is no longer
due) but My Mistakes does, since a mistake missed again would come straight back. Re-asks, second
attempts, and recording work as in any quiz. A record session is never ranked, mixes in no due
items, does not donate to `ChangeLevelTip`, and starts the Live Activity, since it runs on the tab.
While it runs, its name heads the content above the progress bar, and the bar, inline while any
quiz runs, reads Quiz (Test). Beside Quit (Abandonar) an inline bar has no room for "Complete the
Sentence" at large text sizes.

### Verb Essentials

**What it asks** (`Models/VerbEssentials.swift`, `QuizScope.verbEssentials(_:)`). Given an
irregular verb, the learner types its key conjugations (`KeyConjugation`): "tener: tengo · tuve ·
tendré · tenido". A round is five verbs, twenty blanks. **A key whose own cell is regular for the
verb asks the irregular cell of its tense in its place** (`VerbEssentials.blanks(for:allows:)`),
the third person singular first, in a person the settings allow: pedí, dormí, construí, and oí are
regular, so the pretérito's blank asks él pidió, durmió, construyó, and oyó, where the stem
changes and what the subjunctives are built on. Asked as yo, it would record the -ir pretérito's
pattern and never the verb. Only the key's own tense is searched, so buscar's busco is asked as
busco and not traded for busque. The row names the person (él), and the four-form line shown and
shared elsewhere stays yo's. The verbs are the irregular verbs of the level's band
(`VerbMapEntry.isIrregular`) with at least one blank that asks an irregular cell
(`VerbEssentials.hasIrregularKeyConjugation`), which leaves out only a few defective verbs
(abolir): 57 at Beginner, 150 at Elementary, 389 at Intermediate, and 1,613 at Advanced (measured
2026-11-23, before the 13 verbs whose only change is an ending's i lost after ll or ñ, as in bulló
and tañó, joined them). They are drawn at
random, with at most one prefixed compound (detener, componer) a round while base verbs remain
(`VerbEssentials.compoundLimit`). The level's tenses do not apply. A key conjugation the engine
does not give (abolir's yo presente) is not asked. Five More Verbs draws verbs the session has not
asked first. `QuizScope.verbEssentials(_:)` also takes a list of verbs, drawn without the compound
limit.

**One blank, one question.** A verb is four ordinary `QuizQuestion`s sharing a `step`, so every
mechanism applies per blank unchanged: a slip or a diagnosed error earns one more attempt at half
points, a wrong answer holds its correction under its row, and each answer records its own
practice item (`PracticeItem.exercised`): tengo, tuve, and tendré their key conjugations, and
tenido, which is regular, the -er participio's pattern; pidió pedir's yo pretérito. `Quiz.essentialsRows` gives the current
verb's rows, each with the cell it asks: answered (the engine's form, with its red letters, and
how it went), current, given (as asked, so pidió), or pending. `QuizView` draws the rows before the answer field and the rows after it as separate
children around it, so that the field keeps its identity, and the keyboard its focus, as it moves
down a row. Each row is labeled with its tense, and the right-answer check under the field is not
shown, since the rows show it.

**Re-asks** (`Quiz.reaskPlacement(of:in:)`). A missed blank returns after the next verb, as a step
of its own whose other rows are given in grey, so that a re-ask never lands among another verb's
blanks. A second miss in the same verb joins the first's re-ask step. A missed blank of the last
verb returns at the end.

**The rest.** Never ranked; no due items mixed in; not shuffled (`shufflesQuestions`, which would
scatter a verb's blanks); no `ChangeLevelTip` donation. It runs on the tab and starts the Live
Activity. The bar reads Verb Essentials (Lo esencial del verbo) while it runs, the results offer
Five More Verbs (Cinco verbos más), and the last result keeps the kind `verbEssentials` with its
level. `completeQuiz` keeps `questionCount`, since a round's length depends on no answer.
VoiceOver reads the field as "pretérito, yo, blank" (`AnswerFrameView.spokenPrefix`) and each other
row as one element ("presente de indicativo, yo salgo, right"; "participio, not yet asked"). The
DEBUG fixture `CONJUGAR_QUIZ_FIXTURE essentials` stands in for Verb Essentials only: salir, poder,
escribir, detener, and arrepentir.

### Verb Models

**One model, then mixed** (`Models/ModelPractice.swift`). Verb Essentials over one verb model's
verbs alone, then mixed with the models the learner knows, after Pan et al. (2019) on
blocked-then-mixed practice; for verb models as such there is no study. A model
(`ModelPracticeGroup`) is its ten most frequent verbs whose default sense follows it
(`ModelInfo.row(for:)`) and that Verb Essentials can ask something irregular of. Every model of
the Models tab offers it but the three regular ones and abolir's: 98 models, 68 practiced alone
and 30 single-verb models (ser, ir, dar, dormir, empeller), which have no practice of their own,
since one verb is not a pattern, and join mixes once known. Spelling changes (toqué, cojo), accent
shifts (envío), and irregular participles (escrito) count, since they show in the key
conjugations, and so does an ending's i lost after ll or ñ (bulló, tañó, gruñó), asked in the
pretérito's third person.

**Known** (`isKnown(in:)`), computed from the practice record and never stored: at least half of
the model's items of each key conjugation past the first box. A model's items
(`ModelPracticeGroup.items`, stored once) are the key conjugations its verbs' blanks record
(`PracticeItem.exercised`): pidió records pedir's yo pretérito, and a regular key conjugation with
nothing irregular in its tense (pensé) moves a pattern that no model owns. So pensar's ten verbs
have ten items, pedir's twenty, and tener's thirty, and one perfect round of five makes a model of
ten known. Counted key by key, pedir's and dormir's models are not known by their presente alone,
without the pretérito that sets them apart from pensar's. A wrong answer
can make it unknown again. Since the ladder moves an item up only when it is due, a verb first
opened today and answered right today stays in the first box.

**The draws** (`ModelPractice.verbs(for:record:…)`). Alone: five of the model's verbs, the
session's unasked ones first, so Another Round asks the rest and a model of two makes a round of
two. Mixed: three of the model's verbs (`mixGroupVerbCount`) and two of the other known models',
taken one model at a time so that a known model of ten does not crowd out one of one; whichever
side is short leaves the rest to the other; shuffled. Mixed opens once another model is known,
whether or not this one is.

**Where it starts.** `ModelPracticeCard` on each model's page below the collection bar, and the
Quiz hub's Verb Models row (Modelos de verbos) in Exercises, which pushes `ModelPracticeListView`:
the 68 models, the most used first (tener, hacer, pagar), each with its exemplar's key
conjugations in red and a seal once known, expanding to the same card. The card hides beneath a
quiz in progress. A session runs in a `QuizSheet` over `QuizScope.modelPractice(_:)`, titled
"Verbs Like pensar" or "Mixed: pensar" (Mezcla: pensar). Never ranked, no due items, no level tip,
no Live Activity; the results offer Another Round (Otra ronda) and no level pill; the last result
keeps the kind `modelAlone` or `modelMixed` with the class number and no level. `startQuiz` sends
`collection` `model`, never the model's key, and **a mixed session sends no counts**
(`QuizScope.sendsQuestionCounts`), since which models are known comes from the learner's answers.

### Name the Form

**What it asks** (`Models/Recognition.swift`, `QuizScope.recognition()`). The quiz shows a form,
such as fuera, and the learner types its infinitive and chooses its tense and person, the
direction reading needs. A round is the default quiz's draw (ten cells of the level's tenses and
band, the persons rotated, no due items), each cell's form the prompt as the engine writes it, a
reflexive-only verb's pronoun included (me arrepiento). The prompt is all one color while the
learner answers, since the red letters would say that the form is irregular and where, which a
reader never sees; they appear once the answer is checked, in the correction and the results. A form already
shown in the session is drawn again, so that no prompt repeats while others remain. The verb and
its gloss are not shown.

**Every reading is right** (`RecognitionQuestion.cells`). A question holds every cell of every
verb that writes its prompt, among the cells the learner can choose (the level's tenses, and the
persons a quiz asks there in the learner's tú or vos and region): fuera is ser's and ir's
Imperfecto de Subjuntivo 1 for yo and él, hablamos the presente and the pretérito, hable the
presente de subjuntivo of yo and él and usted's command, sé saber's yo and ser's command, ve ver's
él and ir's and ver's command. No prompt is avoided, since deciding which cells a text can be is
the skill. The conjugation map names the verbs to try, by each word of the prompt (hablado for "ha
hablado", hagas for "no hagas"), and `ConjugationMatch` confirms each cell exactly, since habló
and hablo are different questions. The Quiz tab touches `ConjugationMap.bundled` from a background
task as it appears, since the map takes a moment to load.

**The grade** (`RecognitionQuestion.grade(_:)`). Judged against the typed verb's cells when the
infinitive is right, else against every cell, and a part is called wrong only when changing it can
make the answer right, so a repair line never sends the learner to change what was right: ir ·
Presente (él) for ve is "Check the tense and the person.", since ver's presente does not rescue
ir. The gerundio has no person to judge. The infinitive is graded as the quiz grades an answer:
case and spaces aside, a reflexive-only verb with or without its se, accents counted (reir is not
reír). An answer with any part right gets one more try at half points (`Quiz.processRecognition`, the
phase's `.awaitingSecondAttempt` with a `.recognition` reason), its line naming what to check ("Check the tense." / "Revisa el
tiempo.", six lines in all) before "Try once more."; an answer with no part right goes to the
correction at once. **Answers are not recorded in the practice record**, since recognizing a form
is no evidence of producing it.

**The screen** (`Views/RecognitionChoicesView.swift`). The card shows "Name this form" and the
prompt. Above the field, so that they stay in sight above the keyboard, the tense chips sit under
their moods' headings (Indicativo, Subjuntivo, Imperativo, then the gerundio alone), each chip a
short name (presente, imperfecto 1, positivo) that VoiceOver reads whole ("presente de
subjuntivo"); then, once a tense is chosen, its persons ("él, ella, usted", or "usted" in a
command). A person the newly chosen tense lacks is cleared. Then the Infinitive field and a Check
button, enabled once the answer is whole; Return checks too, and with a part missing announces
what to do. A second attempt's line is scrolled into sight. The correction shows the answer with
its wrong parts red and struck through, then every right answer, one line per verb, as search's
rows name cells ("hablar · Presente de Subjuntivo (yo, él) · Imperativo Positivo (usted)"), and
links to each verb's page with its cells marked. The results row shows the prompt, the answer, and
the right ones.

**Scope flags.** Never ranked, no due items, continues (Ten More), starts the Live Activity, and
donates the level tip as a default round does. The last result's kind is `recognition`, with its
level. `startQuiz`, `quitQuiz`, and `completeQuiz` carry `source` `recognition`, with counts. The
DEBUG fixture `CONJUGAR_QUIZ_FIXTURE recognition` stands in for Name the Form only: ten prompts at
Advanced's tenses (fuera, hablamos, hable, habló, fui, sé, ha hecho, no hagas, me arrepiento,
diciendo), each with a wrong answer worth trying in its comment.

### Complete the Sentence

**The content** (`Models/GapSentences.json`, `Models/GapSentence.swift`). Authored sentences with
their verb blanked, so that a form is tied to a meaning: each has an id built from its verb and
tense (`hacer.perfectoDeIndicativo.1`), its verb, a `DisplayTense` case name, a person (absent for
the gerundio), the Spanish with the words of the answer in braces ("Yo todavía no {he hecho} la
tarea."), American English, and `reviewed`. Braces rather than a separate answer field, so that a
reviewer reads the sentence as the learner will. A word of the answer that the quiz's frame
supplies, a negative command's "no" or a reflexive-only verb's pronoun, stands just before the
braces, outside them, and `GapSentence.frame(personNumber:)` splits it out as the frame's
`.word`, so grading puts it in front of what was typed ("¡No {vayas} solo de noche!" grades "no
vayas"). The file is written only by `json.dumps(indent=2, ensure_ascii=False)`, through
`scripts/gap_sentences.py` (`review`, `approve`, `status`), so a round trip reproduces it byte for
byte. Debug builds ask drafts too, with a Draft (Borrador) pill on the card; a release build asks
only reviewed sentences.

**Coverage.** 741 sentences cover the 300 most frequent verbs: four or more for each of the top 25,
three for each of verbs 26 to 100 (one first asked at Beginner, one at Elementary, one at
Intermediate or Advanced), and two for each of verbs 101 to 300 (one at Elementary, one later),
which Beginner's band never reaches. coger has none, since its everyday sense in Spain is vulgar
in much of Latin America. `everyTopThreeHundredVerbHasItsSentences` pins the counts.

**Regions and the second person.** Nothing is written in vosotros, so every sentence reads in both
regions. A second-person singular sentence is written with the tú form in its braces and asked in
tú or vos as the setting chooses; its words name no tú, ti, or contigo (te and tu serve both), and
the frame names the person instead, `(tú)` or `(vos)`, as a command's frame names its addressee.
Every other sentence makes its person plain in its own words. Vocabulary that differs by region
(coche and carro, todo recto) is avoided.

**The machine check** (`GapSentenceTests`). Each sentence's braces, with the frame's supplied
words, equal the engine's written form of its cell; in vos, the engine gives the cell and the
frame's words stand before the braces; no word is vosotros, no second-person sentence names tú,
and no word of any sentence is a finite tú form alone (tienes, puedes), which a vos learner would
not use (commands are left out, since sal and ten are words too); no sentence is written with the
-se form; and some level asks each one. A test feeds it broken sentences to show that it fails.
The tú-form guard cannot tell a noun from a verb, so it also rejects plural nouns that spell a tú
form of a rare verb (ideas, notas, plantas, pruebas, personas); a sentence rewords them (flores,
calificaciones) rather than the guard listing exceptions.

**Grading in a sentence.** As any question's (`QuizQuestion.sentence`), so slips, diagnoses, the
held correction, re-asks, and the practice record work unchanged, with one difference: **either
imperfect subjunctive is right in a sentence** (`DisplayTense.otherImperfectSubjunctive`), since
the sentence, not the tense's name, is the prompt and tuviese is as good as tuviera there.
Sentences are written with the -ra form, and the card names the tense without its number
("imperfecto de subjuntivo"). The bare quiz keeps the two apart.

**The screen.** The card keeps the verb, its gloss, and the tense line. `AnswerFrameView` lays a
sentence frame out word by word in a `FlowLayout` (`AnswerFrame.sentenceTokens`), with a field of
one width whatever the answer, a ¿ or ¡ before the blank and a comma or question mark after it
kept against the field, and the field keyed so that the keyboard keeps its focus from one sentence
to the next. The English sits under the sentence. The correction adds the sentence completed in
the person asked (`QuizQuestion.completedSentence`), which VoiceOver reads last. The field's label
reads the sentence with "blank" in its place.

**The draw** (`QuizDraw.sentences`). The sentences whose verb is in the level's band and whose
tense and person the level asks; ten a round, the session's unasked ones first, one sentence a
verb where possible. A short pool makes a short round, and Ten More starts over once all are
asked. The hub's row says so, and starts nothing, when the level has none. Never ranked, no due
items, continues, starts the Live Activity, and donates the level tip. The last result's kind is
`sentences`, with its level. `startQuiz`, `quitQuiz`, and `completeQuiz` carry `source`
`sentences`, with counts. The DEBUG fixture `CONJUGAR_QUIZ_FIXTURE sentences` stands in for
Complete the Sentence only: ten sentences, one per kind of frame (`Quiz.sentencesFixtureIDs`).

**The example reward** (`ResultsView`). In every quiz's results, each verb's first right row
offers Example Use (Ejemplo de Uso), which reveals the verb's example sentence from
`ExampleUses.json` with its English and source. The quiz itself never pauses after a right
typed answer (a choice question, below, is the one place it does). Opening it sends nothing,
since only right rows offer it.

### Choice Questions: Which Tense Would a Speaker Use?

**What it asks.** The same sentence in two tenses, of which the learner picks the one a speaker
would use: "De niña, Ana jugaba al tenis todos los sábados." over "…jugó…". Choosing is where much
of the difficulty of Spanish tenses lies (the pretérito or the imperfecto, the subjuntivo or the
indicativo, the imperfecto de subjuntivo or the condicional after si), and typing a form never asks
it. **Not a mode:** every default round from Elementary up, Ten More's included, asks exactly one
(`QuizScope.mixesChoiceQuestions`, the ranked scope), in one of the round's ten slots, never the
first, so every ranked round of a level asks the same mix. The choice is part of that mix: it
takes a slot of its verb's role and irregularity, and counts toward the half and the fifth. My Verbs, custom quizzes, record sessions, and the exercises ask none,
and Beginner, whose tenses offer no contrast, has none.

**The content** (`Models/ChoiceQuestions.json`, `Models/ChoiceQuestion.swift`). Each item has an id
built from its verb and the right sentence's tense (`jugar.imperfectoDeIndicativo.1`), a verb and
person that both sentences share, the level from which it is asked, an optional region, a reason,
the right and the other sentence (a `DisplayTense` case name and the Spanish with the form in
braces), American English, and `reviewed`. Each sentence is read as a `GapSentence`, so the braces,
the tú or vos rule, the machine check, and the completed sentence serve both kinds of content. The
two sentences differ only inside their braces. The file is written only through
`scripts/choice_questions.py` (`review`, `approve`, `status`); debug builds ask drafts with the
Draft pill, as Complete the Sentence does.

**Levels and regions.** An item is asked from its own level up, where that level asks the right
sentence's verb (in its band) in its cell; the other sentence's cell may be one no level asks, as
the condicional after si is, since the learner reads it and is never asked to write it. An item on
today's events names its region (`ChoiceRegion`): in Spain "Hoy he comido paella" is right, in most
of Latin America "Hoy comí paella", so each pair of items is asked only in its region, and the card
says which ("In Spain", "In Latin America") above the sentences. A second-person item is shown in
the learner's tú or vos, its forms the engine's.

**The reasons** (`ChoiceReason`). A few dozen lines in `Localizable.xcstrings` (`Choice.reason…`),
each with the tenses' names filled in as the card shows them (`DisplayTense.sentenceDisplayName`),
so one line serves every item of its kind. Four (`likelySi`, `unlikelySi`, `comoSi`,
`negativeCommand`) also name the wrong tense: "After si, an unlikely or untrue condition takes the
imperfecto de subjuntivo, never the condicional."

**The screen** (`ChoiceQuestionView`). The card shows the verb and gloss, no tense line, and the
region pill when there is one. The two sentences take the field's place, each a button with its
form in bold yellow and its tense's name beneath, under "Which fits here?" ("¿Cuál encaja aquí?");
the right one is first or second at random (`ChoicePrompt.rightIndex`). No field, so no keyboard,
until Continue. Once one is chosen, the card **holds, right or wrong**, with the clock stopped: the
right sentence gets a green rim and check, a wrong choice a red rim and cross, the other is dimmed
(not disabled, which would dim the right one just when it should be read), and the English, the
reason, and Continue appear. **The English waits for the choice**, since its aspect ("used to
play", "was reading") can give the answer away. Continue answers Return on a hardware keyboard and
Magic Tap, and the next question's field takes the keyboard again once it is on screen.

**Scoring** (`Quiz.submitChoice`). 10 points if right and none if wrong, with no second attempt and
no re-ask, since either would ask a choice of two whose answer is now known. Choosing is not
producing a form, so the practice record is untouched. The choice is one of the round's ten, so a
ranked round still scores out of 100. Its results row names the right cell, then the chosen
sentence as Your Answer and, when the choice was wrong, the right sentence as Correct Answer, each
with its form written in, so that both read the same way. A sentence's row, a choice's included,
names the tense as its card did, with no number on an imperfect subjunctive.

**The draw** (`QuizDraw.choice`, `Quiz.drawRound`). The level's items in the session's region, the
session's unasked ones first; the typed draw makes nine questions, and the choice goes anywhere but
first, after the shuffle, so a round opens on a typed question with the keyboard up.

**Analytics.** None new: the choice is one question of a default round, whose signals are
unchanged, and which item was asked or how it was answered may not be sent.

**VoiceOver.** Each sentence is one button whose label is the sentence and its tense, in Spanish;
once chosen, its value is "Your choice", "The right choice", or both. The choice is announced with
its reason ("Incorrect. The right choice: …. …"), and focus moves to the reason. The DEBUG fixture
`CONJUGAR_QUIZ_FIXTURE choices` replaces the default quiz with ten choices, one per kind of reason,
the right sentence first and second by turns (`Quiz.choicesFixtureIDs`).

### Mastery

**Where.** A Mastery (Dominio) row in the Quiz tab's From Your Practice, below My Mistakes, reads
"Mastered: 23 of 87 patterns · 2 of 50 verbs" and pushes the page (`MasteryView`, through
`MasteryDestination`). The page only shows. A verb on it opens nothing, though a link to its page
would be the obvious thing, because opening a verb page is a lookup, which sends the verb's key
conjugations back to the first box; a learner admiring a mastered verb would undo it.

**The states** (`MasteryState`). Mastered is the third box of the ladder or above
(`MasteryState.masteredBox`, 2, the seven-day interval); below it an item is learning, a lookup
included; with no entry, not yet practiced. Each state has its own shape (●, ◐, ○), not only its
own color, and a legend at the top names them.

**What it shows** (`Mastery`, `Models/Mastery.swift`), at the learner's level, in the tú or vos and
the region set now, so the counts change with the level and settings:

- **Regular Patterns.** One card per tense of the level's pool, in the pool's order, a grid of the
  three endings (rows) by the persons the level asks there (columns): the imperativo positivo's
  columns at Beginner and Elementary are tú or vos, usted, and ustedes, a command's columns name
  whom it addresses (usted, not él), and vosotros is a column only in Spain. The gerundio is one
  line. Each mark is `PracticeItem.pattern(of:ending:)`'s state in the record. Beginner holds 24
  patterns in Latin America and 27 in Spain; Advanced 297 and 357.
- **Irregular Verbs.** The 50 most frequent verbs the verb page's pill calls irregular
  (`Mastery.coreVerbs`, `VerbEssentials.pool`), spelling changes (llegar) and prefixed compounds
  (mantener) included, since the record keeps their key conjugations like any other's. Each shows
  the key conjugations the level asks (`Mastery.keyConjugations(of:askedBy:)`): those with an
  irregular cell built on them in a tense and person the level asks. So tener has only tengo at
  Beginner and tengo · tuve · tendré from Elementary, never tenido (regular); llegar's yo presente,
  llego, is shown because llegue, usted's command, is built on it. A verb with no such key at the level is left out there (creer,
  abrir, escribir, and leer at Beginner, which lists 46). A verb is mastered once every key it shows
  is. The forms are the engine's, red letters and all, conjugated as each row is drawn.

The persons, tenses, and keys do not depend on the record, so `Mastery` keeps them per level and
settings, and the hub's row, which builds a `Mastery` each time it draws, conjugates nothing after
the first time.

**Analytics.** `viewMastery`, with no parameters, when the page appears. Nothing about the record
or the level is sent.

**VoiceOver.** A tense's grid is laid out in columns, so VoiceOver reads a person's pronoun (in
Spanish), then that person's three marks, each naming its ending and state ("-ar verbs: Mastered").
The ending labels themselves are hidden. A verb's infinitive and each form are Spanish elements,
its gloss and each mark English; the section headers are headers read with their counts; the hub
row has a hint.

### Speed Round

**What it is** (`Models/SpeedRound.swift`, `QuizScope.speedRound()`). Sixty seconds of questions on
what the practice record says is mastered, counting right answers: speed for material already
accurate, and the one place where the quiz's clock counts. A row at the foot of the Quiz tab's
Exercises, with a bolt, starts it. Its name is Speed Round / Ronda rápida.

**What it asks.** The mastered items (`SpeedRound.masteredItems(in:asks:)`): every item of the record
in the third box or above (`MasteryState.masteredBox`, the Mastery page's rule) that the learner's
tú or vos and region let a quiz ask, so a mastered vosotros pattern waits for Spain. The level does
not hold an item back, since a mastered item stays mastered when the level changes. The round opens
at five (`SpeedRound.minimumMasteredCount`); below that the row is not a button and says how many
are mastered. Nothing is mastered sooner than a few days after an item's first right answer.

The draw (`QuizDraw.speedRoundQuestions`) asks each item once before any again, and never the same
item twice running, across batches too, so five items repeat as a minute needs. Ten questions are
drawn at a time, and the next ten as the round reaches the last (`Quiz.advance()`). A key
conjugation asks any irregular cell built on it that the level asks, plus the first irregular cell
built on it that the settings allow, its own where that is irregular
(`QuizDraw.speedRoundCells`): mastered tuve asks tuve at Beginner, which asks no pretérito, and any
irregular pretérito cell of tener from Elementary; pedir's pedí is regular, so its yo pretérito asks
pidió. Each such cell's answer is one `PracticeItem.exercised(by:)` credits to the same key. A
pattern asks its cell of a verb of its ending regular there, from the level's band, a fresh one each
time it comes back.

**How it runs.** No second attempt (a slip is a miss), no correction, no re-ask, and nothing
recorded in the practice record, right or wrong: a speed error is often haste, and a record that
counted only a timed round's hits would be one-sided. A miss advances at once, and its verb, person,
and right answer show under the next question, in the slot where a right answer's check shows
(`Quiz.speedRoundMiss`). The progress bar is the minute; the strip under the card shows the right
answers and the time left, as m:ss, whatever the clock setting, red at ten seconds. The round's
deadline is its start plus sixty seconds, both read from the quiz's injectable `now`, and the minute
runs while the app is away. A timer in the run loop's common modes, so that it fires while a finger
holds the scroll view, only refreshes the display through `Quiz.refreshClock()`, which `QuizView`
also calls as the app becomes active. The tab's host, not the questions' view, watches
`isSpeedRoundTimeUp`, since the questions leave the screen as the quiz finishes and tests call after setting `now`. Once the deadline has
passed, however long ago, the question on screen, unanswered, and the rest of the batch are
dropped, and the round finishes (`Quiz.isSpeedRoundTimeUp`, which the view follows to show the
results). Only the strip follows the seconds. `Quiz.start` refuses a round below
`SpeedRound.minimumMasteredCount`, as the hub's row does. `QuizScope.isSpeedRound` turns off ranking, the due items and the choice question, the
shuffle (the draw orders its own questions), Ten More, and the Live Activity.

**Results and the best.** The results show "Right Answers in 60 Seconds", the count, and "New
personal best!" or "Your best: n", then Another Round, which starts a fresh minute with the field
focused, in place of Ten More. `PracticeStore.speedRoundBest` keeps one best, not one per level, on
the device beside the last result; a round with none right sets none, quitting sets none, and Reset
Practice forgets it, as its description and alert say. The last result's kind is `speedRound`, with
its level, and the hub's Last Quiz row shows it without points.

**Analytics.** `startQuiz`, `quitQuiz`, `completeQuiz`, and `abandonQuiz` carry `source`
`speedRound`, with no counts (`QuizScope.sendsQuestionCounts`), since a round's length is how many
questions were answered in a minute, and no score. The best is never sent.

**VoiceOver.** A miss is announced with its right answer, read in Spanish after the English
("Incorrect. The answer was tú tienes."), and the miss line reads the same; "Ten seconds left." at
ten seconds; and at the end, "Time is up. Right answers: 12. New personal best!" The strip's count
and time are labeled, and the row and Another Round have hints.

**Fixture.** The DEBUG fixture `CONJUGAR_QUIZ_FIXTURE speedRound` treats seven items
(`Quiz.speedRoundFixtureItems`) as mastered whatever the record, so the row opens and a round can be
tried without days of practice; the questions are drawn as usual, and nothing else changes.

### Daily Session and Streak

**What it is** (`Models/DailySession.swift`, `QuizScope.daily(source:)`). Ten questions at the
learner's level, the first row of the Quiz tab's From Your Practice, with a calendar, or a flame once
there is a streak. Finishing one a day builds a streak. The name is Daily Session / Sesión diaria.

**What it asks.** The due items that the level asks and the band holds, most overdue first, up to
all ten (`Quiz.draw`, through `QuizDraw.dueQuestions` with the round's length as its limit), then
the default quiz's balanced draw for the rest, the due questions taking slots of its mix, so that
half the session still asks an irregular cell. A due
item the level does not ask (a yo pretérito at Beginner) or whose verb is beyond the band waits for
Review, as in the default quiz. No choice question, since a choice moves nothing in the record.
`QuizScope.isDaily` turns off ranking and Ten More; the session starts the Live Activity and is
shuffled like the default quiz. A second session on a day is a session of its own; on an ordinary
day it changes nothing, and after a missed day it is the repair.

**The streak** (`Models/DailyStreak.swift`), kept by `PracticeStore.dailyStreak` in the App Group
under `dailyStreak`, as JSON of finished sessions by calendar day (`{"sessions":{"2026-11-24":1}}`).
Its length is the days practiced: a day after the last continues it; a missed day can be bridged by
two sessions the day after, and the bridged day does not count. One session on that day starts a
run of its own and shows as a repair in progress (`Status.repairable(length:sessionsToday:)`); if
the day ends there, the old streak is gone. Only the last two runs are kept. Days are named
as `CalendarDay` names them, Gregorian days in the store's time zone whatever calendar the settings
name, so a 25-hour day is one and a change of calendar setting moves no day. `PracticeStore` holds
`Calendar.autoupdatingCurrent`, so a change of time zone moves the days at once, and the reminders
are planned in the same calendar. `Quiz.finish()` records the session for the day it began
(`recordDailySession(at:)`, at the start read from the quiz's injectable `now`), so that one begun
at 23:58 and finished at 00:02 keeps the day before, and takes that day's delivered reminder out of
Notification Center. A quit records nothing. Reset Practice forgets the streak, as
its description and alert say.

**The hub and the results.** The row's line follows the status (`Status.hubDetail`): what the
session is, "Streak: 3 days. Today's session keeps it going." or "… Done for today.", and the two
repair lines. The results show the streak under the score (`Status.resultsLine`), and while a repair
waits for its second session they offer Another Session in Ten More's place. The last result's kind
is `daily`, with its level. The widgets do not show the streak.

**The reminder** (`Models/DailyReminder.swift`, the `ReminderScheduler` protocol with
`ReminderSchedulerReal` and `ReminderSchedulerSpy`). Settings' quiz card, after Quiz Clock: Daily
Reminder, Off or On (`Settings.dailyReminder`), and a time while on (`dailyReminderMinutes`, 18:00 by
default). Permission is asked only on turning it on; refused, the setting stays Off with a red line
and Open Settings, which also show while On if notifications were later turned off in the Settings
app. `DailyReminderPlan` schedules one notification per day for 14 days rather than one that
repeats, so that each can say what that day will have due (the due items that day's session would ask,
`DailyReminderPlan.dailySessionAsks`, through `QuizDraw.recordAsks`: in the level's cells and band,
a round's length at most) or that the streak needs repair, and so that a day whose session is done gets
none; a learner away for two weeks stops being reminded. `DailyReminderPlan.reschedule` runs when
the setting or the time changes, a daily session finishes, practice is reset, and the app becomes
active or goes to the background (`MainTabView`). `ReminderSchedulerReal` runs each call's
fetch, removal, and adds after the call before it finishes, through `ReminderCenter` (the system's
is `ReminderCenterReal`), so that an older plan never lands after a newer one; a call superseded
before its turn does nothing. Settings checks permission again each time the app returns to it. A tapped reminder carries
`conjugar://quiz/daily?source=reminder`, which `ReminderNotificationDelegate` (set by `AppDelegate`)
hands to `AppRouter`; `QuizTab` starts the session unless a quiz is under way. A reminder due while
the app is open shows nothing.

**Analytics.** The quiz signals carry `source` `daily` or `reminder`. A daily session's
`completeQuiz` carries `streak`, the length in bands (`AnalyticsBand.streak`: `1`, `2-6`, `7-29`,
`30+`), the streak at stake while a repair waits; it sends `questionCount`, always ten, and no score.
`tapDailyReminder` carries `enabled`: `true`, `false`, or `denied` for a learner who turned it on
and refused permission.

**VoiceOver.** The row reads its title and line, with a hint. At the end of a session, the streak
line is announced, and Another Session has a hint.

**Trying it on a simulator.** There is no fixture. Seed the streak by the App Group plist's path,
since `defaults` does not find the group by name in a simulator and `cfprefsd` caches the plist:
`G=$(xcrun simctl get_app_container <udid> biz.joshadams.Conjugar groups | awk '{print $2}')`, then
`xcrun simctl spawn <udid> defaults write $G/Library/Preferences/group.biz.joshadams.Conjugar
dailyStreak -string '{"sessions":{"2026-11-22":1,"2026-11-23":1}}'`. The reminder's time is in the
app's own plist (`get_app_container … data`, key `dailyReminderMinutes`, minutes as a string);
set it a few minutes ahead, launch, and go to the Home Screen to see it fire.

### Personal Bests and Achievements

**The personal best** is the best ranked score at each level: a ranked session's
`firstRoundScore`, what the leaderboard takes. `PracticeStore.levelBests` keeps one per level,
stored as JSON under `levelBests` in the App Group, beside the Speed Round's best and the streak;
Reset Practice forgets them. `Quiz.finish()` reads the previous best into `levelPreviousBest` and
records the score (`recordRankedScore(_:level:)`, which sets `isNewLevelBest`) on a ranked round
only, so Ten More's results, the daily session, and every scoped quiz show none, and a score of 0
sets none. The results show "New personal best!" with a star, or "Your best: n", under the score
(`ResultsView.levelBest`); the best measures the first ten questions without re-asks, so it may be
below the score shown. The hub shows "Your best at this level: n" under Start, for All Verbs, once
the level has one. VoiceOver announces the line at the results.

**The achievements** (`Models/Achievement.swift`) are eight Game Center achievements for mastery,
each counting what the Mastery page counts, an item in the third box or above:

| Achievement | ID | Points | Counts |
|---|---|---:|---|
| The Tile / El azulejo | `conjugar.achievement.patterns.beginner` | 10 | Beginner's regular patterns |
| The Border / La cenefa | `conjugar.achievement.patterns.elementary` | 25 | Elementary's |
| The Mural / El mural | `conjugar.achievement.patterns.intermediate` | 50 | Intermediate's |
| The Courtyard / El patio | `conjugar.achievement.patterns.advanced` | 100 | Advanced's |
| The Pillars / Los pilares | `conjugar.achievement.verbs.pillars` | 25 | ser, estar, haber, tener, ir, hacer |
| Ten Irregulars / Diez irregulares | `conjugar.achievement.verbs.core10` | 25 | The first 10 of `Mastery.coreVerbs` |
| Twenty-Five Irregulars / Veinticinco irregulares | `conjugar.achievement.verbs.core25` | 50 | The first 25 |
| Fifty Irregulars / Cincuenta irregulares | `conjugar.achievement.verbs.core50` | 100 | All 50 |

A pattern achievement counts its level's patterns in the learner's tú or vos and region, whatever
level is chosen (`Mastery(level:…)`), so a Latin American learner needs 24, 87, 147, and 297, and a
learner in Spain, with vosotros, 27, 102, 177, and 357. A verb counts once every key conjugation
that **Advanced** asks of it is mastered, the keys its row shows on the Mastery page at Advanced, so
that choosing Beginner earns no verb. The verb steps are the most frequent verbs, not any ten of the
fifty. `AchievementTests` pins each ID literally, since App Store Connect never lets one change.

**Reporting.** `Achievement.progress(in:settings:)` gives each achievement's mastered and required
counts; `GameCenter.reportAchievements(record:settings:)` sends their percentages through
`reportAchievementProgress(_:)`, only while signed in. A quiz reports through its own Game Center
and store as it finishes and as it is quit (`Quiz.finish()`, `quit()`); revealing a review card
reports through `Current.reportAchievements()`. `GameCenterReal` loads what Game Center holds for a
newly signed-in player (`GKAchievement.loadAchievements`), then reports from the record, so progress
made while signed out arrives at the next sign-in; it holds reports until that load is done and
sends only what has risen, so a fall in the record (a wrong answer) never reaches Game Center. The
first report in a launch builds the four levels' `Mastery` layouts, Advanced's the costliest,
about 0.4 seconds in the simulator on this Intel Mac; later ones reuse them.

**Where a learner sees them.** While signed in, the hub's foot holds View Achievements beside View
Leaderboard, and Settings' Game Center card adds an Achievements row below View Leaderboards. Both
open Game Center's achievements (`showAchievements()`).

**Analytics.** `tapViewAchievements`, with `source` `tab` from the hub and nothing from Settings.
Nothing says that an achievement was earned, which would report how well a learner did; the best is
never sent. The App Store Connect side is in [`game_center_setup.md`](game_center_setup.md) § The
Achievements.

### Daily Challenge

**What it is** (`Models/DailyChallenge.swift`, `QuizScope.challenge(_:source:)`). Five questions a
day for each level and region, the same on every device on that date, taken once and shared as text.
Its row on the Quiz tab sits under Daily Session, with crossed flags. The name is Daily Challenge /
Desafío diario.

**The key and the seed.** `DailyChallenge.Key` is the day, `yyyy-MM-dd` in the Gregorian calendar
and the learner's time zone, so learners share a challenge by date rather than by instant; the
level; and the region, since Spain's quiz asks vosotros and Latin America's never does. The seed is
FNV-1a of `challenge-<day>-<level>-<region>` (`Key.seedText`, `DailyChallenge.stableSeed`), which
seeds `SplitMix64`. `DailyChallengeTests` pins both, since changing either changes every challenge.

**The draw** (`DailyChallenge.draw(for:)`) is the default quiz's: five cells, each tense drawn by
weight from the level's pool and its person drawn from those the level asks in the key's region, in
tú; then `QuizDraw`'s balanced verbs from the level's band (two irregular, two core verbs, a prefixed
compound). It draws again with the same generator until no verb repeats, at most twenty times.
Nothing on the device enters it: not the practice record, My Verbs, the quiz's person rotation, its
random source, or a choice question. A learner whose setting is vos is asked a tú question in vos
(`questions(for:secondSingular:)`), the same verb and tense, so the draw asks no tú cell whose tú and
vos forms differ in irregularity (`asksAlikeInTúAndVos`, passed to `QuizDraw` as an `Admission`):
pensar's piensas is irregular and its pensás regular, and hacer's haz is irregular and its hacé
regular, so without it a vos learner's challenge was easier on about half of Beginner's days.

**The same within a content version.** Every pick on the challenge's path, in `DailyChallenge`,
`QuizDraw`, and `QuizLevel.weightedRandomElement`, is `SeededSampling`'s (`seededIndex(below:)`,
`seededInt(in:)`, `seededRandomElement(using:)`, `seededShuffled(using:)`), made from the generator's
`next()` alone, since the standard library's sampling does not document how it uses a generator and
a toolchain could change it. `SeededSamplingTests` pins their outputs for a seed. What can still
move a challenge between two builds is the verb list, the engine, or the draw's code, so a link
carries `version`, `DailyChallenge.contentVersion`: eight hex digits folding each level's tenses,
persons, and weights, the core and uncommanded verbs, every verb's infinitive, class, and compound in
frequency order, and the challenge of `referenceDay` at every level and region. It costs about half
a second cold in a debug build, so `QuizTab` warms it off the main thread when the tab appears.
`DailyChallengeTests.oneChallengesDrawIsPinned` pins two challenges drawn over a made-up list of 22
verbs (`draw(for:verbs:)`, through `QuizDraw.round(cells:verbs:admitting:using:)`), so a verb import
leaves it alone and a change to the draw fails it. `DailyChallenge.questions(for:)` caches each
key's draw behind a `Mutex`.

**In the quiz.** `QuizScope.isChallenge` turns off ranking, Ten More, the shuffle, the Live
Activity (five questions), choice questions, and due items, and the quiz asks at the key's level and
in its region whatever the learner's. **No re-ask**: a wrong answer is held with its correction,
which promises nothing, and a slip still earns its second attempt at half points. Answers move the
practice record as in any quiz. **A challenge is taken from its first answer.** Each answer keeps a
`DailyChallengeResult` (the key and an `Outcome` per question: right, second try, wrong) as it
stands, the questions not yet answered counted wrong (`Quiz.keepChallengeResult()`, through
`PracticeStore.recordChallenge(_:)`, which replaces the result kept for the key). So a quit, or the
app left during the challenge, leaves it taken with the rest missed, and that result shows on the
hub and can be shared; a challenge quit before any answer is not taken. `Quiz.start(scope:)`
refuses a challenge already taken. The store keeps one result a key, the earliest day first, up to
`DailyChallengeResult.keptCount` (400), dropping the earliest days beyond it; since no link opens a
day that has begun nowhere, today's result is never the one dropped, however many links are opened. They are
JSON under `dailyChallengeResults` in the App Group. **Reset Practice keeps them**, since forgetting
one would reopen its challenge. The last result's kind is `challenge`.

**The results and the hub.** The results show the dots under the score (`ChallengeDots`: circles in
the results' green, yellow, and red, not the shared emoji, which the iOS 26 simulator draws as empty
boxes) and Share Result in Ten More's place. Once today's challenge is taken, the hub's row says
"Done today: 35 / 50" over the dots, and a tap shares it, with a share symbol at its end. The row
reads today's key when it is tapped, not when it was drawn, so a hub left open across midnight
starts today's challenge.

**The shared text** (`DailyChallengeResult.shareText(locale:)`), the date in the app's language:

```
Conjugar · Daily Challenge
November 24, 2026 · Elementary
🟢🟢🟡🔴🟢  35 / 50

Take this challenge in Conjugar:
conjugar://quiz/challenge?date=2026-11-24&level=elementary&region=spain&version=1a2b3c4d&source=challengeLink

Get Conjugar on the App Store:
https://apps.apple.com/app/conjugar/id1236500467
```

The Spanish says "Conjugar · Desafío diario", "24 de noviembre de 2026 · Elemental", "Acepta este
desafío en Conjugar:", and "Descarga Conjugar en el App Store:".

**The link.** `AppRouter` sets `pendingChallenge`, a `DailyChallengeRequest`, which `QuizTab`
resolves against today and the settings, then starts unless a quiz is under way; results on screen
give way to it. A link to a challenge already taken opens the hub with a note giving its result and
Share Result, since the hub's row shows only today's at the learner's level. A link opens once its
day has begun anywhere (`Key.hasNotBegunAnywhere(now:)`, the date at UTC+14,
`DailyChallenge.earliestTimeZone`), so that a friend in Tokyo can share the morning's challenge with
a learner in California for whom it is still the day before. A day that has begun nowhere starts
nothing, with a note naming the day, so that no one sees a day's questions before it begins
somewhere. A link whose `version` differs from this build's opens a note that
the questions may differ, with Take the Challenge and Not Now; a link with no version, as the quiz
widget's, is this build's.

**The quiz widget** asks the first question of the day's challenge at the learner's level and
region, in their tú or vos (`WidgetSnapshotWriter.challengeQuizQuestion(on:challenge:)`), no longer a
question on the verb of the day, which the verb widgets still show. Its question ID begins
`<day>-<level>-<region>-<person>-`, and `refresh(myVerbs:challenge:)` rewrites the week when the
day or that prefix changes; `MainTabView` calls it when the level, region, or tú or vos changes.
Each day of the week carries its own day's question, so the question changes at midnight with the
verb, and an answer (`AnswerQuizIntent`) is graded against the day whose question ID it names.
Its three wrong answers are the verb's own forms of the same shape (`wordCount` equal, so a
compound's haber, a negative command's no, and a reflexive verb's pronoun never single out the
right one): one of the same tense in another person the level asks, one of the same person in
another of the level's tenses, then the cell as a regular verb would have it
(`TenseBridge.regularForm`). A reflexive-only verb's pronoun names its person, so its wrong answers
keep the person; a gerundio or participio is offered the other regular endings (-yendo and -ído
among them), then the other of the two and the infinitive, which ir's yendo needs. The buttons show
the answers lowercased, since the right answer's red letters would stand out. A tap beside the
answers opens the challenge (`WidgetDeeplink.challenge`); the answered widget still opens the verb.

**Analytics.** `source` `challenge`, `challengeLink`, or `challengeWidget` on the quiz signals, with
`questionCount`, always five; `tapShareChallenge` with `level`, never the result or the region.

**VoiceOver.** The dots are read as a sentence ("3 of 5 right on the first try, 1 on the second. 35
of 50 points."), on the results and in the hub's row; the row and Share Result have hints.

## The Verb of the Day and Random Verbs

**`FrequencyBand`** (`Models/FrequencyBand.swift`, `nonisolated`) defines the bands once: `.top100`,
`.top300`, and `.top1000`, with `VerbMapEntry.isIn(_:)` and `VerbMap.entries(in:)`, most frequent
first. The rank has no ties, so each band holds exactly its count. The pedagogy plan's levels use
them.

**`VerbDraw`** (`Models/VerbDraw.swift`, `nonisolated`) chooses the widget's verb of the day and
every random verb: the Random Verb control, the Random Verb shortcut, and the `verb/random` link,
which all reach `AppRouter.handle(url:)`. A draw comes from the 1,000 most frequent verbs, where an
irregular verb (any class but 1, 2, and 3, as the verb page's pill counts it, so the orthographic
classes too) weighs 2 and a verb with no base in `VerbRelations` weighs 2, multiplied: ir and tener
weigh 4, detener and hablar 2, recobrar 1. Frequency inside the band is not weighted. In the band,
39% of verbs are irregular and 80% unprefixed; in 1,000 simulated days, 58% and 89% of the draws.

**My Verbs** (`LearnerVerbs.myVerbs`: the starred verbs, then the last 20 opened that are not starred, as the list's
segment shows them) supplies one draw in three once it has entries. The widget gives it the days
whose number since 2026-01-01 is a multiple of three and takes its verbs in turn, since chance
leaves gaps of two weeks and repeats one verb while another waits. The turn
(`VerbDraw.myVerbsTurn(in:lastShown:)`) goes to a verb that has never had one, or else to the one
whose last turn is oldest, and among equals to the first by infinitive. Opening a verb reorders My
Verbs and adds to it, so a turn taken by position, as before 2026-11-25, brought one verb back on
56 of 60 My Verbs days when a verb was opened between them; this turn does not depend on the
list's order. The record of turns lives in the widgets' file (below). A random verb on demand goes to
My Verbs with a chance of one in three. A random verb opened is a recent verb, so it joins My Verbs
and can return as a My Verbs draw until it ages out.

**A week at a time.** `WidgetSnapshotWriter.makeWeek(for:myVerbs:challenge:previous:)` writes
today and the six days after, each a `WidgetSnapshot` with its verb, forms, example, etymology, and
the quiz widget's question, into one `WidgetWeek` in the App Group. Both widgets' timelines hold an
entry per day from its midnight (`WidgetWeek.timeline(from:)`), so the verb changes daily without
the app being opened. On the eighth day and after, the last day written stays until the app is
opened. Days are named by `CalendarDay` (`Shared/`), `yyyy-MM-dd` in the Gregorian calendar and the
current time zone, and counted from 2026-01-01 in that calendar, so that a Buddhist or Japanese
calendar setting cannot shift them. The file keeps the shape one day had: the first day's keys sit
at the top level and the rest under `laterDays`, so a reader of either shape reads the other.

**Stable through the day.** A frequent day seeds `SplitMix64` (`Models/SplitMix64.swift`,
`nonisolated` so that the draw can use it) with the day number, so its verb is a function of the
day. Its sequence must not change; `VerbDrawTests` and `SeededSamplingTests` pin its first outputs. A My Verbs day depends on
the list and on the turns before it. A rewrite keeps the verb of a day the previous week already
held for today, so opening the app never changes the verb the widget has shown since midnight, and
plans the later days afresh. The week also records, for the app alone, the My Verbs it was planned
from (`myVerbs`), its My Verbs days (`myVerbsTurns`), and each verb's last turn before the week
(`myVerbsShown`, only for verbs still in My Verbs). A rewrite counts the previous week's turns
before today as shown, since the widget showed them. `refresh(myVerbs:challenge:)` skips the write
(and the timeline reload) unless the day, My Verbs in any order, or the challenge's level, region,
or tú or vos changed; it runs when the app becomes active and when it goes to the background, so a
verb opened in a session is planned before the app is left for days. `MainTabView` reads My Verbs
on the main actor (`Current.learnerVerbs.record.myVerbs`, infinitives) and passes them to the
detached refresh, which compares the names without loading the verb map and resolves them only when
it writes.

**No new signal.** `viewVerbView` with `source` `widget`, `control`, or `shortcut` already counts
the pages these draws open.

## Collections

Fixed lists of verbs as places to go: each shows how many of its verbs have been looked up, starts
a quiz on itself, and is shared as a link.

**`VerbCollection`** (`Models/VerbCollection.swift`, `nonisolated`) is the five featured lists and
every model: `.top100`, `.goVerbs`, `.strongPreterite`, `.irregularFuture`, `.irregularParticiple`,
and `.model(classNumber)`. Its key is the `list` link's target and the signals' value: `top100`,
`goVerbs`, `strongPreterite`, `irregularFuture`, `irregularParticiple`, and `model-<class>` with the
class number as written (`model-31`, `model-3-1`, `model-4B`). An alias class (31-1) is no
collection, since its verbs show under its parent's row. A key, once shared, must keep opening the
same list. Titles, descriptions, symbols, and the share text are in `VerbCollection+Text.swift`,
on the main actor.

**Membership is derived from the engine**, most frequent first:

| Collection | Verbs | Test, per verb |
|---|---|---|
| `top100` | 100 | `FrequencyBand.top100` |
| `goVerbs` | 11 | `hasGoPresent`: the yo presente ends in -go and the stem has no g of its own, so not sigo, juego, pago, or distingo |
| `strongPreterite` | 22 | `hasStrongPreterite`: the yo pretérito ends in an unstressed -e (tuve, hice, conduje), so not fui, di, or vi |
| `irregularFuture` | 13 | `hasIrregularFuture`: the engine marks the yo futuro with capitals (tendré) |
| `irregularParticiple` | 17 | `hasIrregularParticiple`: the participle, accents folded, is not stem + -ado or -ido, so podrido counts and creído does not |
| `model-<class>` | The model's page's verbs | `ModelInfo.verbs`: any reading's class, an alias class's under its parent |

A pattern list holds only **base verbs among the 1,000 most frequent** (`isPatternCandidate`: in
`FrequencyBand.top1000`, and not a compound by `VerbMapEntry.isCompound`, the Related Verbs relation),
because compounds such as detener follow their base verbs, and every compound is still on its
model's page, which has its own bar. With compounds the lists would hold 33 to 49 verbs, mostly of
tener, poner, venir, and traer. The pattern tests are static and take any infinitive, so the
pedagogy plan's draw can ask them. `VerbFamilies`' hand-made lists are their oracle in
`VerbCollectionTests`: each derivation finds their verbs (ser, ir, and dar aside, whose pretéritos
are irregular but not strong).

**Where they live**: a Collections section at the top of the Models tab, above
the "102 models" count, hidden while a model search is typed (a space alone is not a search; see
`Models/ModelSearch.swift`, which also plays the sad trombone only when the text changes to a failed
query, never on a change of order). On iPhone each is a compact row: the
title, three of its forms with the irregular letters red (`examples`: "tengo · hago · digo"), and
"opened/total"; five two-line rows with descriptions pushed every model below the fold, so the
description waits on the collection's page. On iPad each is a card with the forms, the description,
and a progress bar. A row pushes a `CollectionRequest` (collection and source) onto the tab's stack.
So does each model row, which is how the model's page learns it came from the tab; a bare
`ModelInfo`, pushed only by a verb page's model pill, opens the page with source `verbPage`.

**A featured collection's page** (`Views/VerbCollectionView.swift`) shows the description (and, for a
pattern list, a note on the band and compounds), the bar, a Frequency/Alphabetical control
(Frequency first, not stored), and the verbs (`VerbEntryList` with `showsLookedUp`). A verb opened
there reports `list`. **A model's page** gains the same bar between its grid and its verbs, and its
rows gain the check; a verb opened there still reports `model`.

**The bar** (`VerbCollectionBar`): "3 of 70 looked up", Quiz, Share, and a progress bar. Progress
counts verbs ever opened, by their first open (`LearnerVerbStore.openedCount(of:)`); a star alone
does not count. Clear and a swipe in My Verbs leave it, and Reset Practice in Settings forgets it. Quiz opens `QuizSheet` with
`QuizScope.collection(_:title:)`: ten unranked questions (`QuizScope.roundLength`), with Ten More, over the collection's verbs in the
level's tenses, titled with the collection's name ("-go Verbs", "Verbs Like tener"). Share
sends the title, the count, the six most frequent verbs, the `list` link with `source=sharedLink`,
and the App Store link; on iPad the sheet anchors to the button's own frame
(`ShareSheet.present(…anchorRect:)`), since the button is in the page, not the navigation bar.

**No `quiz/start?list=<key>`:** a shared link opens the collection, where Quiz is one tap.


## Timed Workarounds

Each of these waits out something UIKit or SwiftUI does without saying when it is done. Each is
commented in the code as a hack, with the failure it works around. Retry them on each new iOS: if
the failure no longer happens without the wait, delete the wait and its row. The Verbs tab's were
last tried on iOS 26.3, on 2026-11-26, in Phase 9 of
[`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md); the Quiz tab's date from the
pedagogy plan. None can be tested in a unit test, so the check is by hand in the simulator.

**`ViewControllerTransitions.waitUntilIdle()`** polls every 50 ms, for a second at most, until no
view controller is presenting or dismissing. With nothing animating, as on an iPhone, it returns at
once. Three of the Verbs tab's four waits use it:

| Wait | Where | What it works around | How to tell it is no longer needed |
|---|---|---|---|
| The search's linger, 700 ms | `VerbBrowseView.searchLingering` | On iPad, a tap outside an empty, focused search field ends the search at touch-down. The letter row and the recents would vanish under the finger, so a tap on á would do nothing. They follow `VerbBrowseSearch.isEngaged`, which lets go 700 ms later; a focus regained meanwhile cancels the letting go. | On the iPad simulator, set the linger to zero, focus the empty field, and tap á. If á lands in the field, the linger can go. |
| A letter key's wait | `VerbBrowseView.insertLetter(_:)`, then `waitUntilIdle()` | The same tap's search clears its text as it ends, so a letter set meanwhile is lost. The letters queue in `VerbBrowseSearch` and arrive, in order, once the search is gone. | Set the letter at once instead. If á, then é, tapped into the focused empty field 80 to 300 ms apart, give "áé" every time, the wait can go. A tap 50 ms after focus loses its letter with or without the wait; that is the touch, not this wait. |
| A push's wait | `VerbBrowseView.push(_:)`, while `searchIsEnding` | A push made while an empty search animates away is dropped. | Push at once. On the iPad simulator, focus the empty field so the recents show and tap one. If the page opens every time, the wait can go. |
| Focus after a pop | `VerbBrowseView.showSearch(focused:)`: `Task.yield()`, then `waitUntilIdle()` | Focus requested while a pop animates sets the focus state without making the field first responder, so typing goes nowhere. The yield lets the pop begin, so that the wait has a transition to see. | Remove both. From a verb page, press ⌘F and type about 1.5 seconds later, a dozen times on each simulator. With the wait the field took the text 12 times in 12; without wait or yield, 5 in 6. |

**The Quiz tab's focus delays** wait for the answer field to be on screen before giving it the
keyboard. Every one goes through `AnswerFocus` (`Views/AnswerFocus.swift`), which clears
`fieldFocused`, sleeps, and sets it if the question still wants it, and cancels the request still
waiting when a new one comes. `QuizView.refocusAnswer(after:)` also clears it again and sleeps 50 ms
more (`settles`), because a field whose keyboard came back without the focus state's knowing reads
false, and setting it true then does nothing.

| Wait | Where | What it works around | How to tell it is no longer needed |
|---|---|---|---|
| 450 ms after a pop (`AnswerFocus.popDelay`) | `refocusAnswer(after:)` when the path empties under a held correction; the first focus of a round that `continueSession()` or `startFromResults(scope:)` starts from the results (`QuizView.firstFocusDelay`) | A field focused before the pop ends never takes the keyboard. | Set `fieldFocused` at once. Back from a correction's model link, and Ten More from the results, on the iPhone simulator: if the field has the keyboard and Return works, the delay can go. |
| 50 ms after a slip or a held correction | `refocusAnswer(after:)` from `submit()` and `onChange(of: quiz.isHeld)` | Return resigns the field while the focus state still reads true, so setting it true again changes nothing. | Set it at once after a slip. If the field keeps the keyboard and its focused border, the clear-and-set can go. |
| 50 ms after a choice, and after an incomplete Name the Form | `onChange(of: quiz.currentQuestion?.choice != nil)` and `submit()` | The field returns after a choice question and must be on screen to take the keyboard; Return with a part missing resigns it. | As above, with a choice question followed by a typed one, and Return in Name the Form with the tense unchosen. |

One more wait is a hop, not a timer: a linked quiz starts as the tab appears, before the field
exists, so `QuizView`'s `onAppear` clears the focus and sets it again in a new task, or the letter
keys never join the keyboard. Since a host shows `QuizView` only while its quiz runs, that
`onAppear` is also each round's first focus.

These are not workarounds and are not listed: the four-second note after the mail link
(`FailedSearchHelp`), the 300 ms flash of a spoken form (`speakOnTapFlash()`), the tutor's
five-second availability poll, which has no notification to wait for instead
(`LanguageModelServiceReal.monitorAvailability()`), the music's fade, and the game's timings.
