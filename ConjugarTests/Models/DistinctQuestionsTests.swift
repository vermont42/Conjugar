//
//  DistinctQuestionsTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  No round asks a question twice, a small scope's round is as long as what it has, Ten More asks
//  what the session has not, the ranked round's mix is of all ten questions and holds no due
//  item, and a second attempt the same as the first is not spent.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct DistinctQuestionsTests {
  private static let seeds: [UInt64] = Array(1...40)

  private func makeQuiz(
    level: QuizLevel,
    region: Region = .spain,
    seed: UInt64,
    practice: PracticeStore = PracticeStore(getterSetter: GetterSetterFake())
  ) -> Quiz {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: level.rawValue,
      Settings.regionKey: region.rawValue
    ]))
    return Quiz(settings: settings, gameCenter: GameCenterFake(), randomSource: SplitMix64(seed: seed), practice: practice)
  }

  /// Answers every question of the round on screen rightly, so that nothing is re-asked.
  private func finishRound(of quiz: Quiz) {
    for _ in 0..<(QuizScope.roundLength * 3) where quiz.quizState == .inProgress {
      if !quiz.chooseIfAsked() {
        quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
      }
    }
  }

  private func isIrregular(_ question: QuizQuestion) -> Bool {
    QuizDraw.isIrregular(question.verb, in: question.cell) == true
  }

  private func describe(_ questions: some Sequence<QuizQuestion>) -> String {
    questions.map { "\($0.verb) \($0.tense) \($0.personNumber)" }.joined(separator: ", ")
  }

  /// Four verbs looked up ten days ago, each with a yo presente a Beginner is asked.
  private func practiceWithDueVerbs(_ verbs: [String]) -> PracticeStore {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    for (index, verb) in verbs.enumerated() {
      practice.recordLookup(verb, restarts: true, at: Date.now.addingTimeInterval(-Double(10 + index) * 86_400))
    }
    return practice
  }

  private static let scopes: [(name: String, scope: QuizScope, level: QuizLevel)] = [
    ("every verb, Beginner", .allVerbs, .beginner),
    ("every verb, Advanced", .allVerbs, .advanced),
    ("my verbs", .myVerbs(["tener", "hablar"]), .beginner),
    ("ser's model", .collection(.model("19"), title: ""), .beginner),
    ("abolir's model", .collection(.model("3-14"), title: ""), .beginner),
    ("the -go verbs", .collection(.goVerbs, title: ""), .elementary),
    ("Test Me", .verbPage("ir"), .beginner),
    ("a custom quiz", .custom(CustomQuiz(tenses: [.gerundio], verbSet: nil), myVerbs: []), .beginner),
    ("the daily session", .daily(), .beginner)
  ]

  @Test func noRoundOfAnyScopeRepeatsAQuestion() {
    for (name, scope, level) in Self.scopes {
      for seed in Self.seeds.prefix(20) {
        // Due core verbs, which the old draw asked again beside its own.
        let quiz = makeQuiz(level: level, seed: seed, practice: practiceWithDueVerbs(["tener", "ser", "ir", "hacer"]))
        #expect(quiz.start(scope: scope), "\(name)")
        var roundStart = 0
        for _ in 0..<3 {
          let round = quiz.questions[roundStart...].filter { !$0.isReask }
          #expect(Set(round.map(\.key)).count == round.count, "\(name) seed \(seed): \(describe(round))")
          finishRound(of: quiz)
          roundStart = quiz.questions.count
          guard quiz.continueSession() else {
            break
          }
        }
        quiz.quit()
      }
    }
  }

  /// ser's model is ser alone. At Beginner in Spain it has six presentes and three commands, so
  /// its round asks those nine, and Ten More has nothing new to ask.
  @Test func aOneVerbModelAsksWhatItHasAndOffersNoTenMore() {
    let level = QuizLevel.beginner
    let askable = level.pool.flatMap { entry in
      level.personNumbers(in: entry.tense, secondSingular: .secondSingularTú, region: .spain)
        .filter { QuizDraw.asks("ser", in: ConjugationCell(tense: entry.tense, personNumber: $0)) }
        .map { QuizQuestion.Key(verb: "ser", cell: ConjugationCell(tense: entry.tense, personNumber: $0)) }
    }
    #expect(askable.count == 9)
    for seed in Self.seeds.prefix(10) {
      let quiz = makeQuiz(level: level, seed: seed)
      #expect(quiz.start(scope: .collection(.model("19"), title: "")))
      #expect(Set(quiz.questions.map(\.key)) == Set(askable), "seed \(seed)")
      #expect(quiz.questionCount == askable.count)
      finishRound(of: quiz)
      #expect(quiz.quizState == .finished)
      #expect(!quiz.canContinue)
      #expect(!quiz.continueSession())
    }
  }

  /// tener at Elementary has far more than twenty questions, so Ten More asks none of the first
  /// round's.
  @Test func tenMoreAsksNoneOfTheSessionsEarlierQuestionsWhileOthersRemain() {
    for seed in Self.seeds.prefix(20) {
      let quiz = makeQuiz(level: .elementary, seed: seed)
      #expect(quiz.start(scope: .myVerbs(["tener"])))
      let first = Set(quiz.questions.map(\.key))
      finishRound(of: quiz)
      #expect(quiz.continueSession())
      let second = quiz.questions.dropFirst(first.count).map(\.key)
      #expect(second.count == QuizScope.roundLength)
      #expect(first.isDisjoint(with: second), "seed \(seed)")
      quiz.quit()
    }
  }

  /// ser and tener at Beginner have eighteen questions: the first round asks ten, Ten More asks the
  /// other eight and two of the first round's, and then the session has nothing new to offer.
  @Test func tenMoreAsksTheRestThenTheEarlierOnesAndThenStops() {
    for seed in Self.seeds.prefix(20) {
      let quiz = makeQuiz(level: .beginner, seed: seed)
      #expect(quiz.start(scope: .myVerbs(["ser", "tener"])))
      let first = Set(quiz.questions.map(\.key))
      #expect(first.count == QuizScope.roundLength)
      finishRound(of: quiz)
      #expect(quiz.continueSession())
      let second = quiz.questions.dropFirst(first.count).map(\.key)
      #expect(second.count == QuizScope.roundLength)
      #expect(Set(second).count == second.count)
      #expect(Set(second).subtracting(first).count == 8, "seed \(seed)")
      #expect(first.union(second).count == 18)
      finishRound(of: quiz)
      #expect(!quiz.canContinue, "seed \(seed)")
    }
  }

  /// The ranked round's mix is of all ten: the choice is one of the five irregular questions or
  /// one of the five regular ones, and at Advanced one of the eight frequent verbs or the two
  /// beyond.
  @Test(arguments: QuizLevel.allCases)
  func aRankedRoundIsHalfIrregularChoiceIncluded(level: QuizLevel) {
    var choices = 0
    for seed in 1...UInt64(100) {
      let quiz = makeQuiz(level: level, region: seed.isMultiple(of: 2) ? .spain : .latinAmerica, seed: seed)
      #expect(quiz.start())
      let questions = quiz.questions
      quiz.quit()
      #expect(questions.count == QuizScope.roundLength)
      #expect(questions.filter(isIrregular).count == QuizScope.roundLength / 2, "\(level) seed \(seed): \(describe(questions))")
      #expect(questions.first?.choice == nil)
      choices += questions.filter { $0.choice != nil }.count
      if level == .advanced {
        let beyond = questions.filter { VerbMap.shared.entry(for: $0.verb)?.isIn(QuizDraw.frequentBand) == false }
        #expect(beyond.count == QuizDraw.beyondFrequentCount(of: QuizScope.roundLength), "seed \(seed): \(describe(beyond))")
      }
    }
    #expect(choices == (level == .beginner ? 0 : 100))
  }

  /// A ranked round is the level's own mix, so the record's due items change nothing in it.
  @Test func aRankedFirstRoundAsksNoDueItem() {
    for seed in Self.seeds.prefix(20) {
      let withDueItems = makeQuiz(level: .beginner, seed: seed, practice: practiceWithDueVerbs(["conocer", "poner", "salir", "venir"]))
      let withNone = makeQuiz(level: .beginner, seed: seed)
      #expect(withDueItems.start())
      #expect(withNone.start())
      #expect(withDueItems.questions == withNone.questions, "seed \(seed)")
      withDueItems.quit()
      withNone.quit()
    }
  }

  /// From Ten More on, the due items take slots of the mix rather than adding to it.
  @Test func tenMoresDueItemsTakeSlotsOfTheMix() {
    for seed in Self.seeds.prefix(20) {
      let practice = practiceWithDueVerbs(["conocer", "poner", "salir", "venir"])
      let quiz = makeQuiz(level: .beginner, seed: seed, practice: practice)
      #expect(quiz.start())
      let first = quiz.questions
      finishRound(of: quiz)
      #expect(quiz.continueSession())
      let second = Array(quiz.questions.dropFirst(first.count))
      #expect(second.count == QuizScope.roundLength)
      #expect(second.filter(isIrregular).count == QuizScope.roundLength / 2, "seed \(seed): \(describe(second))")
      let reviewed = second.filter { question in
        PracticeItem.exercised(by: question).map { item in
          ["conocer", "poner", "salir", "venir"].contains { item == .keyConjugation(infinitive: $0, key: .yoPresente) }
        } ?? false
      }
      #expect(reviewed.count >= 1, "seed \(seed): \(describe(second))")
      quiz.quit()
    }
  }

  /// The daily session's due items take slots of its mix too: three irregular reviews leave two
  /// irregular questions to draw, not five.
  @Test func aDailySessionsDueItemsTakeSlotsOfTheMix() {
    let verbs = ["conocer", "poner", "salir"]
    for seed in Self.seeds.prefix(20) {
      let quiz = makeQuiz(level: .beginner, seed: seed, practice: practiceWithDueVerbs(verbs))
      #expect(quiz.start(scope: .daily()))
      let questions = quiz.questions
      quiz.quit()
      #expect(questions.count == QuizScope.roundLength)
      #expect(questions.filter(isIrregular).count == QuizScope.roundLength / 2, "seed \(seed): \(describe(questions))")
      for verb in verbs {
        #expect(questions.contains { PracticeItem.exercised(by: $0) == .keyConjugation(infinitive: verb, key: .yoPresente) }, "\(verb)")
      }
    }
  }

  /// The composition itself: what is placed is asked, once, and counts toward the half.
  @Test func theRoundPlacesItsQuestionsInTheMix() {
    let cells = Array(repeating: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstSingular), count: 5)
      + Array(repeating: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .thirdPlural), count: 5)
    let placed = [
      QuizQuestion("tener", .presenteDeIndicativo, .firstSingular),
      QuizQuestion("ser", .presenteDeIndicativo, .firstSingular),
      QuizQuestion("conocer", .presenteDeIndicativo, .firstSingular),
      QuizQuestion("tener", .presenteDeIndicativo, .firstSingular)
    ]
    for seed in Self.seeds {
      var generator = SplitMix64(seed: seed)
      let round = QuizDraw.round(cells: cells, band: .top100, placing: placed, using: &generator)
      #expect(round.count == cells.count)
      #expect(Set(round.map(\.key)).count == round.count, "seed \(seed): \(describe(round))")
      for question in placed {
        #expect(round.filter { $0.key == question.key }.count == 1, "seed \(seed)")
      }
      #expect(round.filter(isIrregular).count == cells.count / 2, "seed \(seed): \(describe(round))")
      #expect(round.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions)
    }
  }

  @Test func theSameAnswerTwiceLeavesTheSecondAttemptUnspent() throws {
    let quiz = makeQuiz(level: .beginner, seed: 3)
    #expect(quiz.start(scope: .myVerbs(["hablar"])))
    let question = try #require(quiz.currentQuestion)
    let questionCount = quiz.questions.count
    let answer = try #require(question.writtenAnswer?.lowercased())
    let slip = String(answer.dropLast()) + (answer.last == "z" ? "y" : "z")
    try #require(quiz.process(proposedAnswer: slip) == nil)
    #expect(quiz.isAwaitingSecondAttempt)

    // A double tap on Check, and the same answer with other spacing and case.
    #expect(quiz.process(proposedAnswer: slip) == nil)
    #expect(quiz.process(proposedAnswer: " " + slip.uppercased() + "  ") == nil)
    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.results.isEmpty)
    #expect(quiz.correction == nil)
    // No correction, so no re-ask.
    #expect(quiz.questions.count == questionCount)

    #expect(quiz.process(proposedAnswer: answer) == .secondAttemptMatch)
    quiz.quit()
  }

  @Test func theSameNameTheFormAnswerTwiceLeavesTheSecondAttemptUnspent() throws {
    let quiz = makeQuiz(level: .beginner, seed: 3)
    #expect(quiz.start(scope: .recognition()))
    let question = try #require(quiz.currentQuestion)
    // The tense and person right and the infinitive wrong earn a second attempt.
    let partlyWrong = RecognitionAnswer(infinitive: "zzzz", tense: question.tense, personNumber: question.personNumber)
    try #require(quiz.processRecognition(partlyWrong) == nil)

    #expect(quiz.processRecognition(partlyWrong) == nil)
    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.results.isEmpty)
    #expect(quiz.correction == nil)

    let right = RecognitionAnswer(infinitive: question.verb, tense: question.tense, personNumber: question.personNumber)
    #expect(quiz.processRecognition(right) == .secondAttemptMatch)
    quiz.quit()
  }
}
