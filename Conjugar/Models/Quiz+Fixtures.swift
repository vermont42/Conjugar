//
//  Quiz+Fixtures.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

#if DEBUG
import Foundation
import os

nonisolated private let fixtureLogger = Logger(subsystem: "com.racecondition.Conjugar", category: "Quiz")

extension Quiz {
  /// A fixed question plan the tab's quiz asks instead of drawing one, named by the launch
  /// argument `-CONJUGAR_QUIZ_FIXTURE <name>`. DEBUG-gated, so it cannot be triggered in a
  /// release build no matter what arguments the process is launched with.
  enum Fixture: String {
    /// Deterministic screenshot mode, used by `scripts/take_screenshots.sh` for screens 5 (quiz
    /// mid-question) and 8 (results); see `docs/screenshot_playbook.md`.
    case screenshot
    /// Questions whose right answers can be typed more than one way, for trying the grading by
    /// hand. Each comment names an answer beside the shown one; the second-person questions
    /// assume the tú setting.
    case grading
    /// One question per kind of answer frame, whatever the settings: each person of a finite
    /// form, a compound tense, every command, the gerundio and participio, and a reflexive-only
    /// verb's frames.
    case frames
    /// Questions whose comments give a wrong answer that shows a kind of marking on the held
    /// correction: an accent, a red letter, a missing or extra letter, a swap, a frame's supplied
    /// word, and the nearest of two right answers. Most of these answers are slips or errors that
    /// a diagnosis names, so each is typed twice to reach its correction.
    case corrections
    /// Questions whose comments give a near miss: a slip, which earns one more attempt, or an
    /// answer as near that is another cell of the verb, which a diagnosis names.
    case slips
    /// One question per kind of diagnosis, each comment giving the wrong answer and the line it
    /// earns. Each is typed twice to reach its correction, where the line shows again.
    case diagnoses
    /// Five verbs for Verb Essentials, used only when it is started from the Quiz tab, each with a
    /// wrong answer worth typing in its comment.
    case essentials
    /// Ten forms for Name the Form, used only when it is started from the Quiz tab, at Advanced's
    /// tenses whatever the level, most of them more than one cell or verb. Each comment gives the
    /// right answers and a wrong one worth trying.
    case recognition
    /// Sentences for Complete the Sentence, used only when it is started from the Quiz tab, one per
    /// kind of sentence frame whatever the level, each with its answer and a wrong one worth
    /// trying in its comment.
    case sentences
    /// Choices between two sentences, used only for the Quiz tab's default quiz, one per kind of
    /// reason whatever the level, the right sentence first and second by turns. Of the two items on
    /// today's events, the learner's region's is asked.
    case choices
    /// Seven items the Speed Round treats as mastered whatever the record, so that the Quiz tab's
    /// row opens and a round can be tried without days of practice. The round's questions are
    /// drawn as usual.
    case speedRound

    /// Whether the fixture replaces the questions of a quiz over this scope, which only a scope
    /// the Quiz tab starts over every verb allows. The essentials, recognition, and sentences
    /// fixtures stand in for their own exercises, the choices fixture for the default quiz, and the
    /// others for the default quiz, a record session, and the daily session. The Speed Round's
    /// stands in for none, since it changes only what counts as mastered.
    func standsIn(for scope: QuizScope) -> Bool {
      guard scope.verbs == nil else {
        return false
      }
      switch self {
      case .essentials:
        return scope.kind == .verbEssentials
      case .recognition:
        return scope.kind == .recognition
      case .sentences:
        return scope.kind == .sentences
      case .choices:
        return scope.mixesChoiceQuestions
      case .speedRound:
        return false
      case .screenshot, .grading, .frames, .corrections, .slips, .diagnoses:
        switch scope.kind {
        case .allVerbs, .recordSession, .daily:
          return true
        case .myVerbs, .verbPage, .collection, .custom, .practiceSet, .verbEssentials, .modelPractice, .recognition, .sentences, .speedRound, .challenge:
          return false
        }
      }
    }
  }

  /// The fixture the launch argument names, or nil. A unit test's quiz never takes one, since a
  /// name left in the simulator's defaults would replace the questions a test draws.
  static var fixtureRun: Fixture? {
    guard NSClassFromString("XCTest") == nil else {
      return nil
    }
    return UserDefaults.standard.string(forKey: "CONJUGAR_QUIZ_FIXTURE").flatMap(Fixture.init(rawValue:))
  }

  /// The questions a fixture asks in place of a draw. The screenshot fixture also exports its
  /// answer key.
  func fixtureQuestions(_ fixture: Fixture) -> [Question] {
    switch fixture {
    case .screenshot:
      Self.exportFixtureAnswers(for: Self.screenshotFixture)
      return Self.screenshotFixture
    case .grading:
      return Self.gradingFixture
    case .frames:
      return Self.framesFixture
    case .corrections:
      return Self.correctionsFixture
    case .slips:
      return Self.slipsFixture
    case .diagnoses:
      return Self.diagnosesFixture
    case .essentials:
      return Self.essentialsFixture
    case .recognition:
      return recognitionFixture()
    case .sentences:
      return sentencesFixture()
    case .choices:
      return choicesFixture()
    case .speedRound:
      // Not reached: the Speed Round's fixture stands in for no scope (`standsIn(for:)`).
      return []
    }
  }

  /// The speed round fixture's mastered items: three irregular verbs' key conjugations and four
  /// patterns, all asked at Beginner.
  static let speedRoundFixtureItems: [PracticeItem] = [
    .keyConjugation(infinitive: "tener", key: .yoPresente),        // tengo, tienes, tiene, tienen
    .keyConjugation(infinitive: "ser", key: .yoPresente),          // soy, eres, es, somos, son
    .keyConjugation(infinitive: "decir", key: .yoPresente),        // digo, dices, dice, dicen
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstSingular), ending: .ar),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .thirdPlural), ending: .er),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstPlural), ending: .ir),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .secondSingularTú), ending: .ar)
  ].compactMap { $0 }

  static let gradingFixture: [Question] = [
    QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular),      // yo hablo
    QuizQuestion("reír", .pretérito, .thirdSingular),                   // rió
    QuizQuestion("freír", .perfectoDeIndicativo, .firstSingular),       // he frito, yo he frito
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // no hables
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),  // arrepiento
    QuizQuestion("satisfacer", .imperativoPositivo, .secondSingularTú), // satisface
    QuizQuestion("predecir", .futuroDeIndicativo, .firstSingular),      // predeciré
    QuizQuestion("huir", .pretérito, .firstSingular),                   // huí
    QuizQuestion("adecuar", .presenteDeIndicativo, .firstSingular),     // adecúo
    QuizQuestion("tener", .presenteDeIndicativo, .thirdPlural),         // ellos tienen, ustedes tienen
    QuizQuestion("ir", .imperativoPositivo, .firstPlural),              // vamos, vayamos
    QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular),      // hable, que hable, que yo hable
    QuizQuestion("arrepentir", .imperativoNegativo, .secondSingularTú)  // arrepientas, no arrepientas, te arrepientas
  ]

  static let framesFixture: [Question] = [
    QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular),           // yo [hablo]
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularTú),        // tú [hablas]
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularVos),       // vos [hablás]
    QuizQuestion("tener", .pretérito, .thirdSingular),                       // él [tuvo]
    QuizQuestion("ir", .futuroDeIndicativo, .firstPlural),                   // nosotros [iremos]
    QuizQuestion("comer", .imperfectoDeIndicativo, .secondPlural),           // vosotros [comíais]
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural),              // ellas [han dicho]
    QuizQuestion("hablar", .imperativoPositivo, .secondSingularTú),          // (tú) ¡[habla]!
    QuizQuestion("tener", .imperativoPositivo, .secondSingularVos),          // (vos) ¡[tené]!
    QuizQuestion("hacer", .imperativoPositivo, .thirdSingular),              // (usted) ¡[haga]!
    QuizQuestion("venir", .imperativoPositivo, .firstPlural),                // (nosotros) ¡[vengamos]!
    QuizQuestion("salir", .imperativoPositivo, .secondPlural),               // (vosotros) ¡[salid]!
    QuizQuestion("poner", .imperativoPositivo, .thirdPlural),                // (ustedes) ¡[pongan]!
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),          // (tú) ¡no [hables]!
    QuizQuestion("ser", .imperativoNegativo, .thirdPlural),                  // (ustedes) ¡no [sean]!
    QuizQuestion("estar", .gerundio, .none),                                 // [estando]
    QuizQuestion("escribir", .participio, .none),                            // [escrito]
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),       // yo me [arrepiento]
    QuizQuestion("arrepentir", .perfectoDeIndicativo, .firstPlural),         // nosotros nos [hemos arrepentido]
    QuizQuestion("arrepentir", .imperativoPositivo, .secondSingularTú),      // (tú) ¡[arrepiéntete]!
    QuizQuestion("arrepentir", .imperativoNegativo, .thirdSingular)          // (usted) ¡no se [arrepienta]!
  ]

  static let slipsFixture: [Question] = [
    QuizQuestion("cantar", .condicional, .firstSingular),               // cantaria: accents only, another try
    QuizQuestion("tener", .presenteDeIndicativo, .firstSingular),       // tengp: one letter, another try
    QuizQuestion("ir", .futuroDeIndicativo, .firstSingular),            // ire: accents only, short as it is
    QuizQuestion("enseñar", .condicional, .thirdSingular),              // ensenaria: ñ and an accent
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // hablez: one letter, beside the frame's "no"
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural),         // han dicjo: one letter in a compound
    QuizQuestion("saber", .presenteDeIndicativo, .firstSingular),       // sè: a grave accent, another try
    QuizQuestion("estar", .presenteDeIndicativo, .thirdSingular),       // esta: a dropped accent, not the regular form
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: the presente, so a diagnosis
    QuizQuestion("comer", .pretérito, .firstSingular),                  // comio: comió, the wrong person, so a correction
    QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular),      // hablé: the pretérito, so a diagnosis
    QuizQuestion("ser", .presenteDeIndicativo, .firstSingular),         // sot: too short for a one-letter slip; soy. is right
    QuizQuestion("dar", .imperativoNegativo, .secondSingularTú),        // ds: two letters typed, too short beside the frame's "no"
    QuizQuestion("atrever", .imperativoPositivo, .secondSingularTú),    // atreve: no answer without its pronoun, corrected to atrévete
    QuizQuestion("hablar", .futuroDeIndicativo, .firstSingular)         // hablare: below Advanced a dropped accent, another try; at it the futuro de subjuntivo
  ]

  static let diagnosesFixture: [Question] = [
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // habla: negative commands use the subjunctive
    QuizQuestion("buscar", .pretérito, .firstSingular),                 // buscé: c becomes qu before e
    QuizQuestion("escoger", .presenteDeIndicativo, .firstSingular),     // escogo: g becomes j before a or o
    QuizQuestion("leer", .pretérito, .thirdSingular),                   // leió: the ending's i becomes y
    QuizQuestion("bullir", .pretérito, .thirdSingular),                 // bullió: the ending loses its i after ll
    QuizQuestion("enviar", .presenteDeIndicativo, .firstSingular),      // envio: the stem's i takes an accent
    QuizQuestion("pensar", .presenteDeIndicativo, .firstSingular),      // penso: e becomes ie
    QuizQuestion("pensar", .presenteDeIndicativo, .firstPlural),        // piensamos: the stem does not change
    QuizQuestion("tener", .pretérito, .firstSingular),                  // tení: the regular form
    QuizQuestion("hacer", .perfectoDeIndicativo, .firstSingular),       // he hacido: irregular in the participio
    QuizQuestion("hablar", .imperfectoDeSubjuntivo2, .firstSingular),   // hablara: the -ra form
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularTú),   // hablás: the form for vos
    QuizQuestion("hablar", .perfectoDeIndicativo, .firstSingular),      // ha hablado: the form for él
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: the presente de indicativo (yo)
    QuizQuestion("comer", .presenteDeIndicativo, .firstSingular),       // comer: the infinitivo
    QuizQuestion("decir", .pretérito, .thirdPlural),                    // dijieron: the ending loses its i after the j
    QuizQuestion("hablar", .pretérito, .secondSingularTú),              // hablastes: the tú pretérito has no final s
    QuizQuestion("oír", .presenteDeIndicativo, .secondSingularTú),      // oies: an i between vowels is written y
    QuizQuestion("decir", .imperativoPositivo, .secondSingularTú)       // dice: the regular form, as hace for haz
  ]

  static let essentialsFixture: [Question] = VerbEssentials.steps(for: [
    "salir",      // a -go presente and an irregular futuro: salo, saliré
    "poder",      // a strong pretérito: podí
    "escribir",   // an irregular participio only: escribido
    "detener",    // a prefixed compound: detení
    "arrepentir"  // a reflexive-only verb, yo me [ ]: arrepento
  ])

  /// The recognition fixture's cells, each written as its prompt.
  static let recognitionFixtureCells: [(verb: String, tense: DisplayTense, personNumber: DisplayPersonNumber)] = [
    ("ser", .imperfectoDeSubjuntivo1, .firstSingular),    // fuera: ser and ir, yo and él; try ser · Pretérito (yo)
    ("hablar", .presenteDeIndicativo, .firstPlural),      // hablamos: presente and pretérito; try hablar · Presente (yo)
    ("hablar", .presenteDeSubjuntivo, .thirdSingular),    // hable: presente de subjuntivo (yo, él), imperativo (usted)
    ("hablar", .pretérito, .thirdSingular),               // habló, not hablo; try hablar · Presente (yo)
    ("ir", .pretérito, .firstSingular),                   // fui: ser and ir; try ir · Imperfecto (yo)
    ("saber", .presenteDeIndicativo, .firstSingular),     // sé: saber (yo), ser's command (tú); try ver
    ("hacer", .perfectoDeIndicativo, .thirdSingular),     // ha hecho; try hacer · Pluscuamperfecto (él)
    ("hacer", .imperativoNegativo, .secondSingularTú),    // no hagas; try hacer · Presente de Subjuntivo (tú)
    ("arrepentir", .presenteDeIndicativo, .firstSingular), // me arrepiento: arrepentir or arrepentirse
    ("decir", .gerundio, .none)                           // diciendo; try decir · Presente (yo)
  ]

  /// Name the Form's fixture, over Advanced's tenses in the learner's tú or vos and region.
  func recognitionFixture() -> [Question] {
    let choices = recognitionChoices(pool: QuizLevel.advanced.pool)
    return Self.recognitionFixtureCells.compactMap { cell in
      QuizQuestion.recognition(cell.verb, cell.tense, cell.personNumber, choices: choices)
    }
  }

  /// The sentences fixture's sentences, by id.
  static let sentencesFixtureIDs = [
    "tener.presenteDeIndicativo.1",      // (tú) ¿Cuántos años [tienes]?, or tenés in vos; try tenes
    "ir.imperativoNegativo.1",           // (tú) ¡No [vayas] solo de noche!; try vas
    "hacer.perfectoDeIndicativo.1",      // Yo todavía no [he hecho] la tarea.; try he hacido
    "tener.imperfectoDeSubjuntivo1.1",   // Si yo [tuviera] más tiempo…; tuviese is right too
    "seguir.imperativoPositivo.1",       // (usted) [Siga] por esta calle…; try sigue
    "seguir.gerundio.1",                 // Estoy [siguiendo] una dieta…; try seguiendo
    "poder.presenteDeIndicativo.2",      // (tú) ¿[Puedes] cerrar la ventana…?, the ¿ against the field; try podes
    "ser.pretérito.1",                   // El concierto [fue] un éxito.; try era
    "decir.presenteDeSubjuntivo.1",      // Quiero que me [digas] la verdad.; try dices
    "pasar.imperativoPositivo.1"         // (usted) [Pase], por favor…, the comma against the field; try pasa
  ]

  /// Complete the Sentence's fixture, in the learner's tú or vos.
  func sentencesFixture() -> [Question] {
    Self.sentencesFixtureIDs.compactMap { id in
      GapSentences.all.first { $0.id == id }.flatMap { QuizQuestion.sentence($0, secondSingular: secondSingular) }
    }
  }

  /// The choices fixture's items, by id.
  static let choicesFixtureIDs = [
    "jugar.imperfectoDeIndicativo.1",          // a habit: jugaba over jugó
    "sonar.pretérito.1",                       // the interrupting event: sonó over sonaba
    "comer.perfectoDeIndicativo.1",            // in Spain only: hoy he comido
    "comer.pretérito.1",                       // in Latin America only: hoy comí
    "estar.futuroDeIndicativo.1",              // a guess: estará over está
    "tener.presenteDeSubjuntivo.1",            // doubt: no creo que tenga
    "venir.presenteDeSubjuntivo.1",            // (tú or vos) quiero que vengas, in the learner's setting
    "hablar.imperativoNegativo.1",             // a negative command, naming both tenses: no hables
    "llover.presenteDeIndicativo.1",           // a likely si, naming both tenses: si llueve
    "tener.imperfectoDeSubjuntivo1.1",         // an unlikely si: si tuviera, never tendría
    "saber.pluscuamperfectoDeSubjuntivo1.1"    // a compound in each sentence: hubiera sabido
  ]

  /// The choices fixture, in the learner's tú or vos and region.
  func choicesFixture() -> [Question] {
    let region: ChoiceRegion = lastRegion == .spain ? .spain : .latinAmerica
    let items = Self.choicesFixtureIDs.compactMap { id in
      ChoiceQuestions.all.first { $0.id == id && ($0.choiceRegion == nil || $0.choiceRegion == region) }
    }
    return items.enumerated().compactMap { index, item in
      ChoicePrompt(question: item, rightIndex: index % 2, secondSingular: secondSingular).quizQuestion
    }
  }

  static let correctionsFixture: [Question] = [
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: an accent, and the presente
    QuizQuestion("tener", .presenteDeIndicativo, .firstSingular),       // teno: a missing red letter
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),  // arepiento: a missing letter
    QuizQuestion("comer", .imperfectoDeIndicativo, .firstPlural),       // comíamoss: an extra letter
    QuizQuestion("vivir", .presenteDeIndicativo, .thirdPlural),         // vivne: a swap
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // hablas: the "no" is not marked
    QuizQuestion("freír", .participio, .none),                          // freido: freído, not frito
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural)          // han decido: a compound
  ]

  /// Where `exportFixtureAnswers(for:)` writes the answer key the driver types back in.
  static var fixtureAnswersURL: URL? {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
      .appendingPathComponent("screenshot_fixture_answers.json")
  }

  /// A fixed, curated question plan for App Store screenshots.
  ///
  /// Deliberately *not* derived from `start(scope:)`'s level-driven draw: that draws at
  /// random, so the verbs — and therefore the per-question
  /// review rows on the results screen — would differ every run and between the
  /// `en` and `es` passes of the same sweep. A hand-picked list keeps the listing
  /// screenshots identical across all four device × language cells, and lets the
  /// rows show off a spread of tenses with verbs a browsing shopper recognizes.
  /// It holds one round, so that the results show what a learner's first ten do.
  ///
  /// Two constraints on anything added here:
  /// - **No second-person slots.** `tú` vs. `vos` is a user setting
  ///   (`Settings.secondSingularQuiz`), and `vosotros` is suppressed in the Latin
  ///   America region — a second-person question would render differently depending
  ///   on settings the driver does not control.
  /// - **Every slot must conjugate.** `exportFixtureAnswers(for:)` fails loudly rather
  ///   than exporting a blank answer, because a blank would be typed as an empty
  ///   string and scored as a miss, quietly ruining the results screenshot.
  static let screenshotFixture: [Question] = [
    QuizQuestion("ser", .presenteDeIndicativo, .firstSingular),
    QuizQuestion("tener", .pretérito, .firstSingular),
    QuizQuestion("comer", .imperfectoDeIndicativo, .thirdPlural),
    QuizQuestion("hacer", .futuroDeIndicativo, .firstSingular),
    QuizQuestion("vivir", .condicional, .thirdSingular),
    QuizQuestion("ir", .presenteDeSubjuntivo, .firstPlural),
    QuizQuestion("poder", .pretérito, .thirdPlural),
    QuizQuestion("decir", .participio, .none),
    QuizQuestion("estar", .gerundio, .none),
    QuizQuestion("querer", .perfectoDeIndicativo, .firstSingular)
  ]

  /// Write `[{ "verb", "tense", "personNumber", "answer" }]` to
  /// `Documents/screenshot_fixture_answers.json`, which the driver reads via
  /// `simctl get_app_container … data` and types back one question at a time.
  ///
  /// Answers are lowercased to strip the engine's UPPERCASE irregularity encoding
  /// (`TenseBridge` returns `soY`, `habRá` — uppercase flags the irregular part).
  /// `QuizQuestion.grade(_:)` lowercases both sides before comparing, so this is
  /// not required for the answer to score as a `totalMatch`; it is here so the
  /// exported JSON is legible when a human debugs a bad cell, and so the typed text
  /// matches what a real learner would enter.
  static func exportFixtureAnswers(for questions: [Question]) {
    guard let url = Quiz.fixtureAnswersURL else {
      fixtureLogger.error("Screenshot fixture: no Documents directory")
      return
    }
    var payload: [[String: String]] = []
    for question in questions {
      let (verb, tense, personNumber) = (question.verb, question.tense, question.personNumber)
      switch TenseBridge.conjugate(infinitive: verb, tense: tense, personNumber: personNumber, pronoun: .written) {
      case let .success(answer):
        payload.append([
          "verb": verb,
          "tense": tense.rawValue,
          "personNumber": personNumber.rawValue,
          "answer": answer.lowercased()
        ])
      case let .failure(error):
        // Loud on purpose: a silently-skipped slot would desynchronize the driver's
        // paste loop from the on-screen questions and every later answer would miss.
        fixtureLogger.error("Screenshot fixture: \(verb) / \(tense.displayName) failed to conjugate: \(String(describing: error))")
      }
    }
    do {
      try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]).write(to: url)
      fixtureLogger.info("Screenshot fixture: exported \(payload.count) answers to \(url.path)")
    } catch {
      fixtureLogger.error("Screenshot fixture: could not write \(url.path): \(String(describing: error))")
    }
  }
}
#endif
