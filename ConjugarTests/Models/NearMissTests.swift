//
//  NearMissTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What a near miss earns: a typing slip's one more try, counted on the blank's own letters; the
//  errors named rather than called slips (dijieron, hablastes, oies); a reflexive-only verb's
//  command, right only with its pronoun; dice for di named as hace for haz is; a dropped accent
//  that lands on a tense the session does not ask; and vayamos and a leading que.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct NearMissTests {
  private let elementary = Set(QuizLevel.elementary.pool.map(\.tense))
  private let advanced = Set(QuizLevel.advanced.pool.map(\.tense))

  @Test func theMinimumCountsTheBlanksOwnLetters() {
    let noDes = QuizQuestion("dar", .imperativoNegativo, .secondSingularTú)
    #expect(noDes.answer(filling: "ds") == "no ds")
    #expect(!noDes.isSlip(noDes.answer(filling: "ds")))
    let noHables = QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú)
    #expect(noHables.isSlip(noHables.answer(filling: "hablez")))
    // The auxiliary of a compound is the blank's, so han dicjo is still a slip.
    let hanDicho = QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural)
    #expect(hanDicho.isSlip(hanDicho.answer(filling: "han dicjo")))
    // A reflexive-only verb's supplied pronoun does not count either.
    let noTeDes = QuizQuestion("atrever", .imperativoNegativo, .secondSingularTú)
    #expect(noTeDes.isSlip(noTeDes.answer(filling: "atrevs")))
  }

  @Test func aGraveAccentIsAnAccent() {
    let se = QuizQuestion("saber", .presenteDeIndicativo, .firstSingular)
    #expect(se.isSlip("sè"))
    #expect(QuizQuestion("estar", .presenteDeIndicativo, .thirdSingular).isSlip("està"))
    // hablò is still hablo, the presente, and no slip of habló.
    #expect(!QuizQuestion("hablar", .pretérito, .thirdSingular).isSlip("hablò"))
  }

  @Test func aTrailingPeriodIsIgnored() {
    let soy = QuizQuestion("ser", .presenteDeIndicativo, .firstSingular)
    #expect(soy.grade(soy.answer(filling: "soy.")) == .totalMatch)
    let habla = QuizQuestion("hablar", .imperativoPositivo, .secondSingularTú)
    #expect(habla.grade(habla.answer(filling: "¡habla!.")) == .totalMatch)
  }

  @Test(arguments: ["no arrepientas", "te arrepientas", "no te arrepientas", "arrepientas"])
  func theFramesWordsTypedInOrderAreNotRepeated(typed: String) {
    let question = QuizQuestion("arrepentir", .imperativoNegativo, .secondSingularTú)
    #expect(question.answer(filling: typed) == "no te arrepientas")
    #expect(question.grade(question.answer(filling: typed)) == .totalMatch)
  }

  @Test func theFramesWordsOutOfOrderAreWrong() {
    let question = QuizQuestion("arrepentir", .imperativoNegativo, .secondSingularTú)
    #expect(question.grade(question.answer(filling: "te no arrepientas")) == .noMatch)
  }

  @Test func theIOfARegularEndingAfterAPreteritesJ() {
    let cases: [(QuizQuestion, String, String)] = [
      (QuizQuestion("decir", .pretérito, .thirdPlural), "dijieron", "decir"),
      (QuizQuestion("traer", .pretérito, .thirdPlural), "trajieron", "traer"),
      (QuizQuestion("traducir", .pretérito, .thirdPlural), "tradujieron", "traducir"),
      (QuizQuestion("decir", .imperfectoDeSubjuntivo1, .firstPlural), "dijiéramos", "decir"),
      (QuizQuestion("conducir", .imperfectoDeSubjuntivo2, .firstSingular), "condujiese", "conducir")
    ]
    for (question, answer, infinitive) in cases {
      #expect(question.diagnosis(of: answer) == .iAfterPreteriteJ(infinitive: infinitive), "\(answer)")
    }
    // tejer's own j takes the regular ending, so tejieron is right.
    #expect(QuizQuestion("tejer", .pretérito, .thirdPlural).grade("tejieron") == .totalMatch)
  }

  @Test func theSecondPersonsSOnThePreterite() {
    #expect(QuizQuestion("hablar", .pretérito, .secondSingularTú).diagnosis(of: "hablastes") == .preteriteFinalS(person: .secondSingularTú))
    #expect(QuizQuestion("tener", .pretérito, .secondSingularTú).diagnosis(of: "tuvistes") == .preteriteFinalS(person: .secondSingularTú))
    #expect(QuizQuestion("comer", .pretérito, .secondSingularVos).diagnosis(of: "comistes") == .preteriteFinalS(person: .secondSingularVos))
  }

  @Test func anIBetweenVowelsWhereTheVerbWritesY() {
    #expect(QuizQuestion("oír", .presenteDeIndicativo, .secondSingularTú).diagnosis(of: "oies") == .iBetweenVowels(infinitive: "oír"))
    #expect(QuizQuestion("huir", .presenteDeIndicativo, .firstSingular).diagnosis(of: "huio") == .iBetweenVowels(infinitive: "huir"))
    #expect(QuizQuestion("construir", .presenteDeIndicativo, .thirdPlural).diagnosis(of: "construien") == .iBetweenVowels(infinitive: "construir"))
    // leer's leió keeps the line that names the ending.
    #expect(QuizQuestion("leer", .pretérito, .thirdSingular).diagnosis(of: "leió") == .endingIBecomesY(infinitive: "leer"))
  }

  @Test func theNewLinesInEnglish() {
    #expect(AnswerDiagnosis.iAfterPreteriteJ(infinitive: "decir").line == "In decir, the ending loses its i after the pretérito’s j.")
    #expect(AnswerDiagnosis.preteriteFinalS(person: .secondSingularTú).line == "The pretérito for tú has no final s.")
    #expect(AnswerDiagnosis.iBetweenVowels(infinitive: "oír").line == "In oír, an i between vowels is written y.")
  }

  @Test(arguments: [("atrever", "atreve", "atrévete"), ("quejar", "queja", "quéjate"), ("arrepentir", "arrepiente", "arrepiéntete")])
  func anAffirmativeCommandNeedsItsPronoun(verb: String, bare: String, written: String) {
    let question = QuizQuestion(verb, .imperativoPositivo, .secondSingularTú)
    #expect(question.grade(bare) == .noMatch)
    #expect(question.grade(written) == .totalMatch)
    #expect(!question.isSlip(bare))
    #expect(question.diagnosis(of: bare) == nil)
  }

  @Test func aTypoOfEitherIsCorrectedToTheFormWithItsPronoun() {
    let question = QuizQuestion("atrever", .imperativoPositivo, .secondSingularTú)
    #expect(question.difference(from: "atrevte").expected.lowercased() == "atrévete")
    #expect(question.difference(from: "atreve").expected.lowercased() == "atrévete")
  }

  @Test func theBareFormStaysRightWhereTheFrameSuppliesThePronounAndInTheGerundio() {
    #expect(QuizQuestion("arrepentir", .gerundio, .none).grade("arrepintiendo") == .totalMatch)
    #expect(QuizQuestion("arrepentir", .gerundio, .none).grade("arrepintiéndose") == .totalMatch)
    #expect(QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular).acceptedAnswers.contains("arrepiento"))
    #expect(QuizQuestion("arrepentir", .imperativoNegativo, .secondSingularTú).acceptedAnswers.contains("no arrepientas"))
    #expect(!QuizQuestion("arrepentir", .imperativoPositivo, .secondSingularTú).acceptedAnswers.contains("arrepiente"))
  }

  @Test(arguments: [("decir", "dice"), ("tener", "tiene"), ("venir", "viene"), ("hacer", "hace"), ("poner", "pone")])
  func theTúCommandWrittenAsTheÉlPresente(verb: String, answer: String) {
    #expect(QuizQuestion(verb, .imperativoPositivo, .secondSingularTú).diagnosis(of: answer) == .regularForm(infinitive: verb, tense: .imperativoPositivo))
  }

  @Test func aDroppedAccentOnATenseTheSessionDoesNotAskIsAlmost() {
    let hablaré = QuizQuestion("hablar", .futuroDeIndicativo, .firstSingular)
    #expect(hablaré.diagnosis(of: "hablare", askedTenses: elementary) == nil)
    #expect(hablaré.isSlip("hablare", askedTenses: elementary))
    let hablará = QuizQuestion("hablar", .futuroDeIndicativo, .thirdSingular)
    #expect(hablará.diagnosis(of: "hablara", askedTenses: elementary) == nil)
    #expect(hablará.isSlip("hablara", askedTenses: elementary))
  }

  @Test func aDroppedAccentOnATenseTheSessionAsksKeepsItsLine() {
    let hablaré = QuizQuestion("hablar", .futuroDeIndicativo, .firstSingular)
    #expect(hablaré.diagnosis(of: "hablare", askedTenses: advanced) == .otherTense(.futuroDeSubjuntivo, persons: []))
    #expect(!hablaré.isSlip("hablare", askedTenses: advanced))
    let habló = QuizQuestion("hablar", .pretérito, .thirdSingular)
    #expect(habló.diagnosis(of: "hablo", askedTenses: elementary) == .otherTense(.presenteDeIndicativo, persons: [.firstSingular]))
    #expect(!habló.isSlip("hablo", askedTenses: elementary))
  }

  @Test func aDroppedAccentIsNotTheRegularForm() {
    let está = QuizQuestion("estar", .presenteDeIndicativo, .thirdSingular)
    #expect(está.diagnosis(of: "esta") == nil)
    #expect(está.isSlip("esta"))
  }

  @Test func theQuizPassesTheSessionsTenses() {
    let settings = Settings(getterSetter: GetterSetterFake())
    settings.quizLevel = .elementary
    let quiz = Quiz(settings: settings, gameCenter: GameCenterFake(), shouldShuffle: false, practice: PracticeStore(getterSetter: GetterSetterFake()))
    #expect(quiz.start(scope: .verbPage("hablar")))
    #expect(quiz.askedTenses.isSuperset(of: elementary))
    #expect(!quiz.askedTenses.contains(.futuroDeSubjuntivo))
    #expect(quiz.askedTenses.isSuperset(of: Set(quiz.questions.map(\.tense))))
    quiz.quit()
  }

  @Test func vayamosIsRightBesideVamos() {
    let vamos = QuizQuestion("ir", .imperativoPositivo, .firstPlural)
    #expect(vamos.grade("vamos") == .totalMatch)
    #expect(vamos.grade("vayamos") == .totalMatch)
    #expect(vamos.diagnosis(of: "vayamos") == nil)
    #expect(QuizQuestion("ir", .imperativoNegativo, .firstPlural).grade("no vayamos") == .totalMatch)
    #expect(QuizQuestion("ir", .presenteDeIndicativo, .firstPlural).grade("vayamos") == .noMatch)
  }

  @Test func aLeadingQueIsForgivenBeforeASubjunctive() {
    let hable = QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular)
    #expect(hable.grade(hable.answer(filling: "que hable")) == .totalMatch)
    #expect(hable.grade(hable.answer(filling: "que yo hable")) == .totalMatch)
    #expect(hable.grade("que hable") == .totalMatch)
    let hablara = QuizQuestion("hablar", .imperfectoDeSubjuntivo1, .thirdSingular)
    #expect(hablara.grade(hablara.answer(filling: "que él hablara")) == .totalMatch)
    let hayaHablado = QuizQuestion("hablar", .perfectoDeSubjuntivo, .firstPlural)
    #expect(hayaHablado.grade(hayaHablado.answer(filling: "que hayamos hablado")) == .totalMatch)
    let meArrepienta = QuizQuestion("arrepentir", .presenteDeSubjuntivo, .firstSingular)
    #expect(meArrepienta.answer(filling: "que me arrepienta") == "me arrepienta")
    #expect(meArrepienta.grade(meArrepienta.answer(filling: "que me arrepienta")) == .totalMatch)
  }

  @Test func aLeadingQueIsWrongOutsideTheSubjunctive() {
    let hablo = QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular)
    #expect(hablo.grade(hablo.answer(filling: "que hablo")) == .noMatch)
    let noHables = QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú)
    #expect(noHables.grade(noHables.answer(filling: "que no hables")) == .noMatch)
  }
}
