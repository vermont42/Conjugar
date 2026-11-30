# Plan: Fix What the Pedagogy Review Found

**For:** a series of fresh Claude Code sessions, one phase per session as a rule. **Kind of work:**
quiz logic, the practice record, the quiz's views, analytics, staged privacy text, authored
Spanish content, tests, and prose. **Written:** 2026-11-27, in answer to
[`prompts/pedagogy_review.md`](../prompts/pedagogy_review.md). Josh answered its 23 decisions the same day, and each
answer is recorded under its decision.

This file is both the review and the plan. There is no separate review document, so the findings
are here in full: each has a label, its file and line, its evidence, how it was verified, and a
suggested fix. The phases at the end cite findings by label.

**Subject:** the code that [`plans/pedagogy_implementation.md`](pedagogy_implementation.md) built
from [`../Konjugieren/docs/pedagogy_research.md`](../../Konjugieren/docs/pedagogy_research.md), in
24 phases and a Closing, from `f263af3` (the commit before Phase 0) through `069b16c`.
**Reviewed at:** `2e5a74b`, so the review covers the code as it stands on `master`, including
what `a9637a0` (no quiz score), `c3bb034` (a kind for each quiz), and the rest of
[`verb_browse_fixes.md`](verb_browse_fixes.md) changed afterward. Nothing was fixed at review time;
the phases below fixed nearly every finding, and each finding now says how.
**Line numbers are those of `2e5a74b` and will drift as phases land, so find code by the type and
function each finding names.**

## Status

**Finished 2026-11-29.** Every phase and the Closing are done and committed. What
stays open is listed under the Closing's **How it differed**, and the checks on a device are
`docs/release.md` steps 14 to 16.

Each session that finishes a phase fills in its row, then writes a **How it differed** note under
that phase's heading. **Every phase waits for Josh before git.** A finished phase is "Awaiting
Josh", with the Commit cell empty, until he has tried the change and said to commit. The Commit
cell is filled only then.

**Josh answered all 23 decisions on 2026-11-27**, each under its heading in
[Decisions for Josh](#decisions-for-josh), so no phase waits on one. The last column names the
decisions a phase builds.

| Phase | Status | Date | Commit | Findings | Decisions it builds, all answered 2026-11-27 |
|---:|---|---|---|---|---|
| 1 | Done | 2026-11-28 | `2995bbf` | C1, C2, C10, C11 | D1 |
| 2 | Done | 2026-11-28 | `cb60316` | L1, L2, L3, L4, C4 | D2, D3, D4, D5 |
| 3 | Done | 2026-11-28 | `87901d4` | L5, L6, P7, and from G2 the schedule's comment and Mastery's intro | D6, D7 |
| 4 | Done | 2026-11-28 | `b7de87d` | L10, L11, L12, L13, and from G5 row 13 | D8, D9, D10 |
| 5 | Done | 2026-11-28 | `5accf50` | L7, L8, L19 | D11, D12, D13 |
| 6 | Done | 2026-11-28 | `04909a4` | L14, L15, and from S4 what a level asks | D14, D15 |
| 7 | Done | 2026-11-28 | `b6d77ed` | L9, L18, L21, C6 | D16, D17 |
| 8 | Done | 2026-11-29 | `98d1538`, `df34a2c` (a link's date) | L16, and from T2 the challenge's pins | D18 |
| 9 | Done | 2026-11-29 | `267c56c` | L17, L20, C3, C7, C8 | D19 |
| 10 | Done | 2026-11-29 | `47bc547` | P1, P2, P3, P4, P6, and from S3 the three signal rules | D20, D21, D22 |
| 11 | Done | 2026-11-29 | `7f5a6c2` | P5, G1, G2, G3, G4, G5, and G4's three questions, answered and built | None; Josh reads the staged text |
| 12 | Done | 2026-11-29 | `adbcd24`, with Phase 13 | C5, C12, and from S5 the store's one helper | D23 |
| 13 | Done; A2's listening checks are `docs/release.md` step 15 | 2026-11-29 | `adbcd24`, with Phase 12 | C9, A1, A2 (the Magic Tap), A3, A4 | None |
| 14 | Done | 2026-11-29 | `26c6948` | S1, S3, S4, S6, S8 | None |
| 15 | Done | 2026-11-29 | `1ede9a9` | S2, S5, S7 | None |
| 16 | Done | 2026-11-29 | `3805d63` | T1 to T9 | None |
| Closing | Done | 2026-11-29 | `ba59384` | The audit; the custom quiz's launch trap; the salt's line, staged | None; Josh confirmed the salt's line (2026-11-29) |

## Verdict

The work is sound in its construction. The tree is green: `run_tests.sh` reports 1,499 Swift
Testing tests in 93 suites and 11 XCTest tests, in 79 seconds, in the simulator's language, which
is English (`en-US`). SwiftLint reports 0 violations in 353 files. The engine stayed `nonisolated`,
every random choice a quiz makes goes through its seeded generator, the authored content passes
its machine check, and no signal carries a score, an answer, a count of right or wrong answers,
or a verb the quiz drew. The phase notes are honest about what a session decided without asking,
which is what made most of these findings findable. One finding is a visible defect a learner can
reach in two taps ([C1](#c1)). None loses data.

What the review found is mostly of one kind, the same kind Konjugieren's review found, because
the port carried the designs. **Each feature was built to its phase, and several later phases
changed what an earlier one meant without revisiting it.** The re-ask was built before My
Mistakes existed. The second attempt was built for a typing slip and then given to grammatical
errors. The box of the ladder was built to schedule reviews and then read as mastery, as
achievements, and as the Speed Round's way in. Nine things deserve attention before the 2027
release, in this order:

1. **A quiz link that arrives over the results starts a quiz beneath them** ([C1](#c1)). The
   results stay on screen and list the new quiz's ten questions as missed. The quiz's own Live
   Activity, which lingers on the Lock Screen after a round, sends that link.
2. **My Mistakes is emptied by the quiz's own re-ask** ([L1](#l1)). A missed question returns
   three questions later with its answer just shown, and a right answer there takes the miss off
   the list.
3. **A real error, once repaired, counts as known** ([L2](#l2)). "tení", then "tuve" after being
   told tener is irregular in the pretérito, moves the item up the ladder.
4. **A review never asks the form that was missed** ([L3](#l3)). A miss on tengas or tuvieran is
   reviewed as tengo or tuve, a miss on era as soy, and a miss on pensamos as another verb's
   nosotros.
5. **Mastery can be reached without producing the conjugation** ([L4](#l4), [L5](#l5)): by
   answering tienes and ten for tengo, or by tapping Reveal on the review card twice.
6. **Opening a verb's page erases its mastery** ([L6](#l6)), from any screen, the correction's
   own link and the widget included.
7. **A third of Beginner rounds ask a command nobody gives** ([L7](#l7)): "(tú) ¡he!" of haber,
   "(ustedes) ¡existan!", "(tú) ¡puede!". Two in five Beginner questions are commands at all
   ([L8](#l8)).
8. **A signal can name the verb a quiz asks** ([P1](#p1)), for a quiz over any model that holds
   one verb, and the browse fix for a correction's link left a second path open ([P2](#p2)).
9. **A link can tear down a quiz running in a sheet** ([C2](#c2)) with no `quitQuiz`, which the
   next launch then reports as an abandoned quiz.

The rest is edge cases, staged prose that the code has made untrue, duplication, tests that prove
less than their names say, and two files that have grown past what one reader can hold.

## Method

I read `Quiz.swift`, `QuizQuestion`, `QuizScope`, `QuizLevel`, `QuizDraw`, `QuizDueItems`,
`QuizRecordSession`, the practice record (`PracticeRecord`, `ReviewSchedule`, `PracticeStore`,
`PracticeItemMapping`), `AnswerSlip`, `AnswerDiagnosis`, `Analytics.swift`, and the submit,
finish, and quit paths of `QuizView` myself. Six Opus subagents each reviewed one area
independently, with no view of my conclusions or of Konjugieren's review: grading and feedback;
levels, the draw, rounds, and practice sets; the practice record and what reads it; the new kinds
of question and their authored content; the daily features with an audit of every signal; and the
quiz's views and structure. I then ran or re-read the code behind every finding of theirs that I
ranked above Low. Each finding carries one of these labels, the four Konjugieren's review uses:

| Label | Meaning |
|---|---|
| **Run** | Confirmed by running code: two temporary probe suites (31 tests, since deleted), the app on "Conjugar iPhone 17", or a reviewer's Python over the bundled JSON and `verbModelMap.xml`. |
| **Read** | I traced it in the code myself. |
| **Reviewer** | A subagent reported it with file and line; I did not re-trace it. |
| **Suspected** | Plausible from the code, with the unchecked step named. |

What ran: the full suite and SwiftLint as a baseline; the probe suites, which drew about 1,700
rounds, graded about sixty wrong answers, drove quizzes through misses, re-asks, repairs, a quit
challenge, and a session across midnight, moved items through the record with injected dates,
measured a practice set's links and QR codes, and compared sixty days of the challenge in tú and
in vos; and the app, once, to finish a challenge and open a `quiz/start` link over its results.

Only after my own findings were written down did I read Konjugieren's review,
[`../Konjugieren/plans/pedagogy_fixes.md`](../../Konjugieren/plans/pedagogy_fixes.md), and check
each of its findings here. [Konjugieren's Findings, Checked Here](#konjugierens-findings-checked-here)
says which carried over in the port. All of its phases were "Not started" when I read it, so none
of its fixes had landed. A seventh subagent checked its test findings against Conjugar's tests.

**Not covered:** VoiceOver by ear, a real device, the iPad simulator, a Spanish-language device,
and a real day passing. The 741 sentences were checked mechanically and about a hundred were
read; the 45 choice items were all read. `GameCenterReal`'s threading was read only at its call
sites. The findings labelled Suspected name the step nobody took.

**What the review left behind.** The probe suites are deleted. The run in the app left "Conjugar
iPhone 17" with five misses in its practice record and today's Beginner challenge taken.

## What Holds Up

So that a later session knows what was examined and found sound:

- **Grading.** The accepted answers are expanded and the learner's answer is never folded, so a
  misspelling cannot pass. Case, spacing, and composed against decomposed accents never count (Run:
  "hablo" with a combining accent is habló). Only the asked person's pronoun is stripped, and
  nothing before a command. ñ is strict. The two imperfect subjunctives are kept apart outside a
  sentence, and the swap is named ("That is the -se form. The -ra form was asked."). vos variants
  reach only vos questions. A question gets one second attempt at most.
- **The ladder.** A right answer climbs only when due, so nothing climbs twice in a day. A wrong
  one restarts. Due dates use calendar days, so a daylight-saving change cannot move one. No item
  can be stranded: an item the level will not ask still reaches Review.
- **The re-ask's bookkeeping.** A miss returns once, never twice, and `questionReached` and
  `questionCount` exclude re-asks, so the Closing's privacy check holds.
- **The seed.** No unseeded `.random`, `.shuffled()`, or `randomElement()` is on any quiz path,
  and no `Set` or `Dictionary` order reaches a seeded draw: `QuizDraw` sorts its classes first.
- **The draw's floors.** Half the drawn questions are irregular, exactly; at least two ask a core
  verb; the rare-compound rule holds; regular verbs take the endings in turn.
- **Ranking.** What posts is the first ten questions of a default quiz's first round, to the
  level fixed at the start. The leaderboard and achievement identifiers and points match
  `GameCenterResources.gamekit`.
- **The streak's logic**, traced through consecutive days, a missed day with one and with two
  sessions, two missed days, and a 25-hour day.
- **Analytics.** See [Privacy](#privacy). Decision 5 holds at HEAD, and the staged policy covers
  every signal, key, and value in English and Spanish but for [P5](#p5).
- **Content.** 741 sentences and 45 choice items load. No duplicate identifiers, sentences, or
  English lines; every code valid; every ¿ and ¡ paired. The machine checks run, compare every
  blank with the engine in tú and in vos, and are guarded against an empty file.
- **The browse fixes in this code.** `viewCollection` drops `collection` after a correction, the
  kinds pin what ranks, and every test's `Quiz` has its own `PracticeStore`. One of those fixes is
  incomplete ([S3](#s3)) and one left a second path open ([P2](#p2)).

## Findings

Severity is my judgment: **High** is wrong behavior a learner would meet or a promise broken,
**Medium** is wrong in an edge case or a real hazard for maintenance, and **Low** is tidying.

## What the Learner Is Taught

These are the places where a built feature undercuts the aim its suggestion stated, judged
against Spanish.

<a id="l1"></a>
### L1. A right re-ask takes the miss out of My Mistakes (Run, High)

`PracticeRecord.recordAnswer` (`Shared/PracticeRecord.swift:146-152`) sets
`entry.lastAnswerWasRight = isCorrect` on every answer, and `missedItems()` (`:195-207`) keeps
only entries where it is false. `Quiz.process(proposedAnswer:)` (`Quiz.swift:820-834`) records
each answer and then inserts a re-ask of every missed question, `Quiz.reaskGap` questions later
(`VerbEssentials.reaskPlacement`, `VerbEssentials.swift:173`), and the re-ask's answer is recorded
like any other.

The probe missed the first question of a quiz, tener's ustedes command. `missedItems()` held
`key:tener:yo_presente`. It answered the rest right, the re-ask among them, and `missedItems()`
was empty. So a learner who finishes her rounds finds My Mistakes almost always empty: only a miss
whose re-ask is also missed, a quit before the re-ask, or a challenge question stays. The worst
case is the round's last question, whose re-ask is the very next thing asked (Run: question 10
missed, question 11 its re-ask), one tap after the correction showed the answer.

T3.2's rule is "an item leaves the list once answered right". Phase 10's note says "a re-ask is
another answer", Phase 11's says the rule, and nobody tried the two together:
`QuizRecordSessionTests`' test of a mistake leaving involves no re-ask.

**Fix.** Tell `recordAnswer` what kind of answer it records. A right re-ask, and a right second
attempt ([L2](#l2)), leave `lastAnswerWasRight` alone. See [D2](#d2).

**Fixed on `master` (2026-11-28, Phase 2)** as suggested: `PracticeRecord.recordAnswer` takes a
`PracticeRecord.Answer`, and a right re-ask leaves `lastAnswerWasRight` alone.

<a id="l2"></a>
### L2. A diagnosed error, once repaired, counts as right in the record (Run, High)

`Quiz.process` gives a second attempt to a slip or to any diagnosed error (`Quiz.swift:786-796`),
and the final answer is recorded with `isCorrect: result != .noMatch` (`:822`), with no word of
how it was reached. `PracticeStore.recordAnswer`'s comment (`PracticeStore.swift:153-154`) gives
Phase 10's reason: "a slip's right second attempt counts as right, since one letter was all that
stood between the learner and the conjugation." Phase 13 then routed every diagnosis through the
same second attempt, and the comment is no longer the whole truth.

The probe typed "tení" for tener's yo pretérito, was told "That is the regular form, but tener is
irregular in the Pretérito. Try once more.", and typed "tuve". The item went to box 1 with
`lastAnswerWasRight == true`, and nothing reached My Mistakes. With the item due in box 1, the
same exchange would have made it mastered. Every class of diagnosis takes this path: the regular
form, a missing stem change, another tense, another person, the other imperfect subjunctive.

`docs/feature_architecture.md:754` and `:760`, and the plan (`:1782`), still say only that a
slip's second attempt is right.

**Fix.** Record a repaired diagnosis as something other than right. See [D3](#d3). Correct the
comment and the two doc lines either way.

**Fixed on `master` (2026-11-28, Phase 2)** by [D3](#d3): a diagnosis's right repair is
`.repairedDiagnosis`, which starts the item over and stands missed. The comment and both doc lines
are corrected.

<a id="l3"></a>
### L3. A review never asks the form that was missed (Run, High)

One key conjugation stands for dozens of cells: `PracticeItem.Key.init(tense:)`
(`PracticeItemMapping.swift:121-136`) sends the whole presente, the presente de subjuntivo, both
imperatives, and the imperfecto to the yo presente. A review of the item, in Review, in My
Mistakes, and among the default quiz's due items, asks the first askable irregular cell built on
the key, and `Key.cells` puts the key's own cell first (`:140-147`; `QuizDraw.recordQuestions`,
`QuizDueItems.swift:51`). The record keeps no note of which cell was missed.

The probe recorded four misses and asked My Mistakes what it would ask:

| Missed | The item | What My Mistakes asks |
|---|---|---|
| tengas (presente de subjuntivo, tú) | `key:tener:yo_presente` | yo tengo |
| era (imperfecto, él) | `key:ser:yo_presente` | yo soy |
| tuvieran (imperfecto de subjuntivo) | `key:tener:yo_preterito` | yo tuve |
| pensamos (presente, nosotros) | `pattern:presente_de_indicativo:fp:ar` | ganar, nosotros |

The learner then answers tengo, which she knows, the mistake leaves the list, and tengas is never
asked again by anything that remembers it. The last row is the boot error: "piensamos" for
pensamos is diagnosed well at the moment ("In pensar, the stem does not change here."), but
pensamos is a regular cell, so the miss is filed under a pattern and reviewed on a wholly regular
verb. That pensar keeps its stem in nosotros is not revisited.

Josh accepted the mapping on 2026-11-22, "accepting that a slip in tienes counts against tengo".
That sentence is about what a miss counts against. What a review then asks was decided in Phase
10's session, to solve a different problem (a key whose own cell is regular), and the consequence
above is in no note.

**Fix.** An optional field on `PracticeRecord.Entry` for the cell last missed, and for a pattern
the verb. Review and My Mistakes ask that cell where the settings allow it, and otherwise draw
among the irregular cells built on the key, as `speedRoundCells` already does, in place of always
the key's own. See [D4](#d4).

**Fixed on `master` (2026-11-28, Phase 2)** as suggested: `PracticeRecord.Entry.lastMissedCell`,
an optional `PracticeRecord.Cell`, keeps the cell and, for a pattern, the verb. The fallback draws
only among the cells that show the key ([D5](#d5)), so that a review's right answer moves it.

<a id="l4"></a>
### L4. An answer credits a key conjugation it never showed (Run, Medium)

The other side of [L3](#l3). Every irregular cell built on a key raises it when answered right.
The probe answered tienes on day 1 and the tú command ten on day 4: `key:tener:yo_presente` was
mastered, in box 2, and the learner never wrote the g of tengo. era on day 1 and eran on day 4
mastered ser's yo presente, which is soy. Mastery, the Speed Round's entry, and the achievements
all read that box.

**Fix.** See [D5](#d5). The option I would choose is Konjugieren's: a wrong answer on any cell
built on the key still sends the item back, and a right one raises it only on a cell that shows
what the key shows, judged by comparing the letters the engine marks irregular in the two forms.

**Fixed on `master` (2026-11-28, Phase 2)** as suggested, by `PracticeItem.mayRaise(_:of:in:)`.
The yo pretérito compares its marked letters but the last, its strong ending, and the other keys
compare all their marked letters, from the same place. A probe over all 4,811 verbs checked it.
How it differed says what it gets wrong.

<a id="l5"></a>
### L5. Revealing the review card twice masters a verb never typed (Run, Medium)

`VerbBrowseReviewCard.reveal()` (`VerbBrowseReviewCard.swift:103`) calls
`PracticeStore.recordReview`, which moves every due item of the card up a box
(`ReviewSchedule.reviewed`, `Shared/ReviewSchedule.swift:44-47`). There is no step at which the
learner says whether she knew them.

The probe looked tener up on day 1, revealed its card on day 2, and revealed it again on day 5.
All three of tener's key conjugations were mastered and among the Speed Round's items, and a
reviewer reports that achievement progress is sent on each reveal. Phase 16 decided that
recognizing a form "is no evidence of producing it" and moves nothing. A reveal is weaker
evidence than that. The card's rule comes from browse Phase 15, before the box meant anything but
a due date.

**Dismissing the card hides its items from today's Review** (Run). `dismiss()` (`:120`) snoozes
an unrevealed card's due items to tomorrow. The probe had three items due, dismissed the card,
and had none: they left today's Review count and today's daily session too.

**Fix.** See [D6](#d6).

**Fixed on `master` (2026-11-28, Phase 3)** as D6 says: `ReviewSchedule.revealed(at:calendar:)`
raises a due item to the second box at most and reschedules one there or above at its own box, and
the reveal no longer reports achievements. A dismissal before the reveal leaves the items due and
hides the card for the rest of the day, for every verb, by a day kept apart from the record
(`PracticeStore.dismissCard(at:)`, under `reviewCardDismissal`).

<a id="l6"></a>
### L6. Opening a verb's page erases what the quiz recorded about it (Run, Medium)

`VerbView.send(_:)` (`VerbView.swift:211-218`) calls `Current.practice.recordLookup` for every
visit whose source is not `resume`, and `PracticeStore.recordLookup` (`PracticeStore.swift:165-172`)
sends all of the verb's key conjugations back to the first box unless the source is the review
card. The probe put tener's yo presente in box 3 and opened the page from a correction, the
widget, a related verb, and search: box 0 each time.

"A lookup suggests the verb was forgotten" was set for the browse plan, before anything read the
box as mastery, and the browse review recorded the widget's case as a cost of that decision. The
consequences as built:

- A mastered verb opened to read its etymology, or because the widget showed it, loses its
  mastery, leaves the Speed Round (which can lock again below five items), and needs two right
  answers a key over four or more days to return.
- A miss of tuve already resets that key. Tapping the correction's own link to the verb then
  resets tengo and tendré as well.
- Test Me can never promote. Opening the page puts the items in box 0, due tomorrow, so three
  right answers find nothing due and change nothing.
- A learner who consults a verb more often than its interval can never master it.

**Fix.** See [D7](#d7).

**Fixed on `master` (2026-11-28, Phase 3)** as D7 says. `VerbDestination.restartsPractice(arrivingFrom:)`
names the three search routes (`search`, `searchGuess`, `lookup`) in an exhaustive switch; every
other open enters only the verb's new items.

<a id="l7"></a>
### L7. The quiz asks commands that nobody gives (Run, Medium)

Nothing in the draw knows that some verbs are not commanded. `QuizDraw.coreVerbs`
(`QuizDraw.swift:30`) holds haber, the draw guarantees two core questions a round, and every
command cell takes any verb of the band. At Beginner two of the pool's five weights are the
imperativo positivo ([L8](#l8)).

The probe drew 200 Beginner rounds in the Latin America region. **66 of them, a third, asked a
command of haber, poder, deber, parecer, existir, querer, saber, ocurrir, or resultar.** The
commonest were haber's: "(tú) ¡he!" 16 times, "(ustedes) ¡hayan!" 12, "(usted) ¡haya!" 7. Others:
"(usted) ¡deba!", "(tú) ¡puede!", "(ustedes) ¡existan!", "(tú) ¡parece!", "(usted) ¡ocurra!". The
first question of the round I started in the app to check [C1](#c1) was "haber, imperativo
positivo, 3S". The daily challenge and the quiz widget draw through the same `QuizDraw`, so they
inherit it.

The research report criticized Conjuguer for exactly this ("it can ask for the imperative of
faillir and for persons of falloir that do not exist"). Phase 4 foresaw restricted cells ("the
generator must draw a verb that fits the cell") and decided only the condicional's.

Spanish is not German here. The engine already knows the truly defective verbs (abolir, llover),
and forms such as sepa and quiera are real commands ("sepan que…"). The list is one of usage, and
it is Josh's to rule on.

**Fix.** A list of verbs whose commands the quiz does not ask, honored wherever a question is
drawn (`QuizDraw.questions`, `recordQuestions`, the Speed Round's draw, and so the challenge and
the widget), and haber out of the core role in a command cell. See [D11](#d11).

**Fixed on `master` (2026-11-28, Phase 5)**, as suggested: `QuizDraw.uncommandedVerbs`, 45 verbs
Josh reviewed, and `QuizDraw.asks(_:in:)`, which every draw consults.

<a id="l8"></a>
### L8. The weights do not follow use within a level (Run, Medium)

`QuizPoolEntry.weight` (`QuizLevel.swift:162-172`) is fixed per tense at every level. What a
learner meets, against the shares `docs/tense_frequency.md` measured:

| Level | What the weights give | Measured |
|---|---|---|
| Beginner (presente 3, commands 2) | Commands are 40% of every round (Run: 811 of 2,000 questions) | The imperativo positivo is 1.2% of verb words, the presente 42.9% |
| Intermediate (total weight 23) | Commands are 4 of 23, 17%. The imperativo negativo weighs 2, as the presente de subjuntivo and the futuro do | The imperativo negativo is 0.1% |
| Advanced (total 34; Run over 900 questions) | The two imperfectos de subjuntivo are 11%, against the presente de subjuntivo's 6%. The nine compound tenses are 27%. The futuro de subjuntivo, its perfecto, and the pretérito anterior are 8% | The two imperfectos de subjuntivo are about 2.4% together, the presente de subjuntivo 9.4% |

Josh chose the weights on 2026-11-23, and Phase 4's note records a Beginner quiz of "eighteen
presentes and twelve commands". What the note does not weigh is that a level with two tenses
turns a weight of 2 into two questions in five. The two imperfectos de subjuntivo are one tense
written two ways, and each takes a tense's weight. Phase 4 also records that the *Plan curricular
del Instituto Cervantes* was never checked, because its site was down that day ([G4](#g4)).

**Fix.** See [D12](#d12).

**Fixed on `master` (2026-11-28, Phase 5)**, as D12 says, after the *Plan curricular* comparison,
which also moved the futuro perfecto from Intermediate to Advanced. Commands are now 25% of
Beginner, 7% of Elementary, 10% of Intermediate, and 7% of Advanced; the two imperfectos de
subjuntivo together weigh what the presente de subjuntivo does.

<a id="l9"></a>
### L9. Verb Essentials and Verb Models never ask where the -ir stem changers are irregular (Run, Medium)

`VerbEssentials.questions(for:)` (`VerbEssentials.swift:36-38`) asks the four key cells, and
`ModelPracticeGroup.items` (`ModelPractice.swift:38-48`) keeps a key only when its own cell is
irregular. For pedir, seguir, sentir, dormir, servir, morir, construir, and oír the yo pretérito
is regular (pedí, dormí, construí). The probe:

- Verb Essentials asks pedir for pido, pedí, pediré, pedido. The pedí blank records
  `pattern:preterito:fs:ir`. pidió, pidieron, pidiera, and pidiendo are never asked.
- A model's "known" counts only the yo presente for these models: the group items of pedir's
  model are `key:pedir:yo_presente`, `key:servir:yo_presente`, and so on. The mixed round
  therefore cannot tell sentir's model from pensar's.
- A lookup of pedir does schedule `key:pedir:yo_preterito`, and the review card and Review ask
  it as pidió (`PracticeItem.irregularCells(of:builtOn:)`), so the record already knows the item.
  No exercise moves it.

The browse review's G2 corrected the comment that claimed the yo pretérito carries these verbs'
subjunctives. This is that fact's consequence in the two exercises built on the four forms.

**Fix.** Keep the four-form line where it is shown and shared. In the exercises, when a key's own
cell is regular for the verb and an irregular cell is built on the key, ask the first such cell
(él pidió), with the row naming the person, and count that item in the model's group. See
[D16](#d16).

**Fixed on `master` (2026-11-28, Phase 7).** `VerbEssentials.blanks(for:allows:)` asks, for a key
whose own cell is regular, the irregular cell of the key's own tense, the third person singular
first, in a person the settings allow: pidió, durmió, construyó, and oyó (not oíste, the first
irregular cell in the table's order, which is only an accent). The search stays in the key's own
tense, so buscar's busco is not traded for busque. `ModelPracticeGroup.items` counts that item and
is stored, and a model is known at half of each key's items, so pedir's and dormir's are not known
by their presente alone. The verbs whose only change is a lost i (bulló) now have something to
ask, which brings four models into Verb Models.

<a id="l10"></a>
### L10. The slip rule calls some grammatical errors typing slips (Run, Medium)

`QuizQuestion.isSlip` (`AnswerSlip.swift:42-55`) calls an answer a slip when it is one edit from
an accepted spelling and is not another cell of the verb. In Spanish most real errors are caught
first by a diagnosis: the probe typed 36 classic errors, and pedió, dormió, podiendo, conoco,
siguo, empezé, quereré, ponido, tenes, and piensamos were each named. Four kinds get through as
"Almost! Try once more.", and under [L2](#l2) a repaired slip is a right answer in the record:

- **The j-stem pretérito.** dijieron for dijeron, trajieron, tradujieron. That these verbs take
  -eron is the rule being learned, and the error is one inserted letter.
- **The analogical -s.** hablastes for hablaste.
- **The y of oír and its kin.** oies for oyes. `endingIBecomesY` is diagnosed for leió and not
  here.
- **The four-letter minimum counts the frame's words.** `AnswerSlip.isSlip` (`:29`) counts the
  letters of the composed answer, "no" and a reflexive pronoun included. "ds" typed into
  `(tú) ¡no [ ]!` for no des is a slip, though the learner wrote two letters and "sot" for soy is
  refused for being too short.

Three smaller holes nearby (Run): a grave accent is not an accent ("sè" for sé is not a slip,
because `bareMarks` lacks U+0300); a trailing period is a wrong letter ("soy." goes to the
correction, since `AnswerFrame.framePunctuation` trims only ¡ ! ¿ ?); and "no arrepientas" typed
into `¡no te [ ]!` is composed as "no te no arrepientas", wrong at once, though "no hables" typed
into `¡no [ ]!` is right.

**Fix.** The minimum counts the blank's own letters, the auxiliary of a compound included and
the frame's words not. Add the grave accent and strip a trailing period. The first three need
new diagnosis lines or a ruling: see [D8](#d8).

**Fixed on `master` (2026-11-28, Phase 4).** As suggested, and the three errors are named under
D8. The minimum is `AnswerSlip.isSlip(_:of:supplied:)`'s, given the frame's words by
`AnswerFrame.suppliedWords`. The grave accent folds in `ConjugationMatch`'s marks, for search's
`.folded` too. A period is trimmed with the frame's punctuation, at either end. The frame's words
typed in their order are not repeated, whichever of them were typed, so "no arrepientas" and "te
arrepientas" both give no te arrepientas.

<a id="l11"></a>
### L11. A reflexive-only verb's command is right without its pronoun (Run, Medium)

`QuizQuestion.shownSpellings` (`QuizQuestion.swift:106-111`) accepts a reflexive-only verb's form
with or without its pronoun. For a finite cell and a negative command the frame supplies the
pronoun, so the bare form cannot even be typed. The affirmative command's frame supplies nothing
(`AnswerFrame.quizFrame`, `AnswerFrame.swift:165-166`), so there the rule accepts a form Spanish
does not have. The probe:

- atreverse, tú command: "atreve" earns 10 points. So do "queja" and "arrepiente".
- "atrevte", a typo of either, is corrected to "atreve", because `difference(from:)` shows the
  nearest accepted spelling. The correction teaches the wrong form.

These verbs are asked: atrever ranks 406, quejar 590, arrepentir 818. The bare gerund
(arrepintiendo) is fine, since me estoy arrepintiendo is Spanish. The variant audit's row 13
rests on "the quiz asks no pronominal verb", which was true when it was written.

**Fix.** In `shownSpellings`, add the bare form only where the frame supplies the pronoun or the
form is a gerundio. See [D9](#d9).

**Fixed on `master` (2026-11-28, Phase 4).** As suggested, judged by the reflexive-only quiz frame's
supplied words. The diagnoser's constructions also leave out the bare form in the affirmative
command, or "arrepiente" was told its stem change was missing, and the match against another cell
takes a reflexive-only verb's cells only with their pronoun, or "atreve" was "the presente (él)".

<a id="l12"></a>
### L12. Some diagnoses name the wrong lesson (Run, Low)

Phase 13's rule was "a wrong diagnosis is worse than none". None of these lines is false. Each
points away from what the learner needs.

- **dice, tiene, viene for the tú command.** `AnswerDiagnoser.regularForm()`
  (`AnswerDiagnosis.swift:258-268`) builds the regular form from a model with no features, which
  for decir is "dece". So "dice" for di gets "That is the form of the Presente de Indicativo
  (él).", while "hace" for haz and "pone" for pon get "That is the regular form, but hacer is
  irregular in the Imperativo Positivo." It is one error, the textbook rule that the tú command is
  the él presente. The doc comment on `diagnosis(of:)` (`:96-99`) and
  `docs/feature_architecture.md:993` both say dice gets the regular-form line.
- **A dropped accent that lands on a rare tense.** "hablare" for hablaré gets "That is the form
  of the Futuro de Subjuntivo.", at Elementary, which never shows that tense. "hablara" for
  hablará gets "That is the form of the Imperfecto de Subjuntivo 1." The lesson is the accent.
- **"esta" for está** gets "That is the regular form, but estar is irregular in the Presente de
  Indicativo." The learner dropped an accent.

**Fix.** In `regularForm()`, also count the form built with only the spelling and stem-vowel
features as regular. For the accent cases, see [D10](#d10).

**Fixed on `master` (2026-11-28, Phase 4).** dice, tiene, and viene get the line hace gets, and the
comment on `diagnosis(of:askedTenses:)` and `docs/feature_architecture.md` now say why. hablare and
hablara are ruled under D10. esta for está, which D10 did not rule, is now "Almost!": the
regular-form line is never said of an answer right but for its accents.

<a id="l13"></a>
### L13. "vayamos" is marked wrong for ir's nosotros command (Run, Low)

The engine gives ir's nosotros command as vamos. The probe typed "vayamos" and was told "That is
the form of the Presente de Subjuntivo." Both are standard as the exhortation, and the negative
is no vayamos. `plans/pedagogy_variant_audit.md` did not cover it. Phase 0's aim was to stop
marking correct Spanish wrong.

Also for a ruling: "que hable" typed for a presente de subjuntivo is wrong at once, with no
second attempt, though many courses drill the subjunctive behind que. A subject pronoun in the
same place is forgiven.

**Fix.** See [D10](#d10).

**Fixed on `master` (2026-11-28, Phase 4).** vayamos is accepted, and a leading que is forgiven
before the subjunctive tenses. See D10.

<a id="l14"></a>
### L14. A round can ask the same question twice (Run, Medium)

Two paths, and two neighbors.

- **Due items.** `Quiz.draw` (`Quiz.swift:464-466`) draws the due questions and the mixed
  questions apart, and neither knows of the other. With three core verbs due at Beginner, the
  probe found the same verb, tense, and person twice in 21 of 200 rounds. The second asking is
  trivial, and if the first was wrong it clears the mistake ([L1](#l1)).
- **Small scopes.** `scopedQuestions` fills a round of ten by repeating
  (`allowingRepeat: true`, `Quiz.swift:599`). A collection's quiz over ser's model, one verb, at
  Beginner repeated a question in 50 of 50 rounds, and so did abolir's model of four verbs. A
  re-ask can add a third asking.
- **The last question's re-ask comes next** (Run). `reaskPlacement` is
  `min(index + 1 + reaskGap, questions.count)`, so a miss on question 10 is re-asked at once, and
  on question 9 after one other. That follows the design, re-asked before the results, and for
  those two questions it tests only what the correction just showed.
- **Submitting the same answer again spends the second attempt** (Read). After "Try once more.",
  Check stays enabled and Return still submits (`QuizView.swift:859-871`), and `Quiz.process`
  grades the unchanged text as the second attempt (`:786-801`). A double tap goes straight to the
  correction and a re-ask.

**Fix.** Draw without replacement over verb, tense, and person within a round, the due items
included, and across a session's rounds while unasked questions remain. Ignore a second attempt
equal to the first, with the line announced again. What a scope with fewer than ten distinct
questions does is [D14](#d14).

**Fixed on `master` (2026-11-28, Phase 6)** as D14 says. A question is its verb and cell
(`QuizQuestion.Key`). The default round's due items and choice take slots of the draw, which
avoids every question placed or drawn (`QuizDraw.round(cells:band:placing:excluding:using:)`);
`scopedQuestions` never repeats a question in a round, so ser's model at Beginner asks its eight
or nine; and Ten More excludes the session's questions while others fit, then fills the round with
them. `Quiz.canContinue` offers Ten More over chosen verbs only while one of their questions is
unasked. A second attempt the same as the first, spacing and case aside, returns nil and changes
nothing, typed or in Name the Form. The re-ask's placement is unchanged, as the phase said.

<a id="l15"></a>
### L15. What a ranked round holds (Run for the mix, Read for the rest; Low)

- **The mix is promised for ten and made for nine.** From Elementary up every default round has a
  choice question, so the mixed draw is nine and `cells.count / 2` is four. The probe's 200 rounds
  a level: Beginner has five irregular questions of ten, and the other three levels have exactly
  four of nine typed questions, every round. `docs/feature_architecture.md` § Quiz says the counts
  are exact "at thirty questions or ten", and `QuizVerbMixTests.aTenQuestionQuizMixesToo` accepts
  half "rounded either way". Due items take up to three more slots outside the mix.
- **A ranked round mixes in the learner's own due items.** `QuizScope.mixesDueItems` is
  `isRanked` (`QuizScope.swift:188-190`). A learner with three items due answers three of her own
  weak points in the round that posts to the level's board and sets her best, while
  `mixesChoiceQuestions`' comment says the choice is there "so that every ranked round of a level
  asks the same mix".
- **A choice of two is 10 of a ranked round's 100 points**, from about fifteen items a level and
  region, with nothing remembered across sessions.

**Fix.** See [D15](#d15), then correct the doc to say what holds.

**Fixed on `master` (2026-11-28, Phase 6)** as D15 says. `QuizDraw.round` draws ten slots; the
choice and, from Ten More on, the due items take slots of their verb's role that could have held
their irregularity, and count toward the half and the fifth. Every ranked round now asks exactly
five irregular questions of ten, the choice included, and Advanced exactly two verbs beyond the
1,000. The first round mixes in no due item. The choice keeps its ten points.

<a id="l16"></a>
### L16. The daily challenge is not taken once, and not the same for everyone (Run, Medium)

- **A quit challenge can be taken again with its answers seen.** `PracticeStore.recordChallenge`
  is called only from `Quiz.finish()` (`Quiz.swift:1000-1002`). The probe answered four of five
  questions wrongly, each correction showing its answer, and quit. Nothing was kept, the second
  start asked the same five in the same order, and the shared text then reports 50 of 50. The
  string under the row says "Take it once". Phase 23's session decided this without asking.
- **A vos learner's challenge is easier.** `DailyChallenge.questions(for:secondSingular:)`
  (`DailyChallenge.swift:155-163`) turns a tú cell into the same verb's vos cell, and the draw's
  balance is made for tú. vos forms of stem changers and of the short commands are regular
  (incluye and incluí, haz and hacé, atente and atenete). Over sixty Beginner days from
  2026-11-24 the probe found the two challenges differing in irregular questions on 29 days, and
  on 26 the vos challenge had fewer than the two irregular questions the tú one always has. At the
  other levels it is 5 to 7 days in 60. Two friends then compare scores over different questions.
- **Tomorrow's can be previewed.** `DailyChallengeRequest` (`:319-344`) accepts any date, so a
  hand-made link opens tomorrow's challenge and marks it taken (Run).
- **Twelve results.** `recordChallenge` keeps the last twelve (`PracticeStore.swift:146`). Twelve
  challenges opened from links push today's out, and today's can then be taken again. The
  comment on `challengeResults` says forgetting one "would let its challenge be taken again"
  (Reviewer).
- **A stale row.** `QuizView.challengeRow` (`:615-630`) computes the key when the hub renders and
  its button captures it. Left open across midnight, the row starts yesterday's challenge (Read).
- **Across versions.** The draw uses the standard library's sampling over the verb list, so two
  app versions can draw different challenges for one link. `DailyChallenge.draw`'s comment and
  `docs/feature_architecture.md:1753` say so. The link does not, and the string says "the same
  for everyone today".

**Fix.** See [D18](#d18).

**Fixed on `master` (2026-11-29, Phase 8)** as D18 rules. Each answer keeps the challenge's
result as it stands, the unanswered questions counted wrong, so a quit or an app left during one
leaves it taken, and `Quiz.start` refuses a taken challenge. The draw admits no tú cell whose vos
form differs in irregularity. A link carries `version`, `DailyChallenge.contentVersion`, and a link
from another version opens a note before its challenge. The store keeps one result a key, up to
400, dropping the earliest days; a link to a day that has begun nowhere starts nothing and says so
(Josh's ruling of 2026-11-29, under D18); the hub's row
reads its key at the tap; and a taken challenge's link shows its result with Share Result. The
challenge's path samples through `SeededSampling`, not the standard library.

<a id="l17"></a>
### L17. The Speed Round's clock counts ticks, not time (Read; the scrolling part Suspected, Medium)

`Quiz.startTimer` (`Quiz.swift:1074-1081`) schedules a repeating one-second `Timer`, and
`clockTicked` adds one to `elapsedTime` (`:1085-1093`). The round ends when sixty ticks have
arrived.

- **Leaving the app pauses the minute** (Read). Nothing in `QuizView` watches the scene's phase.
  A suspended app's timer does not fire, so a learner who leaves to look an answer up comes back
  to the same second.
- **Scrolling** (Suspected). `Timer.scheduledTimer` runs in the run loop's default mode, which
  does not fire while a scroll view is being dragged, and the question sits in a `ScrollView`
  (`QuizView.swift:793-794`). The unchecked step is holding a finger on the card during a round
  and watching the time left.
- **The model starts a round with too few items** (Run). `SpeedRound.minimumMasteredCount` is
  enforced only by the hub's row. `Quiz.start(scope: .speedRound())` started with three.
- **Every quiz redraws once a second** (Reviewer). `.onChange(of: quiz.speedRoundSecondsLeft)`
  (`QuizView.swift:166`) reads `elapsedTime` in `body` for every kind of quiz, with the clock
  hidden too.

**Fix.** Keep a deadline as a `Date` read from the injected clock, and let the timer only refresh
the display, in the common run-loop modes. Enforce the minimum in `Quiz.start`. What leaving the
app should do is [D19](#d19).

**Fixed on `master` (2026-11-29, Phase 9)** as suggested. The scrolling part was confirmed before
the fix took effect: with the timer put back in the default mode, a Speed Round at the largest text
size, whose card overflows the screen, read "Time left: 0:47" through an eight-second hold. At the
default size the card fits, and the scroll view, which bounces only by size, tracks no drag, so a
hold there never showed it. Leaving the app does not pause the minute ([D19](#d19)), and the
`.onChange` on the seconds moved onto the Speed Round's own strip.

<a id="l18"></a>
### L18. Complete the Sentence names the tense, so the sentence need not be read (Read, Medium)

`QuizView.questionCard` (`:1043-1050`) shows the tense under the verb for a sentence, and
`answerSection` (`:984-990`) shows the English line from the start. "Quiero que me [ ]" with
"decir · presente de subjuntivo" can be answered without reading quiero que. The plan's own case
for T5.5 in Spanish was that a subjunctive trigger is a sentence's whole reason for its tense.
The sentence still decides the person and gives the verb a meaning. Phase 18 holds a choice
question's English until the choice, because English aspect gives the answer away. Here the
English is harmless only because the tense is already shown.

Hiding the label is not free: a reviewer found blanks that then admit a second tense (anunciaría
or anunciará), so it needs a flag or alternates per sentence.

**Fix.** See [D17](#d17).

**Recorded on `master` (2026-11-28, Phase 7), not built, as D17 says.**
[`plans/gap_sentences_next_batch.md`](gap_sentences_next_batch.md) asks the next batch to flag the
sentences whose context forces their tense, hide the tense there, move the English to after the
answer, and read each flagged sentence for a second answer.

<a id="l19"></a>
### L19. Advanced draws nearly half its verbs from beyond the 1,000 most frequent (Run, Low)

`QuizLevel.advanced.band` is nil, every verb, and `QuizDraw` draws uniformly within a band. Of 900
Advanced questions the probe drew, 421 asked a verb ranked beyond 1,000 and 175 one beyond 3,000:
desmoralizar, detraer, agriar, pormenorizar, retrotraer. A learner migrated from Difficult, which
drew from curated common verbs, now meets these in half her questions. T2.1's aim was to draw
from what is used. The ladder gave Advanced "the whole corpus, by choice", and the choice of a
uniform draw over it was not weighed.

**Fix.** See [D13](#d13).

**Fixed on `master` (2026-11-28, Phase 5).** A draw over every verb gives a fifth of its slots
(two of ten, one of five) a verb beyond the 1,000 most frequent and the rest a verb within them,
as a reach assigned with the slots' roles. A record's pattern over every verb draws its verb from
the 1,000.

<a id="l20"></a>
### L20. Two lines promise a review the learner will not get (Reviewer, Low)

- **The reminder.** `DailyReminderPlan.reminders` (`DailyReminder.swift:73`) counts every due
  item the settings allow: "Your daily session is ready, with 30 conjugations due for review."
  The daily session asks only due items the level asks and the band holds, ten at most
  (`Quiz.draw`, `:459-462`).
- **The Review row.** "The next review is tomorrow" comes from `PracticeRecord.nextDue(after:)`
  (`:210-212`), over every entry. The count beside it filters by `QuizDraw.canAsk`. A vosotros
  pattern missed in Spain, with the region since set to Latin America, makes the row promise a
  review that tomorrow is empty.

**Fix.** One function answers "would this session ask this item", and both lines count with it.

**Fixed on `master` (2026-11-29, Phase 9)** with `QuizDraw.recordAsks`, which `recordQuestions` now
uses for its own key-conjugation cells, so the line and the draw cannot drift apart. The reminder
counts the due items in the level's cells and band, a round's length at most; the Review row's next
review is `Quiz.daysUntilNextReview()`. `QuizDraw.canAsk` stays for the Speed Round, which asks a
mastered key conjugation's cells without requiring that they show the key.

<a id="l21"></a>
### L21. Small points in the authored content and its screens (Low)

- **`querer.imperfectoDeSubjuntivo1.1`** (Run). "Buenas noches, {quisiera} una mesa para dos, por
  favor." accepts "quisiese" for full points, because a sentence accepts either imperfect
  subjunctive (`QuizQuestion.shownSpellings`, `:119-124`). The courtesy quisiera does not
  alternate with -se. A reviewer's script found it is the only -ra sentence with no trigger
  before its blank.
- **`pretender.pluscuamperfectoDeIndicativo.1`** (Reviewer). "Yo {había pretendido} llegar
  temprano, pero había mucho tráfico." A speaker would say pretendía.
- **`Choice.reasonNegativeCommand`** (Read) is circular: "A negative command takes the imperativo
  negativo, never the presente de indicativo." The diagnosis line says it better: negative
  commands use the subjunctive.
- **A choice's row in the results** (Reviewer). `Quiz.submitChoice` (`:935-936`) stores the
  chosen form without the frame's words and the right one with them, so the row reads "Your
  Answer: hablas · Correct Answer: no hables", and shows neither sentence. A sentence's row names
  "Imperfecto de Subjuntivo 1" (`ResultsView.swift:321`) where the card said imperfecto de
  subjuntivo and -se was accepted.
- **Name the Form shows the red letters** (Reviewer). The prompt is the engine's marked form, so
  it tells the learner that the form is irregular and where, which a reader never sees.
- **The pools are thin at the bottom** (Script). At Beginner 76 of 100 verbs have one sentence,
  and at Elementary 199 of 299. A level and region have about fifteen choices. The next batch
  should lean there.
- **Phase 18's note** says three choice items are second person. Four are.

**Fixed on `master` (2026-11-28, Phase 7)**, but for the pools and Phase 18's count, which
[`plans/gap_sentences_next_batch.md`](gap_sentences_next_batch.md) carries. querer's sentence is
now a si clause, so either imperfect subjunctive is right in it, and a test requires que, si, or
ojalá before every imperfect subjunctive's blank. pretender's pluperfect is now reported speech.
Both are drafts until Josh approves them. The negative command's reason now says why: "A negative
command, the imperativo negativo, is built on the subjunctive, never on the presente de
indicativo." A choice's results row shows the chosen and the right sentence, and a sentence's row
names its tense as the card did. **Name the Form's red letters:** Josh chose on 2026-11-28 that the
prompt is plain while the learner answers and shows its red letters once the answer is checked.

## Correctness

<a id="c1"></a>
### C1. A quiz link over the results starts a quiz beneath them (Run, High)

`QuizView`'s handler for `router.pendingQuizStart` (`QuizView.swift:124-131`) calls
`startQuiz(scope:)` whenever no quiz is in progress. `startQuiz` (`:1250-1262`) resets
`navigationPath` and never sets `showingResults = false`, and the results are pushed with
`.navigationDestination(isPresented: $showingResults)`, which is not part of the path. The daily
session's and the challenge's handlers both check `showingResults` and call `startFromResults`.
This one does not.

In the app: I finished a challenge, and on its results ran
`xcrun simctl openurl 6318CA93-7FB5-4E19-B318-915010531F76 conjugar://quiz/start`. The gun
sounded and the results stayed. They now read "Correct: 0 / 10" over ten rows, each a red ✕, each
naming a question of the quiz that had just started underneath with its clock running:
`ResultsView.resultRow` (`ResultsView.swift:289-291`) takes an unanswered question for a miss.

A learner reaches this in two taps. The quiz's Live Activity ends with the default dismissal
policy (`LiveActivitiesReal.swift:41`), so it stays on the Lock Screen for up to four hours after
a round, and its `widgetURL` is `quiz/start` (`QuizLiveActivity.swift:56`). The Quick Quiz
control and the Start a Quiz shortcut send the same link.

**Fix.** Route `pendingQuizStart` through `startFromResults` when the results are up, as the
other two handlers do. Better, one pure function decides what each of the three requests does
given the quiz's state, the results, and a taken challenge, with a test. See [C10](#c10) for the
activity.

**Fixed on `master`, 2026-11-28, Phase 1,** as suggested: `QuizLinkAction.action(for:isQuizInProgress:isShowingResults:isChallengeTaken:)`
decides all three requests, and a start over the results pops them first. A sheet's quiz is not one
of its inputs, because `AppRouter` holds the link until the sheet closes, so the tab never sees it.

<a id="c2"></a>
### C2. A link can tear down a quiz running in a sheet (Run for the router and the model; the dismissal Read, Medium)

`QuizSheet`'s comment (`QuizSheet.swift:13-15`) and `docs/feature_architecture.md` § Test Me say
that every quiz started in the sheet "ends with `quitQuiz` or `completeQuiz`".
`interactiveDismissDisabled` stops only a swipe. Three paths end one without either:

- **A practice set.** `AppRouter.handle(url:)` (`AppRouter.swift:138-139`) clears
  `pendingPracticeSet` for any link that resolves, which dismisses the set's sheet
  (`MainTabView.swift:121`) and the quiz sheet nested in it (`PracticeSetView.swift:62-66`). The
  probe confirmed the router's half: a `verb/hablar` link cleared a waiting set. A reminder's tap
  or a widget does the same to a student mid-question.
- **A model's practice from the hub.** The sheet is hosted by `ModelPracticeCard`
  (`ModelPracticeCard.swift:93-95`) inside `ModelPracticeListView`, which is pushed on the Quiz
  tab's path. A `quiz/start` or `quiz/daily` link makes `startQuiz` reset that path (`:1261`),
  which pops the sheet's host.
- **Test Me on another tab** (Suspected). A `quiz/start` link switches to the Quiz tab and starts
  its quiz, with gun, clock, and Live Activity. Whether SwiftUI keeps the other tab's sheet up
  across the switch is the unchecked step.

What is left behind (Run): the probe dropped a started quiz without quitting it. Its
`QuizAbandonment` entry stayed, so the next launch sends `abandonQuiz` as though the app had been
left, and its clock was still running. `Quiz` has no `deinit`, so nothing ever invalidates the
repeating timer.

Josh decided on 2026-11-24 not to fix the reverse case, a set's link dropped while another sheet
is up. These were not part of that decision.

**Fix.** See [D1](#d1). Whatever he chooses, a quiz in a sheet that goes away while in progress
quits properly (`quitQuiz`, the entry cleared, the timer stopped), and the comment and the doc
say what is then true.

**Fixed on `master`, 2026-11-28, Phase 1,** by D1's (a), more widely than its wording: while a
`QuizSheet` is on screen, `AppRouter` holds every link, not only the three quiz links and a
practice set's, and opens them in order when the last such sheet closes. A search link would
otherwise pop Test Me's verb page, and a verb link would clear a practice set mid-quiz. The hold
lasts until the sheet closes rather than until its quiz ends, so that a held quiz link does not
start the tab's quiz beneath results still showing in the sheet. Command-F does nothing while such
a sheet is up. A sheet that goes away mid-quiz all the same quits through `Quiz.quit(reportingTo:)`,
and `Quiz` stops its timer in an isolated `deinit`. Test Me on another tab, the Suspected case, is
moot: the link that would switch tabs now waits.

<a id="c3"></a>
### C3. A daily session that crosses midnight counts for the day it ends (Run, Medium)

`Quiz.finish()` records the session at `now()` (`Quiz.swift:996-999`). The probe began a session
at 23:58 on the 23rd and finished it at 00:02: it was keyed to the 24th. The day it was begun on
reads as missed, and if that session was the second of a repair, the streak is lost. Finishing in
the last minutes of a day is how people keep streaks.

**Fix.** Record the session for the day it began.

**Fixed on `master` (2026-11-29, Phase 9)** as suggested, at the session's start read from the
injected clock.

<a id="c4"></a>
### C4. The quiz's injected clock reaches only part of the quiz (Read, Medium)

`Quiz` takes `now: () -> Date` and uses it for the default round's due items (`Quiz.swift:470`)
and the streak (`:997-998`). Everything else reads the wall clock: `practice.recordAnswer`
(`:822`, through its `at: .now` default), a record session's items (`:446`), `canContinue`
(`:212`), `askableCount` (`:217`), `startDate` (`:724`), `durationBand` (`:198`), and
`LastQuizResult`'s date.

In the app the two clocks agree. In a test they do not, so no test can ask whether a miss on day
0 is due in day 1's session. `DailySessionTests`' repair across four days sets its clock to four
dates and records every answer in the real present.

**Fix.** Pass `now()` to each. The fixes for [L1](#l1) to [L4](#l4) need this to be tested
honestly, so it belongs to their phase.

**Fixed on `master` (2026-11-28, Phase 2)** as suggested. `QuizRecordSession.items(from:at:)` no
longer defaults its date, and `Quiz.askableCount(for:)` lost its `at:`.

<a id="c5"></a>
### C5. A shared practice set: what comes in, what goes out, and its QR code (Run, Low)

- **An incoming list is not capped.** `PracticeSet.maximumListCount` (100) applies only in
  `init(sharing:level:myVerbs:)`. `PracticeSet.init?(url:)` (`PracticeSet.swift:43-61`) keeps
  every known infinitive. The probe opened a link of 500: all 500 were kept, Keep stores them, and
  the set's own QR code is then nil, at which `PracticeSetQRView` shows nothing.
- **A link names its own source.** `AppRouter.handle(url:)` takes `source` from the link, so a
  set's link carrying `source=tab` reports the Quiz tab on `viewPracticeSet` and on the quiz's
  signals (Run).
- **The cap does not keep the code coarse.** The comment on `maximumListCount` says it keeps "a
  projected QR code coarse enough to scan from the back of a classroom", and `QRCode`'s says a
  hundred verbs fit "well inside its capacity". The probe measured, at the medium correction
  level the app uses:

  | List | Link | Modules a side |
  |---|---:|---:|
  | The 100 longest infinitives, every tense | 2,013 bytes | 171, of 177 at most |
  | The 100 most frequent verbs, every tense | 1,272 bytes | 139 |
  | The 100 most frequent verbs, one tense | 814 bytes | 111 |
  | The 30 most frequent verbs, one tense | 250 bytes | 63 |
  | A pattern list (`verbs=goVerbs`), one tense | 67 bytes | 39 |

  `PracticeSetTests.theLongestListFitsACode` checks only that an image came back.
- **A shared My Verbs carries the sharer's recent lookups** (Read). `init(sharing:…)` shares the
  first 100 of My Verbs, which is the starred verbs followed by up to twenty opened lately and
  not starred. A teacher who starred this week's verbs also hands the class whatever else she
  looked up, and the menu says only "My Verbs".

**Fix.** Cap a decoded list. Accept only `sharedLink` and `qrCode` as a set's source. Say so when
no code can be made. See [D23](#d23) for what a shared My Verbs carries and how many verbs a code
holds.

**Fixed on `master` (2026-11-29, Phase 12),** as suggested and as [D23](#d23) rules. Any `source`
but `qrCode` on a set's link, none included, reports `sharedLink`. The worst case is now thirty of
the infinitives longest in a link with every tense: 1,020 bytes, a code 123 modules a side with its
quiet zone, which `theLongestListFitsACode` bounds and reads back.

<a id="c6"></a>
### C6. A choice that asks nothing leaves Start live and silent (Run, Low)

A custom quiz of the presente de subjuntivo over abolir's model (agredir, abolir, transgredir,
balbucir) has no askable cell. The probe: `CustomQuiz.isEmpty` is false, so the tab enables
Start, and `Quiz.start` returns false. On the tab nothing happens. As a practice set, the sheet
opens on `Color.clear` and a Done button (`QuizView.swift:57-62`).

**Fix.** Disable Start with a line that says why, decided by a cheap "has an askable cell" check,
and show the same line in the sheet when a start fails.

**Fixed on `master` (2026-11-28, Phase 7)** as suggested: `Quiz.hasQuestion(in:)` stops at the
first question it finds; the Custom segment and a practice set disable Start and say "The quiz has
nothing to ask of these verbs in these tenses." (El test no tiene nada que preguntar de estos
verbos en estos tiempos.), and a sheet whose start fails says it too.

<a id="c7"></a>
### C7. The reminder's reschedules can overtake one another (Suspected, Medium)

`ReminderSchedulerReal.schedule` (`ReminderSchedulerReal.swift:32-57`) starts a new unstructured
`Task` on each call, which fetches the pending requests, removes the reminder's, and adds the new
ones, awaiting between steps. The time picker's setter fires as it is scrubbed
(`SettingsView.swift:242-246`), and `MainTabView` and `Quiz.finish()` call it too. Two tasks can
interleave, so an older plan's `add` can land after a newer plan's removal. The unchecked step is
the order in which the notification center completes the calls.

Two neighbors (Reviewer): a reminder already delivered today stays in Notification Center after
the session is finished, and Settings' "notifications are off" line (`.task(id: isOnScreen)`,
`SettingsView.swift:58-63`) does not refresh when the learner returns from the Settings app
having allowed them.

**Fix.** The identifiers are deterministic, so remove them by name without the fetch, or keep one
stored task and cancel it before the next. Remove today's delivered reminder on finish. Check
again when the scene becomes active.

**Fixed on `master` (2026-11-29, Phase 9).** Each call's task waits for the one before, and a call
superseded before its turn does nothing, through a new `ReminderCenter` protocol so that a test can
hold the center's calls. A finished daily session removes its day's delivered reminder, and
Settings checks permission whenever it is on screen and the scene becomes active.

<a id="c8"></a>
### C8. Two calendars the code does not mean to use (Run for the streak; the rest Read, Low)

- **The streak's days are named in the learner's calendar system.** `DailyStreak.dayKey`
  (`DailyStreak.swift:142-163`) formats with the calendar it is passed, which is
  `PracticeStore`'s, which is `Calendar.current`. With a Japanese calendar the probe's key was
  `0008-11-23`, and under the Gregorian calendar the next day that streak read as none.
  `Shared/CalendarDay.swift` exists so that a calendar setting cannot move a day, and the
  challenge uses it. The streak and the reminder's identifiers do not.
- **The store keeps the calendar of launch.** `PracticeStore.init(getterSetter:calendar: = .current)`
  stores a snapshot, and `Current.practice` lives for the process. After a change of time zone
  with the app suspended, the streak's and the schedule's days follow the old zone while
  `DailyReminderPlan` and `CalendarDay` read the new one.

**Fix.** Build the streak's keys with `CalendarDay`. Hold `Calendar.autoupdatingCurrent`, and
pass the store's calendar to the reminder's plan.

**Fixed on `master` (2026-11-29, Phase 9)** as suggested. The streak's arithmetic, not only its
keys, runs in the Gregorian calendar of the given calendar's time zone, since a key read back under
a Japanese calendar would name year 2026 of its own era.

<a id="c9"></a>
### C9. The accent keys follow the size class, not the device (Read; the sheet's case Suspected, Medium)

`QuizView` puts the letter keys in the keyboard's toolbar when the width is compact (`:98-103`)
and under the field when it is regular (`:994-996`). The comment gives the reason: iPadOS's
keyboard shows no toolbar items. That is a fact about the device, and the code tests a layout
class. An iPad in Split View, in Slide Over, or in a narrow Stage Manager window is compact, so
its keys go to a toolbar that iPadOS never shows, and the learner has none. `VerbBrowseView`
decides the same question by `UIDevice.current.userInterfaceIdiom` (`:24`).

The unchecked step is whether a `QuizSheet` on an iPad reports a compact width, which would leave
Test Me, a collection's quiz, a model's practice, and a practice set without keys there.

**Fix.** Put the keys under the field on an iPad whatever the width. Check a sheet and a
one-third Split View on "Conjugar iPad Pro 11".

**Fixed on `master` (2026-11-29, Phase 13)** as suggested. `LetterKeysPlacement(idiom:)` decides
by the device, once. The sheet's case was real: on the old code, Test Me's sheet on "Conjugar iPad
Pro 11" showed no keys at all. A key may narrow to 36 points under the field of a narrow window.
On the iPad the narrowest window is 375 points wide, which leaves the keys at 44, under the field,
in the quiz and in Test Me's sheet, so the narrowing is a guard that no window yet reaches.

<a id="c10"></a>
### C10. The Live Activity after a quiz ends (Read, Low)

- `QuizActivityAttributes.ContentState.isFinished` is set and read nowhere in the widget, so a
  finished activity looks like one in progress.
- `LiveActivitiesReal.end` (`:35-42`) uses the default dismissal for a quit too. A quiz quit at
  question 4 leaves "4/10" on the Lock Screen for up to four hours.
- The `widgetURL` is on the Dynamic Island's presentation only (`QuizLiveActivity.swift:56`). A
  tap on the Lock Screen's opens the app on whatever tab was last.
- Its link is `quiz/start`, which starts a new quiz whatever the old one's state ([C1](#c1)).
- `totalQuestions` is `questions.count` (`Quiz.swift:1060`), which counts re-asks, so the
  activity's "of 10" becomes "of 11" at the first miss.

**Fix.** Show the final state when finished, dismiss at once on a quit, link the Lock Screen's
view, and have a finished activity open the Quiz tab without starting anything.

**Fixed on `master`, 2026-11-28, Phase 1,** with a new route, `conjugar://quiz/tab`, which opens
the Quiz tab and starts nothing, as the link of both presentations, in progress or finished. A
finished activity reads "Quiz Finished" / "Test terminado" with a check. `LiveActivities.end` gained
`immediately:`, true for a quit. The count is `questionReached` of `questionCount`, so neither the
question nor the total counts a re-ask.

<a id="c11"></a>
### C11. `Quiz` trusts the view to call it in order (Run, Low)

- `process(proposedAnswer:)` has no guard that the quiz is in progress and not held, which
  `submitChoice` and `continueAfterCorrection` have. The probe called it twice during a held
  correction: two results for one question, and two re-asks.
- It has no guard against a choice question. A typed wrong answer to one inserts a re-ask the app
  never makes (Run), and several tests' drivers answer a choice that way ([T6](#t6)).
- `QuizView.continueAfterCorrection()` (`:1396-1405`) runs the view's `finish()` whenever the
  state is finished, even when the model's own guard returned early. Only the button's
  visibility prevents a second applause and a second `completeQuiz`.
- A quit and a completion are both `QuizState.finished`, and `canContinue` tells them apart by
  `results.count == questions.count` (`:205`).

**Fix.** The guards, a `quit` state of its own, and the three answer paths returning one outcome
that the view switches over. [S1](#s1) describes the shape.

**Fixed on `master`, 2026-11-28, Phase 1,** short of the one outcome, which is left to [S1](#s1) in
Phase 14: `Quiz.acceptsTypedAnswer` guards `process(proposedAnswer:)` (in progress, not held, no
choice, no Name the Form) and the view's submit; `processRecognition(_:)` refuses while held or not
in progress; `continueAfterCorrection()` returns whether it continued, and the view finishes only
then; and `QuizState.quit` is a state of its own, which `canContinue` reads. `stop()` folded into
`quit()`, which now does nothing to a quiz not under way.

<a id="c12"></a>
### C12. Four small stores are replaced silently when they fail to decode (Read, Low)

The browse fixes' C12 made `PracticeStore.init` copy an unreadable practice record aside. The
last result, the level bests, the streak, and the challenge results sit beside it
(`PracticeStore.swift:65-73`), each falling back to empty on a failed decode and overwritten by
the next write. Nothing has shipped, so nothing is at risk today.

Two neighbors (Reviewer): `PracticeStore.reset()` leaves the unreadable-record backup on the
device, an older copy of what the learner just asked to erase, and a review card already on
screen stays after a reset, offering a verb whose schedule is gone.

**Fix.** Back each up as the record is. Add a test that decodes a pinned string of today's format
for each, so that a changed format fails a test and not a learner. Clear the backup on reset, and
have the card choose again.

**Fixed on `master` (2026-11-29, Phase 12),** for the Speed Round's best and the card's dismissal
too, so six values and the record. Reset erases every copy but the challenges' results', since it
keeps those results. The card hides at once after a reset and chooses again on the Verbs tab's next
appearance.

## Privacy

Decision 5: no signal may carry an answer, a score, an accuracy, or a verb. Since 2026-11-24 no
mode sends `score`.

**The audit.** A reviewer read `Analytics.swift`, `AnalyticsReal`, and every call site (50
`signal(name:` calls), and I read `Analytics.swift` and the three quiz signals' call sites
myself. The rule holds at HEAD: `ParameterKey` has no `score` case; `questionNumber` and
`questionCount` exclude re-asks and are absent where a round's length depends on answers
(`QuizScope.sendsQuestionCounts`); the streak band counts days; `tapShareChallenge` carries the
level and never the result; no signal says an achievement was earned or a best beaten; nothing
calls TelemetryDeck outside `AnalyticsReal`. The staged policy's last wording of each bullet
agrees between English and Spanish and covers every signal, key, and value, with the exceptions
under [P5](#p5), and `docs/release.md` § On Release Day applies it. The table of every signal is
in [Phase 11](#phase-11-the-staged-policy-and-the-docs)'s brief, for its session to re-run.

The findings are the edges.

<a id="p1"></a>
### P1. A quiz over a one-verb model names the verb it asks (Read, Medium)

`QuizView.startQuiz` sends `scope.collectionKey` as `collection` (`QuizView.swift:1268-1270`). A
model's key is `model-` and its class, and the browse review's probe counted 29 models that hold
one verb, ser, ir, estar, haber, poder, querer, decir, saber, ver, and dar among them. Three
routes send such a key on `startQuiz`:

- a model page's own Quiz button (`VerbCollectionView.swift`, through `QuizScope.collection`);
- a custom quiz over a model, which `CustomQuizModelList` (`CustomQuizView.swift:117-131`) offers
  for every model, the one-verb ones included (`CustomQuiz.swift:227`);
- a practice set over a model (`PracticeSet.swift:78`).

A model's practice alone is not offered for a one-verb model, so `modelAlone` is safe.
`tapShareCollection` sends the key too.

`docs/feature_architecture.md:106` says "a collection names a list, never a verb", three lines
under its own admission (`:103`) that a one-verb model's key is the verb. The browse fixes' P1
closed this for one signal and one source, and Phase 2's note left the rest as something "Josh
may want to know". It is still undecided.

**Fix.** See [D20](#d20).

**Fixed on `master` (2026-11-29, Phase 10)** by [D20](#d20): `VerbCollection.signalValue(for:source:)`
gives every signal's `collection`, `model` for any model on `startQuiz` and `tapShareCollection`, a
model's key only on `viewCollection`, and nothing from a correction. `QuizScope` carries the
`VerbCollection` in place of `collectionKey`, so no call site reads `key` for a signal.

<a id="p2"></a>
### P2. The browse fix for a correction's link left Share open (Read, Medium)

Phase 2 of the browse fixes made `VerbCollection.signalView` omit the key when the source is a
quiz correction. The page that link opens still shows the model's bar, and `VerbCollectionBar`
(`VerbCollectionView.swift:83-145`) hides only its Quiz button beneath a quiz. Its Share button
is unconditional, and `share()` sends `tapShareCollection` with `collection.key`. So after a
wrong answer, the correction's link and one tap name the model of the verb just missed, which for
29 models is the verb. The note in `docs/privacy_policy_pending.md:390-393` says the leak is
closed.

**Fix.** Carry the request's source to the bar, so that the one rule (no key after a correction)
lives in one place. With [D20](#d20)'s first option the bar sends only the class, which settles
it for models by itself.

**Fixed on `master` (2026-11-29, Phase 10)** as suggested: `VerbCollectionBar` takes its page's
`source`, and `VerbCollection.signalShare(source:)` sends `tapShareCollection` with no `collection`
from a page a correction opened.

<a id="p3"></a>
### P3. A second round of My Mistakes says that more than ten were missed (Run, Low)

A record session sends no counts. But `QuizView.finish()` sends `completeQuiz` for every round,
and `canContinue` offers Ten More only while unasked items remain. The probe gave a learner
fourteen mistakes: the first round asked ten and offered another. A second `completeQuiz` with
`source: mistakes` in one session therefore means more than ten items were missed. The staged
text says such a session does not report "how many questions it has asked".

A weaker neighbor (Reviewer): `duration` is sent for a record session, and a session as long as
the learner's mistakes runs as long as they are many.

**Fix.** See [D21](#d21).

**Fixed on `master` (2026-11-29, Phase 10)** by [D21](#d21): `QuizScope.reportsEveryRound` and
`sendsDuration`, both false for a record session, so its second round sends no `completeQuiz` and
neither `completeQuiz` nor `quitQuiz` carries `duration`.

<a id="p4"></a>
### P4. Some sources exist only after the record says something (Read, Low)

The Speed Round's row is a button only once five items are mastered, a model's Mixed button only
once another model is known, and Review and My Mistakes only with something due or missed. So
`startQuiz` with `source: speedRound` says at least five items are mastered, and `modelMixed`
that a model is known. Phase 2's note accepted `quizCorrection` as a surface. These were never
put to Josh for Conjugar. See [D22](#d22).

**Settled on `master` (2026-11-29, Phase 10)** by [D22](#d22): the four stay as surfaces, and the
staged section of Phase 10 says so. Phase 11 records the ruling in the pending file's notes.

<a id="p5"></a>
### P5. The staged policy against the code (Read, Low)

- **The progress bullet says more is sent than is.** Its last wording
  (`docs/privacy_policy_pending.md:706`, Spanish `:732`) excepts only "a review or a practice of
  your mistakes". The code also sends no `questionNumber` for a model's mixed practice or the
  Speed Round. Phases 15 and 20 rewrote the score bullet and not this one.
- **"(but not which ones)."** The quiz-lifecycle bullet's last wording (`:1196`, Spanish `:1222`)
  says that for a custom quiz or a practice set the app records whether it chooses tenses, verbs,
  or both, "(but not which ones)". A custom quiz or a set over a pattern list or a model sends
  which, as the clause before it says of "a quiz over a collection or a verb model". The two
  clauses read as contradicting each other. The fix follows [D20](#d20)'s answer.
- **`abandonQuiz` carries `level` and `source`.** The level bullet (`:435`, Spanish `:443`) says
  the level is sent "when you start, quit, or complete a quiz".
- **"The app does not send … how many of them were right"** (`:1265`) sits beside section 7,
  which says the first ten questions' score goes to Game Center. Adding "to the developer" would
  make both true.
- **One phrase in the Spanish** (`:1279`): "mostrarle y compartir cómo le fueron sus desafíos"
  makes the app the one who shares. The learner shares.

**Fix.** Restage each, in both languages, for Josh to read.

**Fixed on `master` (2026-11-29, Phase 11)** by a new section at the end of
`docs/privacy_policy_pending.md`, which restages the progress bullet with all four exceptions, the
level bullet and the lifecycle bullet with a quiz the app was left during, "to the developer", and
the sharing phrase in both languages (the English said "show and share" too). Phase 10's wording of
"(but not which ones)" was checked and holds. The audit also found `source` on
`tapViewLeaderboard`, `tapViewAchievements`, and `viewPracticeSet` named by no bullet, so the
in-app-actions bullet is restaged too.

<a id="p6"></a>
### P6. Decision 5 is held by vigilance, in a view no test reaches (Read, Medium)

The API is `signal(name:parameters: [String: String])`, and `AnalyticsSpy` records without
checking. Which parameters each quiz signal carries is decided in `QuizView` (`startQuiz`,
`:1263-1274`; `finish()`, `:1426-1437`; `quit()`, `:1448-1456`), and nothing in `ConjugarTests`
refers to `QuizView`: a search for `completeQuiz` finds only the wire-name tables. `a9637a0`
removed the score by editing the view, with no test to say it stayed removed.
`QuizScope.sendsQuestionCounts` is a conjunction of negatives, so a new kind of quiz sends counts
unless someone remembers to except it ([S3](#s3)). That is how [P1](#p1) passed two audits.

**Fix.** In order of cost:

1. Build the three quiz signals in the model, as functions of a `Quiz`, and test them: no score,
   no counts for a record session, a mixed model practice, or the Speed Round, and a streak only
   for a daily session.
2. An allow-list of every parameter key and its values (integers as a pattern), with
   `AnalyticsSpy.signal` recording an issue for anything outside it. Every test that drives a
   quiz, a search, or a page then guards Decision 5 for free.
3. A closed `enum Signal` whose cases carry typed payloads, so that a collection's parameter
   cannot be built from a model and a record session cannot express a count.

**Fixed on `master` (2026-11-29, Phase 10)** by the first two: `Quiz.startParameters`,
`completionParameters`, and `quitParameters`, sent by `reportStart(to:)`, `reportCompletion(to:)`,
and `quit(reportingTo:)` and tested in `QuizSignalsTests`; and `AnalyticsAllowList`, which
`AnalyticsSpy` checks every signal against, recording an issue in the running test through
`AnalyticsViolationRecorder`. The closed `enum Signal` was not built.

<a id="p7"></a>
### P7. The analytics vocabulary decides what the app does (Read, Low)

`PracticeStore.recordLookup` reschedules unless the `AnalyticsSource` is `.reviewCard`
(`PracticeStore.swift:170`). `VerbView.send` records an open unless it is `.resume`.
`VerbCollection.signalView` branches on `.quizCorrection`. Renaming or splitting a reporting
value would silently change review scheduling.

**Fix.** Pass what the behavior depends on by name, such as whether a visit reschedules, and keep
`AnalyticsSource` for reporting. [L6](#l6)'s fix rewrites this code and should carry it.

**Fixed on `master` (2026-11-28, Phase 3)** for the first two. `PracticeStore.recordLookup` takes
`restarts:`, which `VerbView` reads from its destination, and `VerbVisitTracker.Event.began`
carries `isArrival:`, so neither compares a source. The source still decides `restarts` at one
place, `VerbDestination.restartsPractice(arrivingFrom:)`, since a link carries nothing else, but
its switch has no default, so a new or split source fails to compile rather than changing the
schedule. `VerbCollection.signalView` was left alone: its branch on `.quizCorrection` decides only
what a signal carries.

## Gaps and Docs

<a id="g1"></a>
### G1. `docs/feature_architecture.md` says things the code does not do (Read unless noted, Low)

- `:106`: "a collection names a list, never a verb" ([P1](#p1)).
- `:754`, `:760`: only a slip's second attempt counts as right ([L2](#l2)).
- `:764`: the due items are "placed at random among a draw of seven". That is Beginner only.
  From Elementary up the draw is six, and the round is shuffled afterward anyway.
- `:993`: "dice" for di gets the regular-form line ([L12](#l12)).
- `:1018`: "arepiento is shown arrepiento rather than me arrepiento". In the app the frame
  composes "me arepiento", whose nearest spelling is me arrepiento (Run).
- `:1027`: "Half points: only the accent marks differ." Phase 3 removed the partial match.
- `:1185-1187`: the signals' table omits the Speed Round from the modes that send no counts.
- `:1223-1225`: Review "gives the days to the next due item" ([L20](#l20)).
- § Quiz: the counts are exact "at thirty questions or ten" ([L15](#l15)).
- The hub's paragraph lists Review, My Mistakes, Last Quiz, and View Leaderboard. The hub now
  also has the Daily Session, the Daily Challenge, Mastery, the Exercises, and Achievements
  (Reviewer).
- § Test Me: every sheet quiz ends with `quitQuiz` or `completeQuiz` ([C2](#c2)).

**In part on `master` (2026-11-28, Phase 2):** `:754` and `:760`, now the ladder's table of answers.

**Fixed on `master` (2026-11-29, Phase 11)** for the rest. Phases 4, 6, and 10 had already mended
`:106`, `:764`, `:993`, and the signals' table. Phase 11 corrected the counts ("in every round of
ten, the choice and any due items counted among the ten"), arepiento (the view composes me
arepiento, corrected to me arrepiento, and `QuizQuestion.difference(from:)`'s comment said the same
untrue thing), the partial match's line, Review's next review (`Quiz.daysUntilNextReview()`),
Test Me's ending (`abandonQuiz` too), and the hub's paragraph, which now lists every row.

<a id="g2"></a>
### G2. Comments and one string that say what the code does not (Read unless noted, Low)

- `QuizSheet` (`:13-15`): [C2](#c2).
- `QuizScope.Kind` (`QuizScope.swift:12-14`): "the switches below make it decide" ([S3](#s3)).
  The header says `collection(_:title:)` is in `VerbCollection+Text.swift`. It is in this file.
- `ReviewSchedule`'s header (`Shared/ReviewSchedule.swift:15-16`): an item missed late in the
  evening "waits until the next morning". It is due at midnight, so a miss at 23:58 is drawn as a
  due review by a Ten More at 00:01.
- `PracticeStore.recordAnswer` (`:153-154`): the slip's reason for a rule that now covers
  diagnoses ([L2](#l2)). `Quiz.firstAttempts`, `ConjugationResult.secondAttemptMatch`, and
  `QuizQuestion.grade(_:)` each describe the second attempt as a slip's alone (Reviewer).
- `PracticeStore.challengeResults`: forgetting a result "would let its challenge be taken again",
  under a cap that forgets ([L16](#l16)).
- `PracticeRecord`'s header: "never sent anywhere". Achievement progress figured from it goes to
  Game Center, as the staged policy says.
- `QuizQuestion.diagnosis(of:)` (`AnswerDiagnosis.swift:96-99`): [L12](#l12).
- `VerbEssentials.verbs` (`:61-64`): "verbs the session has asked come only once every other
  verb has been". With `limitsCompounds`, an asked base verb is drawn before an unasked compound
  (Reviewer).
- `PracticeSet.maximumListCount` and `QRCode.image(for:)`: [C5](#c5).
- `Quiz.Fixture.standsIn(for:)` and the `case .speedRound: break` in `Quiz.start` (`:325-326`):
  the guard at `:290` makes both unreachable as written (Reviewer).
- **`Mastery.intro`** (the string, in both languages) says an item is mastered "once its next
  review is a week or more away". The code asks only whether the box is the third or later
  (`Mastery.swift:19-26`), so an item overdue by a month is mastered, and the string does not say
  that a lookup starts it over.

**In part on `master` (2026-11-28, Phase 2):** `PracticeStore.recordAnswer`'s comment and the
second-attempt comments on `Quiz.firstAttempts`, `ConjugationResult.secondAttemptMatch`, and
`QuizQuestion.grade(_:)`. The rest is Phase 3's and Phase 11's.

**In part on `master` (2026-11-28, Phase 3):** `ReviewSchedule`'s header, which now says that a
miss at 23:58 is due at midnight, and `Mastery.intro`, in both languages: "An item is mastered
once right answers have spaced its reviews a week or more apart. A wrong answer, or a search for
its verb, starts it over." / "Algo está dominado cuando tus respuestas correctas han espaciado sus
repasos a una semana o más. Una respuesta incorrecta, o buscar su verbo, lo devuelve al
principio." The rest is Phase 11's.

**Fixed on `master` (2026-11-29, Phase 11)** for the rest but C5's two, which Phase 12's fix of C5
rewrites. `QuizSheet` and `PracticeStore.challengeResults` were already true (Phases 1 and 8).
`QuizScope`'s header now places `collection(_:title:)` in its own file, `Kind`'s comment says which
rules are switches and which are still flags (Phase 14 turns the rest), and the collection
quiz's comment says `model`. `PracticeRecord`'s header says the record is never sent itself and
that achievement progress figured from it goes to Game Center. `VerbEssentials.verbs` says the
compound limit comes first. `Quiz.Fixture.standsIn(for:)` now says it is asked only of a scope over
every verb with no custom choice, which is what the guard makes true, and the `case .speedRound`
in `Quiz.start` says it is not reached. The guard was left as it is: the comment was what was wrong.

<a id="g3"></a>
### G3. Provenance where the plan's rule forbids it (Read, Low)

- `ConjugarTests/Models/LearnerVerbsTests.swift:275`: "before Phase 3 of the fixes plan".
- `ConjugarTests/Models/DailyChallengeTests.swift:144`: "The text Josh approved on 2026-11-24".
- `docs/feature_architecture.md:1193-1195`: "until Josh removed it on 2026-11-24, so that
  Conjugar agrees with Conjuguer and Konjugieren … (Konjugieren's Decision 5)".
- The browse fixes put `// MARK:` lines back: five in `Models/VerbBrowseSearch.swift`, two in
  `Models/VerbBrowseReviewCard.swift`, and six in `ConjugarTests/Views/VerbBrowseSearchTests.swift`
  (Reviewer). The pedagogy code has none.

**Fixed on `master` (2026-11-29, Phase 11).** The two test comments say why rather than when, the
doc's score paragraph gives the reason without the history, and the thirteen `// MARK:` lines are
gone, with a fourteenth in `Utils/Modifiers.swift` that the list missed.

<a id="g4"></a>
### G4. What the notes left open (Read, Low)

- **The *Plan curricular* was never checked.** Phase 4's note says the ladder was checked only
  against `docs/tense_frequency.md`, because cvc.cervantes.es was down that day, and that "a
  later session could still compare it". None did. It bears on [L8](#l8): whether a command
  belongs at A1 at all. **Done in Phase 5 (2026-11-28)**; the comparison and Josh's three
  rulings are under [D12](#d12). Phase 11 has nothing left to do for this bullet.
- **The Game Center alert greets the first visit to the Quiz tab** (`maybePromptGameCenter`,
  `QuizView.swift:1507-1521`), which Phase 12's note left for Josh. It can appear over a first
  quiz started by a link.
- **`ChangeLevelTip` is attached only in Settings**, though the hub's level tile sits beside
  Start (Reviewer).
- **Wording Josh has not judged**, by the notes' own account: `L.PracticeSession`'s strings and
  Reset Practice's description.

**Answered (Josh, 2026-11-29) and built on `master` (Phase 11).** The Game Center alert waits for
the first time the hub itself is on screen, with no quiz, results, or link's note over it and no
quiz link waiting (`GameCenterPrompt.waitForHub`). `ChangeLevelTip` points at the hub's level tile,
attached only while the hub is on screen and uncovered, and no longer in Settings. The From Your
Practice strings are approved as written, and Reset Practice's description ends "The record stays
on this device. Only the progress of your achievements, figured from it, goes to Game Center while
you are signed in." / "El registro se queda en este dispositivo. Solo el progreso de tus logros,
calculado a partir de él, va a Game Center mientras tienes la sesión iniciada."

<a id="g5"></a>
### G5. `plans/pedagogy_variant_audit.md` rests on a premise that changed (Reviewer, Low)

Row 13 (`:41`, `:64`) rules on iros and -aos "while the quiz asks no pronominal verb".
Reflexive-only verbs are drawn now ([L11](#l11)). The ruling still holds. The audit also never
weighed vayamos ([L13](#l13)).

**Fixed on `master` (2026-11-28, Phase 4).** Row 13 now says that reflexive-only verbs are asked and
that the ruling holds, since irse is not one of them, and row 14 records vayamos. Phase 11 found
nothing left.

## Accessibility and Localization

Nobody has listened to any of this, as the phase notes say of every phase. These are read from
the code.

<a id="a1"></a>
### A1. VoiceOver reads the quiz's Spanish in the English voice (Reviewer, Medium)

The prompt read most often is the one left untagged. `QuizView.questionCard` shows the verb
(`:1020`) and the tense (`:1044`) as plain text, and so does `ResultsView.resultRow` (`:317`,
`:321`), while `VerbEssentialsRowLabel`, `MasteryPatternTableView`, `QuizCorrectionView`, and the
My Verbs chips tag the same strings Spanish. In the English interface "hablar · Presente de
Indicativo" is read with English phonetics. The same holds for the Spanish inside a diagnosis
line (`QuizCorrectionView.swift:210-212`, and `secondAttemptPrompt`) and inside a choice's reason
and its announcements (`ChoiceQuestionView`, `L.Choice.announceRight` and `announceWrong`).

**Fix.** `Text(spanish:)` for the four, and attributed announcements with the Spanish runs
tagged, as `QuizCorrectionView` tags an answer.

**Fixed on `master` (2026-11-29, Phase 13)**, the four by a built label each. A diagnosis and a
choice's reason tag their arguments through `SpanishMarks`, which builds the localized line with
each Spanish argument marked, so a translation may reorder them. An announcement goes through
`SpokenAnnouncement`, which sets UIKit's speech language on the Spanish runs. Left: the Spanish
words written into the English templates themselves (como si, ojalá, creo que, cuando, si,
pretérito), which no argument carries.

<a id="a2"></a>
### A2. Refocusing the field probably takes VoiceOver off what it was told to read (Suspected, Medium)

- `.onChange(of: quiz.isHeld)` (`QuizView.swift:930-943`) moves VoiceOver's focus to the
  correction, then `refocusAnswer` (`:1171-1184`) gives the field the keyboard about 100 ms
  later. A text field that becomes first responder normally takes VoiceOver's cursor and speaks
  itself. Phase 2's note says "focus moves to the correction".
- `submit()` (`:1336-1337`) posts the "Almost!" or diagnosis announcement and at once refocuses
  the field, whose own speech would cut the announcement off.
- A choice both announces its reason and focuses it, so the reason may be read twice.
- `.accessibilityAction(.magicTap)` sits on the `NavigationStack` (`:160-164`), so a Magic Tap on
  a verb page pushed from a held correction would continue the quiz behind it, restart its clock,
  and focus a field that is off screen.

The unchecked step for each is the order of events with VoiceOver running on a device.

**Fix.** Check by ear first. Then, under VoiceOver, delay or skip the refocus, post the
announcements at high priority, and require `navigationPath.isEmpty` for the Magic Tap.

**Partly fixed on `master` (2026-11-29, Phase 13).** The Magic Tap now requires
`navigationPath.isEmpty` (`QuizView.magicTapContinues`), since that part is a fact of the code
whatever VoiceOver does. The other three wait for an ear: the simulator has no VoiceOver, and the
Mac would not grant the session the Simulator's window. See Phase 13's note.

<a id="a3"></a>
### A3. Rows, targets, and one fixed width (Reviewer, Low)

- **The results' rows** (`ResultsView.swift:297-308`): the right and wrong icons have no label,
  so VoiceOver reads the symbols' names, and each row is about six elements. One element a row
  with a built label would read "hablar, presente, yo. Correct. Your answer: hablo".
- **The score strip** (`QuizView.scoreStrip`, `:1230-1248`) reads the score and the clock as bare
  numbers. The Speed Round's strip labels its own.
- **Tap targets under 44 points**, estimated from fonts and padding: Name the Form's chips, about
  34 (`RecognitionChoicesView.swift:110-121`); a correction's links, about 32
  (`QuizCorrectionView.swift:180-183`); the results' Example Use toggle, about 16
  (`ResultsView.swift:255-261`); and the hub's leaderboard and achievements buttons on an iPhone
  (`QuizView.swift:388`, `:403`).
- **The Verb Models list's rows** are an `onTapGesture` with a button trait
  (`ModelPracticeListView.swift:34-46`), which Full Keyboard Access cannot reach, and say nothing
  of being open or closed.
- **A sentence's field is 170 points wide** (`AnswerFrameView.sentenceFieldWidth`, `:88`). At
  accessibility text sizes a compound answer will not fit.
- **Return on an empty answer** (Suspected): `submit()` returns at its guard (`:1315`) without
  refocusing, where Name the Form's incomplete answer does refocus. On an iPhone the keyboard and
  its letter keys would go. The notes say the software keyboard was mostly not tried.

**Fixed on `master` (2026-11-29, Phase 13).** Each part as suggested. Return on an empty answer
proved real: on the old code the field lost its focus. The chips' and the links' capsules keep
their size, and their targets reach 44 points around them, with `FlowLayout`'s new `lineSpacing`
keeping the rows nearly where they were. The hub's buttons are a regular bezel with padded labels.

<a id="a4"></a>
### A4. Localization hygiene (Reviewer, Low)

- Two interpolations put auto-extracted keys in the catalog: `Text("\(Image(...)) \(L.Quiz.askedAgain)")`
  (`ResultsView.swift:327`) made `"%@ %@"`, and an accessibility label at `QuizView.swift:1215`
  made `"%@: %lld"`. Both are in `Localizable.xcstrings` in the state "new", untranslated.
- Punctuation is appended in code at `QuizView.swift:1414` and `:1421` and at
  `ResultsView.swift:334`, `:342`, `:351`, and `:361`.
- `PersonalBest.best` and `SpeedRound.best` are the same string. "Score 85" in the results is
  "Score: 85" on the hub.
- Accessors with no caller: `L.Quiz.tense`, `.restart`, `.verb`, `.pronoun`, `.lastAnswer`,
  `.progress`, and `.elapsed`, and `L.Results.time`. They predate this work.

**Fixed on `master` (2026-11-29, Phase 13)**: the two keys, the
appended punctuation the finding lists (the results' five colons and the two bests' periods), and
the eight accessors with their catalog entries. The results'
VoiceOver label now reads "Score: 85", as the hub does, through `L.Quiz.scoreSoFar`. The two
bests still share their text, which is harmless.

## Smells, Duplication, and Elegance

<a id="s1"></a>
### S1. Every mode is a parallel path through `Quiz` (Read, Medium)

`Quiz.swift` is 1,442 lines: 25 observed stored properties and 12 unobserved. It draws
(`:373-681`), grades and holds (`:770-972`), finishes with its side effects (`:974-1067`), and
carries 330 lines of DEBUG fixtures (`:1112-1442`).

- **Three answer paths repeat one block.** `process` (`:813-840`), `processRecognition`
  (`:884-912`), and `submitChoice` (`:935-939`) each append to four parallel arrays
  (`proposedAnswers`, `correctAnswers`, `results`, `firstAttempts`), and the first two repeat the
  re-ask and correction block word for word, comment included. `ResultsView.resultRow` guards
  every read of those arrays with `index < count`, which is what [C1](#c1) then shows as misses.
- **Loose optionals encode one phase.** `correction`, `chosenOption`, `firstAttempt`,
  `firstAttemptDiagnosis`, `firstAttemptRecognition`, and `speedRoundMiss`. A correction and a
  chosen option together are representable, and the view would then draw two Continue buttons.
  Six more fields mean something only after a finish.
- **`QuizQuestion`'s kind is three optionals** (`recognition`, `sentence`, `choice`), of which
  `choice` implies `sentence`, and the views test them in different orders (`QuizView.swift:963`,
  `:977`, `:984`, `:1010`, `:1017`, `:1034`, `:1043`).
- **`Quiz.draw` is an if-chain whose order matters** (`:406-467`): `isVerbEssentials` is true of
  a model's practice, so the `modelPractice` test must come first, and a new kind falls through
  to the default draw.
- **The level and the region are hidden parameters of the draw**, set on the quiz before it and
  restored after a failed one (`:331-341`).
- **Dependencies come three ways.** `settings`, `gameCenter`, the practice store, the reminder's
  scheduler, and the clock are injected. `Current.liveActivities` and `Current.getterSetter` are
  read directly, and the model imports TipKit to donate to a tip.

Most of this review's findings are of that shape: a rule written for one mode and reached by
another.

**A simpler shape.** A `QuizQuestion.Kind` enum (typed, recognition, sentence, choice) in place
of the optionals. One `QuestionPhase` (answering; awaiting a second attempt, with its reason;
held, with its correction or choice). One `AnsweredQuestion` in place of the four arrays, and one
private function that records an answer for all three paths. A `quit` state of its own. The draw
as a `switch` over `scope.kind`. Short of that, moving the fixtures to `Quiz+Fixtures.swift`
costs an hour and takes 330 lines out of the file.

**Fixed on `master` (2026-11-29, Phase 14), as suggested but for three parts.** `QuizQuestion.Kind`
(typed, recognition, sentence, choice) replaces the optionals, which remain as readers of it. One
`QuestionPhase` and one list of `AnsweredQuestion` replace the six loose fields and the four
arrays, and `Quiz.record(_:holding:correcting:)` records an answer for all three paths and the
Speed Round's. The draw is a switch over the kind, and the fixtures are in `Quiz+Fixtures.swift`.
`quit` was a state already. **Left:** the level and the region are still set on the quiz before a
draw and restored after a failed one, and the Live Activity, the abandonment record, and the tip
are still reached through `Current` and TipKit.

<a id="s2"></a>
### S2. `QuizView` is the question, the hub, two hosts, and an input controller (Reviewer, Medium)

1,858 lines, 15 `@State` properties, about 23 computed views and 19 functions, four private
structs, and a mode flag, `sheetScope`, branched in eleven places. No test refers to any quiz
view. The seams:

- **The hub** (`:217-785`, `:1581-1858`): a `QuizHubView` with a model that computes its rows
  from the practice store, the settings, and one injected date. Today the hub reads
  `Current.practice` for the streak, the challenge, the bests, and the last result, and the
  injected `quiz` for `askableCount` and `speedRoundItems`, which is why its rules (Review off at
  0, the Speed Round locked below five, a taken challenge offering Share) cannot be tested, and
  why the row goes stale at midnight ([L16](#l16)).
- **The question** (`:792-1248`, with `submit`, `choose`, and `continueAfterCorrection`).
- **The answer being typed.** The same reset of `answer`, `answerSelection`, `recognitionTense`,
  and `recognitionPerson` is written by hand in seven places, and `startQuiz` alone forgets
  `answerSelection`. A small value type with `insert(_:)`, `recognitionAnswer(for:)`, and
  `reset()` would be pure and testable.
- **Focus.** "Clear, sleep, set `fieldFocused`" is written six times (`:911-917`, `:947-952`,
  `:1171-1184`, `:1304-1311`, `:1478-1484`, `:1498-1504`), and no task is cancelled.
- **Two hosts.** The tab owns the stack, the router's three requests, and the results' push. The
  sheet shows the results in place. Splitting them removes `sheetScope`.

**Fixed on `master` (2026-11-29, Phase 15).** `QuizTab` is the tab's host and `QuizSheet` the
sheet's, each with its own stack, so `sheetScope` is gone. `QuizHubView` draws its rows from
`QuizHubModel`, built from the store, the settings, the quiz, and one date that the tab moves on as
the hub appears, as the app returns, and at `NSCalendarDayChanged`; `QuizHubModelTests` reads
Review off at 0, the Speed Round locked below five, and a taken challenge's Share at injected dates.
`QuizView` shows only a running quiz's questions, and a host shows it only while the quiz runs, so
each start gets a fresh view and an empty `QuizAnswerDraft` (`insert(_:)`,
`recognitionAnswer(for:)`, `clearText()`). The draft has no `reset()`, since the fresh view is the
reset. `AnswerFocus` does every focus request and cancels the one still waiting. A Speed Round's
time-up stays in the tab's host, since the questions leave the hierarchy as the quiz finishes.

<a id="s3"></a>
### S3. A new kind of quiz still inherits most rules by default (Read, Medium)

The browse fixes' Phase 12 gave `QuizScope` a `Kind` whose comment says "the switches below make
it decide, rather than a flag it might forget to add itself to". Only `Kind.runsInSheet` is a
switch. `sendsQuestionCounts` (`QuizScope.swift:173-175`), `shufflesQuestions` (`:182-184`),
`continues` (`:202-204`), `startsLiveActivity` (`:211-213`), and `showsVerbLink` (`:216-218`) are
still conjunctions of negatives. A new kind sends question counts, is shuffled, offers Ten More,
and starts the Live Activity unless someone remembers otherwise. The first is the privacy rule
([P6](#p6)), and it fails open. The phase's note says it left "the other readers of single
flags" alone, so this is an incomplete fix and not a regression.

The same shape elsewhere: the tip's donation in `Quiz.finish` (`Quiz.swift:993`),
`QuizView.sessionTitle` (`:197-215`, which also duplicates `LastQuizResult`'s title,
`LastQuizResult.swift:113-150`), `ResultsView`'s button and summary chains, and
`QuizView.anotherRound` (`:1490`), where any kind but a daily session starts a Speed Round.

Stored fields can also disagree with the kind: `.collection` carries no collection, which lives
in `collectionKey` beside it; `.custom` and `.practiceSet` store a `CustomQuiz` beside `verbs`;
and `continues` asks `questionCount >= roundLength` to mean "not Test Me".

**Fix.** Each rule a `switch kind` with no default, `sendsQuestionCounts` first. A title on the
kind, used by both sites. Each mode's own state in its case.

**Partly fixed on `master` (2026-11-29, Phase 10):** `sendsQuestionCounts` is a switch with no
default, as are the new `sendsDuration` and `reportsEveryRound`. `.collection` still carries no
collection in its case, though `collectionKey` became `collection: VerbCollection?`. The rest is
Phase 14's.

**Fixed on `master` (2026-11-29, Phase 14).** Every rule of `QuizScope` is a switch over the kind
with no default: `isRanked`, `shufflesQuestions`, `continues`, `startsLiveActivity`,
`showsVerbLink`, `isVerbEssentials`, `isChallenge`, and the new `anotherRound` (which
`QuizView.anotherRound` asks, so no kind but the daily session's starts a Speed Round),
`reasksMisses`, `countsTowardLevelTip` (the tip's donation), `headsQuestionsWithName`, and
`asksByLevel`. `.collection(VerbCollection)`, `.custom(CustomQuiz)`, and
`.practiceSet(PracticeSet)` carry their state, and `custom`, `collection`, and `level` are read
from the kind. `QuizScope.name` and `LastQuizResult.title` share `LastQuizResult.Kind.title(subject:)`,
and `ResultsView`'s Ten More label and hint are switches. One count stays: `isRanked` asks a round
of ten of `.allVerbs`, since the suites draw long quizzes of that kind that must not rank. It is
the ranked round's length, not a guess at the mode. `continues` and `startsLiveActivity` no longer
read the count.

<a id="s4"></a>
### S4. One rule, written more than once (Read unless noted, Low)

- **Normalizing an answer:** `AnswerSpelling.normalized`, `ConjugationMatch.normalized(_:accents: .exact)`,
  and `VerbSearch.normalized` (`VerbSearch.swift:222`) are the same lowercase-and-collapse
  (Reviewer).
- **Folding accents:** `SpellingComparison.fold` removes every diacritic and
  `ConjugationMatch.bareSpelling` the acute, the diaeresis, and the tilde, which is
  [L10](#l10)'s grave accent.
- **The -ra and -se pairing:** `AnswerDiagnoser.otherImperfectSubjunctive`
  (`AnswerDiagnosis.swift:299-304`) and `DisplayTense.otherImperfectSubjunctive`
  (`GapSentence.swift:254-266`).
- **"Would this level ask it":** the same closure in `Quiz.dueQuestions` (`:470-472`), in the
  Speed Round's branch of `Quiz.draw` (`:414-416`), and in `Mastery.layout` (`:186-188`).
  [L20](#l20) needs a fourth. **Fixed on `master` (2026-11-28, Phase 6):**
  `QuizLevel.asks(_:secondSingular:region:)`, with `personNumbers(in:secondSingular:region:)`,
  which all three call.
- **A regular verb for a pattern:** drawn in `QuizDraw.recordQuestions`
  (`QuizDueItems.swift:55-73`) and again in `speedRoundQuestions` (`SpeedRound.swift:84-100`),
  each with its own constant of eight attempts.
- **Days:** `DailyStreak.dayNumber`, `PracticeRecord.daysBetween`, the reminder's identifiers,
  and `WidgetSnapshotWriter.dayNumber`, beside `CalendarDay`. `DailyChallenge.calendar`,
  `dayString`, and `date(fromDayString:)` only forward to it.
- **Loading bundled JSON:** `GapSentences.all` (`GapSentence.swift:224-235`) and
  `ChoiceQuestions.all` (`ChoiceQuestion.swift:255-266`) are one block (Reviewer).
- **`sessionAllows` and `settingsAllow`** (`Quiz.swift:643-650`) differ by a region, and `verb`,
  `tense`, and `currentPersonNumber` restate `currentQuestion`.

**Fixed on `master` (2026-11-29, Phase 14), but for the accent folding.** `AnswerSpelling.normalized`
is the one normalizer, which `ConjugationMatch.normalized` and `VerbSearch` call.
`DisplayTense.otherImperfectSubjunctive` is the one pairing. `QuizDraw.regularVerb(for:ending:in:excluding:cache:using:)`
draws a pattern's verb for the review and the Speed Round, with one constant. `BundledJSON.load`
loads the sentences, the choices, and the three other bundled files that wrote the same block.
`CalendarDay.daysBetween(_:and:in:)` is every count of days: `PracticeRecord.daysBetween` is
gone, and the streak's and the widget's day numbers call it; `DailyChallenge`'s three forwarders
are gone. The reminder's identifiers already went through `CalendarDay`. `sessionAllows` and
`settingsAllow` call one `allows(_:in:)`, and `verb`, `tense`, and `currentPersonNumber` read
`currentQuestion`. **Left:** `SpellingComparison.fold` and `ConjugationMatch.bareSpelling` still
differ: the first folds case and every diacritic, a cedilla or a circumflex included, and the
second only the acute, the grave, the diaeresis, and the tilde. On Spanish they agree, but making
them one would change what the search or a slip does with other text, which this phase does not
do.

<a id="s5"></a>
### S5. `PracticeStore` holds six things, each saved its own way (Read, Low)

The record, the last result, the Speed Round's best, the level bests, the streak, and the
challenge results. Two encode through a `json` property, two through `JSONEncoder` written out
at the call, and one as a number's text. `reset()` writes empty strings because `GetterSetter`
cannot remove a key. Reset Practice itself is three calls and a signal in
`SettingsView` (`:184-191`): the store's reset, `learnerVerbs.forgetOpenHistory()`, and
`Current.rescheduleReminders()`.

**Fix.** One `Current.resetPractice()`, and one small helper that stores a `Codable` under a key
with [C12](#c12)'s backup.

**Partly fixed on `master` (2026-11-29, Phase 12):** the helper, `PracticeStore.load` and
`store(_:at:)`, through which all six values now go. `Current.resetPractice()` is left to Phase 15.

**Fixed on `master` (2026-11-29, Phase 15):** `World.resetPractice(now:)`, which Settings calls,
with `ResetPracticeTests`.

<a id="s6"></a>
### S6. Work repeated on every answer and every frame (Reviewer; the timing Suspected, Low)

- `Quiz.process` computes a wrong answer's diagnosis at `:787` and again at `:837`, and `grade`
  is recomputed inside `diagnosis(of:)` and `isSlip(_:)`, each rebuilding `shownSpellings`.
  `isAnotherCell` conjugates about 150 cells per accepted spelling, per candidate. All of it runs
  on the main actor at each submit.
- `ModelPracticeGroup.items` is computed, up to 40 engine calls a model, and `known(in:)` runs it
  for all 94 models. `ModelPracticeCard.body` and each of `ModelPracticeListView`'s 65 rows call
  it on every redraw. Nobody timed it. The value never changes, so it can be stored.
- `QuizView`'s body is re-evaluated every second ([L17](#l17)), and it reads
  `quiz.essentialsRows` twice (`:812`, `:1043`), which conjugates the verb's key forms each time.

**Fixed on `master` (2026-11-29, Phase 14), in part.** `Quiz.process` computes a wrong answer's
diagnosis once and hands it to the correction. `ModelPracticeGroup.items` was stored already. The
card asks `Quiz.showsEssentialsRows`, which conjugates nothing, rather than reading the rows a
second time. **Left:** `grade` is still recomputed inside `diagnosis(of:)` and `isSlip(_:)`, and
nobody timed any of it.

<a id="s7"></a>
### S7. The quiz's views repeat each other (Reviewer, Low)

| What | Where | Extract as |
|---|---|---|
| Verb chips with "+N more" | `QuizView.myVerbChips` (`:742-765`), `PracticeSetView.verbChips` (`:140-162`) | One view |
| The gold capsule chip | `QuizView` `:747-753`, `PracticeSetView` `:145-151`, `QuizCorrectionView` `:180-184`, `RecognitionChoicesView` `:110-120` | A modifier in `Modifiers.swift` |
| The hub's tile background | `QuizView` `:1624-1628`, `:1670-1674`, `:1790-1794` | A modifier |
| The breathing Start button and the hero symbol | `QuizView` `:771-785` and `:491-499`, `PracticeSetView` `:121-136` and `:75-80` | Shared views |
| The Continue button | `QuizCorrectionView` `:124-132`, `ChoiceQuestionView` `:47-57` | One button |
| The count line | `ResultsView.countLine` (`:207-225`), `LastQuizResultRow.resultLine` (`QuizView.swift:1692-1702`) | One formatter |
| Seconds as text | `Int.timeString` and `Quiz.formatMinutesSeconds` | One format |
| A hand-written reading width | `QuizView` `:884-885`, `ResultsView` `:88-89` | `.readingWidth()` |

`ModelPracticeListView` could be `AdaptiveRows` with a row label, which would give the iPad a
grid, and `CustomQuizModelList`'s detail line restates what `ModelRowLabel` shows. Nothing the
browse fixes changed broke the quiz's screens.

**Fixed on `master` (2026-11-29, Phase 15), all but two rows.** `VerbChips`; `goldCapsule()` for
the chips and the correction's links (Name the Form's chips keep their own, larger and with a
selected state); `hubTile()`; `breathing(_:)` and `heroSymbol(size:)`; `QuizContinueButton`;
`QuizCountLine.parts`; `.readingWidth()` in the questions, the results, the hub, and a practice set.
Seconds have one format, `Int.timeString`, as m:ss (h:mm:ss past an hour). That changes the look:
the quiz clock and the results read 0:42 where they read 42. **Left:** Verb Models stays a list,
since its rows expand in place into a practice card, which a grid cell has no room for; and
`CustomQuizModelList`'s detail line was not touched.

<a id="s8"></a>
### S8. Small things (Read unless noted, Low)

- `QuizDraw.questions(cells:level:using:)` has no caller, and `QuizDraw.verbs(for:)` only tests.
  `Quiz.stop()` is public and only `quit()` calls it. `QuizScope.verbEssentials(_:)` takes a list
  that only tests pass, and `QuizScope.modelPractice` fills `verbs`, which nothing reads
  (Reviewer).
- `SplitMix64` seeds the quiz, the daily challenge, and the widget's day, and lives in
  `Models/Game/GameModels.swift`.
- The `grading`, `screenshot`, and `choices` fixtures stand in for the ranked quiz, so on a
  simulator they post to Game Center's fake and set the level's best (Reviewer).
- `QuizDraw.mixing` places the due questions at random, and `drawRound` then shuffles the round,
  so the placement matters only where nothing is shuffled.
- `AnswerDiagnoser.spelling()` takes `forms(of:).first` from a `Set` (`AnswerDiagnosis.swift:205`),
  an arbitrary element, harmless today.

**Fixed on `master` (2026-11-29, Phase 14), but for two.** Both `QuizDraw.questions(cells:…)` are
deleted. `Quiz.stop()` was gone already, and `SplitMix64` had its own file. `QuizScope.modelPractice`
names no verbs. A fixture's round is not ranked (`Quiz.asksFixture`), so it posts nothing to Game
Center and sets no level best; the screenshot fixture's results lose their "New Best!" line.
`spelling()` takes the least of the forms. **Left:** `QuizDraw.verbs(for:)` and
`QuizScope.verbEssentials(_:)`'s list, which only tests use, since deleting them changes the suite;
and `QuizDraw`'s placement of the due questions, which is not wasted where the round is shuffled,
since a placed question takes a slot of its role and shapes the mix.

## Tests

Josh asked whether the tests that use a seeded generator prove what they claim. Most do. Every
random choice a quiz makes goes through the generator a test hands it, `QuizVerbMixTests` and
`QuizLevelTests` check real distributions over many draws with stated tolerances, and the
function-level tests of the choice draw and of a model's verbs use pools small enough that chance
cannot pass them. A seventh reviewer checked Konjugieren's test findings here. The findings are
the exceptions. All are Reviewer unless noted.

<a id="t1"></a>
### T1. Assertions that cannot fail (Read for the first, Medium)

- `ChoiceQuestionTests.noChoiceAtBeginnerOrOutsideTheDefaultQuiz` (`:320-321`) starts one quiz
  and then asserts on a second, new one, whose `questions` are empty, so `allSatisfy` is true
  whatever the code does. Beginner's "no choice" is untested.
- `GameCenterFakeTests.submitScoreAndShowLeaderboardsAndAchievements` asserts nothing.
- `DailyChallengeTests.theWidgetsQuestionAgreesWithTheChallenge` (`:169-194`) compares the
  widget's verb, tense, pronoun, and identifier with the function the widget itself calls
  (`WidgetSnapshotWriter.swift:299`). Its check of the answer is real.
- Values compared with what produced them: `ChoiceQuestionTests` `:375`, `QuizHubTests` `:138`,
  `QuizScopeTests` `:272`, `SpeedRoundTests` `:304`.
- `GapSentenceTests.everyLevelAsksSentencesAndBeginnerOnlyItsTenses`: the second half is true by
  construction, since `isAskable(at:)` filters by the level's pool.

**Fixed on `master` (2026-11-29, Phase 16).** Each assertion now compares with something the code
under test did not produce: the started Beginner quiz over twenty seeds and its Ten More; the
fake's sign-in left as it was; the widget against the quiz a learner of that level, region, and tú
or vos starts, with vos named for a vos learner; literal scores, the authored sentences without
their braces, and the fixed date. The sentences' test became `everyLevelAsksSentencesAndBeginnerOnlyItsOwn`,
which also shows a sentence beyond Beginner's hundred left out.

<a id="t2"></a>
### T2. The determinism tests see one process (Medium)

`DailyChallengeTests.theSameKeyDrawsTheSameChallenge` (`:57-66`) and
`QuizLevelTests.aSeedDrawsTheSameQuiz` (`:158-167`) draw twice in one process. Neither can see a
toolchain that samples differently, nor the removal of a sort that fixes a dictionary's order
(`QuizDraw.swift:198`), since that order is fixed within a process. `theSeedIsPinned` pins the
key's hash. `VerbDrawTests.theSeededGeneratorKeepsItsSequence` does pin `SplitMix64`'s first two
outputs, which Konjugieren lacked. Nothing pins what `Int.random`, `shuffled`, or
`randomElement` return for that generator, and no challenge's draw is pinned, as
`DailyChallenge.draw`'s comment says. The choice is drawn from the generator before the mixed
draw, so adding one item to `ChoiceQuestions.json` reshuffles every seeded default quiz.

**Fix.** Pin the sampling's outputs, and one challenge's draw over a small made-up verb list, so
that a verb import does not break it. Phase 8 takes these.

**The rest fixed on `master` (2026-11-29, Phase 16).** `SeededSamplingTests` pins what the
standard library's `Int.random`, `shuffled`, and `randomElement` return for `SplitMix64(seed: 42)`.
With the sort in `QuizDraw.classIrregularity` removed, `oneChallengesDrawIsPinned` failed, so the
pin already guards it, and `aSeedDrawsTheSameQuiz` now says that it sees one process and which pins
see the rest. The choice drawn before the mix was left: the choice takes a slot in the mix, so a
choice item added to the JSON moves a seeded round however the generator is split.

**The challenge's pins fixed on `master` (2026-11-29, Phase 8)** as suggested:
`SeededSamplingTests` pins `SplitMix64`'s first four outputs for seed 42 and `SeededSampling`'s
bounded pick, element pick, and shuffle, and `DailyChallengeTests.oneChallengesDrawIsPinned` pins
two challenges over a made-up list of 22 verbs. The rest of T2 (`QuizLevelTests.aSeedDrawsTheSameQuiz`,
the dictionary-order sort, the choice drawn before the mix) is Phase 16's.

<a id="t3"></a>
### T3. Single-seed tests that chance would usually pass (Medium)

Each checks "distinct", "new", or "never twice running" on one seed against a pool large enough
that chance obliges. The share is the reviewer's estimate of how often the test would pass with
its guarantee deleted, from the pools' sizes or a script.

| Test | Guarantee | Passes without it |
|---|---|---:|
| `SpeedRoundTests.everyQuestionAsksAMasteredItemEachInTurnAndNeverTwiceRunning` (`:121-149`) | No item twice running | About 33% to 64% |
| `SpeedRoundTests.theRoundDrawsMoreAsItGoes` (`:322-341`) | The same, across a batch | About 48% |
| `VerbEssentialsTests.aRoundDrawsDistinctVerbsWithAnIrregularKeyConjugationFromTheBand` (`:100-110`) and `aRoundAsksFiveVerbsOfTheLevelsBandEachAsOneStep` (`:168-181`) | Five distinct verbs | About 84% |
| `VerbEssentialsTests.fiveMoreVerbsAreNewAndContinueTheSteps` (`:291-307`) | Fresh verbs first | About 62% |
| `GapSentenceTests.aRoundTakesOneSentenceAVerbAndTheUnaskedFirst` (`:266-276`), `aBeginnerRoundAsksTenSentencesOfItsTensesFromTenVerbs` (`:293-301`), and `aFinishedRoundKeepsItsResultAndTenMoreAsksNewSentences` (`:327-342`) | One sentence a verb; new sentences in Ten More | About 86% to 90% |
| `ChoiceQuestionTests.aRankedRoundScoresOutOfOneHundredAndTenMoreAsksANewChoice` (`:378-398`) | A choice not yet asked | About 97% |
| `RecognitionTests.aFinishedRoundKeepsItsResultAndTenMoreShowsNewForms` (`:299-316`) | No form shown twice | About 85% to 90% (Suspected) |

**Fix.** Loop over 100 or more seeds, or shrink the pool until chance cannot oblige.

**Fixed on `master` (2026-11-29, Phase 16)** as suggested: each loops over a hundred seeds, the
recognition and sentence tests split their result half from a Ten More half that loops, and the
choice's test became `everyTenMoreAsksAChoiceNotYetAskedUntilAllHaveBeen`, which runs as many rounds
as the level has choices, so chance has no room. `QuizScopeTests.aMyVerbsQuizKeepsTheLevelsTenses`,
the flake Phases 1 and 13 saw, runs twenty-one seeds.

<a id="t4"></a>
### T4. Tests that prove less than their names say (Read for the first two, Medium)

- `QuizPracticeTests.theDefaultQuizMixesInAtMostThreeDueItemsTheMostOverdueFirst` (`:99-112`)
  checks that the quiz has ten questions and then calls `QuizDraw.dueQuestions` directly.
  Passing `limit: 10` in `Quiz.draw` leaves it green.
- `SpeedRoundTests.nothingMasteredStartsNothingAndFiveStartARound` never tries four, and the
  model starts a round with three ([L17](#l17), Run).
- `GapSentenceTests.aVosLearnerIsAskedVos` (`:303-310`) asserts only that no question is tú. 94
  of the 741 sentences are second person, so a round of ten may hold none.
- `PracticeSetTests.aListAsksItsVerbsInOrder` tests the stored order. `scopedQuestions` shuffles
  the verbs before asking.
- `AnswerFrameTests.everyCellsWrittenAnswerFillsItsFrame` claims every cell the quiz can ask and
  iterates `DisplayTense.conjugatedTenses`, which holds neither the gerundio nor the participio.
- No test asserts that a model's first round draws five distinct verbs.

**Fixed on `master` (2026-11-29, Phase 16).** Ten More over eight due verbs asks exactly three,
the three looked up longest ago, in the quiz itself; the Speed Round's four was Phase 9's; a vos
learner is drawn fifty rounds and asked at least twenty vos sentences; a list's quiz asks every verb
of the list (`aListKeepsItsVerbsInOrderAndItsQuizAsksEachOfThem`); the frame test covers the levels'
tenses and the participio and checks that it reached each; and `aModelsFirstRoundDrawsFiveDistinctVerbs`
draws a hundred seeds alone and mixed.

<a id="t5"></a>
### T5. The mix is tested on a quiz the app never starts (Read, Low)

`QuizVerbMixTests` and `QuizLevelTests.aQuizAsksEachWeightAtItsShare` draw thirty-question
`allVerbs` scopes, which are unranked, so they hold no choice question and no due items. The
`questionCount == roundLength` clause of `isRanked` exists to tell them from the app's quiz. The
one test of a real round, `aTenQuestionQuizMixesToo`, accepts four or five irregular questions of
nine where the code gives exactly four ([L15](#l15)). Nothing tests a ranked round with due items
mixed in.

**Fixed on `master` (2026-11-29, Phase 16).** Both suites now draw the quiz the Quiz tab starts:
a ranked round and two rounds of Ten More, answered rightly. Phase 6 had already made the ranked
round exactly half irregular and tested due items in Ten More. Measuring the app's own quiz found
two things the long draws hid, both fixed in the draw; see Phase 16's note.

<a id="t6"></a>
### T6. The drivers answer a choice by typing, and every suite writes its own (Run for the first, Low)

- Six suites' drivers answer whatever question is on screen through `process(proposedAnswer:)`,
  the choice included: `QuizTests` `:48`, `QuizRoundTests` `:33-46`, `QuizLeaderboardTests`
  `:28-32`, `QuizHubTests` `:25-34`, `QuizPersonalBestTests` `:32-43`, and `QuizScopeTests`
  `:275-288`. A wrong typed answer there inserts a re-ask the app never makes ([C11](#c11)). Only
  `ChoiceQuestionTests` uses `submitChoice`.

  **The first point fixed on `master`, 2026-11-28, Phase 1:** the six drivers choose a choice
  through `Quiz.chooseIfAsked(rightly:)` (`ConjugarTests/Models/QuizChoiceDriver.swift`), since a
  typed answer to one now changes nothing and a typing loop would never end. The rest of T6 is
  Phase 16's.
- `func makeQuiz` is defined in 18 files, a settings fake with a level and region is built 24
  times, `rightAnswer` 11 times, and there are 24 hand-written loops that answer until a quiz
  ends.
- Nothing guards the tests against a `CONJUGAR_QUIZ_FIXTURE` default left in the simulator.
  `Quiz.fixtureRun` reads `UserDefaults.standard` inside `Quiz.start`.
- Many tests never quit their quiz. Each leaves a `QuizAbandonment` entry in the shared
  `Current.getterSetter` and a repeating timer that nothing stops ([C2](#c2)).

**The rest fixed on `master` (2026-11-29, Phase 16).** `ConjugarTests/Models/QuizTestSupport.swift`
replaces `QuizChoiceDriver.swift`: `Quiz.test`, `Settings.test`, `PracticeStore.test`, `TestDate`,
`TestClock`, the driver, and the signal reader. 34 files build their quizzes through it, the
copies of `rightAnswer` are gone, and 14 files call `finishRound` 39 times where hand-written loops
stood. Fifteen loops stay, each asserting every answer or answering in a pattern of its own. Phase 14 had already kept a fixture from a unit test's quiz;
`QuizGuardTests.aFixtureLeftInTheDefaultsReachesNoTestsQuiz` now pins it. `Quiz` takes an
`abandonment:` store, which `Quiz.test` fills, so a quiz never quit leaves nothing in the shared
defaults. Phase 1 had already stopped the timer at `deinit`.

<a id="t7"></a>
### T7. The wall clock, shared generators, and the simulator's language (Low)

- `.claude/rules/testing.md` asks for a fixed calendar and date. `daysAgo` in
  `QuizPracticeTests` (`:23-25`), `QuizRecordSessionTests` (`:30-32`), `QuizHubTests`
  (`:36-38`), and `SpeedRoundTests` (`:23-25`), and `DailySessionTests`' helper, count back from
  `Date.now` in 86,400-second days. `QuizHubTests` `:142` could fail at midnight.
- A `private static var generator` is shared by the tests of five suites (`QuizPracticeTests`
  `:179`, `QuizRecordSessionTests` `:272`, `SpeedRoundTests` `:95`, `VerbEssentialsTests` `:39`,
  `ModelPracticeTests` `:52`), so what each test draws depends on the order they ran in.
- Three helpers draw from the system's generator, so a failure could not be reproduced:
  `QuizTests` `:35`, `QuizScopeTests` `:33`, and `VerbCollectionTests` `:184`.
- Six tests assert English text (`AnswerDiagnosisTests.linesInEnglish`, `RecognitionTests`
  `:263-264` and `:309`, `GapSentenceTests` `:337`, `ChoiceQuestionTests.aReasonNamesItsTenses`,
  `DailyChallengeTests.theSharedTextIsTheAgreedText`), and the scheme's test action sets no
  language. The suite passes because Conjugar's simulator is English.

**Fixed on `master` (2026-11-29, Phase 16).** No pedagogy test reads the wall clock for a date it
compares: each uses `TestDate` or an injected clock. No suite shares a generator between tests. The
three helpers are seeded. The scheme's test action now sets English (`language = "en"`, `region =
"US"`); with it set to Spanish for one run, the three English-text tests tried failed.

<a id="t8"></a>
### T8. Numbers tied to today's verbs, and names nothing pins (Low)

- `ModelPracticeTests` asserts 94 groups and 65 practiced alone (`:82-83`), the verb counts of
  particular models (`:68`, `:94-97`, `:315`), and the first three exemplars (`:103`).
  `MasteryTests` asserts 46 and 50 (`:124-125`). None says it is a tripwire, and the next verb
  import breaks each.
- No literal pins `tapDailyReminder`'s `enabled` values, `viewPracticeSet`'s `invalid`,
  `tapSharePracticeSet`'s `method` values, or the names `tapResetPractice`,
  `tapKeepPracticeSet`, and `viewMastery`.
- `Achievement.points` is read only by tests. The identifiers and points match
  `GameCenterResources.gamekit/gameCenterResources.json` today, checked by hand. No test
  compares them.
- `StandardVariants`' tables are keyed by 26 infinitives. All are in the verb map today
  (Script). No test sweeps them, and seven participle keys (refreír, suscribir, describir,
  prescribir, circunscribir, proscribir, adscribir) have no graded example, so a renamed verb
  would lose its variant silently.
- The two content checks are one loop and three helpers written twice (`GapSentenceTests`
  `:46-114`, `ChoiceQuestionTests` `:58-156`), and the choice check lacks the sentences' guard
  against a tú-only word outside the braces.

**Fixed on `master` (2026-11-29, Phase 16).** The counts say they are tripwires and where the docs
give them. `AnalyticsTests` pins the three names and the five values named by constants.
`AchievementTests.theIdentifiersAndPointsAreTheGameCenterResources` reads the `.gamekit` file from
source. `StandardVariants`' three tables are internal now, and
`QuizGradingTests.everyVariantTablesVerbIsKnownAndItsVariantIsRight` sweeps their 25 verbs (not 26)
and grades every participle. `AuthoredSentenceCheck.swift` holds the shared check, which the choices
now pass with the tú-only guard too.

<a id="t9"></a>
### T9. What has no test (Low)

Beyond what the findings above name, by risk:

1. A miss, then a right re-ask, and what My Mistakes holds ([L1](#l1)).
2. A repaired diagnosis and the record ([L2](#l2)).
3. The parameters of `startQuiz`, `completeQuiz`, and `quitQuiz` ([P6](#p6)), and anything else
   in a quiz view.
4. What each of the three quiz links does over the results or a sheet ([C1](#c1), [C2](#c2)).
5. The challenge's key around midnight, and `DailyChallenge.draw` when all twenty attempts
   repeat a verb.
6. Choice exclusion across more than one Ten More.
7. A mixed model round when the known models change between rounds.
8. Decomposed accents in an answer, which work (Run) and are pinned nowhere.

**Fixed on `master` (2026-11-29, Phase 16).** Items 1 to 4 had tests from Phases 1, 2, and 10.
New: `theKeyTurnsOverAtTheLearnersMidnight` and `aDrawWhoseEveryAttemptRepeatsAVerbEndsWithTheLast`
(5), `everyTenMoreAsksAChoiceNotYetAskedUntilAllHaveBeen` (6),
`aMixedRoundsPartnersFollowTheRecordBetweenRounds` (7), and `anAnswerWithDecomposedAccentsIsRight` (8).

<a id="konjugierens-findings-checked-here"></a>
## Konjugieren's Findings, Checked Here

Read after the findings above were written down. IDs are those of
[`../Konjugieren/plans/pedagogy_fixes.md`](../../Konjugieren/plans/pedagogy_fixes.md), all of
whose phases were "Not started" on 2026-11-27. A finding Konjugieren later fixes is still a
finding here, since the port carried the defect.

### Carried over in the port

| Konjugieren | Here | Evidence |
|---|---|---|
| L2: a right re-ask empties My Mistakes | [L1](#l1), the same code | Run |
| L3: a repaired diagnosis counts as right | [L2](#l2), the same code | Run |
| L4: the slip rule calls grammatical errors slips | [L10](#l10), narrower. Most classic Spanish errors are diagnosed first. dijieron, hablastes, and oies get through, and the minimum counts the frame's words here where it counted a digraph's letters there | Run |
| L5: an answer credits a key conjugation it never showed | [L4](#l4), narrower. A regular cell is a pattern here, so only irregular cells raise a key: tienes and ten for tengo | Run |
| L6: two reveals master a verb | [L5](#l5), the same code | Run |
| L7: opening a page erases the record | [L6](#l6), the same code | Run |
| L8: diagnoses that mislead | [L12](#l12), in part. No line here is false. Three point away from the lesson | Run |
| L9: a round asks a question twice | [L14](#l14). The default draw keeps its own questions distinct here (`QuizDraw`'s `fits`). Repeats come from due items and small scopes | Run |
| L11: the mix is for the drawn questions | [L15](#l15). Four of nine at three levels, every round | Run |
| L12: a quit challenge is taken again | [L16](#l16), the same code | Run |
| L13: "the same on every device" within one build | [L16](#l16). Here the code's comment and `feature_architecture.md` already say so. The link and the hub's string do not | Read |
| L14, the score: a choice of two in the ranked score | [L15](#l15) | Read |
| L15: the clock counts ticks | [L17](#l17). Here nothing watches the scene's phase at all | Read |
| L16: a ranked round mixes in due items | [L15](#l15) | Read |
| L17: the reminder counts what its session will not ask | [L20](#l20) | Reviewer |
| L19: dismissing the card hides its items | [L5](#l5) | Run |
| L21: the frame's own word typed into the blank | In part. "no hables" typed into `¡no [ ]!` is right here. "no arrepientas" typed into `¡no te [ ]!` becomes "no te no arrepientas", wrong at once, and a trailing period is a wrong letter ([L10](#l10)) | Run |
| C1: the reminder's unordered tasks | [C7](#c7) | Suspected |
| C2: the store keeps its calendar | [C8](#c8) | Read |
| C3: a session across midnight | [C3](#c3) | Run |
| C5: a failed decode replaced by nothing | [C12](#c12), in part. The browse fixes saved the record itself. Four small stores remain | Read |
| C6: the injected clock | [C4](#c4) | Read |
| C7: the challenge's smaller holes | [L16](#l16): twelve results, future dates, the stale row. A link to a taken challenge of another day opens the hub and shows nothing of it here too | Run and Read |
| C8: the cap does not keep a QR code coarse | [C5](#c5). 171 modules of 177 for the worst hundred | Run |
| C9: a shared My Verbs carries recent lookups | [C5](#c5) | Read |
| P1: a one-verb group's key names the verb | [P1](#p1). Models here, 29 of them, against 18 ablaut groups | Read |
| P2: the browse fix left Share open | [P2](#p2), the same code | Read |
| P3: a second round of My Mistakes | [P3](#p3) | Run |
| P4: sources that exist only after the record says something | [P4](#p4) | Read |
| P7: "(not which)" is untrue of a collection | [P5](#p5) | Read |
| P8: Decision 5 held by vigilance | [P6](#p6). Here the parameters are also assembled in a view | Read |
| P9: the analytics vocabulary decides behavior | [P7](#p7) | Read |
| G2: `feature_architecture.md`'s analytics rows | [G1](#g1) | Read |
| G4: comments that say what the code does not | [G2](#g2): the schedule's header, the record's comment, and `Mastery.intro` | Read |
| S1, S2, S3: the modes' parallel paths, `QuizView`, the kind beside its fields | [S1](#s1), [S2](#s2), [S3](#s3) | Read |
| S4, S5: one rule written several times | [S4](#s4) | Read |
| S7: the store holds six things, and Reset lives in a view | [S5](#s5). Here Reset does forget first opens | Read |
| S8: small things | [S8](#s8), and [C11](#c11) for the missing guard against a choice | Read |
| T2: the determinism tests see one process | [T2](#t2). `SplitMix64`'s first two outputs are pinned here. The sampling and a draw are not | Reviewer |
| T3: single-seed tests that chance would pass | [T3](#t3) | Reviewer |
| T4: at most three due items is not shown | [T4](#t4) | Read |
| T5: numbers tied to today's verbs | [T8](#t8) | Reviewer |
| T6: drivers that type into a choice, and a fixture default nothing guards | [T6](#t6) | Run and Reviewer |
| T7: the suite depends on the simulator's language | [T7](#t7) | Reviewer |
| T9: what has no test | [T9](#t9) | Reviewer |
| G5: `StandardVariants`' keys are unchecked | [T8](#t8) | Reviewer |

### Did not carry over

- **L10: a custom quiz of verbs alone lifts the level's restrictions.** `CustomQuiz.pool(level:)`
  returns the level's own pool when no tense is chosen, and Conjugar restricts no cell to certain
  verbs.
- **L14, the English: a choice's English answers it.** Conjugar holds the English until the
  choice, which is the fourth of the Closing's porting notes.
- **P5: a staged paragraph says nothing on the screen is sent.** No such sentence is staged here.
- **P6: the staged text omits the wrong answers kept for the Tutor.** Conjugar keeps none: there
  is no `QuizErrorHistory`. The staged paragraphs do say that opened verbs and practiced
  conjugations are kept on the device.
- **P10: a comment says the right answer reaches telemetry.** No such comment here.
- **G3: `docs/release.md` lacks the Camera's QR check.** It passed on 2026-11-24 and is recorded.
- **G4, the challenge's comment.** Conjugar's says the tests pin "the seed and the draw's
  determinism rather than a list of questions", which is what they do.
- **S6: one set of strings holds three kinds of key.** Each draw here takes the session's earlier
  questions and reads its own kind from them.
- **T1: two tests assert five strong questions.** No test here asserts an exact count on a ranked
  round. The one test of a real round is looser than the code ([T5](#t5)).
- **T4's other three.** Conjugar has no pause to test. Its reminder test runs on the injected
  clock, at ten in the morning. Its wrong-round test asserts that the round started.
- **T6's shared state.** No pedagogy suite assigns `Current`, and every `Quiz` has its own store,
  which the browse fixes' Phase 13 did.

### Do not apply to Spanish

- **L1, as stated** (the Imperativ of the modals, persons German lacks). Conjugar's engine marks
  the truly defective verbs. The Spanish counterpart is [L7](#l7), which is about use and not
  about forms that do not exist.
- **L4's digraph parts, L20** (a digraph marked as an error), **C4** (the Swiss ß in Name the
  Conjugation), and **T8** (content checks that fold ß) rest on umlauts and ß. Spanish has no
  accepted respelling, and both content checks compare the engine's form.
- **L8's particulars** (the weak-verb line, Duden's doublets) and **D4** and **D8** are German
  grammar. Conjugar's counterparts are [L12](#l12) and [D8](#d8).
- **L18** names German sentences. Conjugar's own are under [L21](#l21).
- **G1** concerns Konjugieren's research report. Conjugar has none of its own.

### Found here and not in Konjugieren's review

[C1](#c1) (a quiz link over the results), [C2](#c2) (a sheet's quiz torn down), [L3](#l3) (a
review never asks the form missed), [L8](#l8) (the weights), [L9](#l9) (the -ir stem changers in
the exercises), [L11](#l11) (a reflexive command without its pronoun), [L13](#l13) (vayamos),
[L18](#l18) (a sentence that names its tense), [L19](#l19) (Advanced's verbs), the vos learner's
challenge in [L16](#l16), the uncapped list and the borrowed source in [C5](#c5), [C6](#c6),
the calendar system in [C8](#c8), [C9](#c9) (the accent keys), [C10](#c10) (the Live Activity),
[A1](#a1) to [A4](#a4), and the progress bullet in [P5](#p5). Several are Spanish alone. C1, C2,
L3, C6, C10, A2, and the uncapped list may exist in Konjugieren too. I did not look, as the
prompt asked.

<a id="decisions-for-josh"></a>
## Decisions for Josh

Each was a question the code cannot settle. **Josh answered all 23 on 2026-11-27**, taking the
recommendation each time, and the answer follows each decision. The options are kept so that a
later reader can see what was weighed. Where Konjugieren's plan records his answer to the same
question that day, the recommendation was that answer. Build to the answer. Where an answer
leaves a list, a line, or an entry for Josh to review, the phase says so, and its session brings
him that before building on it.

<a id="d1"></a>
**D1. What happens to a quiz in a sheet when a link arrives?** ([C2](#c2))

- (a) The sheet's quiz stays. A `quiz/start`, `quiz/daily`, or `quiz/challenge` link, and a
  waiting practice set, wait until it ends.
- (b) The link wins, and the sheet's quiz is quit as Quit would quit it.
- (c) As now.

**Recommended: (a).** It agrees with Josh's ruling of 2026-11-25 for the browse fixes, that a
link closes the game and leaves alone the sheets that views own. Under any answer, a quiz that
does go away quits properly.

**Answered (Josh, 2026-11-27): (a). The sheet's quiz stays, and the link or the waiting practice set waits until it ends.**

**Built (2026-11-28, Phase 1)** with two choices the answer left open, which the session put to
Josh when he paused it, and he said to continue: every link waits, not only the quiz links and a
practice set's, and it waits until the sheet closes, not only until its quiz ends.

<a id="d2"></a>
**D2. When does a miss leave My Mistakes?** ([L1](#l1))

- (a) On a right answer that is neither a re-ask nor a repaired second attempt: in a later
  question on the same item, or in My Mistakes itself.
- (b) As now, on any right answer, the re-ask's included.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27).** A right re-ask and a right
second attempt, a slip's included, leave the miss on the list.

**Answered (Josh, 2026-11-27): (a). A right re-ask and a right second attempt, a slip's included, leave the miss on the list.**

**Built (2026-11-28, Phase 2).** A right first answer in a cell that cannot raise the item
([D5](#d5)) still takes the miss off the list, as Konjugieren's plan says for the same case.

<a id="d3"></a>
**D3. What does a repaired diagnosis do to the record?** ([L2](#l2))

- (a) It counts as wrong for the record: the item starts over and enters My Mistakes. The half
  points stay.
- (b) It counts as neither: the item keeps its box and its due date, and enters My Mistakes.
- (c) As now, it counts as right.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27).** A slip's repair still counts as
right for the box, once [L10](#l10) has made a slip mean a typing slip.

**Answered (Josh, 2026-11-27): (a). A repaired diagnosis counts as wrong for the record. A slip's repair still counts as right for the box.**

**Built (2026-11-28, Phase 2),** on a re-ask too: a diagnosis's repair counts as wrong wherever it
comes.

<a id="d4"></a>
**D4. Should a review ask the form that was missed?** ([L3](#l3))

- (a) Yes. The record remembers the cell last missed, and for a pattern the verb. Review and My
  Mistakes ask that cell while the miss stands, and otherwise draw among the irregular cells
  built on the key.
- (b) Only the draw: a review asks any irregular cell built on the key, not always the key's own.
- (c) As now.

**Recommended: (a).** Konjugieren's review did not ask this. Its D5 answers the other half
([D5](#d5) here). The remembered cell is an optional field, so stored records still decode.

**Answered (Josh, 2026-11-27): (a). The record remembers the cell last missed, and for a pattern the verb.**

**Built (2026-11-28, Phase 2).** The draw that replaces the key's own cell is among the cells that
show the key, not every irregular cell built on it, or a review could ask tienes and never move
tengo.

<a id="d5"></a>
**D5. Which answers may raise an irregular verb's key conjugation?** ([L4](#l4))

- (a) A wrong answer on any cell built on the key still sends the item back. A right answer
  raises it only on a cell that shows what the key shows: for the yo presente, a cell with the
  same irregular letters (tenga for tengo, not tienes or ten); for the yo pretérito, a cell on the
  same stem.
- (b) The cells that show something else (tienes, ten, era) become items of their own or
  patterns.
- (c) As now.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27).** The rule should come from the
engine, by comparing the letters it marks irregular in the two forms, and not from a list of
persons.

**Answered (Josh, 2026-11-27): (a). A right answer raises a key only on a cell that shows what the key shows, judged from the engine's marked letters.**

**Built (2026-11-28, Phase 2)** as `PracticeItem.mayRaise(_:of:in:)`. Phase 2's How it differed has
the rule and its two known misses.

<a id="d6"></a>
**D6. How far can the review card raise an item, and what does dismissing it do?** ([L5](#l5))

- (a) A reveal raises an item no further than the second box, so that only a typed answer reaches
  mastery.
- (b) After the reveal the card asks "Knew them" or "Didn't", and only the first raises.
- (c) A reveal reschedules and never raises.
- (d) As now.

And for a card dismissed unrevealed: (i) hide the card for the day and leave its items due for
Review and the daily session, or (ii) as now, snooze the items.

**Recommended: (a), and (i), Josh's answers for Konjugieren (2026-11-27).** An item already in
the second box or above is rescheduled by a reveal at its own box.

**Answered (Josh, 2026-11-27): (a), and (i). A reveal raises an item to the second box at most, and a dismissal hides the card for the day and leaves its items due. This replaces the browse plan's rules that a revealed card always moves an item up and that a dismissal snoozes it.**

**Built (2026-11-28, Phase 3)** with one choice the answer left open: a dismissal hides the card
itself for the rest of the day, so no other verb's card takes its place at the next opening, as
one did when the dismissal snoozed only the dismissed verb's items. Josh may prefer the narrower
reading, which would keep the dismissed verbs rather than the day.

<a id="d7"></a>
**D7. When does opening a verb's page send its key conjugations back to the first box?**
([L6](#l6))

- (a) Never. A lookup only enters items that are not yet in the record.
- (b) Only from search, the one route that says "I had to look this up": a result, the guess, and
  Look Up a Verb. Not from a correction's link, My Verbs, a related verb, a model or a
  collection, the widget, Spotlight, or a link.
- (c) From any route, but one box down rather than to the start.
- (d) As now.

**Recommended: (b), Josh's answer for Konjugieren (2026-11-27).** There it replaced his earlier
rulings, the widget's included. Every other route enters a verb's items if they are new and
demotes nothing, and Test Me's right answers can then raise an item.

**Answered (Josh, 2026-11-27): (b). Only search demotes: a result, the guess, and Look Up a Verb. This replaces the earlier rule that any open but the review card's restarts the verb, the widget's included.**

**Built (2026-11-28, Phase 3).** A row of the recents (`recent`) and of the full list with the
search field empty (`browse`) do not demote, since neither is a search's result.

<a id="d8"></a>
**D8. Are dijieron, hablastes, and oies typing slips?** ([L10](#l10))

- (a) Leave them as slips. Simplest.
- (b) Name them, with new lines for Josh to review in both languages, such as "After the j of
  this pretérito, the ending is -eron." and "The tú pretérito has no final s."
- (c) Wrong at once, with no second attempt.

**Recommended: (b), by Josh's answer to the like question for Konjugieren (its D4,
2026-11-27).** Under [D3](#d3) a repaired one then counts as wrong for the record.

**Answered (Josh, 2026-11-27): (b). The three errors are named, with new lines that Josh reviews in both languages before they ship.**

**Built (2026-11-28, Phase 4), for Josh to review.** Each is the right form with one change. The
lines:

| Case | Example | English | Spanish |
|---|---|---|---|
| `iAfterPreteriteJ` | dijieron, trajiera, condujiese | In decir, the ending loses its i after the pretérito’s j. | En decir, la terminación pierde la i tras la j del pretérito. |
| `preteriteFinalS` | hablastes, tuvistes; for vos too | The pretérito for tú has no final s. | El pretérito de tú no lleva s final. |
| `iBetweenVowels` | oies, huio, construien | In oír, an i between vowels is written y. | En oír, la i entre vocales se escribe y. |

The j check covers the cells built on the pretérito's third person plural (the pretérito ellos,
both imperfect subjunctives, the futuro de subjuntivo), and only verbs whose infinitive has no j,
so tejieron stays right. The y check covers verbs whose infinitive has no y, so ayudar's y is never
called an i. leió keeps its older line, which names the ending.

<a id="d9"></a>
**D9. Is a reflexive-only verb's command right without its pronoun?** ([L11](#l11))

- (a) No. Only atrévete is right. "atreve" is one edit short of nothing accepted, so it goes to
  the correction, which shows atrévete.
- (b) As now.

**Recommended: (a).** The bare gerundio stays accepted.

**Answered (Josh, 2026-11-27): (a). Only the form with its pronoun is right for a reflexive-only verb's affirmative command. The bare gerundio stays accepted.**

**Built (2026-11-28, Phase 4).** "atreve", "queja", and "arrepiente" go to the correction at once,
with no diagnosis, and it shows atrévete.

<a id="d10"></a>
**D10. Three rulings on what is right and what a line says.** ([L12](#l12), [L13](#l13))

- **vayamos.** Accept it beside vamos for ir's nosotros command? **Recommended: yes**, after the
  session reads the *Diccionario panhispánico de dudas* on ir and brings Josh the entry, as Phase
  0's audit did for its rows.
- **A leading que** before a subjunctive ("que hable"). Forgive it, as a subject pronoun is
  forgiven? **Recommended: yes**, for the subjunctive tenses only.
- **A dropped accent that lands on a tense the session does not ask** (hablare for hablaré).
  Name the tense, or say "Almost!"? **Recommended: "Almost!"** when the answer differs from a
  right one only in accents and the cell it matches is in a tense outside the session's pool.
  Within the pool, hablo for habló keeps its line.

**Answered (Josh, 2026-11-27): vayamos is accepted once the session has read the *Diccionario panhispánico de dudas* on ir and shown Josh the entry; a leading que is forgiven before the subjunctive tenses only; and an accent-only miss that lands on a tense outside the session's says "Almost!".**

**Built (2026-11-28, Phase 4).** **The entry, for Josh.** rae.es refused the scripted fetch, as it
did for the variant audit, and Claude in Chrome was not connected, so the session read the DPD's
[ir](https://www.rae.es/dpd/ir) entry through search-engine extracts, as the audit's first pass
did. They say that vamos is "hoy la primera persona del plural del presente de indicativo", that it
is used "con más frecuencia que vayamos" as the exhortation, as a remnant of its old subjunctive
value, and that vayamos in that sense "ha quedado casi relegada a la lengua literaria". So vayamos
is standard and rarer. It is accepted in the quiz only, and the verb page keeps vamos. Josh may
want the page read in Chrome before he commits. **que** is forgiven before the eight subjunctive
tenses, simple and compound, then a subject pronoun (que yo hable), but not before a negative
command. **The session's tenses** are `Quiz.askedTenses`: the scope's pool at the level, and every
tense the session's questions ask, so a review's tenses beyond the level count.

<a id="d11"></a>
**D11. Which commands should the quiz never ask?** ([L7](#l7))

- (a) No command of haber, and none of the verbs on a list Josh reviews: verbs said of things
  rather than to people (ocurrir, suceder, existir, resultar, parecer, gustar and its kind) and,
  if he wishes, poder, deber, and soler. The rule holds in every quiz, the challenge and the
  widget included. The verb page is left alone.
- (b) haber only, by a rule in the code.
- (c) As now.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27)**, with a shorter list than
German's: sepa and quiera are commands people give, so saber and querer stay. The session drafts
the list from the 1,000 most frequent verbs and brings it to Josh before marking any.

**Answered (Josh, 2026-11-27): (a). No command of haber, and none of the verbs on a list the session drafts and Josh reviews before any is marked. saber and querer stay.**

**The list (Josh, 2026-11-28): the core 45, drafted from the 1,000 most frequent verbs.**
Auxiliaries and modals: haber, poder, deber, soler. Events and things: ocurrir, suceder, existir,
resultar, surgir, transcurrir, funcionar, durar, costar, valer, caber, bastar, sobrar, abundar,
predominar, estallar, brotar. Relations between things: parecer, significar, consistir, constar,
corresponder, pertenecer, equivaler, radicar, incidir, conllevar, oscilar, carecer, constituir.
gustar's kind: gustar, encantar, interesar, importar, doler, apetecer, fascinar. States nobody
chooses: nacer, fallecer, desconocer, merecer. Ten borderline verbs stay askable: necesitar,
poseer, afectar, ocasionar, originar, suscitar, coincidir, culminar, emerger, fluir. Considered
and kept: morir, depender, suponer, faltar, molestar, preocupar, sorprender, aparecer, desaparecer,
crecer, sufrir, padecer, tardar, pesar, quedar, implicar, causar, provocar. Verbs beyond the 1,000
were not screened.

<a id="d12"></a>
**D12. The weights.** ([L8](#l8))

- (a) Commands weigh 1 at every level, so a Beginner round is one command in four. The two
  imperfectos de subjuntivo weigh 1 each, a tense's weight between them.
- (b) Commands weigh 1 at Beginner only.
- (c) As now.

And should a session first check the ladder against the *Plan curricular*, as Phase 4 meant to?

**Recommended: (a), and yes.** Konjugieren's review did not ask about weights, so this has no
answer to borrow.

**Answered (Josh, 2026-11-27): (a), and yes. Commands weigh 1 at every level and the two imperfectos de subjuntivo 1 each, after a session has compared the ladder with the *Plan curricular* and brought Josh any disagreement.**

**The comparison (2026-11-28).** Phase 5 read section 9 (El verbo) of the PCIC's three grammar
inventories at cvc.cervantes.es (`02_gramatica_inventario_a1-a2.htm`, `_b1-b2`, `_c1-c2`), with
each table cell split by level. A1: the presente only (regular verbs; ser, estar, haber, ir). A2:
the presente's common stem changes, saber, and dar; the imperfecto, indefinido, and perfecto; the
gerundio; and the affirmative imperative of tú, vosotros, usted, and ustedes (di, haz, pon, sal).
B1: the futuro simple, condicional, pluscuamperfecto, presente de subjuntivo, and the negative
imperative. B2: the futuro perfecto, condicional compuesto, and the subjunctive's imperfecto (-ra
and -se), perfecto, and pluscuamperfecto. C2: the pretérito anterior and the futuro de subjuntivo,
both marked disused in Hispanoamérica. No level names a nosotros command. Three disagreements went
to Josh, who answered on 2026-11-28:

- **Commands at Beginner** (PCIC A2): **kept at Beginner**, at the new weight of 1.
- **The futuro at Elementary** (PCIC B1; the corpus's fifth tense at 8.6%): **kept at Elementary**.
- **The futuro perfecto at Intermediate** (PCIC B2; 0.05% of verb words): **moved to Advanced**.

Elementary leaves out the vosotros command, which the PCIC's A2 has; it was mentioned to Josh and
not changed.

<a id="d13"></a>
**D13. Which verbs does Advanced draw?** ([L19](#l19))

- (a) Every verb, but weighted toward use: most questions from the 1,000 most frequent, and the
  rest from beyond.
- (b) A band of its own, such as the 3,000 most frequent.
- (c) As now, uniformly over all 4,811.

**Recommended: (a).** It keeps "every verb" true of the level and stops rare verbs from being
half of it.

**Answered (Josh, 2026-11-27): (a). Every verb, weighted toward use. The session proposes the share that comes from the 1,000 most frequent and tells Josh what it chose.**

**Chosen (Phase 5, 2026-11-28): four in five.** Two questions of every ten, and one of a
challenge's five, ask a verb beyond the 1,000 most frequent; the rest ask one within them. The
uniform draw gave 47%. Two in ten keeps a rare verb in nearly every round, which is what makes
Advanced every verb, while the forms a learner meets most stay most of the quiz. Josh may move
`QuizDraw.beyondFrequentShare`.

<a id="d14"></a>
**D14. What does a round do when its scope has fewer than ten distinct questions?** ([L14](#l14))

- (a) It is shorter. A one-verb model at Beginner asks what it has.
- (b) It repeats to reach ten, with repeats as far apart as the round allows.

And should Ten More avoid the questions of the session's earlier rounds while others remain? And
should a second attempt identical to the first be ignored?

**Recommended: (a), and yes, Josh's answers for Konjugieren (2026-11-27), and yes.**

**Answered (Josh, 2026-11-27): (a), yes, and yes. A small scope's round is shorter, Ten More avoids the session's earlier questions while others remain, and a second attempt identical to the first is ignored.**

**Built (2026-11-28, Phase 6)** with one reading the answer left open: once a scope's unasked
questions run out mid-round, Ten More fills the round with the session's earlier questions, none
twice, so a round is shorter than ten only when the scope itself has fewer than ten. Ten More is
offered only while an unasked question remains. Josh may prefer a round of only the unasked ones.

<a id="d15"></a>
**D15. What is the mix a promise about, and what does a ranked round hold?** ([L15](#l15))

- **The mix.** (a) The whole round of ten: draw ten, then let due items and the choice take slots
  of matching role and irregularity where they can. (b) The drawn questions alone, with the doc
  corrected to say so.
- **Due items in a ranked first round.** (a) Keep them. (b) Mix them in from Ten More on, so that
  every ranked round is the level's own mix. (c) Rank only a round with none.
- **The choice question's ten points.** (a) Keep the round out of 100. (b) Leave the choice out
  of the posted score.

**Recommended: the mix (a), due items (b), the points (a), Josh's answers for Konjugieren
(2026-11-27).** The second narrows the rule that a default session mixes in up to three due
items: the first round would have none, and Ten More, the daily session, and Review ask them.

**Answered (Josh, 2026-11-27): the mix (a), due items (b), the points (a). The mix is of the whole round of ten, due items join from Ten More on, and the choice keeps its ten points. The second narrows the rule that a default session mixes in up to three due items.**

**Built (2026-11-28, Phase 6),** and the daily session's due items take slots of its mix too, so
half a daily session is irregular however many items are due.

<a id="d16"></a>
**D16. Should the exercises ask a key's irregular cell when its own is regular?** ([L9](#l9))

- (a) Yes. Verb Essentials and Verb Models ask él pidió where pedí is regular, the row names the
  person, and the model's group counts that item. The four-form line shown and shared stays
  yo's.
- (b) As now.

**Recommended: (a).**

**Answered (Josh, 2026-11-27): (a). The exercises ask a key's first irregular cell where its own is regular. The four-form line stays yo's.**

<a id="d17"></a>
**D17. How much should Complete the Sentence say about the tense?** ([L18](#l18))

- (a) As now: the tense is named, and the English shows from the start.
- (b) The tense is hidden where a flag on the sentence says its context forces it (a subjunctive
  trigger, a si clause, ojalá), which means a pass over the 741 sentences for second answers.
- (c) Only the mood is named, with the same pass.

**Recommended: (a) for now, and (b) with the next batch of sentences**, when someone is reading
them anyway. Under (b) or (c) the English moves to after the answer.

**Answered (Josh, 2026-11-27): (a) for now, and (b) with the next batch of sentences. Nothing is built for this until then.**

<a id="d18"></a>
**D18. Three rulings on the daily challenge.** ([L16](#l16))

- **A quit challenge.** (a) It is taken from its first answer, with its unanswered questions
  counted wrong, and leaving the app during one counts as quitting it. (b) It may be taken again,
  and its result cannot be shared. (c) As now.
- **Across versions.** (a) Accept "the same within a version", and put a content version in the
  link, so that the app can say when a friend's link comes from another version. (b) Freeze a
  list of verbs for each level. (c) Put the five questions in the link.
- **tú and vos.** (a) The challenge draws no second-person-singular cell whose tú and vos forms
  differ in irregularity, so that both learners answer questions of the same kind. (b) The key
  gains the second person, and a tú learner and a vos learner have different challenges. (c) As
  now.

**Recommended: (a) and (a), Josh's answers for Konjugieren (2026-11-27), and (a).** The third is
Conjugar's alone. Phase 23's session chose today's behavior without asking.

**Answered (Josh, 2026-11-27): (a), (a), and (a). A challenge is taken from its first answer, the link carries a content version, and the draw takes no second-person-singular cell whose tú and vos forms differ in irregularity.**

**A link's date (Josh, 2026-11-29), asked after Phase 8:** a link opens once its day has begun
anywhere on Earth, not only in the learner's time zone, so that a friend ahead can share the
morning's challenge. Only a day that has begun nowhere is refused.

<a id="d19"></a>
**D19. Does leaving the app pause the Speed Round?** ([L17](#l17))

- (a) No. The minute is a minute.
- (b) Yes, with the clock measured in time rather than ticks.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27).**

**Answered (Josh, 2026-11-27): (a). The minute is a minute.**

<a id="d20"></a>
**D20. May a quiz or share signal name a model?** ([P1](#p1), [P2](#p2), [P5](#p5))

- (a) No. `startQuiz` and `tapShareCollection` send `collection: model` for any model, of one
  verb or of forty. The five fixed lists keep their keys.
- (b) Only the 29 one-verb models are withheld.
- (c) Keep the keys, and say in the docs and the policy that a model's name is sent and that for
  some models it is a verb.

**Recommended: (a), Josh's answer for Konjugieren's ablaut groups (2026-11-27).** There the
answer was not asked of `viewCollection`, which kept a group's key outside a correction, as the
browse fixes decided. Ask Josh whether that holds here too.

**Answered (Josh, 2026-11-27): (a) for `startQuiz` and `tapShareCollection`. `viewCollection` keeps a model's key outside a correction, as the browse fixes decided.**

<a id="d21"></a>
**D21. How often does a Review or My Mistakes session report its completion?** ([P3](#p3))

- (a) Once, at its first round. A later round sends no `completeQuiz`.
- (b) Each round, as now, with the staged sentence corrected to say that a second round shows
  more than ten were due or missed.

**Recommended: (a), Josh's answer for Konjugieren (2026-11-27).** Ask also whether a record
session should send `duration`.

**Answered (Josh, 2026-11-27): (a), and a Review or My Mistakes session sends no `duration` either.**

<a id="d22"></a>
**D22. Are `speedRound`, `modelMixed`, `review`, and `mistakes` surfaces?** ([P4](#p4))

Each can be sent only after the record says something about how the learner did. Extend to them
the rule that a source names a surface and not a count, and record it? Or stop sending them?

**Recommended: they are surfaces, Josh's answer for Konjugieren (2026-11-27)**, recorded in the
staged policy's notes.

**Answered (Josh, 2026-11-27): they are surfaces, and stay.**

<a id="d23"></a>
**D23. Two rulings on a shared practice set.** ([C5](#c5))

- **What a shared My Verbs carries.** (a) The starred verbs alone. (b) As now, with the menu
  saying how many verbs go.
- **The cap.** A list of 30 makes a code a classroom can scan. A list of 100 does not. Which
  matters more for a QR code, and should a link, which has no such limit, keep 100?

**Recommended: (a), and 30 verbs for a QR code, 100 for a link, Josh's answers for Konjugieren
(2026-11-27).** The QR screen says so when the list is longer than its code carries.

**Answered (Josh, 2026-11-27): (a), and 30 verbs for a QR code, 100 for a link.**

**Smaller questions a session should put to Josh when it reaches them,** each recorded where it
arises: where the Game Center alert first appears ([G4](#g4)); whether `ChangeLevelTip` belongs
on the hub's level tile ([G4](#g4)); whether Name the Form's prompt shows the red letters
([L21](#l21)); and the wording [G4](#g4) lists as never judged.

**Answered (Josh, 2026-11-29), for G4:** the Game Center alert first appears on the hub with no
quiz over it; `ChangeLevelTip` points at the hub's level tile; the From Your Practice strings stand,
and Reset Practice's description says that achievement progress goes to Game Center. Name the Form's
red letters were answered under L21 on 2026-11-28.

## How to Work This Plan

**Choosing a phase.** Take the lowest-numbered phase that is not done and whose dependencies are
done. Each phase names them. If a phase proves too large
for one session, split it, say so in its row, and leave the remainder "Partly done". Phases 2, 5,
and 14 are the likeliest to need it.

**Find code by name.** Every finding gives a type and a function with its line. The line is that
of `2e5a74b`.

**A finding labelled Suspected or Reviewer is not yet a fact.** Confirm it in the code, or by
running something, before fixing it. If it turns out not to be real, say so under the finding and
in **How it differed**, and move on.

**Ask Josh rather than guess.** His answers of 2026-11-27 are under Decisions for Josh, and each
phase restates the ones it builds. Where an answer does not settle a question that comes up, ask
him before building the part that depends on it, and record his answer and its date under the
decision and in the phase's **How it differed**.

**What this plan leaves to you.** The phases say what to fix and what must hold afterward. Each
finding suggests a fix, and a better one is welcome. Record in **How it differed** anything that
departs from the phase as written. A later session relies on that note more than on the phase
text.

**Every phase finishes the same way.**

1. Each fix gets a test that fails without it, in Swift Testing, following
   [`.claude/rules/testing.md`](../.claude/rules/testing.md). Run the new test against the old
   code first and see it fail. Where a property is guaranteed by construction, test it over many
   seeds or on a pool small enough that chance cannot pass it. Inject dates and calendars, and do
   not read the wall clock. Give every `Quiz` a `PracticeStore` of its own.
2. Build and run the suite with the `ios-build-verify` skill, as `CLAUDE.md` describes. **Read
   the run's `Test run with N tests` line, not only its exit status**: a `--only-testing`
   selector that names a suite by its display string runs zero tests and still says "Test
   Succeeded". The baseline at `2e5a74b` is 1,499 Swift Testing tests in 93 suites, plus 11 XCTest
   tests, in about 79 seconds, in English. Conjugar's simulator runs in English, so no
   `-testLanguage` flag is needed. Say in the note which language the suite ran in.
3. Run `swiftlint` from the repo root. The tree stays at zero violations.
4. For a change a learner can see, launch the app and look, on "Conjugar iPhone 17"
   (`6318CA93-7FB5-4E19-B318-915010531F76`) and "Conjugar iPad Pro 11"
   (`3033197E-B596-4C49-AAD8-43373B9D254C`), as `CLAUDE.md` § Running the App in the Simulator
   describes. Never use another project's simulators. Name the UDID in every `simctl` command.
   Boot the iPad only for its check and shut it down afterward. Josh tries changes on an iPhone,
   so the session's check is the only one the iPad gets. The quiz's `CONJUGAR_QUIZ_FIXTURE`
   launch argument gives fixed questions. To seed the App Group's defaults, write the container's
   own plist with `plutil` while the app is terminated. Say in **How it differed** what was tried
   on each device.
5. Localize any new string in English and Spanish, following `CLAUDE.md` and
   [`.claude/rules/localization.md`](../.claude/rules/localization.md). Never use the Edit tool
   to add or change an ASCII `"` inside an `.xcstrings` value. A new quiz state needs a VoiceOver
   announcement a learner can act on, with its Spanish tagged Spanish.
6. A change to a signal, a parameter, or a value is staged in
   [`docs/privacy_policy_pending.md`](../docs/privacy_policy_pending.md) in both languages and
   reflected in [`docs/feature_architecture.md`](../docs/feature_architecture.md#analytics). No
   signal may carry an answer, a score, an accuracy, or a verb.
7. Update [`docs/project_structure.md`](../docs/project_structure.md) for new, renamed, or
   repurposed files, and correct any other doc the fix makes untrue. A task left for release time
   goes in [`docs/release.md`](../docs/release.md).
8. Under each finding fixed, in this file, add a line saying it was fixed on `master`, with the
   date and the phase, and how if not as suggested. Fill in the Status row with "Awaiting Josh",
   leave its Commit cell empty, write **How it differed**, and append a journal entry to
   `docs/blog_notes.md` (`## <Title> (YYYY-MM-DD)`, narrative, no em dashes between clauses).
9. **Stop before git.** Do not run `git add`, `git commit`, or `git push`, and do not create a
   branch. Leave the changes in the working tree on `master` and tell Josh what changed and how
   to try it: which screens to open, and what to type or tap, on which device. Each phase's
   **Tell Josh to try** is the start of that message. Only when he says he has tried it and to
   commit is anything committed, and only then does the row become "Done" with its hash in the
   Commit cell. This holds for every phase and the Closing.

**A probe is not a test.** A temporary suite that prints what the code does is a good way to
confirm a finding. Delete it before the phase's final run, since it changes the test count.

**Comments say why the code is as it is, never how it came to be.** No phase numbers, plan
names, sibling apps, dates of decisions, or `// MARK:` lines in code, in test names, or in
long-lived docs. That history belongs in this file's notes and the journal.
`plans/sweep_comments.md` has the full rule.

**No release before 2027.** Everything accumulates on `master`. Nothing here has reached a
learner, so no stored format needs a migration unless the code already promises one. A new field
on a stored record is optional, so that records written before it still decode.

**Conjugar only.** Do not port a fix to Konjugieren or Conjuguer, and do not edit their files.
The Closing lists what would carry over.

**Subagents.** No phase requires them. A session that delegates follows the pedagogy plan's rule,
Sonnet subagents, and reads and checks their work itself. Josh may overrule that.

## Decisions Already Made

These bound the fixes. Each is Josh's, from the pedagogy plan and the browse fixes. His 23 answers of 2026-11-27 are under
[Decisions for Josh](#decisions-for-josh). Three of them replace an earlier ruling: [D6](#d6) the
review card's, [D7](#d7) the lookup's, and [D15](#d15) the due items' place in a default quiz's
first round.

- **Practice, not examination** (Decision 2). Where a choice between the two arises, choose
  practice.
- **No signal carries an answer, a score, an accuracy, or a verb** (Decision 5), and no mode
  sends `score` (2026-11-24).
- **A right second attempt and a right re-ask earn half points** (T1.6). No fix here changes
  points.
- **Re-ask once, not until correct** (T3.1).
- **Neither imperfect subjunctive is accepted for the other** outside a sentence, and the swap is
  named (2026-11-22).
- **Levels are chosen, not earned**, and what was opened does not shape the default quiz (T2.4).
- **The kinds of practice item** are an irregular verb's key conjugations and a regular pattern
  (2026-11-22). [D4](#d4) and [D5](#d5) ask what a review asks and what raises an item, not
  whether to keep the kinds.
- **A sentence accepts every form it allows**, either imperfect subjunctive included.
- **The four key conjugations are yo's** (tengo · tuve · tendré · tenido), and no "principal
  parts" label appears anywhere. [D16](#d16) changes what two exercises ask, not the line.
- **The sad trombone stays**, and so does the collection progress that Clear leaves.
- **A link that arrives during the game closes the game. Sheets that views own are left alone**
  (2026-11-25). A practice set's link dropped behind another sheet is left as it is
  (2026-11-24).
- **`viewCollection` after a correction carries no `collection`**, and the staged wording about
  it stays (2026-11-25).
- **The practice record's migration is deleted at release time**, by a step in `docs/release.md`.

Defaults this plan chose without asking, because the review left one reasonable course. Josh may
overrule any of them:

- **[C1](#c1).** A quiz link that arrives over the results pops them and starts the quiz, as a
  daily session's link does.
- **[C3](#c3).** A daily session counts for the day it began.
- **[C9](#c9).** An iPad has the letter keys under the field at any width.
- **[C10](#c10).** A quit dismisses the Live Activity at once, and a finished one opens the Quiz
  tab without starting a quiz.
- **[L10](#l10).** The slip's four-letter minimum counts the blank's own letters, a grave accent
  is an accent, and a trailing period is ignored.
- **[C5](#c5).** A decoded list is capped as a shared one is, and a set's link may name only
  `sharedLink` or `qrCode` as its source.

## Phase 1: Links, Sheets, and the Live Activity

**Findings:** [C1](#c1), [C2](#c2), [C10](#c10), [C11](#c11). **Depends on:** nothing.
**Decisions:** [D1](#d1), answered.

- One pure function decides what a `quiz/start`, `quiz/daily`, or `quiz/challenge` request does,
  given whether a quiz is in progress, whether results are on screen, whether a sheet's quiz is
  running, and whether the challenge is taken. `QuizView`'s three handlers call it. A request
  over the results pops them first.
- A quiz in a sheet that leaves the hierarchy while in progress quits: `quitQuiz` is sent, its
  `QuizAbandonment` entry is cleared, and its timer is stopped. `Quiz` invalidates its timer
  when it is deallocated.
- **A link during a sheet's quiz ([D1](#d1)).** The sheet's quiz stays. `AppRouter` keeps a
  waiting practice set, and the tab holds the three quiz requests, until the sheet's quiz ends. A model's practice started from the hub must not be popped by the tab's own
  `navigationPath` reset.
- `Quiz.process(proposedAnswer:)` and `processRecognition` refuse an answer while the quiz is
  held or not in progress, and `process` refuses a choice question. Fix the tests' drivers that
  type an answer into a choice ([T6](#t6)) in the same change, or the suite breaks.
- A quit is a state of its own, and `canContinue` asks it.
- The Live Activity: a finished one reads as finished, a quit dismisses it at once, the Lock
  Screen's view carries a link, that link opens the Quiz tab without starting a quiz, and
  `totalQuestions` does not count re-asks.
- Correct `QuizSheet`'s comment and `docs/feature_architecture.md` § Test Me.

**Done when** tests pin: the request function for every combination of its inputs; a quiz
dropped mid-question leaves no `QuizAbandonment` entry and has sent `quitQuiz`; `process` called
during a held correction changes nothing; a typed answer to a choice question changes nothing.
And in the simulator: `conjugar://quiz/start` over the results shows the first question, with no
row of the new quiz anywhere; a reminder's link during a practice set's quiz does what D1 says.

**Tell Josh to try:** finish a round, lock the phone, and tap the quiz's Live Activity. Start a
practice set's quiz from a link and, mid-question, tap a daily reminder or the verb widget. Quit
a quiz at question 4 and look at the Lock Screen.

**How it differed:**

- **D1 was built more widely than its wording.** `AppRouter` holds every link while a `QuizSheet`
  is on screen, not only the three quiz links and a practice set's, and opens them in order when
  the last such sheet closes (`sheetQuizIDs`, `heldLinks`, `sheetQuizAppeared(id:)`,
  `sheetQuizClosed(id:)`). A search link pops the Verbs tab to its list, taking Test Me's verb page
  with it, and a verb link clears a practice set, so holding only the quiz links would have left
  the sheet's quiz exposed. Opening the held links in order makes a held link end the router where
  an unheld one would have, which `aLinkDuringASheetsQuizWaitsForTheSheet` checks for nine kinds
  of link. The hold lasts until the sheet closes, not until its quiz ends, so that a held quiz link
  does not start the tab's quiz beneath results still showing in the sheet. Command-F
  (`openSearch`) does nothing while such a sheet is up. Josh saw this choice when the session
  paused, and said to continue.
- **The request function takes no sheet input.** The tab never sees a link while a sheet's quiz is
  up, since the router holds it, so `QuizLinkAction.action(for:isQuizInProgress:isShowingResults:isChallengeTaken:)`
  decides from the other three, and the router's tests cover the sheet.
- **The model's half of the sheet quit is `Quiz.quit(reportingTo:)`,** which quits and sends
  `quitQuiz` only for a quiz under way. Quit in the view and `QuizSheet`'s `onDisappear` both call
  it, so a sheet closed after Quit or after its results sends nothing more. The lifecycle sits on
  `QuizSheet` rather than inside `QuizView`, whose root would also disappear when a correction's
  link pushes a page in the sheet. `stop()` folded into `quit()`, which now does nothing to a quiz
  not under way. `Quiz` stops its timer in an `isolated deinit`.
- **The Live Activity's link is a new route, `conjugar://quiz/tab`,** for both presentations,
  finished or not. A finished activity reads "Quiz Finished" / "Test terminado" with a check
  (`Widget.liveActivityFinished`, in both catalogs). `LiveActivities.end` gained `immediately:`.
  The count is `questionReached` of `questionCount`.
- **C11's one outcome for the three answer paths is left to Phase 14** ([S1](#s1)). This phase
  added `Quiz.acceptsTypedAnswer`, which `process(proposedAnswer:)` and the view's submit both
  read, the guard on `processRecognition(_:)`, `continueAfterCorrection()`'s Bool, and
  `QuizState.quit`. `QuizState` became `nonisolated`, since a test's nonisolated snapshot compares
  it.
- **T6's first point was fixed here,** as the phase said: six drivers choose a choice through
  `Quiz.chooseIfAsked(rightly:)` in `ConjugarTests/Models/QuizChoiceDriver.swift`. Two more tests
  changed because a quit is no longer `finished`: `QuizRoundTests.aQuitOrAVerbPageOffersNoTenMore`
  and `SpeedRoundTests.quittingSetsNoBest`.
- **Tests.** New suites: `QuizGuardTests` (held, finished, and quit answers, a typed answer to a
  choice, the quit state, a dropped sheet's quit) and `QuizLinkActionTests` (all 24 combinations).
  New tests in `AppRouterTests` (the held links, `quiz/tab`, Command-F) and
  `QuizLiveActivityTests` (a quit's immediate end, a finished state, re-asks uncounted). The new
  tests use the new API, so they could not run against the old code as written. Instead, the guard
  in `process`, the results pop, and the router's hold were each put back as they had been, and the
  new tests failed each time. With the old `process`, a typed answer after the round's end crashed
  the test host with an index out of range. Every loop in the new tests has a cap, after a first
  draft looped forever on a Beginner round, which has no choice question.
- **The run.** 1,525 Swift Testing tests in 96 suites and 11 XCTest tests passed, in about 81
  seconds, in English. SwiftLint reports 0 violations in 360 files. One earlier targeted run
  failed `QuizScopeTests.aMyVerbsQuizKeepsTheLevelsTenses` once, by chance: with the system
  generator, ten Beginner questions sometimes hold no command. It passed on the full runs. That is
  [T3](#t3)'s kind of test and Phase 16's to fix.
- **In the simulator.** On "Conjugar iPhone 17", with `-CONJUGAR_QUIZ_FIXTURE screenshot`: a
  finished round's results, then `conjugar://quiz/start`, showed the first question with no back
  button to the results and no row of the new quiz. A practice set's quiz stayed through
  `quiz/daily?source=reminder` and `verb/hablar?source=widget`. Quit closed the set, left hablar's
  page on the Verbs tab, and left a daily session on the Quiz tab, so both links had opened in
  order. `quiz/tab` from Settings showed the Quiz tab's hub and started nothing. On "Conjugar iPad
  Pro 11", in Spanish, a practice set's quiz stayed through a reminder's link, and Abandonar opened
  the Sesión diaria. The iPad was shut down afterward. The Live Activity itself was not seen, since
  the simulator cannot show it; `docs/release.md` step 6 now says what to check on a device.
- **Seen and left alone.** After a link over the results, the answer field did not take focus, so
  a paste went nowhere until the field was tapped. The daily and challenge links have gone through
  the same `startFromResults` since before this phase. A later phase that touches the quiz's focus
  should look at it.

## Phase 2: What an Answer Does to the Record

**Findings:** [L1](#l1), [L2](#l2), [L3](#l3), [L4](#l4), [C4](#c4). **Depends on:** nothing.
Phase 4 decides what a slip is, and this phase's table already treats a slip and a diagnosis
apart, so neither waits for the other. **Decisions:** [D2](#d2), [D3](#d3), [D4](#d4),
[D5](#d5).

- Thread `Quiz`'s injected clock to every read and write of the record first:
  `practice.recordAnswer`, a record session's items, `canContinue`, `askableCount`, `startDate`,
  `durationBand`, and the last result's date. The tests below need it.
- `PracticeRecord.recordAnswer` learns what kind of answer it records:

  | Answer | The box | `lastAnswerWasRight` |
  |---|---|---|
  | Right at the first attempt | Up when due, as now, where [D5](#d5) allows | True, which takes a miss off My Mistakes |
  | Wrong | Back to the first, as now | False |
  | A slip's right repair | Up when due, as now | Left as it was ([D2](#d2)) |
  | A diagnosis's right repair | Back to the first ([D3](#d3)) | False ([D3](#d3)) |
  | A right re-ask | Unchanged, as now, since the item is not due | Left as it was ([D2](#d2)) |

  The half points are untouched throughout.
- **The cell missed ([D4](#d4)).** `PracticeRecord.Entry` gains optional fields for the cell
  last missed and, for a pattern, its verb. `QuizDraw.recordQuestions` asks that cell while the
  miss stands and the settings allow it, and otherwise draws among the irregular cells built on
  the key. A right answer that clears the miss clears the fields.
- **What raises a key ([D5](#d5)).** `PracticeItem.exercised(by:)` says, with the item, whether
  a right answer on that cell may raise it. The rule comes from the engine's marked letters.
- Correct `PracticeStore.recordAnswer`'s comment, the comments [G2](#g2) lists on the second
  attempt, and `docs/feature_architecture.md:754` and `:760`.

**Done when** tests pin, with injected dates: a miss, then a right re-ask, leaves the item in My
Mistakes, and a right first answer on it in a later round takes it off; the same for a miss on a
round's last question; "tení" then "tuve" leaves the item in the first box and in My Mistakes,
with 5 points; a slip's repair raises a due item and does not clear a miss; a miss on tengas is
asked again as tengas, on era as era, and on pensamos as pensar's nosotros; tienes and ten right,
three days apart, do not master tengo, and tengo twice does; a wrong tienes sends tengo back; a
miss on day 0 is due in day 1's daily session; a record written before the new fields decodes.

**Tell Josh to try:** miss a question, answer its re-ask right, finish, and open Practice My
Mistakes. Type "tení" for tuve, then "tuve", and look at My Mistakes and Mastery.

**How it differed:**

- **The clock came first, as the phase said.** `Quiz.now` now reaches `practice.recordAnswer`, a
  record session's items (`QuizRecordSession.items(from:at:)`, whose date is no longer optional),
  `canContinue`, `askableCount(for:)` (which lost its `at:`), `startDate`, `durationBand`, and the
  last result's date. `startDate` starts at `distantPast` and is set when a quiz begins, so `Quiz`
  reads no wall clock of its own.
- **The answer's kind is `PracticeRecord.Answer`** (`right`, `wrong`, `repairedSlip`,
  `repairedDiagnosis`, `rightReask`), chosen by `Quiz.practiceAnswer(_:isReask:wasDiagnosed:)`,
  and `PracticeStore.recordAnswer(to:_:at:)` replaces `isCorrect:`. Three choices the table left
  open: a diagnosis's repair on a re-ask counts as wrong, like any diagnosis's repair; a right re-ask
  leaves the box unchanged outright rather than through "not due", so a re-ask after midnight
  cannot raise it; and an item that a right answer may not raise, entering the record, waits in
  the first box due tomorrow rather than due at once. A slip's repair or a re-ask that creates an
  entry leaves `lastAnswerWasRight` nil, which is not a miss.
- **D5's rule, `PracticeItem.mayRaise(_:of:in:)`,** reads the last word of each form as
  `TenseBridge` marks it, so a compound is judged by its participle and a negative command by its
  subjunctive. A key whose own cell is regular (dormí, pedí, seguí) is raised by every irregular cell
  built on it. Otherwise the cell's marked span must start where the key's does and agree with the
  key's letters through the key's marked span; for every key but the yo pretérito the cell's span
  must also reach as far as the key's, and the yo pretérito leaves out its last marked letter, the
  strong ending (tUVE, dIJE, FUI). A temporary probe printed, for the 120 most frequent irregular
  verbs, which cells raise and which do not, and counted keys with no raising cell over every
  irregular verb (none). The first draft required equal spans, which refused empiece, comience, juegue, and niegue,
  whose marker joins the stem change to the spelling change (empIECe); the rule now lets a cell mark
  more than the key, and the probe's second run changed those four verbs and nothing else. **Two
  known misses:** hizo does not raise hice, since its z is not hice's c (hice, hiciste, and hicieron
  do); and sintamos and sintáis raise sentir's yo presente (convertir's too), because the marker
  marks only the inserted i of sIento and the i of sIntamos sits in the same place. Neither seemed
  worth a special case. ve, the tú command, raises veo, and hemos raises he, which is right.
- **D4.** The missed cell is `PracticeRecord.Entry.lastMissedCell`, an optional `PracticeRecord.Cell`
  of permanent names (the tense key, the person's raw value, and the verb for a pattern), read only
  while `lastAnswerWasRight == false` (`missedCell(of:)`). `QuizDraw.recordQuestions` takes a
  `missedCell` closure; `keyConjugationBand` became `recordedVerbBand`, since a missed pattern's
  verb is held to it as a key's verb is. The missed verb is skipped if the round already asks it.
  The due items of the default quiz and the daily session ask the missed cell too, where the level
  asks it. **The fallback draws among the cells that show the key**, not every irregular cell, or a
  review could ask tienes and never move tengo. So a review of tener's yo presente now asks tengo,
  tenga, tengamos, or no tengas at random, where it always asked tengo.
- **Tests changed** because reviews now draw: `QuizRecordSessionTests`'
  `aSessionAsksBeyondTheLevelsTensesAndBand`, `aKeyConjugationAsksAnIrregularCellBuiltOnIt`, and
  `aShortReviewDoesNotContinue`, and `QuizPracticeTests`' two due-item tests, now ask for a cell
  that exercises and shows the item rather than the key's own cell.
  `QuizPracticeTests.aSlipRecordsNothingUntilItsSecondAttempt` now expects a raised box and no miss
  rather than `lastAnswerWasRight == true`. Every call of the record's `isCorrect:` became `.right`
  or `.wrong`.
- **The new suite, `PracticeAnswerTests`,** covers each kind of answer in the record, an old record
  decoding, seventeen cells for `mayRaise`, tienes and ten against tengo twice, a wrong tienes, a
  review asking tengas, era, pensamos, and tuvieran as missed, a right re-ask leaving the miss
  (mid-round and on the round's last question) until My Mistakes clears it the next day, "tení"
  then "tuve" with 5 points, a slip's repair in My Mistakes, and a miss on day 0 asked in day 1's
  daily session. It uses the new API, so the old code was put back in place instead: answers all
  `.right` or `.wrong`, `mayRaise` always true, no missed cell, and the record written at `.now`.
  Every test of behavior failed (44 issues in 7 tests), the clock's test included, and only the
  record-level tests of the new switch and a wrong tienes, which the old code also sent back,
  passed.
- **The run.** 1,539 Swift Testing tests in 97 suites and 11 XCTest tests passed, in about 131
  seconds, in English. The run is slower than Phase 1's 81 seconds, but the slowest suites
  (`ConjugationMap`, 32 seconds; `VerbSpotlightTests`) do not touch this code, and the first run
  of this session, before any test was written, took 125, so the machine was busier. SwiftLint
  reports 0 violations in 361 files.
- **In the simulator.** On "Conjugar iPhone 17" (Beginner, Latin America, English), with
  `-CONJUGAR_QUIZ_FIXTURE diagnoses`: "no zzzz" for no hables, its re-ask answered right,
  "piensamos" then "pensamos", and "tení" then "tuve" each scored 5, and My Mistakes went from 28
  to 31 (buscar was also missed, by a mistyped answer). Relaunched without the fixture, My Mistakes
  asked tener's pretérito yo, pensar's presente nosotros, buscar's pretérito yo, and hablar's
  negative tú command, in that order, which are the cells missed; three right answers left 28. On
  "Conjugar iPad Pro 11", in Spanish, whose misses predate the new field, Practicar mis errores
  asked tuviéramos for tener's yo pretérito, a drawn cell that shows tuv-, and a right answer took
  it from 10 to 9. The iPad was shut down afterward.
- **Seen and left alone.** `axe type` cannot type an accented letter. Copying the answer with
  `xcrun simctl pbcopy <UDID>` and pasting with `axe key-combo --modifiers 227 --key 25` works. A
  mis-aimed tap by label on the iPhone opened the Daily Challenge, which was quit at its first
  question. The iPhone's practice record keeps this session's misses.

## Phase 3: Lookups and the Review Card

**Findings:** [L5](#l5), [L6](#l6), [P7](#p7), and from [G2](#g2) the schedule's header and
`Mastery.intro`. **Depends on:** nothing, though it edits `PracticeRecord` as Phase 2 does, so
take them in order. **Decisions:** [D6](#d6), [D7](#d7).

- `PracticeStore.recordLookup` and `VerbView.send` take what they need by name (whether this
  visit reschedules, whether it is a return), not an `AnalyticsSource` to compare.
- **A lookup ([D7](#d7)).** Only a verb opened from search sends its
  key conjugations back to the first box: a result, the guess, and Look Up a Verb. Name the
  routes in one place. Every other route enters a verb's items if they are new and changes
  nothing else.
- **A reveal ([D6](#d6)).** It raises a due item to the second box at most. An item already there
  or above is rescheduled at its own box.
- **A dismissal ([D6](#d6)).** A card dismissed unrevealed is hidden for the day, and its items
  stay due. The day's dismissal needs remembering somewhere other than the items' due dates.
- Reword `ReviewSchedule`'s header and `Mastery.intro`, in both languages, to say what the code
  then does. Correct `docs/feature_architecture.md` § The Review Card and the practice record's
  section.

**Done when** tests pin: a verb in the fourth box keeps its box when opened from a correction,
My Verbs, a related verb, a model, the widget, Spotlight, and a link, and returns to the first
when opened from search; a correction's link leaves the keys that were not missed where they
were; Test Me's right answers on a verb just opened from its page raise a due item; a lookup and
two reveals leave a verb in the second box, not mastered, with no achievement progress; a card
dismissed unrevealed leaves today's Review count unchanged and does not return that day.

**Tell Josh to try:** open a mastered verb from the widget and from a correction, and look at
Mastery. Search a verb, then reveal its card on two later days.

**How it differed:**

- **The routes are named in one place, `VerbDestination.restartsPractice(arrivingFrom:)`,** an
  exhaustive switch over `AnalyticsSource` with no default: `search`, `searchGuess`, and `lookup`
  restart, and every other case does not, `recent` and `browse` (a row of the recents, or of the
  list with nothing typed) included. `VerbDestination` stores the answer as `restartsPractice`, and
  `VerbView` takes it as a parameter. The source still decides, because a `conjugar://verb` link
  carries nothing else, but a new or split source no longer compiles until it is placed. P7 is
  fixed in that sense; `VerbCollection.signalView` was left alone, since its branch decides only
  what a signal carries.
- **"Whether it is a return" became `VerbVisitTracker.Event.began(_:isArrival:)`**, true for the
  page's first visit, so `VerbView.send` no longer compares a source with `resume`.
  `PracticeStore.recordLookup(_:restarts:at:)` and `PracticeRecord.recordLookup(_:at:restarts:calendar:)`
  replace the source and `reschedules:`, and `restarts` has no default.
- **The reveal** is `ReviewSchedule.revealed(at:calendar:)`, with `highestRevealedBox = 1`, and
  clamps a box beyond the ladder rather than trapping. `snoozed` and `PracticeRecord.snooze` are
  gone. `VerbBrowseReviewCard` lost its `reportAchievements` closure, since a reveal can no longer
  reach a mastered box, and gained a `now` clock for tests. `World.reportAchievements`' comment says
  the card reports nothing.
- **The dismissal hides the card itself for the rest of the day**, not only the dismissed verb, so
  another verb's card does not replace it at the next opening. The answer to D6 did not settle
  which; the note under D6 says so for Josh. The day is kept by `PracticeStore.dismissCard(at:)`
  under `reviewCardDismissal` in the App Group's defaults, as seconds since 2001, and read by
  `cardOffer(at:)`. Reset Practice leaves it, since it lasts a day and hides nothing once the
  record is empty. A dismissal after the reveal only closes the card. No signal changed, so nothing
  was staged; whether the privacy policy's description of what the device keeps should mention the
  day is Phase 11's to judge with the rest of the staged text.
- **Strings.** `Mastery.intro` in both languages, quoted under G2. No other string stated the old
  rules: `Settings.resetPracticeMessage` says the card offers nothing "until you look a verb up",
  which still holds, since any open enters a new verb's items.
- **Docs.** `docs/feature_architecture.md`: the open's paragraph, a new **A lookup** paragraph and
  the ladder's midnight sentence in § The Practice Record, What moves it and Which card in § The
  Review Card, and Verb Models' "first opened today". `docs/project_structure.md` for the changed
  files and the new suite.
- **Tests.** The new suite, `LookupAndRevealTests` (10 tests, two of them parameterized over 16
  and 3 routes), pins every item of **Done when**. The Test Me case tries seeds until a question
  asks a cell that may raise its key, then requires that each such item rose from the fourth box to
  the fifth. `VerbVisitTrackerTests` checks `isArrival`. Tests that pinned the old rules were
  rewritten: `ReviewScheduleTests.aRevealRaisesNoFurtherThanTheSecondBox` replaces the snooze's
  test; `PracticeRecordTests` lost its snooze half and renamed two tests; `VerbBrowseReviewCardTests`
  runs on a fixed clock, expects no achievement report, and expects a dismissal to move nothing
  and hide every card that day. Every other call of a lookup passes `restarts: true`, which is what
  those tests' `.search` meant. Since the new tests use the new API, the old rules were put back
  temporarily instead (every route but the card restarting, a reveal raising a box, a dismissal
  snoozing and hiding nothing): 6 of the new suite's 10 tests failed, with the schedule's new
  reveal test and the card's new dismissal test, 112 issues in all. Of the four that passed, two
  pin rules that did not change (a search's demotion, a new verb entering the first box), one calls
  the route function directly, and the relaunch test passed because the old snooze also left no
  card that day.
- **The run.** 1,549 Swift Testing tests in 98 suites and 11 XCTest tests passed, in about 159
  seconds, in English. SwiftLint reports 0 violations in 362 files.
- **In the simulator.** On "Conjugar iPhone 17", in English, with a seeded record (tener's three
  keys in box 3, overdue, and ir's yo presente in box 0): the card offered ir and Review counted 4.
  ✕ closed it; after a trip to the background and `conjugar://verb/tener?source=widget`, no card
  returned on the list, though tener was due too, Review still counted 4, the stored record showed
  tener's keys still in box 3 with only `lastLookedUp` changed, and Mastery counted tener among
  1 of 46 mastered verbs under the new intro. The learner's own record was put back afterward
  with `defaults import`, and the dismissal key deleted. On "Conjugar iPad Pro 11", in Spanish,
  with its own record: ✕ on agriar's card, a trip to the background, and no card on return, with
  Repaso at 28 before and after; Dominio shows the new Spanish intro. The dismissal key was
  deleted and the iPad shut down. A reveal was not tried in the app; the tests cover it.
- **Seen and left alone.** `tap_id.sh quiz_mastery` taps the row's center even when the row is
  below the fold, and on the iPhone that landed on the Daily Challenge, which was quit at its first
  question. Scroll first. On the iPad, `tap_id.sh` failed with a decoding error, and a tap by a
  frame from `describe_ui.sh` worked.

## Phase 4: A Slip Is a Typing Slip, and Lines That Teach

**Findings:** [L10](#l10), [L11](#l11), [L12](#l12), [L13](#l13). **Depends on:** nothing.
**Decisions:** [D8](#d8), [D9](#d9), [D10](#d10). Josh reviews every new line in both languages.

- `AnswerSlip`'s minimum counts the blank's own letters. A grave accent folds as an acute does,
  and a trailing period is ignored. "no arrepientas" typed into `¡no te [ ]!` does not double the
  frame's "no".
- **The three errors ([D8](#d8)).** New classes of diagnosis, each an
  exact construction as `regularForm()` is: the j-stem pretérito with -ieron, the tú pretérito
  with a final s, and the y of oyes left as i. Draft a line for each in English and Spanish and
  bring them to Josh.
- **A reflexive command ([D9](#d9)).** `shownSpellings` adds the bare form only where the frame
  supplies the pronoun, and for a gerundio.
- **dice, tiene, viene.** `regularForm()` also counts the form built with only the spelling and
  stem-vowel features, so that all the tú commands get one line. Correct the comment on
  `diagnosis(of:)` and `docs/feature_architecture.md:993`.
- **The rulings of [D10](#d10):** vayamos, after the entry is read and shown to Josh; a leading
  que before a subjunctive; and an accent-only miss that lands outside the session's tenses.
  Record what is added to `StandardVariants` in `plans/pedagogy_variant_audit.md`, and correct
  its row 13 ([G5](#g5)).

**Done when** tests pin, each failing on the old code: "ds" in a negative command's blank is not
a slip, and "hablez" still is; "sè" is a slip of sé; "soy." is right; dijieron, hablastes, and
oies get what D8 says; "atreve" is wrong for atrévete, its correction shows atrévete, and
arrepintiendo is still right; dice, tiene, and viene get the line hace gets; hablare for hablaré
gets what D10 says, and hablo for habló keeps its line; vayamos and "que hable" are graded as
Josh ruled.

**Tell Josh to try:** with `-CONJUGAR_QUIZ_FIXTURE slips` and `diagnoses`, the answers in each
question's comment, and the new ones above.

**How it differed:**

- **The DPD was read through search-engine extracts,** not the page: rae.es answered the scripted
  fetch with a 403, and Claude in Chrome was not connected. D10's note quotes what the extracts
  give. vayamos is built, since every extract agrees that it is standard. Josh may want the page
  itself read before he commits.
- **The session's tenses** are a new `Quiz.askedTenses`, passed to
  `QuizQuestion.diagnosis(of:askedTenses:)` and `isSlip(_:askedTenses:)`. The parameter defaults to
  nil, which counts every tense as asked, so callers outside a quiz and the older tests keep their
  behavior.
- **esta for está is now "Almost!"** L12 listed it and D10 did not rule on it. The regular-form line
  is not said of an answer that is right but for its accents, and since esta is no other cell of
  estar, it is a slip. Josh may prefer the old line.
- **Two holes the fixes opened, closed in the same change.** With the bare affirmative command no
  longer accepted, the diagnoser still built it as a construction, so "arrepiente" for arrepiéntete
  was told "the stem's e becomes i", and "atreve" matched atrever's bare presente and was told "That
  is the form of the Presente de Indicativo (él)". The constructions now leave the bare form out of
  the affirmative command, and the cell match takes a reflexive-only verb's cells with their pronoun
  only.
- **dijieron's check reaches the subjunctives built on the same stem** (dijiera, dijiese, dijere),
  where the error is the same one. The phase named only the pretérito.
- **The frame's words** are now not repeated when the learner types any of them in their order,
  which also covers "te arrepientas", as the old rule did, and "no arrepientas", which it did not.
  The answer is still wrong when they are typed out of order ("te no arrepientas").
- **The fixtures grew.** `slips` gained sè, esta, ds, atreve, and hablare (15 questions);
  `diagnoses` gained dijieron, hablastes, oies, and dice (19); `grading` gained vamos, que hable, and
  no te arrepientas (13). `QuizSecondAttemptTests.theSlipsFixtureBehavesAsItsCommentsSay` and
  `AnswerDiagnosisTests.theDiagnosesFixtureBehavesAsItsCommentsSay` follow them, the first now
  composing each answer through its frame as the view does.
  `ReflexivePronounTests.theQuizAcceptsTheFormWithAndWithoutItsPronoun` now expects "arrepiente" to
  be wrong for the tú command.
- **Tests.** The new suite, `NearMissTests` (20 tests, two of them parameterized), pins every item
  of **Done when**. Since its tests use the new API, the old rules were put back temporarily
  instead: no grave accent, the minimum on the whole answer, no period trimmed, the old overlap, no
  que, the bare command accepted, no vayamos, no analogy checks, the feature-less regular form only,
  and no filter on the matched cells. 15 of the 20 tests failed, with the two fixture tests and the
  reflexive test, 49 issues in all. The five that passed pin what did not change: a frame's words
  typed out of order, a dropped accent in a tense the session asks, que before the indicative, the
  English lines, and `askedTenses` itself.
- **The run.** 1,569 Swift Testing tests in 99 suites and 11 XCTest tests passed, in about 145
  seconds, in English. SwiftLint reports 0 violations in 363 files.
- **In the simulator.** On "Conjugar iPhone 17", in English, at Beginner: `grading` took all 13
  answers, vayamos, "que hable", and "no arrepientas" included. `slips` gave "Almost!" for sè, esta,
  and hablare, a right answer for "soy.", and the correction at once for "ds" (showing no des) and
  for "atreve" (showing atrévete). `diagnoses` showed the three new lines and dice's regular-form
  line, each repaired at 5 points. On "Conjugar iPad Pro 11", in Spanish, at Advanced, `diagnoses`
  showed the four lines in Spanish. The iPad was shut down afterward.
- **Seen and left alone.** The fixture runs left records behind: the iPhone's practice record holds
  this session's misses, and the iPad's Advanced best is now 170 from a 19-question fixture round.
  The correction of "atreve" against atrévete marks the v of the answer and the év and t of the right
  one, which is the alignment's cheapest path but reads oddly. After `conjugar://quiz/start` the
  field again did not take focus until tapped, as Phase 1 noted.

## Phase 5: What the Quiz Asks

**Findings:** [L7](#l7), [L8](#l8), [L19](#l19). **Depends on:** nothing. **Decisions:**
[D11](#d11), [D12](#d12), [D13](#d13). Josh reviews the list of verbs before any is marked.

- **The list ([D11](#d11)).** Draft the verbs whose commands the quiz does not ask, from the
  1,000 most frequent, with a reason for each, and bring it to Josh. Put the list where one
  function can answer "does the quiz ask this cell of this verb".
- Every draw refuses an excluded cell: `QuizDraw.questions` (haber leaves the core role in a
  command cell), `recordQuestions` (a due item whose only askable cells are excluded waits for
  Review), the Speed Round's draw, a scoped and a custom quiz, the challenge, and the widget's
  question. Check that no authored sentence or choice asks one. The verb page is left alone.
- **The weights ([D12](#d12)).** Compare the ladder with the *Plan curricular*'s inventories
  first and bring Josh any disagreement. Then commands weigh 1 at every level and the two
  imperfectos de subjuntivo 1 each. `QuizLevelTests` pins each level's shares.
- **Advanced's verbs ([D13](#d13)).** Every verb, weighted toward use, built in `QuizDraw`,
  where a band's verbs are drawn. Propose the share that comes from the 1,000 most frequent and
  tell Josh what was chosen.
- Update `docs/feature_architecture.md` § Quiz, the Info article "Purpose/Use" if it names the
  shares, and the README if it does.

**Done when** a test draws 1,000 default rounds a level and finds no excluded cell; the
challenge's draw over 60 days has none; two core questions a round still hold at Beginner; the
shares of commands and of the two imperfectos de subjuntivo match D12 within a stated tolerance
over many seeds; and Advanced's share of verbs beyond the 1,000 most frequent is what D13 says.

**Tell Josh to try:** five Beginner rounds and five Advanced rounds, reading what is asked.

**How it differed:**

- **Josh answered in the session, 2026-11-28,** on one screen of four questions: the core 45
  verbs, commands kept at Beginner, the futuro kept at Elementary, and the futuro perfecto moved to
  Advanced. The list and the comparison are under [D11](#d11) and [D12](#d12). cvc.cervantes.es
  was up. A web-fetch summary could not split A1 from A2, so the session fetched the three pages
  with `curl` and split section 9's cells by their `headers="p9…a1"` attributes.
- **The ladder changed, which the phase did not foresee.** `.futuroPerfecto` left Intermediate's
  pool. Its fifteen sentences now ask at Advanced only; no choice asks it. No string named its
  level, so no catalog changed. Weights now total 4, 14, 20, and 30.
- **The list is `QuizDraw.uncommandedVerbs`** in a new `Models/QuizUnaskedCommands.swift`, with
  `QuizDraw.asks(_:in:)` taking a cell or a tense. The default draw filters each class's verbs
  when it caches a band's classes for a command cell (`ClassInCell`), so haber falls out of the
  core role there with no rule of its own, and Name the Form, the challenge, and the widget
  inherit it. `Quiz.canAsk` (chosen verbs, Test Me, a model, a custom quiz), `recordQuestions`
  (the missed cell, the cells shown, a pattern's verbs), `QuizDraw.canAsk(_:asks:)`, and the
  Speed Round's cells and pattern verbs call it too. A Review or My Mistakes refuses an excluded
  cell as well, not only the default quiz's due items: a missed "(tú) ¡he!" from before the rule
  is reviewed in another cell that shows he. The widget's fallback question asks no command, so it
  needed nothing.
- **The reach.** `QuizDraw.beyondFrequentShare` is 0.2 and `beyondFrequentCount(of:)` rounds it,
  so ten questions give 2, nine give 2, and five give 1. After the roles, a draw whose band reaches
  past `frequentBand` (only every verb) shuffles the non-core slots and marks `beyondNeeded` of
  them `.beyond` and the rest `.frequent`, where candidates exist. Since each class's kind lists
  are by frequency, `.frequent` is a prefix, held as an `ArraySlice` (`Candidates` now holds
  slices). A slot gives up its reach after its role and before its irregularity. Other bands draw
  exactly as before, since the shuffle runs only over every verb. A round with a choice draws nine,
  two of them beyond, so the share is two of the round's ten.
- **Beyond the phase: a pattern's verb over every verb comes from the 1,000**
  (`QuizDraw.regularVerbs(ending:in:)`, used by `recordQuestions` and the Speed Round). An Advanced
  learner's due pattern otherwise asked a rare verb four times in five. **Left alone:** Verb
  Essentials at Advanced still draws uniformly over every irregular verb
  (`VerbEssentials.pool(band:)`), since it is its own exercise and Phase 7 changes what it asks.
  Josh may want it weighted the same way.
- **Tests.** The new suite, `WhatTheQuizAsksTests` (12 tests, three of them parameterized),
  draws 1,000 rounds a level through `Quiz.start` in the Latin America region and pins every item
  of **Done when**: no excluded cell in any round or in 60 days of challenges at every level and
  region; at least two core questions in every Beginner round; commands at 25%, 7.1%, 10%, and
  6.7% within two points; the imperfectos de subjuntivo and the presente de subjuntivo each at 6.7%
  within 1.5 points; Advanced at 20% beyond the 1,000 within two points, with 99% of rounds at
  exactly two. It also covers a review of haber, a pattern's tú command over the 1,000 and over
  every verb (review and Speed Round), a quiz over haber alone, and the authored sentences and
  choices. `QuizLevelTests` follows the new ladder and weights. Against the old code, put back in
  pieces: with every verb asked, the old weights, no reach, the old pattern band, and the futuro
  perfecto at Intermediate, every test of new behavior failed (674 issues), but the two draw tests
  passed, because they judge through `asks`, which that revert had disabled. With `asks` restored
  and only the draw's filter removed, the rounds test failed 723 times (haber's affirmative command
  254 times, deber's 98, poder's 50) and the challenge test failed. The core-verb, Intermediate-band,
  and authored-content tests pass on both, as guards. The thousand rounds a level cost about 23
  seconds.
- **A flaw the new weights exposed, fixed in the draw.** `QuizVerbMixTests.halfTheQuestionsAskAnIrregularCell`
  failed at Beginner with seed 16: 14 irregular questions of 30, not 15. With the list's filter
  off it still failed, so the list was not the cause. A cell's irregular room is counted by role,
  so a core slot and a free slot both counted on Spain's vosotros sois. The core slot took ser,
  and the free slot fell back to comenzar's regular comenzáis. The new weights simply drew a
  mix of cells that met it. `Draw.handOnLostIrregularity` now passes each irregularity lost that
  way to a regular free slot that can take one. It draws only when a slot was lost, so other draws
  do not change. That test is its failing test.
- **Tests changed for the new weights and ladder.** `MasteryTests.eachLevelHasItsPatterns`:
  Intermediate has 147 patterns in Latin America and 177 in Spain (was 162 and 195), and
  `docs/feature_architecture.md` § Mastery says so. `QuizGradingTests.tuCommandsAreAskedAsOftenAsTheOthers`
  draws 120 quizzes, not 60, since commands are now a tenth of Intermediate.
  `aScopedQuizAsksANegativeTuCommand` tries up to five rounds, since one round need no longer ask
  a negative command. `QuizLevelTests` follows the ladder and the total of 30.
- **The run.** 1,581 Swift Testing tests in 100 suites and 11 XCTest tests passed, in about 124
  seconds, in English. SwiftLint reports 0 violations in 365 files.
- **In the simulator.** On "Conjugar iPhone 17", in English, launched with `-quizLevel beginner`
  and then `-quizLevel advanced` so that the stored level was left alone, `conjugar://quiz/start`
  opened a Beginner round (jugar, ellas) and an Advanced round (mojar, yo, ranked 789). On "Conjugar
  iPad Pro 11", in Spanish at Advanced, the round opened on agriar's negative tú command, one of its
  two rare verbs. Each quiz was quit, and the iPad was shut down. The shares themselves are the
  tests' to judge, since a few rounds by eye show little. As Phase 1 noted, the field did not take
  focus after the link.

## Phase 6: Distinct Questions and the Ranked Round

**Findings:** [L14](#l14), [L15](#l15), and from [S4](#s4) one answer to "would this level ask
it". **Depends on:** Phase 5, which edits the same draw. **Decisions:** [D14](#d14),
[D15](#d15).

- **Distinct questions ([D14](#d14)).** A round's questions are distinct in verb, tense, and
  person, the due items included. Ten More avoids the session's earlier questions while unasked
  ones remain. A scope with fewer than ten distinct questions gets a
  shorter round, and `completeQuiz`'s `questionCount` can then be below ten for a small scope:
  that says how small the scope is, not how the learner did, and it is a new value to stage.
- A second attempt identical to the first is ignored, with the line announced again.
- **The mix and the ranked round ([D15](#d15)).** Draw ten slots with
  their roles and irregularity, let the choice and, in Ten More, the due items take matching
  slots where they can, and mix due items in from Ten More on. Extract the default round's
  composition into one pure function in `QuizDraw` that tests can call.
- One `QuizLevel` function answers whether the level asks a cell, and `Quiz.dueQuestions`, the
  Speed Round's draw, and `Mastery.layout` call it. Phase 9's reminder count will too.
- The re-ask of a round's last two questions is left where it is. Josh was not asked to move it.
- Correct `docs/feature_architecture.md` § Quiz on the mix and on the due items.

**Done when** tests pin, over many seeds: no round of any scope repeats a question; a one-verb
model at Beginner asks what it has and offers no Ten More; a round from `Quiz.start` has the
irregular count D15 promises at every level, choice included; a first round with items due does
what D15 says; the same answer submitted twice leaves the second attempt unspent.

**Tell Josh to try:** a collection's quiz on ser's model at Beginner. In Name the Form, a
part-wrong answer and a double tap on Check.

**How it differed:**

- **A question is its verb and cell,** `QuizQuestion.Key` (with `QuizQuestion.cell`), since
  `QuizQuestion`'s own equality also compares a re-ask, a step, a sentence, and a choice, and a
  choice of ser's presente asks the same form as a typed one.
- **The composition is `QuizDraw.round(cells:band:placing:excluding:using:)`.** `Draw.questions`
  gives every slot its role, then places each question it is handed (`place(_:in:)`): a slot of
  the role its verb would fill that could have held its irregularity, else a free slot that could,
  else any free slot, else any, a core slot last. Only then are the reach and the irregularity of
  the other slots assigned, counting the placed ones, so the half and Advanced's fifth are of all
  ten. A placed question keeps its own cell. `QuizDraw.questions(cells:band:using:)` is the same
  call with nothing placed, and draws exactly as before, so the challenge is unchanged. The
  verbs of `excluding` are refused while another fits the slot; a slot that only an excluded
  question fits takes it. `QuizDraw.mixing` and `Quiz.draw`'s `reserving:` are gone.
- **The choice is drawn inside `Quiz.draw`** and handed to `round` with the due items, and
  `drawRound` moves it after the shuffle to a position other than the first, as
  `choicePosition` placed it before.
- **Beyond the phase: the daily session** uses the same composition, its due items placed in the
  mix rather than inserted beside a shorter draw. Three irregular due items made six irregular
  questions of ten before. Due items in Ten More skip a question the session already asked.
- **D14's open reading, put under D14:** when a scope of chosen verbs runs out of unasked
  questions mid-round, Ten More fills the round with earlier ones, none twice in the round, so a
  round is short only when the whole scope is. Ten More is offered while an unasked question
  remains (`Quiz.hasUnaskedQuestion`, which stops at the first it finds). ser and tener at
  Beginner, eighteen questions, ask ten, then the other eight and two of the first ten, then offer
  nothing. A draw over a band never runs out in practice, so its `canContinue` is unchanged.
  `scopedQuestions` lost `allowingRepeat`: the verb chosen for a cell is one not asked there in
  the round nor, while any remain, in the session, then the one asked least, then the next in turn.
- **The same second attempt.** `process(proposedAnswer:)` compares the two through
  `AnswerSpelling.normalized`, so a changed spacing or case is the same answer, and
  `processRecognition(_:)` compares the answer's `summary` (infinitive as typed, tense, person).
  Both return nil, and the view's existing path for nil already plays the pop and announces the
  line again, so `QuizView` needed no change.
- **"Would this level ask it"** is `QuizLevel.asks(_:secondSingular:region:)` over
  `QuizLevel.personNumbers(in:secondSingular:region:)`. The default quiz's due items, the Speed
  Round's further cells, and `Mastery.layout` call it. `Quiz.personNumbers(for:)` stays for a
  pool's entry, since a custom quiz's pool is its own.
- **Tests.** The new suite, `DistinctQuestionsTests` (11 tests, one parameterized over the four
  levels), pins every item of **Done when**: no round of nine scopes repeats a question over three
  rounds and twenty seeds, with due core verbs; ser's model asks its nine in Spain and offers no
  Ten More; Ten More over tener at Elementary asks none of the first round's; ser and tener fill
  and then stop; a hundred ranked rounds a level are exactly half irregular, choice included, never
  open on the choice, and at Advanced ask exactly two verbs beyond the 1,000; a ranked first
  round is the same with items due as with none; Ten More's and the daily session's due items
  keep the half; `round` places what it is handed once; and the same answer, typed or named, is not
  spent. Against the old rules, put back inside the new code (the guard off, due items in the
  first round and inserted beside a shorter draw, the choice outside the draw, repeats allowed in a
  scoped round, Ten More always offered, no exclusion in the draw): 7 of the 10 tests then in the
  suite failed, with 555 issues, the parameterized one 207 times (four irregular of ten at
  Elementary). The daily test, added after, failed on the old daily draw with six irregular of ten.
  Ten More's due-item test passed on the old code by chance (the old first round used up three of
  the four due items) and `theRoundPlacesItsQuestionsInTheMix` calls the new function directly.
- **Tests changed.** Five tests typed the same wrong answer twice to reach a correction and now
  type a different one: `AnswerDiagnosisTests.aWrongRepairShowsItsOwnDiagnosis` (a slip, then the
  infinitive), `QuizGuardTests.aNameTheFormAnswerDuringAHeldCorrectionChangesNothing`,
  `QuizSecondAttemptTests.aSecondSlipGoesToTheCorrection`, and
  `QuizLeaderboardTests.aSecondAttemptCountsAndAReaskDoesNot`, which also now answers rightly up to
  the first question whose answer with an x added is a slip, since under the new draw the first
  question of its unshuffled Elementary round is one where that is no slip. `QuizPracticeTests.theDefaultQuizMixesInAtMostThreeDueItemsTheMostOverdueFirst`
  became `tenMoreMixesInAtMostThreeDueItemsTheMostOverdueFirst`.
  `QuizVerbMixTests.aTenQuestionQuizMixesToo` now expects exactly five irregular of ten.
- **Docs.** `docs/feature_architecture.md`: the due items, a round over chosen verbs, the draw's
  composition, Rounds and Ten More, the second attempt, the choice questions, the daily session,
  and `completeQuiz`'s row. `docs/privacy_policy_pending.md` records the shorter `questionCount`;
  the staged bullet already says "a round" with no "of ten", so no wording changes.
  `docs/project_structure.md` for the changed files and the new suite.
- **The run.** 1,592 Swift Testing tests in 101 suites and 11 XCTest tests passed, in about 147
  seconds, in English. SwiftLint reports 0 violations in 366 files.
- **In the simulator.** On "Conjugar iPhone 17", in English, launched with `-quizLevel beginner`
  (its region is Latin America): ser's model's Quiz asked eight questions, five presentes and three
  commands, none twice, and the results ("Correct: 8 / 8") offered only Done. In Name the Form,
  vuelve answered "volvar" with the presente and él earned "Check the infinitive. Try once more.";
  Check again left the line and the field as they were, with no correction; "volver" then scored
  5. On "Conjugar iPad Pro 11", in Spanish at Inicial: ser's model asked eight, "Correctas: 8 / 8",
  with only Listo. In a typed question over decir, which a tap by label opened, "dice" earned the
  regular-form line, a second Return left it as it was, and "di" scored 5. The iPad was shut down.
- **Seen and left alone.** The results of an eight-question round show 80 as the score, out of 80
  rather than 100, which is right for its length but has no "of" to say so. The iPhone's Name the
  Form quiz was quit at its second question.

## Phase 7: The Exercises and Their Content

**Findings:** [L9](#l9), [L18](#l18), [L21](#l21), [C6](#c6). **Depends on:** Phase 2, for the
record's rules. **Decisions:** [D16](#d16), [D17](#d17).

- **The irregular cell ([D16](#d16)).** Verb Essentials and Verb Models ask the first irregular
  cell built on a key whose own cell is regular for the verb, the row names the person, and
  `ModelPracticeGroup.items` counts the item. Store `items` once, since it never changes
  ([S6](#s6)).
- **The sentence's tense ([D17](#d17)).** Nothing is built now. Record in the note, and where
  the next batch of sentences will be planned, that the batch flags the sentences whose context
  forces their tense, hides the tense there, and moves the English to after the answer.
- Rewrite `querer.imperfectoDeSubjuntivo1.1` as a subordinate clause, or give a sentence a way to
  refuse the other imperfect subjunctive. Replace `pretender.pluscuamperfectoDeIndicativo.1`.
  Reword `Choice.reasonNegativeCommand` in both languages. Run `scripts/gap_sentences.py` and both
  content suites.
- A choice's row in the results shows what was chosen and what was right in the same form, and
  a sentence's row names its tense as its card did.
- A custom quiz or a practice set with no askable cell says so, on the tab and in the sheet.
- Ask Josh about Name the Form's red letters when the phase reaches it.

**Done when** tests pin: Verb Essentials asks pedir, dormir, and construir for an irregular
pretérito cell, and that answer moves `key:…:yo_preterito`; a model of -ir stem changers is not
known until that item is; "quisiese" is graded as the rewritten sentence requires; a custom quiz
of the presente de subjuntivo over abolir's model cannot be started and says why.

**Tell Josh to try:** Verb Essentials until pedir or dormir comes up. A custom quiz of the
presente de subjuntivo over abolir's model.

**How it differed:**

- **The cell is the third person of the key's own tense, not the first irregular cell built on
  the key.** A probe showed the first irregular cell in the table's order is oíste for oír, leíste
  for leer, and caíste for caer, an accent and not the y of oyó, leyó, and cayó. Searching every
  cell built on the key also traded buscar's busco for busque, a presente de subjuntivo, and cost
  about a hundred conjugations a verb. `VerbEssentials.blanks(for:allows:)` searches only the key's
  own tense, él first, then the other persons the settings allow. For the -ir stem changers and
  construir's model it is él either way. The participio and the futuro have nothing irregular in
  their tense when yo is regular, so in practice only the pretérito changes.
- **Known is counted key by key.** Counting pidió among half of all items, as D16 said, still let
  dormir's model (two items) be known by duermo alone, which the phase's **Done when** forbids. A
  model is now known at half of each key's items. A round of five of a model of ten still makes it
  known. ser's model, two items of different keys, now needs both soy and fui, and
  `ModelPracticeTests.aSingleVerbModelIsKnownThroughItsVerb` answers both.
- **Beyond the phase: four more models.** `hasIrregularKeyConjugation` now asks whether a blank
  asks an irregular cell, so the 13 verbs whose only change is an ending's i lost after ll or ñ
  (bullir, tañer, gruñir, empeller) are asked bulló, tañó, and gruñó and join Verb Essentials'
  Advanced pool. Verb Models has 98 models, 68 practiced alone (3-5 bullir, 2-5 tañer, and 3-6
  bruñir are new), and empeller joins the single-verb models. The check tries the key
  conjugations' own red letters first, so the pool's cost is unchanged for every other verb.
- **`ModelPracticeGroup.items` is stored** (from S6), computed in an `init`. Building every group
  took about 0.84 seconds in a debug build in the simulator, against about 0.68 for the old groups
  without items, and the hub no longer recomputes each model's items on every `isKnown`.
- **A row carries its cell.** `VerbEssentialsRow.cell` names the person (`pronoun`), the label's
  tense, and a given row's form, which is the cell asked (él pidió), so a re-ask gives the row as it
  was asked. `VerbEssentialsRowLabel` takes a tense, and `KeyConjugation.pronoun` is gone. Rows
  match a step's questions by key (`PracticeItem.Key(tense:)`), not by tense alone.
  `Quiz.sessionAllows(_:)` lost its `private`, since the rows and the draw pass it.
- **A choice's results row** stores the chosen and right sentences in `proposedAnswers` and
  `correctAnswers` (`ChoicePrompt.sentence(at:)` replaced `form(at:)`), and `ResultsView` shows
  them as written, not lowercased, with no red letters, since a sentence's capital would read as an
  irregular letter. A sentence's row, a choice's included, uses `sentenceDisplayName`.
- **The two rewritten sentences are drafts** (`"reviewed": false`), since `GapSentence`'s rule is
  that Claude drafts and Josh approves. A release build skips them until he does, which
  `docs/release.md` step 13 now checks.
  [`plans/gap_sentences_next_batch.md`](gap_sentences_next_batch.md) holds them, D17's (b), and
  L21's pools and count, as the place the next batch will be planned.
- **The reason line** became "A negative command, the %1$@, is built on the subjunctive, never on
  the %2$@." (Un mandato negativo, el %1$@, se forma con el subjuntivo, nunca con el %2$@.), which
  keeps the key and both names.
- **C6.** `Quiz.hasQuestion(in:)` answers only for a custom quiz or a practice set over chosen
  verbs; a choice whose verbs are a band's always has a question. The tab's line replaces the
  Custom description, the practice set's sits under its disabled Start (which stops pulsing), and
  `QuizView`'s sheet shows a `ContentUnavailableView` with the line where it showed `Color.clear`.
  With Start disabled, that sheet is reachable only if the check and the draw disagree.
- **Name the Form's red letters.** Asked of Josh as the phase said; he chose on 2026-11-28 that the
  prompt is plain while the learner answers and red once checked (`RecognitionPromptView`'s
  `showsIrregularity`, `quiz.isHeld`). A right answer advances at once, so its red letters show in
  the results row.
- **Tests.** New: `VerbEssentialsTests.aKeyRegularForTheVerbAsksTheIrregularCellOfItsTense` (pedir,
  dormir, construir, sentir, oír, leer, bullir), `aKeyIrregularInItsOwnCellOrRegularThroughoutItsTenseAsksItsOwnCell`,
  `anIrStemChangersPreteritoIsAskedAndRecordedAsTheVerbs` (pedir, dormir, construir: él, the row,
  and `key:…:yo_preterito` past the first box), and `aReaskGivesARegularKeysRowAsItWasAsked`;
  `ModelPracticeTests.anIrStemChangersModelIsNotKnownUntilItsPreteritoIs` and
  `aRoundOfFiveAnsweredRightMakesAnIrStemChangersModelKnown`;
  `CustomQuizTests.aChoiceThatAsksNothingCannotBeStarted`; and
  `GapSentenceTests.everyImperfectSubjunctiveSentenceIsASubordinateClause` (quisiera and quisiese
  both right). Changed: `aVerbWithoutAnIrregularKeyConjugationIsNeverDrawn` (abolir in bullir's
  place), `aModelsItemsAreItsVerbsIrregularKeyConjugations` (pedir's twenty),
  `aSingleVerbModelIsKnownThroughItsVerb`, `everyAskableModelOffersPracticeAndTheRestNone` (98 and
  68, the lost-i models' items), and `ChoiceQuestionTests.aWrongChoiceHoldsAndIsNotAskedAgain` (the
  sentences). Against the old rules put back inside the new code (blanks always the key's own cell,
  known at half of all items, no `hasQuestion` check, a choice stored as a form, querer's old
  sentence), 11 tests failed with 63 issues; the two that passed are guards that hold either way
  (busco stays busco; a round of five makes pedir's model known).
- **The run.** 1,600 Swift Testing tests in 101 suites and 11 XCTest tests passed, in about 226
  seconds, in English. SwiftLint reports 0 violations in 366 files.
- **In the simulator.** On "Conjugar iPhone 17", in English: a practice-set link of the presente de
  subjuntivo over abolir's model showed Start disabled with the line; kept, the Custom segment
  disabled Start and showed the line in place of its description. seguir's model alone asked "yo
  sigo", then "él" for the pretérito, and "siguió" answered right showed "él siguió" with its red
  i, while the hub's line stayed "sigo · seguí · seguiré · seguido". Name the Form's fixture showed
  "fuera" all white; a wrong answer turned "fu" red. The choices fixture, choosing the first option
  each time, showed rows such as "Your Answer: Yo leía un libro cuando sonaba el teléfono. Correct
  Answer: Yo leía un libro cuando sonó el teléfono." On "Conjugar iPad Pro 11", in Spanish: the
  abolir set's Comenzar disabled with "El test no tiene nada que preguntar de estos verbos en estos
  tiempos.", and leer's model alone asked its pretérito as "él" (the round drew sobreseer). The iPad
  was shut down.
- **Left on the iPhone simulator:** its custom quiz is the abolir set, and seguir's, Name the Form's,
  and the choices fixture's rounds were played or quit.
- **Seen and left alone.** Verb Models' card still says a model is known "once you have answered
  half of its practice right", which a round of five still makes true.

## Phase 8: The Daily Challenge

**Findings:** [L16](#l16), and from [T2](#t2) the challenge's pins. **Depends on:** Phases 5 and
6, which change what the challenge draws. **Decisions:** [D18](#d18).

- **Taken from its first answer.** A challenge's result is kept as it goes. A quit, or the next launch after the app was left during one, closes it with the
  unanswered questions counted wrong, and that result shows on the hub and can be shared. A
  challenge started and quit before any answer is not taken.
- **tú and vos.** `DailyChallenge.draw(for:)` takes no second-person-singular cell whose tú and
  vos forms differ in irregularity, so one challenge serves both learners.
- **Across versions.** The link carries a content version derived from
  what the draw reads, and a link from another version opens a note saying the questions may
  differ, then the learner's own challenge for that day. Replace the standard library's sampling
  on the challenge's path with a bounded pick, a shuffle, and an element pick over the
  generator's `next()`, so that a toolchain cannot move the draw. Move `SplitMix64` to a file of
  its own.
- Results kept by key with a cap far above what links can fill, a date after today refused, the
  hub's key computed at the tap, and a taken challenge's result shown when its link is opened.
- The pins: the generator's first outputs, the sampling's outputs, and one challenge's draw over
  a small made-up verb list, so that a verb import does not break it.
- Correct the comment on `PracticeStore.challengeResults`, the hub's string if "the same for
  everyone" needs a qualifier, and stage the link's new parameter.

**Done when** tests pin: a challenge quit after one answer is taken, with four questions wrong,
and cannot be started again; one quit before any answer can; twelve challenges from links do not
reopen today's; a link dated tomorrow starts nothing; over 60 days and every level a tú
learner's and a vos learner's challenges have the same count of irregular questions; a link with another content version is recognized.

**Tell Josh to try:** start today's challenge, miss one, quit, and look at the hub. Switch the
quiz to vos and compare a challenge with a friend's in tú.

**How it differed:**

- **Taken from the first answer, kept as it goes.** Rather than closing a challenge at a quit or at
  the next launch, `Quiz.keepChallengeResult()` records the result after every answer, typed, Name
  the Form, or choice, with the questions not yet answered counted wrong
  (`DailyChallengeResult.init(key:questions:results:)` pads them). A quit, a crash, and an app left
  for good all leave the same result with nothing more to do, and the next launch needs no step of
  its own. `PracticeStore.recordChallenge(_:)` now replaces the result kept for its key and returns
  nothing, and `Quiz.start(scope:)` refuses a challenge already taken, so only the quiz that took a
  challenge ever writes it. The old "kept once, the first result wins" lives on as that refusal.
- **The store.** One result a key, sorted by day, cap 400 (`DailyChallengeResult.keptCount`), the
  earliest days dropped. Because no link opens a day after today, today's result is never the one
  dropped, so the cap is a size limit and not the thing that keeps a challenge taken.
- **A date not yet begun.** First built as the phase says, refusing a day after the learner's
  today, with a note naming the day, since starting nothing in silence reads as a broken link. That
  refused a real case: a friend in Tokyo who shares their challenge on the morning of the 30th sends
  a learner in California, still on the 29th, a link that would not open until the 30th there. Asked
  after the commit, **Josh chose on 2026-11-29 to accept any day that has begun anywhere**:
  `Key.hasNotBegunAnywhere(now:)` compares the day with the date at UTC+14
  (`DailyChallenge.earliestTimeZone`, through the new `CalendarDay.string(for:in:)`). A hand-made
  link can now open tomorrow's challenge from about 2 a.m. Pacific, which takes it early rather than
  previewing it, since its first answer keeps the result. The note now says "which has not begun
  anywhere yet" ("que aún no ha empezado en ningún lugar"). `QuizLinkActionTests.aLinkToADayBegunNowhereStartsNothing`,
  which replaced `aLinkDatedTomorrowStartsNothing`, uses instants in UTC on either side of midnight
  at UTC+14, so it holds in any time zone, and it fails against the learner's-today rule. On
  "Conjugar iPhone 17", in English, on the 29th Pacific (the 30th at UTC+14), a link to Spain's
  Elementary challenge of the 30th started it (hacer, nosotros), quit before an answer, and one of
  December 1 showed the note. The suite then passed again, 1,615 Swift Testing tests in 102 suites
  and 11 XCTest tests, and SwiftLint reports 0 violations.
- **A taken challenge's link.** `QuizLinkAction.showHub` became `showChallengeResult(key)`: the
  hub, with a note giving that challenge's date, level, and points and a Share Result button, since
  the hub's row shows only today's at the learner's level and a friend's link is often another
  level's. `challengeNotYet(key)` and `start(_:popsResults:notesAnotherVersion:)` are the other new
  cases, and `QuizView` shows all three notes as one alert over a private `ChallengeNote`.
- **The content version** is folded from the inputs (each level's tenses, persons, and weights, the
  core and uncommanded verbs, every verb's infinitive, class, and compound in frequency order) and
  from outputs (the challenge of 2026-11-24 at every level and region), so that a change to the
  engine or the draw moves it without anyone remembering to bump a number. It is eight hex digits in
  a `version` query item, after `region` and before `source`. A probe measured it at about 0.54
  seconds cold in a debug build in the simulator, so `QuizView` warms it in the detached task that
  already warms the conjugation map. A link without `version` (the quiz widget's, an old one) is
  treated as this version's. The note's buttons are Take the Challenge and Not Now, and Take starts
  the link's challenge, the learner's own drawing of that day, level, and region.
- **The sampling** is replaced throughout `QuizDraw` and in `QuizLevel.weightedRandomElement`, which
  the default quiz shares, so every seeded default quiz now draws differently than before. No test
  pinned a list of questions, and one chance test, `QuizPersonRotationTests.aScopedQuizAsksANegativeTuCommand`,
  failed under the new sequence because its five rounds asked no negative tú command; it now allows
  twenty, which a third of rounds with a negative command and tú every fourth person make certain in
  practice. `Quiz`'s own shuffles (a round's order, the first person of a rotation) still use the
  standard library, since no challenge reaches them. The bounded pick rejects the top of the
  generator's range that a whole number of bounds does not fill, and a test checks it is even.
- **tú and vos** is an `Admission`, `(String, ConjugationCell) -> Bool`, that `QuizDraw.round`
  takes and checks in its `fits`, so a refused verb is never drawn; the slot counts are unchanged,
  so a slot whose irregular verbs vos refuses falls back as any crowded slot does.
  `aChallengeIsFiveBalancedQuestionsAtItsLevel` still finds two irregular questions in every
  challenge it checks.
- **The pinned draw** goes through `DailyChallenge.draw(for:verbs:)` and
  `QuizDraw.round(cells:verbs:admitting:using:)`, a band built from the given entries whose classes
  are not cached. The list's entries are literals, but a class's irregularity is still judged by the
  real map's most frequent verb of the class, so an import that changed a class's representative
  could move it.
- **The hub's string** stays "the same for everyone today": within a version it now is, tú and vos
  included, and the note covers a link from another.
- `SplitMix64` moved to `Models/SplitMix64.swift`, and `SeededSampling.swift` is new.
- **Tests.** New: `SeededSamplingTests` (5); in `DailyChallengeTests`,
  `aTúLearnerAndAVosLearnerMeetTheSameIrregularity` (60 days, every level, both regions),
  `oneChallengesDrawIsPinned`, `aChallengeQuitAfterOneAnswerIsTakenWithTheRestWrong`,
  `aChallengeLeftOnACorrectionIsTaken`, `aChallengeLeftWithTheAppIsTakenAtTheNextLaunch`,
  `aChallengeQuitBeforeAnyAnswerIsNotTaken`, `twelveChallengesFromLinksDoNotReopenTodays`,
  `theStoreDropsTheEarliestDaysBeyondItsCap`, `aChallengesResultIsReplacedAsItGoes`, and
  `aLinkWithAnotherContentVersionIsRecognized`; in `QuizLinkActionTests`,
  `aLinkToADayBegunNowhereStartsNothing` and `aLinkFromAnotherVersionNotesItBeforeStarting`. Changed:
  `finishingKeepsTheResultOnceAndPostsNoScore` (a second start is refused),
  `theSharedTextIsTheAgreedText` and `aLinkNamesItsChallengeAndOpensIt` (the version),
  `everyRequestInEveryState`, and `aQuitChallengeKeepsNothing` and `theStoreKeepsTheLatestResults`,
  which the new tests replace. Against the old rules put back inside the new code (a result kept
  only at the finish, no refusal at start, the first result kept and the last twelve by insertion,
  no date check, no vos admission, no version in the link), 12 tests failed with 77 issues. The new
  test that passed either way is `aChallengeQuitBeforeAnyAnswerIsNotTaken`, a guard.
- **The run.** 1,615 Swift Testing tests in 102 suites and 11 XCTest tests passed, in about 159
  seconds, in English. SwiftLint reports 0 violations in 369 files.
- **In the simulator.** On "Conjugar iPhone 17", in English: today's Beginner challenge, missed on
  its first question and quit, left the hub's row at "Done today: 0 / 50" over five red dots; its
  link then showed the taken note with Done and Share Result; a link dated 2026-11-30 showed the
  not-yet note; a link with `version=00000000` showed the version note, and Take the Challenge
  started Spain's Elementary challenge of the 28th (corresponder, vosotros), quit before an answer.
  Quitting a challenge and opening its link 1.5 seconds later showed the note. On "Conjugar iPad Pro
  11", in Spanish: the Advanced challenge, missed and quit, showed "Hecho hoy: 0 / 50", and its
  link the note "Ya hiciste el desafío de nivel Avanzado del 29 de noviembre de 2026: 0 / 50." with
  Compartir resultado, which opened the share popover. The iPad was shut down. The
  iPhone's run used the note's first wording ("You took the challenge of … at the Beginner level
  already"), reworded afterward to "You have already taken the Beginner challenge of …".
- **Left on the simulators:** on the iPhone, today's Beginner challenge and the Beginner challenge
  of 2026-11-27 are taken at 0 / 50; on the iPad, today's Advanced challenge is taken, and a
  challenge of 2026-11-26 was left under way, which the next launch reports as abandoned.

## Phase 9: Clocks, Calendars, and the Reminder

**Findings:** [L17](#l17), [L20](#l20), [C3](#c3), [C7](#c7), [C8](#c8). **Depends on:** Phase 2
for the injected clock, and Phase 6 for the level's function. **Decisions:** [D19](#d19).

- The quiz's clock is a start date and, for the Speed Round, a deadline, read from the injected
  clock. The timer refreshes the display and runs in the common run-loop modes. Before fixing the
  scrolling part of [L17](#l17), confirm it: start a Speed Round in the simulator, hold the card,
  and watch the time left.
- **Leaving the app ([D19](#d19)).** The minute runs. A Speed Round whose deadline
  passed while the app was away ends when it returns, with the question on screen dropped as at
  any time-up.
- `Quiz.start` refuses a Speed Round below `SpeedRound.minimumMasteredCount`, and only the Speed
  Round's own view observes its seconds.
- The reminder's count, and the Review row's "next review", are what their sessions would ask.
- `ReminderSchedulerReal.schedule` cannot be overtaken by an earlier call. Today's delivered
  reminder is removed when the session is finished. Settings checks notification permission
  again when the scene becomes active.
- `PracticeStore` holds `Calendar.autoupdatingCurrent`, the streak's keys come from
  `CalendarDay`, and the reminder's plan takes the store's calendar.
- A daily session counts for the day it began.

**Done when** tests pin: a Speed Round ends at its deadline whatever the ticks; one cannot start
with four mastered items; the reminder says what a Beginner's session will ask; two plans
scheduled in quick succession leave only the second's requests, through a scheduler the test can
order; a session from 23:58 to 00:02 extends the first day's streak; a streak recorded under a
Japanese calendar reads the same under a Gregorian one.

**Tell Josh to try:** a Speed Round, leaving the app for twenty seconds in the middle. A daily
session begun just before midnight.

**How it differed:**

- **The clock.** `Quiz` keeps `clockStart`, the time counted in earlier stretches, and, for a Speed
  Round, `speedRoundDeadline`, all read from the injected `now`. A four-times-a-second timer in the
  common modes calls `refreshClock()`, which replaced `clockTicked()`, sets `elapsedTime` only when
  the whole second changes, and ends a Speed Round past its deadline. `QuizView` calls it as the
  scene becomes active and finishes the view when `isSpeedRoundTimeUp` turns true, so the body no
  longer follows the seconds; the ten-second announcement moved onto the strip. **A default quiz's
  clock now counts time away from the app too**, as the plan's "a start date" implies, and still
  stops while a correction holds. Before, a suspended app's timer simply paused it. Nothing ranks or
  sends that clock, only the results and the Live Activity show it, so I did not ask; Josh may
  prefer the old pause, which would need the scene phase in the model.
- **The scrolling part** was confirmed as L17 records, and only at large text sizes; at the default
  size on "Conjugar iPhone 17" the card fits and no drag tracks. The fix was checked the same way:
  at the largest size, with the timer in the common modes, the time left ran from 0:51 to 0:45
  through a hold that pulled the content down.
- **"Would this session ask this item"** is `QuizDraw.recordAsks`, a mirror of `recordQuestions`
  that shares its two helpers. Review's count and Ten More use it too, so a key conjugation with no
  cell that shows it no longer counts there. `canAsk` was left for the Speed Round, whose cells
  differ (`speedRoundCells`).
- **The reminder's count** is capped at a round's length, so "with 10 conjugations due for review"
  is what the session holds when thirty are due. The string was left as it is.
- **C7.** `ReminderSchedulerReal` takes a `ReminderCenter` (new protocol, `ReminderCenterReal` the
  system's), chains each call's task on the one before, and skips a superseded call. The ordering
  test first passed against the old code, because it checked as soon as the last task ended, before
  the first plan's adds landed; it now yields after, and fails against the old code.
  `removeDelivered(_:)` joined `ReminderScheduler`.
- **C8.** `CalendarDay.calendar(in:)` is new. `DailyStreak` reads only the passed calendar's time
  zone. `PracticeStore.calendar` became internal so that `DailyReminderPlan.reschedule`, whose
  `calendar:` is now optional, plans in it. No stored key changes for a Gregorian learner.
- **Tests.** New: in `SpeedRoundTests`, `fourMasteredItemsStartNothing`,
  `theRoundEndsAtItsDeadlineWhateverTheTicks`, and `aRoundWhoseMinuteRanOutAwayEndsOnReturn`; in
  `DailySessionTests`, `aSessionAcrossMidnightCountsForTheDayItBegan` (which also checks the removed
  delivered reminder), `aStreakRecordedUnderAJapaneseCalendarReadsTheSameUnderAGregorianOne`, and
  `theReminderSaysWhatABeginnersSessionWillAsk` (two verbs, then twelve, each against a daily quiz
  started at the reminder's time); in `QuizRecordSessionTests`, `theNextReviewIsOfWhatAReviewCouldAsk`;
  in `QuizRoundTests`, `theClockCountsTimeAnsweringAndStopsWhileACorrectionHolds`; and the new suite
  `ReminderSchedulerRealTests` (2). Changed: `sixtyTicksEndTheRoundAndKeepTheBest` became
  `theMinuteEndsTheRoundAndKeepsTheBest`, on an injected clock, and `quittingSetsNoBest` refreshes
  rather than ticks. Against the old rules put back inside the new code (a tick-counted clock, no
  minimum, the end of a session's day, the learner's calendar for keys and days, the settings'
  count of every due item, an unfiltered next review, unchained scheduling, no removal), all ten new
  tests that pin a fix failed; `aDeliveredReminderIsRemovedByName` is a guard.
- **The run.** 1,625 Swift Testing tests in 103 suites and 11 XCTest tests passed, in about 202
  seconds, in English. SwiftLint reports 0 violations in 372 files.
- **In the simulator.** On "Conjugar iPhone 17", in English, with `CONJUGAR_QUIZ_FIXTURE
  speedRound`: the hold above, then a round left at 0:31 for fifty seconds, which on return pushed
  the results ("Right Answers in 60 Seconds", 0). The text size was set back to Large. On "Conjugar
  iPad Pro 11", in Spanish: a Ronda rápida left for twenty seconds read 0:33 on return, about
  twenty-five seconds after it began. The iPad was shut down. The midnight session and the reminder
  were checked only by tests, since they need a clock the simulator does not let a session set.

## Phase 10: Privacy in the Code

**Findings:** [P1](#p1), [P2](#p2), [P3](#p3), [P4](#p4), [P6](#p6). **Depends on:** nothing.
**Decisions:** [D20](#d20), [D21](#d21), [D22](#d22).

- Build the guard of [P6](#p6) first: the three quiz signals assembled in the model and tested,
  then the allow-list, with `AnalyticsSpy` recording an issue for a key or value outside it. Run
  the suite and see what it catches before changing a call site.
- `QuizScope.sendsQuestionCounts` becomes a switch over the kind with no default ([S3](#s3)).
- **A model's key ([D20](#d20)).** `startQuiz` and `tapShareCollection` send
  `collection: model` for any model, and one function on `VerbCollection` gives the value a
  signal may carry, so that no call site reads `key` for a signal. `viewCollection` keeps a
  model's key outside a correction.
- The collection bar's Share sends nothing that names the model on a page opened from a
  correction. Carry the request's source to the bar, so that the rule lives in one place.
- **A record session ([D21](#d21))** sends one `completeQuiz`, at its first round, and no
  `duration` on any signal. Stage both.
- **The surfaces ([D22](#d22))** stay. Phase 11 records the ruling in the staged policy's notes.

**Done when** a test starts a quiz over each one-verb model, by each route (the model's own
quiz, a custom quiz, a practice set), and no signal's parameters contain the verb or its class; a
test shares a model opened from a correction and finds no key; My Mistakes over two rounds sends
one `completeQuiz` and no `duration`; and every existing test passes under the allow-list.

**Tell Josh to try:** nothing on screen changes. Tell him what each signal now carries.

**How it differed:**

- **The order.** The signals moved into `Quiz` first with their old values (`startParameters`,
  `completionParameters`, `quitParameters`, sent by `reportStart(to:)`, `reportCompletion(to:)`, and
  the existing `quit(reportingTo:)`), then the allow-list and the spy's check, then the new suite,
  which ran against those old values before any fix: 536 issues, every one-verb model's key on
  `startQuiz` by all three routes, a model's key on `tapShareCollection` (from a correction too),
  `model-31` on a model's practice, two `completeQuiz` from My Mistakes, and `duration` on both a
  record session's completion and its quit. The existing suites caught nothing under the
  allow-list, because no test reached `startQuiz` or `completeQuiz` while the view sent them. The
  full suite ran only after the fixes.
- **The allow-list** follows Konjugieren's design, which I read and did not change:
  `AnalyticsAllowList` in the app target, `AnalyticsSpy` checking each signal and keeping
  `violations`, and `AnalyticsViolationRecorder` in the test target, found through
  `NSClassFromString` under its fixed `@objc` name, since the app cannot import Testing. Values not
  reachable from a `nonisolated` context (the reminder's `denied`, the practice set's outcomes) are
  written as literals. `completeStage` is listed too, as a non-negative integer.
- **A model's key ([D20](#d20)).** `VerbCollection.signalValue(for:source:)` takes the signal's
  name, so the rule for every signal lives in it: nil from `quizCorrection`, `model` for a model
  except on `viewCollection`, a list's key otherwise. `QuizScope.collectionKey` became
  `collection: VerbCollection?`, and `QuizVerbSet.collectionKey` became `collection`, so that no
  call site can read a key for a signal. The model's practice (`modelAlone`, `modelMixed`) sends
  `model` too, which (a) asks for ("for any model") though the finding called `modelAlone` safe;
  the dashboard loses which model a practice was over. `LastQuizResult` still keeps the model's key
  as its subject, on the device.
- **The share ([P2](#p2)).** `VerbCollectionBar` takes `source`, passed by `VerbCollectionView` and
  `ModelView`, and the share goes through `VerbCollection.signalShare(source:)`, so a test reaches
  it. From a correction it sends `tapShareCollection` with no parameters.
- **[D21](#d21)** is two switches on `QuizScope`, `sendsDuration` and `reportsEveryRound`, beside
  `sendsQuestionCounts`, which became a switch over the kind with no default ([S3](#s3)). The other
  conjunctions S3 lists are Phase 14's.
- **Staged.** A new section at the end of `docs/privacy_policy_pending.md` rewrites the
  quiz-lifecycle, in-app-actions, and elapsed-time bullets in both languages. Since the lifecycle
  bullet had to change for D20, I also made its last clause true there: a custom quiz or a set
  whose verbs are a collection is reported as a quiz over that collection is, in place of "(but not
  which ones)". **That covers the second item of [P5](#p5) for Phase 11**, which should check the
  wording rather than restage it; the other four P5 items, and the notes on D21 and D22, are still
  Phase 11's. Josh reads the restaged sentences before the commit.
- **Docs.** `docs/feature_architecture.md` § Analytics (the allow-list, the collection table and
  its paragraph, the quiz signals' table, the record session's paragraph, and the model practice's
  `startQuiz`), `docs/project_structure.md` (three new files), `.claude/rules/analytics.md`, and
  the comments in `Analytics.swift`. G1's list is still Phase 11's.
- **Tests.** The new suite `QuizSignalsTests` (12): `twentyNineModelsHoldOneVerb`,
  `aQuizOverAOneVerbModelNamesNeitherTheVerbNorTheModel` (each model by its own quiz, a custom quiz,
  and a practice set, started, finished, started again and quit),
  `aListsQuizNamesTheListAndAModelsPracticeOnlyAModel`,
  `aShareNamesAListAndOnlyAModelAndNothingAfterACorrection`,
  `aViewNamesTheModelExceptAfterACorrection`,
  `myMistakesOverTwoRoundsSendsOneCompletionAndNoDuration`,
  `aQuitReviewSendsNoDurationAndNoQuestionNumber`,
  `aCompletionCarriesNoScoreAndAStreakOnlyForADailySession`,
  `countsAreLeftOutWhereARoundsLengthComesFromTheAnswers`, `theAllowListAdmitsWhatItLists`,
  `theAllowListRefusesAKeyAValueAndAVerb`, and `theSpyFailsTheTestThatSendsAViolation`. Six tests
  that read `collectionKey` now read `collection`. A first draft compared values with `contains`
  and flagged `customChoice` `verbs` for containing ver; the check is now equality for the verb.
- **The run.** 1,637 Swift Testing tests in 104 suites and 11 XCTest tests passed, in about 148
  seconds, in English, with one known issue, the violation `theSpyFailsTheTestThatSendsAViolation`
  sends on purpose. The log holds no other violation. SwiftLint reports 0 violations in 375 files.
- **In the simulator.** Nothing, since nothing on screen changes and the simulator's analytics is
  the spy, which no one can read from outside. The build is the check of the bar's new parameter.
- **The Status row of Phase 9** said "Awaiting Josh" though `267c56c` is its commit; I filled it in.

## Phase 11: The Staged Policy and the Docs

**Findings:** [P5](#p5), [G1](#g1), [G2](#g2), [G3](#g3), [G4](#g4), [G5](#g5). **Depends on:**
Phase 10, since the text must say what the code then does. **Decisions:** none, but the staged
text will be published under Josh's name, so he reads every changed sentence in both languages
before the commit.

- Restage the progress bullet with all four exceptions, the quiz-lifecycle bullet's "(but not
  which ones)" as [D20](#d20) makes it true, the level bullet with a quiz left unfinished, "to
  the developer" in the sentence about right answers, and the Spanish phrase about sharing.
- Record in the pending file's notes that the sources of [D22](#d22) are surfaces and how often
  a record session reports ([D21](#d21)).
- Correct every line [G1](#g1) lists in `docs/feature_architecture.md`, and bring its hub
  paragraph up to date. Correct the comments [G2](#g2) lists that no earlier phase reached.
- Remove the provenance [G3](#g3) lists, the `// MARK:` lines among it.
- [G4](#g4)'s open items go to Josh as questions, and what he decides is built here or listed
  for a later phase.
- Re-run the audit as a table in this phase's note: every signal, key, and value at HEAD, its
  call site, and the line of the policy or its pending file that covers it. At `2e5a74b` the
  quiz's rows were:

  | Signal | Parameters and values | Sent from |
  |---|---|---|
  | `startQuiz` | `level`; `source`; `collection` (a list's or a model's key, for a collection's quiz, a custom quiz or practice set over one, and a model's practice); `customChoice` (`tenses`, `verbs`, `both`) | `QuizView.startQuiz` |
  | `completeQuiz` | `duration` (five bands); `level`; `source`; `questionCount` (re-asks not counted; absent for a record session, a mixed model practice, and the Speed Round); `streak` (four bands, a daily session only) | `QuizView.finish` |
  | `quitQuiz` | `duration`; `level`; `source`; `questionNumber` (the same exceptions) | `QuizView.quit` |
  | `abandonQuiz` | `level`; `source`; `questionNumber` (the same exceptions) | `QuizAbandonment.reportAndClear` |
  | `tapDailyReminder` | `enabled` (`true`, `false`, `denied`) | `SettingsView` |
  | `tapShareChallenge` | `level` | `DailyChallengeResult.signalShare` |
  | `tapSharePracticeSet` | `customChoice`; `method` (`link`, `qrCode`) | `PracticeSet.signalShare` |
  | `viewPracticeSet` | `outcome` (`opened`, `invalid`); `source` | `PracticeSetView` |
  | `tapViewLeaderboard`, `tapViewAchievements` | `level` and `source` `tab` from the hub; nothing from Settings | `QuizView`, `SettingsView` |
  | `tapKeepPracticeSet`, `tapResetPractice`, `viewMastery`, `viewQuizView`, `viewResultsView` | None | Their views |

**Done when** every row of the new table has its line in both languages, no doc line [G1](#g1)
lists is still untrue, and a search for the provenance [G3](#g3) lists finds nothing.

**Tell Josh to try:** read the restaged sentences, English and Spanish.

**How it differed:**

- **The staged text.** A new section at the end of `docs/privacy_policy_pending.md`, "The staged
  text against the code", restages five bullets and the paragraph in both languages: the progress
  bullet with all four exceptions; the level bullet and the lifecycle bullet with "or leave the app
  during one", for `abandonQuiz`; the in-app-actions bullet; and the paragraph after the list, with
  "to the developer" and the sharing phrase. The English of the sharing phrase ("show and share")
  had the Spanish's fault too, so both changed. Phase 10's lifecycle wording was checked against
  `startQuiz` and kept, as its note asked. **Two gaps the review did not list:** `abandonQuiz`'s
  `source` fell under no lifecycle event, and no bullet named the `source` `tab` on
  `tapViewLeaderboard` and `tapViewAchievements` or `viewPracticeSet`'s `sharedLink` or `qrCode`,
  which the sections' notes mention but their bullets did not. The in-app-actions bullet now says
  both.
- **D21 and D22** are recorded twice: as "two standing rulings" in the pending file's introduction,
  where a session adding a quiz or a source will read them, and in the new section's notes.
- **The audit at HEAD.** Every signal, its keys and values, where it is sent, and the bullet whose
  last wording covers it. "P11" is the new section, "P10" Phase 10's, and the others are named by
  their headings in the pending file; each section gives the same bullet in Spanish.

  | Signal | Parameters and values | Sent from | Covered by |
  |---|---|---|---|
  | `startQuiz` | `level`; `source`; `collection` (a fixed list's key, or `model` for any model; none from a correction); `customChoice` (`tenses`, `verbs`, `both`) | `Quiz.reportStart(to:)`, from `QuizView.startQuiz` | Lifecycle and level (P11) |
  | `completeQuiz` | `duration` (five bands; none for a record session); `level`; `source`; `questionCount` (none for a record session, a mixed model practice, or the Speed Round); `streak` (four bands, a daily session only); a record session's first round only | `Quiz.reportCompletion(to:)`, from `QuizView.finish` | Elapsed time (P10); lifecycle and level (P11) |
  | `quitQuiz` | `duration` (as above); `level`; `source`; `questionNumber` (the same exceptions) | `Quiz.quit(reportingTo:)`, from `QuizView.quit` and `QuizSheet`'s `onDisappear` | Elapsed time (P10); progress, lifecycle, and level (P11) |
  | `abandonQuiz` | `level`; `source`; `questionNumber` (the same exceptions) | `QuizAbandonment.reportAndClear`, from `ConjugarApp.init` | Progress, lifecycle, and level (P11) |
  | `tapDailyReminder` | `enabled` (`true`, `false`, `denied`) | `SettingsView` | In-app actions (P11) |
  | `tapShareChallenge` | `level` | `DailyChallengeResult.signalShare` | In-app actions (P11) |
  | `tapSharePracticeSet` | `customChoice`; `method` (`link`, `qrCode`) | `PracticeSet.signalShare(method:)`, from `QuizView` | In-app actions (P11) |
  | `viewPracticeSet` | `outcome` (`opened`, `invalid`); `source` (`sharedLink`, `qrCode`) | `PracticeSetView` | In-app actions (P11), newly |
  | `tapViewLeaderboard` | `level` and `source` `tab` from the hub; nothing from Settings | `QuizView`, `SettingsView` | In-app actions (P11), the source newly |
  | `tapViewAchievements` | `source` `tab` from the hub; nothing from Settings | `QuizView`, `SettingsView` | In-app actions (P11), newly |
  | `tapShareCollection` | `collection` (a fixed list's key, or `model`; none from a correction) | `VerbCollection.signalShare(source:)`, from `VerbCollectionBar` | In-app actions (P11) |
  | `tapKeepPracticeSet`, `tapResetPractice`, `tapRevealReviewCard`, `tapShareVerb`, `tapTenseArticle`, `tapSendTutorMessage`, `tapShowOnboarding`, `tapRateOrReview`, `tapPlayGame` | None | Their views | In-app actions (P11) |
  | `tapStarVerb` | `starred` (`true`, `false`) | `VerbView` | In-app actions (P11) |
  | `viewCollection` | `collection` (a fixed list's key or a model's; none from a correction); `source` (`tab`, `verbPage`, `quizCorrection`, `sharedLink`, `deeplink`) | `VerbCollection.signalView(source:)`, from `VerbCollectionView` | The collection bullet (Links on a quiz's correction) |
  | `viewVerbView` | `source` (the vocabulary's verb-page values, `resume` included) | `VerbView` | The first lookup bullet (Links on a quiz's correction) |
  | `leaveVerbView` | `deepestSection` (six sections); `dwell` (four bands) | `VerbView` | The Related Verbs card and time in view |
  | `finishSearch` | `source` (`tab`, `control`, `quickAction`, `deeplink`, `lookup`); `outcome`; `queryLength`, `resultCount`, `resultPosition` (bands); `matchKind` | `VerbBrowseSearch` | The search bullet (Shortcuts and Spotlight) |
  | `viewReviewCard` | None | `VerbBrowseReviewCard` | The review card |
  | `viewVerbBrowseView`, `viewModelBrowseView`, `viewModelView`, `viewQuizView`, `viewResultsView`, `viewMastery`, `viewInfoBrowseView`, `viewInfoView`, `viewSettingsView`, `viewOnboardingView`, `viewTutorView` | None | Their views | The screens bullet (Mastery) |
  | `gameCenterAuthSucceeded` | None | `GameCenterReal` | `privacy_policy3.txt`, section 2 |
  | `startGame`, `completeStage` (`stage`), `enterBossFight`, `winBossFight` | As listed | `GameState` | `privacy_policy3.txt`, the minigame bullet |

  Every row's bullet has its Spanish in the same section, and `AnalyticsAllowList` admits no key or
  value outside the table.
- **G1.** Phases 4, 6, and 10 had already mended four of its lines. Phase 11 corrected the rest:
  the counts, arepiento (the code's comment on `difference(from:)` too), the partial match, Review's
  next review, Test Me's ending, and the hub's paragraph.
- **G2.** C5's two comments are left to Phase 12, whose fix rewrites them. For
  `Quiz.Fixture.standsIn(for:)`, the comment, not the guard, was wrong, so the comment changed.
  `QuizScope.Kind`'s comment now says which rules are switches and which still default through
  flags, which Phase 14 turns.
- **G3.** The `// MARK:` in `Utils/Modifiers.swift`, missed by the list, went too. Left, since G3
  did not list them and each is evidence rather than history: the measurement dates in comments
  (`VerbSort`, `ConjugationMap`, `ConjugationIndex`, and others). At Josh's word (2026-11-29) the
  rest went too: `SearchPrompt.swift`'s pointer to Konjugieren's journal now says what was measured
  and that a new iOS may need it measured again; `ConjugatorTests`' "phase 4 prefix invariance"
  became "a prefixed verb conjugates as its base does (end-anchored features)" (`prefixInvariance`),
  and its two "capstone" names "tener, every feature together" and "tener's imperatives"; and
  `GameState.startMechanic`'s comment, which said encierro and apagón announce only "until their
  phases (4/5) wire the behavior", now says what the method does, since all five mechanics are
  wired. `ConjugatorTests` ran 320 tests, all passing, and SwiftLint stayed at 0.
- **G4.** Josh answered the three questions on 2026-11-29, each as recommended, and they are built
  here. `GameCenterPrompt.decision` takes `isHubCovered` and answers `waitForHub`; `QuizView` counts
  the hub covered while a quiz is under way, its results show, a link's note is up, or a quiz link
  waits in the router, so either order of `onAppear` and a link's `onChange(initial:)` finds it
  covered, and it asks again when the hub is uncovered. `ChangeLevelTip` is a popover on the hub's
  level menu, attached while the start screen is on screen and uncovered (`isHubOnScreen`), and
  Settings only retires it when the level changes there. Reset Practice's description ends with
  the achievement sentence in both languages.
- **Tests.** `GameCenterPromptTests` takes the new parameter and gains
  `aCoveredHubWaitsForTheHub` and `aCoveredHubStillLeavesTheSignedInAndTheRejectedAlone`. With the
  guard removed, the first failed with two issues; restored, the suite's six pass. The rest of the
  phase is text, which no test reads.
- **The run.** 1,647 Swift Testing tests in 108 suites passed (two new), in about 164 seconds, in English,
  with one known issue, the violation `theSpyFailsTheTestThatSendsAViolation` sends on purpose.
  SwiftLint reports 0 violations in 375 files.
- **In the simulator.** On "Conjugar iPhone 17", with the two Game Center flags written false through the
  simulator's own `defaults` (a `plutil` edit of the container's plist was undone by `cfprefsd`,
  and the simulator's flags had been true, which first made the alert seem missing), a cold
  `conjugar://quiz/start` opened a quiz with no alert over it, and Quit brought the alert up on the
  hub about two seconds later. No put both flags back as they were. The level tip was not seen: a
  launch with `-com.apple.TipKit.ShowAllTips 1` showed nothing, whether because that is no switch
  or because this simulator's tip store had already retired the tip, and I did not reset the store.
  Reset Practice's new line was not checked on screen. The iPad was not booted, since nothing here
  lays out differently on it.
- **The Status row of Phase 10** said "Awaiting Josh" though `47bc547` is its commit; I filled it in.

## Phase 12: Sharing and the Small Stores

**Findings:** [C5](#c5), [C12](#c12). **Depends on:** nothing. **Decisions:** [D23](#d23).

- A decoded list is capped, a set's link names only `sharedLink` or `qrCode`, and the QR screen
  says so when no code can be made or when the list is longer than its code carries.
- **A shared My Verbs, and the two caps ([D23](#d23)).** A shared My Verbs is the starred verbs
  alone, the menu and the set's summary say "starred verbs", a link carries up to 100, and a code
  the first 30. `theLongestListFitsACode` reads the densest code back and bounds its
  link's length. Correct the two comments.
- The last result, the level bests, the streak, and the challenge results are backed up before
  an unreadable one is overwritten, through one helper ([S5](#s5)). A test decodes a pinned
  string of today's format for each of the five stored things.
- Reset Practice clears the unreadable-record backup, and the review card chooses again after a
  reset.

**Done when** tests pin: a link of 500 verbs yields the cap; `source=tab` on a set's link is
reported as a link; a shared My Verbs holds no verb that is not starred; a list of 40 makes a
link of 40 and a code of 30; the worst-case code decodes to its own
link; a malformed stored streak leaves its bytes under a second key; each pinned string decodes.

**Tell Josh to try:** share My Verbs as a QR code with more verbs than the code carries, and scan
it from across a room.

**How it differed:**

- **The design is Konjugieren's.** Its own Phase 11 had built D23 the same day (`b30236f`), so
  Conjugar's follows it: `PracticeSet.init(sharing:level:learnerVerbs:)` takes the
  `LearnerVerbStore` and reads `starredVerbs`, the most recently starred first, so a test can show
  that the verbs opened lately stay home; `forQRCode` cuts a list to `maximumQRCodeListCount` (30),
  and `deeplink(source: .qrCode)` applies it, so no caller can draw a finer code; the share menu's
  section header says what goes ("Shares your 40 starred verbs", the latest 100 of more, or that the
  level chooses when nothing is starred); and the summary says "Starred Verbs · 40 verbs", which an
  opened link does not carry. Konjugieren's code was read, not edited.
- **What Konjugieren's had not:** a decoded list is cut to 100 in `PracticeSet.init?(url:)`; a set
  reports only `qrCode` or `sharedLink` (`PracticeSetRequest.source(of:)`), and
  `AnalyticsAllowList` now admits only those two on `viewPracticeSet`. A set's link with no `source`
  used to report `deeplink`; it now reports `sharedLink`, which is what the staged bullet ("whether
  the set came as a link or a QR code") already says, so no policy text changed. The QR screen shows
  a `ContentUnavailableView` ("No QR Code", share the link) where it once showed nothing. Seven new
  strings, English and Spanish.
- **The measurement.** The densest code is thirty of the infinitives longest in a link with every
  tense: 1,020 bytes and 123 modules a side, quiet zone included, most of it the tenses. The test's
  bounds are 1,100 bytes and 125. A hundred such verbs had made 171 of the 177 a code can have.
- **The stores.** `PracticeStore.load(_:from:)` reads any value as JSON and copies what fails to
  decode to `<key>Unreadable` (`unreadableKey(for:)`, which also names `practiceRecordUnreadable`);
  `store(_:at:)` writes. All six values go through them, the Speed Round's best and the card's
  dismissal included, which the finding did not list. The best's text was already JSON; the
  dismissal's was a `Double`'s text, which still decodes as a `Date`, and a test says so. Reset now
  also clears the card's dismissal, which is moot once the record is empty, and writes an empty
  string over a copy only where one exists, so a clean device gains no keys.
- **The card after a reset.** `PracticeStore.resetCount`, observed, counts resets. The card hides
  while it was chosen before the latest one, and `listAppeared()` chooses again. That needs no
  `Current.resetPractice()`, which stays with S5 in Phase 15.
- **The pins** are strings the store wrote, captured by a probe suite that was then deleted.
  `PracticeStoreStorageTests` decodes each, checks the keys are the store's own, copies each of the
  seven when malformed (the streak among them) and keeps the copy through every write, and shows a
  reset erasing every copy but the challenges'.
- **Tests.** Fourteen new: six in `PracticeSetTests` (starred verbs alone, five hundred cut to the
  cap, forty making a link of forty and a code of thirty, a short list whole, the menu's note, the
  summary), one in `AppRouterTests` (`aSetsLinkNamesOnlyALinkOrACode`), six in the new
  `PracticeStoreStorageTests`, and one in `VerbBrowseReviewCardTests`. Three were renamed for what
  they now test, and `aPracticeSetLinkThatNamesNothingShowsTheFailure` expects `sharedLink`. With
  the fixes reverted together, nine tests failed with 36 issues; restored, all pass.
- **The run.** 1,661 Swift Testing tests in 109 suites passed, in about 173 seconds, in English, with
  the one known issue `theSpyFailsTheTestThatSendsAViolation` records on purpose. SwiftLint reports
  0 violations in 376 files.
- **In the simulator.** On "Conjugar iPhone 17", with forty verbs starred and three opened but not
  starred, and a custom quiz of the pretérito over My Verbs: the share menu's header read "Shares
  your 40 starred verbs"; the QR screen read "Starred Verbs · 30 verbs" and "This code holds the
  first 30 of the set's 40 verbs. Share the link to send them all."; the code, decoded from the
  screenshot, carried the thirty latest starred and `source=qrCode`. A set's link edited to
  `source=tab` opened its sheet as any link does, its summary "Verb List · 15 verbs". On "Conjugar
  iPad Pro 11", which runs in Spanish, the menu's header ("Comparte tus 40 verbos con estrella") and
  the QR screen ("Verbos con estrella · 30 verbos", and the note) laid out cleanly. Both simulators'
  learner records and custom quizzes were put back as they were, and the iPad was shut down. Not
  seen on screen: a review card hiding after Reset Practice, which its test covers, and the "No QR
  Code" view, which no set can now reach. Scanning from across a room is Josh's to try.
- **Not mine, left alone:** "Conjugar iPhone 17"'s app container holds a few hundred
  `PendingDeeplinkTests.<UUID>.plist` files that test runs leave in its preferences.

## Phase 13: VoiceOver, Targets, and the iPad's Keys

**Findings:** [C9](#c9), [A1](#a1), [A2](#a2), [A3](#a3), [A4](#a4). **Depends on:** nothing.
**Decisions:** none.

- On an iPad the letter keys sit under the field at any width. Check a sheet's quiz and a
  one-third Split View on "Conjugar iPad Pro 11".
- The question card's verb and tense, the results' rows, the diagnosis lines, and a choice's
  reason are tagged Spanish where they are Spanish.
- **Listen first.** Turn VoiceOver on in the simulator, or ask Josh to on his phone, and confirm
  each part of [A2](#a2) before changing it. Then fix what is real.
- One element a results row, labels on the score strip, 44-point targets for the four controls
  [A3](#a3) names, a real button for the Verb Models list's rows, a scaled width for a
  sentence's field, and a refocus after Return on an empty answer if that proves real.
- The two auto-extracted catalog keys go, the punctuation moves into the strings, and the dead
  accessors are deleted.

**Done when** `VoiceOverLabelTests` pins the spoken line of a results row and of the question
card with its Spanish tagged; the catalog holds neither `"%@ %@"` nor `"%@: %lld"`; and the note
says what was heard, on which device, for each part of A2.

**Tell Josh to try:** with VoiceOver on, answer a question wrongly and listen for the correction,
then answer one a letter off and listen for "Almost!".

**How it differed:**

- **A2 is not done, because nobody listened.** The simulator has no VoiceOver, and macOS would not
  grant this session the Simulator's window (computer use lacked the Accessibility and Screen
  Recording permissions), so neither the Accessibility Inspector nor a narrow window could be
  driven. Only the Magic Tap's part, which is a fact of the code, was fixed:
  `QuizView.magicTapContinues(isHeld:isOnQuiz:)` requires the stack to be empty. The other three
  (the correction losing VoiceOver's cursor to the field, the field's speech cutting off "Almost!"
  or a diagnosis, a choice's reason read twice) wait for Josh's ear on his phone, and their fixes
  (skip or delay the refocus under VoiceOver, post at high priority, announce or focus the reason
  but not both) are not built. `SpokenAnnouncement.post` takes a priority, so the second needs only
  `.high` at the two call sites in `submit()`.
- **The two Suspected parts were confirmed on the old code first**, with a probe build that put the
  old size-class test and the old empty-answer guard back: on "Conjugar iPad Pro 11", Test Me's
  sheet showed the field and no keys at all, and on "Conjugar iPhone 17", Return on an empty field
  turned its border from yellow to grey. With the fixes, the sheet has its keys under the field, a
  tapped á reaches the field, and Return leaves the field focused with the toolbar's keys in place.
- **C9.** `LetterKeysPlacement(idiom:)`, in `SpanishLetterKeyRow.swift`, decides once by the
  device; the toolbar item, the keys under the field, and `letterKeysPadding` all ask it. A key
  may now narrow to 36 points, keeping its height of 44, so that seven keys fit under the field of
  a window narrower than 370 points; at their ideal width nothing changed on either device.
  **The narrow window, seen later the same day** by a session that had the Screen Recording grant.
  iPadOS 26 on "Conjugar iPad Pro 11" has no one-third Split View as such; the app runs in a
  resizable window, and dragging its corner as far left as it goes stops at 375 points (the
  app's frame read 375 by 1210). The window was compact, with the tab bar at the bottom. In a tab
  quiz the seven keys sat under the field at the full 44 points, from x 18.5 to 356.5, with none
  clipped; tapped by mouse, é, ñ, and á reached the field as "éñá". Test Me's sheet on hablar, in
  the same window, had its keys under the field at 44 too, and a tapped ú reached it. So no window
  reaches the 36-point narrowing at present; it stays as a guard. One trap for the next session:
  in a window AXe reports frames relative to the window but `tap_id.sh` taps the screen, so with
  the window about 231 points in from the left a tap on ñ hit é and a tap on á hit the wallpaper.
  Tap by the Simulator's screen position there instead. The window was widened back to full
  screen and the iPad shut down. Captures: `docs/screenshots/20261129-161252-ipad-narrow-quiz-keys.png`
  and `20261129-161308-ipad-narrow-testme-keys.png` (gitignored).
- **A1.** The question card's verb, gloss, and tense are one element (`QuizView.spokenPrompt`,
  "hablar, to speak, Presente de Indicativo"), and a row of the results is one element
  (`ResultsView.spokenRow`). The Spanish inside a localized line needed more than `Text(spanish:)`:
  `SpanishMarks` builds the line through the same `L` function with each Spanish argument wrapped
  in private-use marks, then tags the marked runs and drops the marks, so the catalog is unchanged
  and a translation may reorder its arguments. `AnswerDiagnosis.spokenLine`,
  `Quiz.spokenSecondAttemptPrompt`, `ChoiceQuestion.spokenReasonLine`, and
  `ChoiceQuestionView.announcement(for:isRight:)` use it. An announcement is an attributed string
  handed to UIKit, which reads its own speech-language key rather than Foundation's
  `languageIdentifier`, so `SpokenAnnouncement` copies the tag across. Left: the Spanish written
  into the English templates (como si, ojalá, creo que, cuando, si, pretérito), which no argument
  carries.
- **A3.** The results' row is one element, its symbol hidden, with Example Use a second element
  where a row offers it. The score strip reads "Score: 0" and "Time Elapsed: 1:05". The chips and
  the correction's links keep their capsules and reach 44 points around them; `FlowLayout` gained
  `lineSpacing`, set to 0 there, so their rows sit two to four points farther apart than before
  rather than ten. Example Use is 44 points tall, which lengthens a row that offers it. The hub's two Game
  Center buttons measured 28 points; a regular bezel measured 33, so they are regular with a
  six-point label padding, and measured 44. That measurement needed a throwaway build with
  `GameCenterFake` signed in, since the buttons show only then; the file was put back. The Verb
  Models rows are a plain-style `Button` with the value Expanded or Collapsed (Desplegado,
  Plegado). A sentence's field is `@ScaledMetric` 170 points, capped at 80 percent of the
  sentence's width. Return on an empty answer keeps the keyboard (`keepKeyboardAfterReturn`,
  shared with Name the Form's incomplete answer).
- **A4.** The two keys are gone, and the results' asked-again line is an `HStack` rather than an
  interpolated `Text`, so the build will not extract `"%@ %@"` again. The speed round's label uses
  `SpeedRound.correctSoFar`. The colons are in `Results.yourAnswerLabel`, `firstTryLabel`, and
  `correctAnswerLabel`, and the bests' period in `PersonalBest.announceBest`, which both rounds'
  announcements use. The eight dead accessors and their catalog entries are deleted. Beyond the
  finding, the results' score reads "Score: 85" through `L.Quiz.scoreSoFar`, as the hub writes it.
  Other code-joined labels ("Correct: 8 / 10" and the hub's last result) were left.
- **Tests.** Fourteen new: twelve in `VoiceOverLabelTests` (the card twice, three rows, two
  diagnoses, a choice's reason and both announcements, UIKit's speech language and priority on an
  announcement, the marks, the catalog read from source, and the Magic Tap) and two in the new
  `LetterKeysPlacementTests`. With `SpanishMarks.spoken` tagging nothing, the announcement's speech
  key dropped, and the placement always the toolbar, nine tests failed with ten issues. The catalog
  test first asked the bundle, and passed with `"%@ %@"` put back, because the compiled catalog
  leaves an untranslated key out; it reads the source catalog now, and failed with the key back.
- **The run.** 1,675 Swift Testing tests in 110 suites passed, in about 167 seconds, in English, with
  the one known issue `theSpyFailsTheTestThatSendsAViolation` records on purpose. An earlier full
  run failed `QuizScopeTests.aMyVerbsQuizKeepsTheLevelsTenses`, the flake Phase 2's note records;
  run alone it failed once in three. SwiftLint reports 0 violations in 377 files.
- **In the simulator.** On "Conjugar iPhone 17": the card read "hablar, speak, imperativo
  negativo"; a diagnosis's line and a held correction read as built, the correction's links
  measured 44 with capsules unchanged; Name the Form's chips measured 44; the Verb Models rows
  reported Collapsed, then Expanded; the hub's buttons measured 44 side by side; and a round of the
  screenshot fixture, two answers right on a second try and the rest wrong, ended in rows reading
  "ser, presente de indicativo, yo. Right on the second try. Your answer: soy. First try: eres."
  `axe type` cannot type an accented letter, so the rest were answered "zz". Those rounds, and one
  of the diagnoses fixture, are now in that simulator's practice record and last result. On
  "Conjugar iPad Pro 11", in Spanish: the sheet's keys, and a tab quiz reading "estar, be,
  condicional", "Puntuación: 0", and "Tiempo transcurrido". The iPad was shut down. Not seen: a
  sentence's field at an accessibility size, and anything spoken. (The narrow window was seen
  later; see C9 above.)

## Phase 14: One Shape for a Quiz's Modes

**Findings:** [S1](#s1), [S3](#s3), [S4](#s4), [S6](#s6), [S8](#s8). **Depends on:** Phases 1, 2,
5, 6, 7, 8, 9, and 10, which all edit `Quiz.swift`. Refactoring under them would make each
harder. **Decisions:** none.

This phase changes no behavior. The suite's count and every expectation stay as they are, and a
test that must change is a sign that something moved.

- The fixtures move to `Quiz+Fixtures.swift`, and the fixture switch is skipped while unit tests
  run.
- `QuizQuestion` takes one kind in place of its three optionals. `Quiz` keeps one phase for the
  question on screen, one record per answered question in place of four arrays, and one function
  that records an answer for all three paths.
- Every rule of `QuizScope` is a switch over the kind, each mode's own state rides in its case,
  and `Quiz.draw`, the tip's donation, both titles, and `ResultsView`'s chains ask the kind.
- One normalizer, one pairing of the imperfect subjunctives, one regular verb for a pattern, one
  loader for bundled JSON, and `CalendarDay` for every day. A wrong answer's diagnosis is
  computed once.
- The small things of [S8](#s8).

**Done when** `Quiz.swift` holds `Quiz` and little else, no property of `QuizScope` infers the
mode from a count or a nil, and the suite passes unchanged.

**Tell Josh to try:** one round of each mode, since nothing should have changed.

**How it differed:**

- **The suite.** 1,675 Swift Testing tests in 110 suites before and after, in English, with the one
  known issue that `theSpyFailsTheTestThatSendsAViolation` records on purpose: 149 seconds before,
  148 after. No expectation changed. Tests changed only where an accessor went: the four arrays
  are read as `quiz.answers.map(\.given)` and the like (QuizTests' two count lines became one,
  since the two arrays are one), and `DailyChallenge.date(fromDayString:)`, `.dayString(for:)`,
  `.calendar`, and `PracticeRecord.daysBetween` became their `CalendarDay` originals. No test was
  added, as the phase asks. SwiftLint reports 0 violations in 381 files.
- **What stays as a reader.** `results`, `correction`, `chosenOption`, `firstAttempt`, and
  `firstAttemptDiagnosis` remain on `Quiz` as computed readers of the one phase and the one list,
  since the views and many tests read them. `QuizQuestion.recognition`, `sentence`, and `choice`
  remain as readers of the kind; a choice's sentence is its right sentence, as before. The views
  still test those readers in several places; `QuizView`'s shape is Phase 15's, and only the card's
  tense name, the session title, and Another Round were changed there.
- **`Quiz.swift`** is 1,351 lines, all of it `Quiz` and its private generator wrapper. The draw,
  `scopedQuestions` among it, is still most of the file; moving it out would have needed its
  private state widened.
- **The fixture switch under unit tests.** `Quiz.fixtureRun` is nil when the XCTest runtime is
  loaded, as `World.chooseWorld()` tells a unit-test run. `standsIn(for:)` now decides alone
  whether a fixture replaces a scope's questions, with a switch over the kind and no default.
  Since a model practice's scope now names no verbs, the old gate (`verbs == nil`) would have let
  the essentials fixture stand in for it; the switch names `.verbEssentials` alone.
- **In the simulator,** on "Conjugar iPhone 17": with the diagnoses fixture, habla for hablar's
  negative tú command earned "Negative commands use the subjunctive. Try once more."; hablas then
  held the correction with the line and "This question will come up again."; Continue moved to
  buscar, and busqué scored 10. With the choices fixture, the wrong sentence held the card with
  both sentences marked, the reason, and Continue. Nothing else was tried, and the iPad was not
  booted, since no screen's layout changed. Those answers are in that simulator's practice record.

## Phase 15: The Hub and the Store

**Findings:** [S2](#s2), [S5](#s5), [S7](#s7). **Depends on:** Phase 14. **Decisions:** none.

- A `QuizHubView` with a model that computes its rows from the practice store, the settings, and
  one injected date, and that refreshes when the day changes. The question's screen, the answer
  being typed, and the focus helper become types of their own, and the tab and the sheet become
  two hosts.
- `Current.resetPractice()`, and one helper for storing a `Codable` under a key.
- The shared pieces of [S7](#s7)'s table, and `AdaptiveRows` for the Verb Models list if it
  fits.
- This phase changes the Quiz tab's code and should not change its look. Compare screenshots of
  the hub, a question, and the results before and after, in English and Spanish, on both
  devices.

**Done when** `QuizView.swift` shows a question and nothing of the hub, the hub's rows are tested
through its model with an injected date (Review off at 0, the Speed Round locked below five, a
taken challenge offering Share), and no screenshot differs.

**Tell Josh to try:** the hub and one round, on his phone.

**How it differed:**

- **The suite.** 1,694 Swift Testing tests in 114 suites, in English, with the one known issue that
  `theSpyFailsTheTestThatSendsAViolation` records on purpose, in 138 seconds. Phase 14 left 1,675 in
  110: the 19 new tests are `QuizHubModelTests` (9), `QuizAnswerDraftTests` (8),
  `QuizCountLineTests`, and `ResetPracticeTests`. `IntExtensionTests` gained four cases and
  `SpeedRoundTests.theCountdownKeepsItsMinutes` now reads `timeString`. Each new test failed against
  a mutation, all applied at once and then restored: Review's and My Mistakes' rows starting at 0,
  the Speed Round opening at more than five rather than five, a taken challenge's row starting it
  again, the draft ignoring its selection, `resetPractice` keeping the first opens, the old
  `timeString`, and the count line always naming the second try. SwiftLint reports 0 violations in
  393 files.
- **The hosts.** `QuizTab` and `QuizSheet` each own a `NavigationStack`, and each shows `QuizView`
  only while its quiz is in progress. A fresh view per start is what resets the draft, the haptic,
  the right answer's check, and the focus, so the draft has no `reset()`. The plan's
  "`Current.resetPractice()`" is `World.resetPractice(now:)`, called through `Current`.
- **What stayed in a host.** A Speed Round's time-up observer stays in `QuizTab`: the quiz finishes
  from its clock, the questions' view leaves the hierarchy in the same update, and an `onChange` on
  a view being removed does not fire. A right answer and Continue reach the host's finish
  synchronously from their actions, so they need nothing of the kind. A finish's applause,
  announcements, and `completeQuiz` are `QuizRun.finish`, which both hosts call; a start's tip,
  gun, and `startQuiz` are `QuizRun.start`. The sheet no longer passes Another Round to its results,
  since no kind that runs in a sheet has one.
- **The Magic Tap** moved from the tab's `NavigationStack` to `QuizView` itself, keeping the
  `navigationPath.isEmpty` check. A pushed page is no longer a descendant of the view that handles
  it, which is the behavior Phase 13 wanted. Whether VoiceOver focus on the bar's Quit button still
  reaches it is part of A2's open listening checks.
- **Focus.** `AnswerFocus` replaces the six clear-sleep-set blocks and cancels a waiting request.
  The first focus of a round started from the results waits 450 ms through `firstFocusDelay`, where
  the old code set focus both at once and after 450 ms; the later set was the one that took.
- **The hub's date** is `QuizTab.hubDate`, moved on as the hub appears, as the app becomes active,
  and on `NSCalendarDayChanged`. Review's count used to read the clock at each draw. It now reads
  the hub's date, which is refreshed whenever the hub appears, so a lookup made on another tab still
  counts by the time the hub is seen again.
- **S7's table.** All rows but two; see S7. The seconds format is the one visible change: the quiz
  clock and the results' time pill read m:ss under a minute ("0:25" where they read "26"), as the
  Speed Round and the Live Activity already did. Josh may prefer the old bare seconds; the format is
  one function. Name the Form's chips kept their own capsule, larger and with a selected state.
- **Screenshots, before and after,** on "Conjugar iPhone 17" and "Conjugar iPad Pro 11", in English
  and Spanish: the hub's top, middle, and bottom, the first question, and the results, through the
  screenshot fixture. The app's data and App Group containers were saved before the first capture
  and restored before each. Two runs of the unchanged app differed only at the breathing Start
  button. After the change, on the iPhone, every shot matched pixel for pixel but the Start button
  and the home indicator, which the system drew in the after-runs and not the before-runs (no app
  code sets it). On the iPad, English matched the same way, and the results differed only in the
  time pill's new format. The iPad's Spanish hub differed in data alone: its before-run had kept the
  English run's last result and one fewer item due, so that run's restore had not taken (the
  defaults daemon can hold a plist across a file copy), and the rows' layout was identical.
- **By hand on the iPhone:** Test Me on hablar opened the sheet titled hablar with the field focused;
  a wrong answer held its correction with the field still focused; Return continued; the model link
  pushed cantar's page, and back restored the keyboard on the held question; a letter key inserted
  at the cursor; Quit closed the sheet onto the verb's page. On the tab, a fixture round's Ten More
  popped the results and the next question's field took the keyboard; Quit returned to the hub. The
  iPhone's app data was restored afterward to its state before the session. The iPad's was not; its
  record holds the after-run's fixture rounds.
- **Not done:** Verb Models as `AdaptiveRows` (its rows expand in place) and
  `CustomQuizModelList`'s detail line.

## Phase 16: Tests That Prove What They Claim

**Findings:** [T1](#t1) to [T9](#t9). **Depends on:** every phase before it, each of which took
the tests of its own findings. This phase takes what is left. **Decisions:** none.

- Rewrite each test the Tests findings name. For each, break the code under test by hand, see
  the new test fail, and restore the code. Say in the note which mutation each was tried
  against.
- One helper file for what the suites repeat: a quiz with its own store and seed, a driver that
  answers each kind of question as the app would, and the signal reader.
- Give each test its own generator, a fixed calendar, and fixed dates.
- Pin the wire values and names that no literal pins, and compare `Achievement`'s identifiers
  and points with `GameCenterResources.gamekit`'s file.
- The behaviors [T9](#t9) lists as untested that no earlier phase covered.

**Done when** each rewritten test has failed against its mutation, no test in the pedagogy files
reads the wall clock for a date it compares, and no suite shares a generator between tests.

**Tell Josh to try:** nothing on screen changes. Tell him the suite's new count and time.

**How it differed:**

- **Two things the app's own quiz showed, fixed at Josh's word (2026-11-29).** Drawing the quiz
  the Quiz tab starts, as [T5](#t5) asked, rather than thirty-question draws, found two behaviors of
  the draw that the long draws hid. The session first reported them and changed nothing; Josh said
  to fix both by judgment, and both are fixed in `QuizDraw`:
  1. **-ir verbs were short-changed.** A round's five regular questions took the endings in a turn
     that always began at -ar, two, two, and one, and a cell with no regular verb of the turn's
     ending gave the slot none. Over 40 sessions of three rounds, -ir took 101 to 123 of 600 regular
     questions (17 to 20 percent) at every level, and -ar up to half at Beginner (306). Now each
     round draws where its turn starts, and each regular slot takes, of the endings its cell can
     ask, the one used least so far, the turn breaking ties. -ir takes 154 to 165 (26 to 28
     percent) and -ar 186 to 256 (31 to 43). The draw makes one more pick a round, so every seeded
     draw moved, the challenge's included: `oneChallengesDrawIsPinned` was re-pinned, and
     `contentVersion` differs from the last build's, which no released build has seen.
  2. **Ten More now and then broke the round's mix.** A slot refused the session's earlier questions
     before it gave up its role, so about one Ten More round in a hundred asked one core verb rather
     than two (3 of 320), two Beginner rounds of 80 asked no compound, and one Intermediate round of
     80 no rare compound. Now a core, compound, or rare-compound slot tries the keys that keep its
     role and irregularity, first avoiding the session's questions and then not, before it gives
     the role up; a free slot keeps the old order. The ranked round and the challenge exclude
     nothing, so this fix leaves them as they were. The cost is a rare repeat of an earlier round's
     question in Ten More, such as haces, the one regular tú form among the core verbs.
  `QuizVerbMixTests` holds every round, Ten More's included, to every rule, and each ending above a
  quarter. With the old turn, the old fallback, and the old order put back, the endings' test failed at
  all four levels, and each of the three role tests failed. `QuizPracticeTests.tenMoreMixesInAtMostThreeDueItemsTheMostOverdueFirst`
  had named the three overdue verbs it expected; under the new sequence the first round missed
  vamos, which sent ir's voy back to the first box, so the test now reads the three most overdue
  from the record after the first round. It still fails with ten due items a round.
- **The helper** is `QuizTestSupport.swift` (see [T6](#t6)). `Quiz.test` dates its quiz
  `TestDate.today` by default, which changed nothing a test compared except where the test's own
  dates had come from `Date.now`, and those now come from `TestDate`. The shared `TestClock`
  replaced the private clocks of `DailySessionTests` and `SpeedRoundTests`; the others' clocks
  (`LookupClock`, `AnswerClock`) were left, since they are private and do what it does.
- **Code changed for the tests:** `Quiz` takes `abandonment:` and exposes `abandonmentGetterSetter`,
  `StandardVariants`' three tables lost `private`, and the scheme's test action sets English. The
  draw's two fixes above are the only changes a learner meets: which verbs a round asks.
- **Mutations,** applied in two batches with the files backed up and restored from the backups:
  Beginner offered Elementary's choices (`noChoiceAtBeginnerOrOutsideTheDefaultQuiz`); a choice's
  sentences recorded the wrong way round (`aWrongChoiceHoldsAndIsNotAskedAgain`); the choice blind to
  the session (`everyTenMoreAsksAChoiceNotYetAskedUntilAllHaveBeen`); the tú-only guard off
  (`theMachineCheckCatchesABrokenItem`); a submitted score signing the fake in
  (`theOtherCallsLeaveTheSignInAsItWas`); the challenge ignoring tú or vos, which the old widget test
  could not see since both sides went through it (`theWidgetsQuestionAgreesWithTheChallenge`); the
  result dated by the wall clock (`aFinishedQuizKeepsItsResult`); a choice worth 20 and a miss 1,
  which the old comparisons of a score with itself could not see (`aFinishedQuizKeepsItsResult`,
  `tenMoreReplacesTheResultWithTheSessionSoFar`, `onlyARankedQuizReportsItsScore`, `aMissMovesOnAtOnce`,
  `aRankedRoundScoresOutOfOneHundredWithItsChoice`); no guard where Speed Round batches meet
  (`everyQuestionAsksAMasteredItemEachInTurnAndNeverTwiceRunning`, `theRoundDrawsMoreAsItGoes`);
  Verb Essentials drawing with replacement and blind to the session (`aRoundDrawsDistinctVerbs…`,
  `aRoundAsksFiveVerbs…`, `fiveMoreVerbsAreNewAndContinueTheSteps`, `aModelsFirstRoundDrawsFiveDistinctVerbs`);
  a shown form shown again (`tenMoreShowsNewForms`); ten due items a round
  (`tenMoreMixesInAtMostThreeDueItemsTheMostOverdueFirst`); a scope asking its first tense alone
  (`aMyVerbsQuizKeepsTheLevelsTenses`); a participio answer lost (`everyCellsWrittenAnswerFillsItsFrame`);
  a set asking its first verb (`aListKeepsItsVerbsInOrderAndItsQuizAsksEachOfThem`); a variant key
  misspelled (`everyVariantTablesVerbIsKnownAndItsVariantIsRight`); the reminder's refusal renamed
  (`theValuesNamedByConstantsAreStable`); combining marks stripped (`anAnswerWithDecomposedAccentsIsRight`);
  the key in GMT (`theKeyTurnsOverAtTheLearnersMidnight`); a repeating draw giving nothing
  (`aDrawWhoseEveryAttemptRepeatsAVerbEndsWithTheLast`); the note of a quiz under way written to the
  shared defaults (`aQuizInProgressIsRecordedUntilItEnds`); the mix's partners fixed at the first
  round (`aMixedRoundsPartnersFollowTheRecordBetweenRounds`); Ten More asking one tense
  (`aQuizAsksEachWeightAtItsShare`); no core minimum (`atLeastTwoQuestionsAskACoreVerb`,
  `theRankedRoundMixesToo`); the classes in a dictionary's order (`oneChallengesDrawIsPinned`); sentences
  blind to their verbs and the session (`aRoundTakesOneSentenceAVerbAndTheUnaskedFirst`,
  `aBeginnerRoundAsksTenSentences…`, `tenMoreAsksNewSentences`); no band for a sentence
  (`everyLevelAsksSentencesAndBeginnerOnlyItsOwn`); sentences asked in tú, which the old vos test
  could not see since the session's filter then dropped them (`aVosLearnerIsAskedVos`); a fixture
  reaching the tests (`aFixtureLeftInTheDefaultsReachesNoTestsQuiz`); and an achievement's points
  changed (`theIdentifiersAndPointsAreTheGameCenterResources`). Every named test failed, 715 issues
  in the first batch and 388 in the second, and the suite passed again once the files were restored.
  The stdlib pins and the tripwire comments have no mutation to try: the pins were computed by a
  Swift script on this Mac and confirmed by the simulator's run.
- **Not done:** the choice drawn before the mix (see [T2](#t2)). The other suites' 34 remaining
  `PracticeStore(getterSetter: GetterSetterFake())` builds were left, since each gives its quiz a
  store of its own already.
- **The run.** 1,707 Swift Testing tests in 114 suites passed, in about 154 seconds before the draw's
  fixes and 163 after, in English,
  with the one known issue `theSpyFailsTheTestThatSendsAViolation` records on purpose. Phase 15 left
  1,694 tests in 138 seconds; the thirteen new tests and the hundred-seed loops cost about 16
  seconds. SwiftLint reports 0 violations in 394 files.
- **In the simulator.** Nothing, since nothing on screen changes.

## Closing

- Run the full suite and `swiftlint`, and read the count.
- Confirm that every finding in this file carries a line: fixed, found not to be real, or left
  with its reason.
- Re-read this plan's phase notes for anything a phase deferred, and either do it or list it
  where Josh will find it.
- Confirm that the pedagogy plan's Closing audit and Phase 11's table here agree with
  `Analytics.swift` at HEAD.
- Write what would carry over to Konjugieren and Conjuguer, as the earlier plans' Closings did.
  The findings under [Found here and not in Konjugieren's review](#found-here-and-not-in-konjugierens-review)
  are the start of that list. Neither sibling is to be changed.
- Mark this plan finished in its Status section.

**How it differed:**

- **The checks.** At HEAD (`3805d63`), before the Closing changed anything, `run_tests.sh` passed
  1,707 Swift Testing tests in 114 suites in about 166 seconds, in English, with the one known
  issue that `theSpyFailsTheTestThatSendsAViolation` records on purpose. That is Phase 16's count.
  After the Closing's one code change (below), 1,708 Swift Testing tests in 114 suites passed in
  about 160 seconds, in English, with the same known issue. SwiftLint reports 0 violations in 394
  files.
- **Every finding carries a line.** A scan of the 66 findings (L1 to L21, C1 to C12, P1 to P7, G1
  to G5, A1 to A4, S1 to S8, T1 to T9) for a fixed, recorded, or settled line found none without
  one, and each multi-part finding was read part by part. Of the 66, one was recorded and not
  built ([L18](#l18), which D17 sends to the next batch of sentences), one was settled rather than
  fixed ([P4](#p4), surfaces that stay, D22), and one is partly fixed ([A2](#a2), whose listening
  checks are now `docs/release.md` step 15). Eight say what they left and why: [L21](#l21) (the
  thin pools and Phase 18's count, in `plans/gap_sentences_next_batch.md`), [A1](#a1) (the Spanish
  written into English templates), [S1](#s1) (the level and region set on the quiz around a draw;
  the Live Activity, the abandonment record, and the tip reached through `Current` and TipKit),
  [S4](#s4) (the two accent folds), [S6](#s6) (`grade` recomputed, nothing timed), [S7](#s7)
  (Verb Models as a list; `CustomQuizModelList`'s detail line), [S8](#s8) (two helpers only tests
  use; the due questions' placement), and [T2](#t2) (the choice drawn before the mix). The
  review's opening, which still said "Nothing was fixed", now says that the phases fixed them.
- **The Status table.** Phases 11 to 16 still read "Awaiting Josh" though each was committed. Their
  cells now carry `7f5a6c2`, `adbcd24` (Phases 12 and 13 together, as its message says),
  `26c6948`, `1ede9a9`, and `3805d63`.
- **What the phases deferred.** Each phase's **How it differed** was read in full. Done here:
  - **Phase 1's unfocused field after a link.** Phases 1, 4, and 5 saw the answer field take no
    focus after `conjugar://quiz/start`. Phase 15's `AnswerFocus` sends a link over the results
    through `startFromResults`, with the same 450 ms wait as Ten More, which Phase 15 saw take the
    keyboard. On "Conjugar iPhone 17", a cold `conjugar://quiz/start` showed ir's first question
    with the field's cursor and yellow border; the quiz was quit. Nothing left to do.
  - **A2's three listening checks** and the Spanish voice of the tagged labels are
    `docs/release.md` step 15, with the fixes A2 names. Phase 12's "scanning from across a room"
    is step 16.

  Left, each with its reason, none a defect a learner meets: the two misses of `mayRaise` (hizo
  does not raise hice; sintamos raises siento), which Phase 2 judged not worth a special case; the
  correction's alignment of atreve against atrévete, which reads oddly (Phase 4); the
  `PendingDeeplinkTests.<UUID>.plist` files that test runs leave in "Conjugar iPhone 17"'s
  container (Phase 12); and the `at: Date = .now` defaults on `PracticeStore`'s and
  `LearnerVerbStore`'s functions, through which a new test could read the wall clock unseen, as
  Konjugieren's Phase 16 found in its own. No pedagogy test calls them without a date today.
- **Choices the phases made that Josh may overrule.** None blocks anything, and each phase was
  committed with it. Gathered so that he can rule on them in one sitting:
  - **Phase 3:** dismissing the review card hides the card itself for the rest of the day, not
    only its verb, so another verb's card does not replace it.
  - **Phase 4:** esta for está is "Almost!", a slip, rather than the regular-form line. vayamos was
    built from search-engine extracts of the DPD, since rae.es refused the fetch.
  - **Phase 5:** Verb Essentials at Advanced still draws uniformly over every irregular verb, where
    the default quiz now takes four fifths of Advanced's verbs from the 1,000 most frequent.
  - **Phase 6:** an eight-question round's results show 80 with no "out of" to say the round was
    short.
  - **Phase 9:** a default quiz's clock counts time spent away from the app, where a suspended app
    used to pause it. Nothing ranks or sends that clock.
  - **Phase 15:** seconds read m:ss everywhere ("0:25" where the quiz clock read "25").
- **The analytics audits agree with `Analytics.swift` at HEAD.** Phase 11's table was taken at
  `7f5a6c2`. Since then `Analytics.swift` has not changed, and `AnalyticsAllowList.swift` changed
  only by Phase 12's narrowing of `viewPracticeSet`'s `source` to `qrCode` and `sharedLink`, which
  the table already states. Each signal's keys and values in the allow-list match its row, and the
  three exceptions to counts (a record session, a mixed model practice, the Speed Round) are
  `QuizScope.sendsQuestionCounts`' false cases. Only the table's "Sent from" column is stale, since
  Phase 15 moved the call sites: `startQuiz` and `completeQuiz` go out through `QuizRun.start` and
  `QuizRun.finish`, which `QuizTab` and `QuizSheet` both call; `tapSharePracticeSet`,
  `tapViewLeaderboard`, and `tapViewAchievements`' hub buttons are in `QuizHubView`; and
  `viewQuizView` is sent by `QuizTab`. `quitQuiz` is still `QuizView.quit` and `QuizSheet`'s
  `onDisappear`. No doc names the old sites. The pedagogy plan's Closing audit holds too: its ten
  signals, seven keys, and sixteen sources are all in `Analytics.swift`; `difficulty`,
  `elapsedTime`, and `score` are gone; and `questionNumber` is still `Quiz.questionReached`, which
  counts no re-ask. Its "None carries ... a verb" was untrue for a one-verb model's quiz ([P1](#p1))
  until Phase 10, and is true at HEAD.
- **What the siblings' Closings found for Conjugar.** Both finished their fix plans on 2026-11-29,
  and each listed points for Conjugar. Each was checked here:
  - **The custom quiz's launch trap** (Konjugieren's Phase 11): real here, and fixed.
    `CustomQuiz.init(rawValue:)` set `percentEncodedQuery` from the stored value, which traps on an
    unencoded character before the first screen. It now parses `URLComponents(string: "?" +
    rawValue)`, as Konjugieren's does. `CustomQuizTests.aStoredChoiceWithAnUnencodedAccentIsRead`
    seeds `Settings` with `infinitives=reír,caer`; against the old code the test host stopped with
    "Attempting to set percentEncodedQuery with invalid characters". `practiceSetDeeplink` sets the
    same property, but only from `rawValue`'s own encoded output, so it was left.
  - **The salt** (Conjuguer's P7): real here. `privacy_policy3.txt` says identifiers are "salted
    and hashed" and `AnalyticsReal` sets no salt. Josh chose for both siblings to reword the line
    rather than set a salt, so `privacy_policy_pending.md` § Hashed, not salted stages the same
    wording in both languages. **Josh confirmed it as staged (2026-11-29).** The SDK's defaults, which section 4 lists
    more briefly than 2.14.1 sends them, are `docs/release.md` step 14.
  - **A QR code's densest list** (Konjugieren's Phase 11): `PracticeSetTests` already ranks
    infinitives by their percent-encoded length. **A collection keyed by a verb** (Konjugieren's
    Phase 10): a view names a model by `model-N`, never a verb. **Tests that typed into a choice**
    and **a scoped test trait**: Phase 1 and Phase 16 drive each kind as the app does, and no suite
    uses `TestScoping`. **The hub across midnight** (Conjuguer's C1): Phase 15's `QuizTab.hubDate`.
    **The held correction read in the interface's voice** (Conjuguer's I1): Conjugar tags its
    Spanish, but whether SwiftUI's labels honor the tag is unheard, so it is in step 15. **Reset
    Practice leaves the achievements**: Reset Practice's description already says that their
    progress goes to Game Center (G4).

### What Would Carry Over to Konjugieren and Conjuguer

Both siblings finished their own fix plans on 2026-11-29, each with a section checking
Konjugieren's findings against its code, so the review's shared findings need no list here. What
follows is what Conjugar found or learned that the siblings' reviews did not, starting from
[Found here and not in Konjugieren's review](#found-here-and-not-in-konjugierens-review). Neither
sibling was changed, and their code was read only for the searches named.

- **Draw the quiz the app starts, not a long draw ([T5](#t5), Phase 16).** Thirty-question draws
  hid two faults that the app's own rounds showed: a regular slot's endings taken in a turn that
  always began at -ar, which gave -ir 17 to 20 percent of the regular questions, and a Ten More
  slot that gave up its role (a core verb, a compound) before it would repeat an earlier round's
  question, so about one round in a hundred broke the mix. Conjuguer's three endings can meet the
  first; both siblings' Ten More can meet the second. The test is a round drawn through
  `Quiz.start` over many seeds, held to every rule of the mix.
- **A quiz link over the results ([C1](#c1)) and a link during a sheet's quiz ([C2](#c2)).**
  Conjugar's `QuizLinkAction` decides from the quiz's state and whether results show, in a pure
  function tested in every combination, and `AppRouter` holds every link while a sheet's quiz is
  up and opens them in order when it closes. Konjugieren's roadmap records its own C2 as open.
- **The Magic Tap with a page pushed over the quiz ([A2](#a2)).** Both siblings' `QuizView`
  continue a held question on a Magic Tap without asking whether a correction's link has pushed
  a page over it (a search on 2026-11-29). Conjugar's requires an empty navigation path.
- **The accent keys in a sheet's quiz on an iPad ([C9](#c9)).** A sheet's quiz and a narrow iPad
  window are compact, so Conjugar's keys, placed by size class, vanished there. Neither sibling's
  quiz views read a size class (a search on 2026-11-29), so this probably does not carry, but a
  sheet's quiz on an iPad is the place to look.
- **A review asks the cell that was missed ([L3](#l3)).** Conjuguer records a missed cell. A search
  of Konjugieren on 2026-11-29 found `missedItems()` and no field for the cell, so whether its
  review of a missed key conjugation asks the form that was missed is worth checking there.
- **A level's rarest verbs ([L19](#l19)) and commands nobody gives ([L7](#l7)).** A draw over every
  verb took nearly half its verbs from beyond the 1,000 most frequent; Conjugar now takes a fifth.
  French has verbs whose impératif no one says (pouvoir, devoir); German's modals were
  Konjugieren's L1.
- **Spanish inside a localized line, spoken ([A1](#a1)).** `SpanishMarks` builds the line through
  the same `L` function with each foreign argument wrapped in private-use marks, tags the marked
  runs, and drops the marks, so a translation may reorder its arguments and the catalog does not
  change. For an announcement, `SpokenAnnouncement` copies the tag to UIKit's speech-language
  key, which UIKit reads in place of Foundation's. Whether labels honor the tag is unheard here,
  and Conjuguer split its card instead; whichever app listens first should tell the others.
- **The custom quiz's launch trap** came the other way, from Konjugieren, and is fixed here.
