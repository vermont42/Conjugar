//
//  GapSentenceTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  Complete the Sentence: the machine check that confirms every authored sentence against the
//  engine, in tú and vos and in both regions; frames, tokens, and grading in a sentence; the draw;
//  and a round in the quiz.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct GapSentenceTests {
  private func makeQuiz(
    level: QuizLevel = .beginner,
    secondSingular: SecondSingularQuiz = .tu,
    region: Region = .spain,
    practice: PracticeStore = .test(),
    seed: UInt64 = 5
  ) -> Quiz {
    .test(level: level, region: region, secondSingular: secondSingular, practice: practice, seed: seed)
  }

  private func sentence(_ id: String) throws -> GapSentence {
    try #require(GapSentences.all.first { $0.id == id })
  }

  private func made(verb: String, tense: String, person: String?, es: String, reviewed: Bool = false) -> GapSentence {
    var object: [String: Any] = ["id": "\(verb).\(tense).1", "verb": verb, "tense": tense, "es": es, "en": "An English line.", "reviewed": reviewed]
    if let person {
      object["person"] = person
    }
    let data = (try? JSONSerialization.data(withJSONObject: [object])) ?? Data()
    return GapSentences.decode(data).first ?? GapSentence.unreadable
  }

  /// What is wrong with a sentence, or nothing. The machine check.
  private func problems(_ sentence: GapSentence) -> [String] {
    var problems: [String] = []
    guard VerbMap.shared.entry(for: sentence.verb) != nil else {
      return ["\(sentence.id): \(sentence.verb) is not in the verb map"]
    }
    guard let tense = sentence.displayTense else {
      return ["\(sentence.id): \(sentence.tense) names no tense"]
    }
    guard let written = sentence.writtenPersonNumber else {
      return ["\(sentence.id): \(sentence.person ?? "") names no person"]
    }
    if !sentence.id.hasPrefix("\(sentence.verb).\(sentence.tense).") {
      problems.append("\(sentence.id): the id does not begin with its verb and tense")
    }
    if (tense == .gerundio || tense == .participio) != (written == .none) {
      problems.append("\(sentence.id): only a gerundio or participio has no person")
    }
    if written == .secondSingularVos || written == .secondPlural {
      problems.append("\(sentence.id): a sentence is written in tú, never vos or vosotros")
    }
    if sentence.en.isEmpty {
      problems.append("\(sentence.id): no English")
    }
    if tense == .imperfectoDeSubjuntivo2 || tense == .pluscuamperfectoDeSubjuntivo2 {
      problems.append("\(sentence.id): a sentence is written with the -ra form")
    }
    if !GapSentences.askable(at: .advanced, from: [sentence], includesDrafts: true).contains(sentence) {
      problems.append("\(sentence.id): no level asks it")
    }
    problems += AuthoredSentenceCheck.problems(of: sentence, id: sentence.id, written: written)
    return problems
  }

  // The machine check

  @Test func everySentencePassesTheMachineCheck() {
    #expect(GapSentences.all.count >= 100)
    let problems = GapSentences.all.flatMap(problems)
    #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
  }

  @Test func theIdsAreUniqueAndTheFixtureNamesRealOnes() {
    let ids = GapSentences.all.map(\.id)
    #expect(Set(ids).count == ids.count)
    #expect(Set(Quiz.sentencesFixtureIDs).isSubset(of: ids))
    #expect(makeQuiz().sentencesFixture().count == Quiz.sentencesFixtureIDs.count)
  }

  @Test func theMachineCheckCatchesABrokenSentence() {
    // A misspelled blank, a missing "no", tú named in a second-person sentence, vosotros, a
    // tú form in the words around the blank, and the -se form.
    #expect(!problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "ss", es: "¿Cuántos años {tenes}?")).isEmpty)
    #expect(!problems(made(verb: "ir", tense: "imperativoNegativo", person: "ss", es: "¡{Vayas} solo!")).isEmpty)
    #expect(!problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "ss", es: "¿Y tú {tienes} hambre?")).isEmpty)
    #expect(!problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "sp", es: "¿{Tenéis} hambre?")).isEmpty)
    #expect(!problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "fs", es: "Yo {tengo} lo que quieres.")).isEmpty)
    #expect(!problems(made(verb: "tener", tense: "imperfectoDeSubjuntivo2", person: "fs", es: "Si yo {tuviese} tiempo, iría.")).isEmpty)
    #expect(!problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "fs", es: "Yo {tengo} dos {hermanos}.")).isEmpty)
    #expect(problems(made(verb: "tener", tense: "presenteDeIndicativo", person: "fs", es: "Yo {tengo} dos hermanos.")).isEmpty)
  }

  /// Four or more sentences for each of the 25 most frequent verbs, three for each of the next 75
  /// (one first asked at Beginner, one at Elementary, one later), and two for each of the next 200
  /// (one at Elementary, one later). coger has none: its everyday sense in Spain is vulgar in much
  /// of Latin America, and a sentence must read well in both.
  @Test func everyTopThreeHundredVerbHasItsSentences() {
    let entries = VerbMap.shared.entries.values.filter { $0.frequencyRank <= 300 }
    #expect(entries.count == 300)
    for entry in entries {
      let sentences = GapSentences.all.filter { $0.verb == entry.infinitive }
      let firstLevels = sentences.compactMap { sentence in QuizLevel.allCases.first { sentence.isAskable(at: $0) } }
      let later = firstLevels.filter { $0 == .intermediate || $0 == .advanced }.count
      switch entry.frequencyRank {
      case ...25:
        #expect(sentences.count >= 4, "\(entry.infinitive) has \(sentences.count)")
      case ...100:
        #expect(firstLevels.count(where: { $0 == .beginner }) >= 1 && firstLevels.count(where: { $0 == .elementary }) >= 1 && later >= 1, "\(entry.infinitive): \(firstLevels)")
      case _ where entry.infinitive == "coger":
        #expect(sentences.isEmpty)
      default:
        #expect(firstLevels.count(where: { $0 == .elementary }) >= 1 && later >= 1, "\(entry.infinitive): \(firstLevels)")
      }
    }
  }

  /// Every level has sentences to ask, and a level asks a sentence only of a tense, a person, and
  /// a verb of its own: Beginner leaves out sentences that are authored in the pretérito, or whose
  /// verb is beyond its hundred, though they exist.
  @Test func everyLevelAsksSentencesAndBeginnerOnlyItsOwn() throws {
    for level in QuizLevel.allCases {
      let askable = GapSentences.askable(at: level, includesDrafts: true)
      #expect(askable.count >= 25, "\(level) asks \(askable.count)")
    }
    let beginner = GapSentences.askable(at: .beginner, includesDrafts: true)
    #expect(Set(beginner.map(\.verb)).count == 100)
    #expect(GapSentences.all.contains { $0.displayTense == .pretérito })
    #expect(!beginner.contains { $0.displayTense == .pretérito })
    let beyond = try #require(GapSentences.all.first { sentence in
      let rank = VerbMap.shared.entry(for: sentence.verb)?.frequencyRank ?? 0
      return rank > 100 && sentence.displayTense == .presenteDeIndicativo && sentence.writtenPersonNumber == .firstSingular
    })
    #expect(!beyond.isAskable(at: .beginner))
    #expect(beyond.isAskable(at: .advanced))
  }

  // Frames, tokens, and grading

  @Test func aNegativeCommandsNoIsSuppliedAndTheAddresseeNamed() throws {
    let vayas = try sentence("ir.imperativoNegativo.1")
    #expect(vayas.frame(personNumber: .secondSingularTú)?.segments == [.addressee("tú"), .context("¡"), .word("No"), .blank, .context(" solo de noche!")])
    #expect(vayas.frame(personNumber: .secondSingularVos)?.segments.first == .addressee("vos"))
    #expect(vayas.frame(personNumber: .secondSingularTú)?.sentenceTokens == [
      .addressee("tú"), .answerWord("¡No"), .blank(leading: "", trailing: ""), .word("solo"), .word("de"), .word("noche!")
    ])
    let question = try #require(QuizQuestion.sentence(vayas, secondSingular: .secondSingularTú))
    #expect(question.answer(filling: "vayas") == "no vayas")
    #expect(question.answer(filling: "no vayas") == "no vayas")
    #expect(question.grade(question.answer(filling: "vayas")) == .totalMatch)
  }

  @Test func marksWrittenAgainstTheBlankTravelWithIt() throws {
    let tienes = try sentence("tener.presenteDeIndicativo.1")
    #expect(tienes.frame(personNumber: .secondSingularTú)?.sentenceTokens == [
      .addressee("tú"), .word("¿Cuántos"), .word("años"), .blank(leading: "", trailing: "?")
    ])
    let puedes = try sentence("poder.presenteDeIndicativo.2")
    #expect(puedes.frame(personNumber: .secondSingularTú)?.sentenceTokens.dropFirst().first == .blank(leading: "¿", trailing: ""))
    let pase = try sentence("pasar.imperativoPositivo.1")
    #expect(pase.frame(personNumber: .thirdSingular)?.sentenceTokens.prefix(2) == [.addressee("usted"), .blank(leading: "", trailing: ",")])
  }

  @Test func onlyACommandOrTheSecondPersonSingularNamesItsPerson() throws {
    let somos = try sentence("ser.presenteDeIndicativo.1")
    #expect(somos.frame(personNumber: .firstPlural)?.segments == [.context("Mi hermana y yo "), .blank, .context(" de Chile.")])
    let siguiendo = try sentence("seguir.gerundio.1")
    #expect(siguiendo.frame(personNumber: .none)?.segments.first == .context("Estoy "))
  }

  @Test func aSecondPersonSentenceAsksTuOrVos() throws {
    let tienes = try sentence("tener.presenteDeIndicativo.1")
    let tu = try #require(QuizQuestion.sentence(tienes, secondSingular: .secondSingularTú))
    let vos = try #require(QuizQuestion.sentence(tienes, secondSingular: .secondSingularVos))
    #expect(tu.personNumber == .secondSingularTú)
    #expect(vos.personNumber == .secondSingularVos)
    #expect(vos.grade("tenés") == .totalMatch)
    #expect(vos.grade("tienes") == .noMatch)
    let somos = try sentence("ser.presenteDeIndicativo.1")
    #expect(QuizQuestion.sentence(somos, secondSingular: .secondSingularVos)?.personNumber == .firstPlural)
  }

  @Test func eitherImperfectSubjunctiveIsRightInASentenceAlone() throws {
    let tuviera = try #require(QuizQuestion.sentence(try sentence("tener.imperfectoDeSubjuntivo1.1"), secondSingular: .secondSingularTú))
    #expect(tuviera.grade("tuviera") == .totalMatch)
    #expect(tuviera.grade("tuviese") == .totalMatch)
    #expect(tuviera.shownSpellings.first?.lowercased() == "tuviera")
    let hubiera = try #require(QuizQuestion.sentence(try sentence("hablar.pluscuamperfectoDeSubjuntivo1.1"), secondSingular: .secondSingularTú))
    #expect(hubiera.grade("hubiese hablado") == .totalMatch)
    #expect(QuizQuestion("tener", .imperfectoDeSubjuntivo1, .firstSingular).grade("tuviese") == .noMatch)
    #expect(DisplayTense.imperfectoDeSubjuntivo1.sentenceDisplayName == "imperfecto de subjuntivo")
    #expect(DisplayTense.presenteDeSubjuntivo.sentenceDisplayName == "presente de subjuntivo")
  }

  /// A sentence takes either imperfect subjunctive, which holds only after a trigger. The courtesy
  /// quisiera of a main clause ("Buenas noches, quisiera una mesa") takes no -se, so every such
  /// sentence has que, si, or ojalá before its blank, and querer's is a si clause.
  @Test func everyImperfectSubjunctiveSentenceIsASubordinateClause() throws {
    let tenses: Set<DisplayTense> = [.imperfectoDeSubjuntivo1, .imperfectoDeSubjuntivo2, .pluscuamperfectoDeSubjuntivo1, .pluscuamperfectoDeSubjuntivo2]
    let triggers = try Regex("(?i)\\b(que|si|ojalá)\\b")
    let sentences = GapSentences.all.filter { $0.displayTense.map(tenses.contains) == true }
    #expect(sentences.count >= 50)
    for sentence in sentences {
      let before = sentence.es.prefix { $0 != "{" }
      #expect(before.contains(triggers), "\(sentence.id)")
    }
    let quisiera = try #require(QuizQuestion.sentence(try sentence("querer.imperfectoDeSubjuntivo1.1"), secondSingular: .secondSingularTú))
    #expect(try sentence("querer.imperfectoDeSubjuntivo1.1").es.hasPrefix("Si {quisiera}"))
    #expect(quisiera.grade(quisiera.answer(filling: "quisiera")) == .totalMatch)
    #expect(quisiera.grade(quisiera.answer(filling: "quisiese")) == .totalMatch)
  }

  @Test func theCompletedSentenceCapitalizesABlankThatOpensIt() throws {
    #expect(try sentence("tener.imperativoPositivo.1").completed(with: "tené") == "Tené cuidado con el perro.")
    #expect(try sentence("poder.presenteDeIndicativo.2").completed(with: "podés") == "¿Podés cerrar la ventana, por favor?")
    #expect(try sentence("ser.presenteDeIndicativo.1").completed(with: "somos") == "Mi hermana y yo somos de Chile.")
  }

  @Test func aDiagnosisStillNamesAnErrorInASentence() throws {
    let question = try #require(QuizQuestion.sentence(try sentence("hacer.perfectoDeIndicativo.1"), secondSingular: .secondSingularTú))
    #expect(question.diagnosis(of: question.answer(filling: "he hacido")) != nil)
  }

  @Test func draftsAreLeftOutOfReleaseBuilds() {
    let draft = made(verb: "tener", tense: "presenteDeIndicativo", person: "fs", es: "Yo {tengo} dos hermanos.")
    let reviewed = made(verb: "tener", tense: "presenteDeIndicativo", person: "fs", es: "Yo {tengo} dos hermanos.", reviewed: true)
    #expect(GapSentences.askable(at: .beginner, from: [draft, reviewed], includesDrafts: false) == [reviewed])
    #expect(GapSentences.askable(at: .beginner, from: [draft, reviewed], includesDrafts: true).count == 2)
  }

  // The draw

  /// Over a hundred seeds, since ten sentences drawn freely from hundreds would come from ten verbs,
  /// and miss the ten before, most of the time.
  @Test func aRoundTakesOneSentenceAVerbAndTheUnaskedFirst() {
    let candidates = GapSentences.askable(at: .advanced, includesDrafts: true)
    for seed in UInt64(1)...100 {
      var generator = SplitMix64(seed: seed)
      let round = QuizDraw.sentences(from: candidates, count: 10, excluded: [], using: &generator)
      #expect(round.count == 10)
      #expect(Set(round.map(\.verb)).count == 10, "seed \(seed)")
      let next = QuizDraw.sentences(from: candidates, count: 10, excluded: Set(round.map(\.id)), using: &generator)
      #expect(Set(next.map(\.id)).isDisjoint(with: round.map(\.id)), "seed \(seed)")
      let short = QuizDraw.sentences(from: Array(candidates.prefix(3)), count: 10, excluded: [], using: &generator)
      #expect(short.count == 3)
    }
  }

  @Test func theScopeIsUnrankedAndContinues() {
    let scope = QuizScope.sentences()
    #expect(scope.isSentences)
    #expect(scope.source == .sentences)
    #expect(scope.questionCount == 10)
    #expect(!scope.isRanked)
    #expect(!scope.mixesDueItems)
    #expect(scope.continues)
    #expect(scope.sendsQuestionCounts)
    #expect(scope.startsLiveActivity)
    #expect(LastQuizResult.Kind(scope: scope) == .sentences)
  }

  // A round

  /// Over a hundred seeds, as the draw's own test is.
  @Test func aBeginnerRoundAsksTenSentencesOfItsTensesFromTenVerbs() {
    let tenses = Set(QuizLevel.beginner.pool.map(\.tense))
    for seed in UInt64(1)...100 {
      let quiz = makeQuiz(region: .latinAmerica, seed: seed)
      #expect(quiz.start(scope: .sentences()))
      #expect(quiz.questions.count == 10)
      #expect(quiz.questions.allSatisfy { $0.sentence != nil && tenses.contains($0.tense) })
      #expect(Set(quiz.questions.map(\.verb)).count == 10, "seed \(seed)")
      #expect(quiz.questions.allSatisfy { $0.frame.isSentence })
    }
  }

  /// A round of ten may hold no second-person sentence, so fifty rounds are drawn, which hold at
  /// least twenty, each in vos.
  @Test func aVosLearnerIsAskedVos() {
    var vos = 0
    for seed in UInt64(1)...50 {
      let quiz = makeQuiz(level: .advanced, secondSingular: .vos, seed: seed)
      #expect(quiz.start(scope: .sentences()))
      #expect(!quiz.questions.contains { $0.personNumber == .secondSingularTú })
      vos += quiz.questions.count { $0.personNumber == .secondSingularVos }
    }
    #expect(vos >= 20)
  }

  @Test func anAnswerIsRecordedAndAMissIsAskedAgainInItsSentence() throws {
    let practice = PracticeStore.test()
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .sentences()))
    let first = try #require(quiz.currentQuestion)
    #expect(quiz.process(proposedAnswer: first.writtenAnswer ?? "") == .totalMatch)
    #expect(!practice.record.isEmpty)

    let second = try #require(quiz.currentQuestion)
    #expect(quiz.process(proposedAnswer: "zzzzzz") == .noMatch)
    #expect(quiz.isHeld)
    let reask = try #require(quiz.questions.first { $0.isReask })
    #expect(reask.sentence == second.sentence)
  }

  @Test func aFinishedRoundKeepsItsResult() {
    let practice = PracticeStore.test()
    let quiz = makeQuiz(level: .advanced, practice: practice)
    #expect(quiz.start(scope: .sentences()))
    quiz.finishRound()
    #expect(quiz.score == 100)
    #expect(practice.lastResult?.kind == .sentences)
    #expect(practice.lastResult?.level == .advanced)
    #expect(practice.lastResult?.title == "Complete the Sentence")
  }

  /// Ten More asks no sentence the session has asked, over a hundred seeds.
  @Test func tenMoreAsksNewSentences() {
    for seed in UInt64(1)...100 {
      let quiz = makeQuiz(level: .advanced, seed: seed)
      #expect(quiz.start(scope: .sentences()))
      quiz.finishRound()
      #expect(quiz.continueSession())
      #expect(quiz.questions.count == 20)
      #expect(Set(quiz.questions.compactMap { $0.sentence?.id }).count == 20, "seed \(seed)")
    }
  }
}

private extension GapSentence {
  /// Stands in for a sentence that did not decode, which every check rejects.
  static let unreadable = GapSentences.decode(Data(#"[{"id":"","verb":"","tense":"","es":"","en":"","reviewed":false}]"#.utf8))[0]
}
