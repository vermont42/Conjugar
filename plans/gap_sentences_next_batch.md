# Plan: The Next Batch of Sentences and Choices

**For:** the session that writes Complete the Sentence's next batch of sentences, or the choice
items beside them. **Written:** 2026-11-28, by Phase 7 of
[`pedagogy_fixes.md`](pedagogy_fixes.md), which left these for whoever reads the sentences next.
Nothing here is built yet.

## Two drafts waiting for Josh

Phase 7 rewrote two sentences and left each a draft (`"reviewed": false`), so a release build does
not ask them until Josh approves them:

| id | Was | Is |
|---|---|---|
| `querer.imperfectoDeSubjuntivo1.1` | Buenas noches, {quisiera} una mesa para dos, por favor. | Si {quisiera} salir esta noche, te llamaría, pero estoy muy cansado. |
| `pretender.pluscuamperfectoDeIndicativo.1` | Yo {había pretendido} llegar temprano, pero había mucho tráfico. | Le expliqué que yo nunca {había pretendido} ofenderla. |

The first was the only -ra sentence with no trigger before its blank, and a sentence takes either
imperfect subjunctive, but the courtesy quisiera of a main clause does not alternate with quisiese.
`GapSentenceTests.everyImperfectSubjunctiveSentenceIsASubordinateClause` now requires que, si, or
ojalá before every imperfect subjunctive's blank. In the second, a speaker would say pretendía; the
new one puts the pluperfect where it belongs, in reported speech about an earlier intention.

Approve with `python3 scripts/gap_sentences.py approve querer.imperfectoDeSubjuntivo1.1
pretender.pluscuamperfectoDeIndicativo.1`, or rewrite them. `docs/release.md` § Before Submitting
step 13 checks that no draft is left.

## What the batch should do

1. **Flag the sentences whose context forces their tense** ([D17](pedagogy_fixes.md#d17), Josh's
   answer (b) of 2026-11-27). A subjunctive trigger (quiero que, es importante que), a si clause,
   ojalá, or cuando with a future meaning decides the tense, and the card now names it anyway, so
   "Quiero que me [ ]" with "decir · presente de subjuntivo" can be answered without reading
   quiero que. For each flagged sentence the card hides the tense, and the English line moves to
   after the answer, since English aspect would give the tense away once the label is gone.
2. **Read every flagged sentence for a second answer.** With the tense hidden, some blanks admit
   another tense (anunciaría or anunciará). Either reword the sentence so that only one tense fits,
   or give it its alternates. The flag and the alternates need a field in `GapSentences.json` and
   the machine check's support.
3. **Lean on the thin pools.** At Beginner, 76 of the 100 verbs have one sentence, and at
   Elementary 199 of 299 (measured 2026-11-27). A level and region have about fifteen choice
   items. Most new sentences should go to Beginner's and Elementary's verbs.
4. **Count the second-person choice items right.** Four of the 45 are second person, not three as
   the pedagogy plan's Phase 18 note says.

Run `scripts/gap_sentences.py`'s review, `GapSentenceTests`, and `ChoiceQuestionTests` after any
edit.
