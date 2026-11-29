//
//  QuizPracticeTests.swift
//  ConjugarTests
//
//  The quiz and the practice record: every answer recorded as it is given, by every scope, and
//  the default quiz's due items, within the level and the band and at most three a round.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct QuizPracticeTests {
  private func makeQuiz(level: QuizLevel = .beginner, practice: PracticeStore, seed: UInt64 = 7) -> Quiz {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: level.rawValue,
      Settings.regionKey: Region.spain.rawValue
    ]))
    return Quiz(settings: settings, gameCenter: GameCenterFake(), shouldShuffle: true, randomSource: SplitMix64(seed: seed), practice: practice)
  }

  private func daysAgo(_ days: Double) -> Date {
    Date.now.addingTimeInterval(-days * 86_400)
  }

  private func items(of quiz: Quiz) -> [PracticeItem?] {
    quiz.questions.map(PracticeItem.exercised(by:))
  }

  @Test func eachAnswerIsRecordedAsItIsGivenAndAQuitKeepsThem() throws {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start())

    let first = try #require(quiz.currentQuestion)
    quiz.process(proposedAnswer: "zzzz")
    quiz.continueAfterCorrection()
    let second = try #require(quiz.currentQuestion)
    quiz.process(proposedAnswer: second.writtenAnswer?.lowercased() ?? "")
    quiz.quit()

    let firstItem = try #require(PracticeItem.exercised(by: first))
    let secondItem = try #require(PracticeItem.exercised(by: second))
    #expect(practice.record.entry(for: firstItem)?.lastAnswerWasRight == (firstItem == secondItem))
    #expect(practice.record.entry(for: secondItem)?.lastAnswerWasRight == true)
    #expect(practice.record.entries.count == Set([firstItem, secondItem]).count)
  }

  @Test func aSlipRecordsNothingUntilItsSecondAttempt() throws {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .myVerbs(["cantar"])))
    let question = try #require(quiz.currentQuestion)
    let answer = try #require(question.writtenAnswer?.lowercased())
    let slip = String(answer.dropLast()) + (answer.last == "z" ? "y" : "z")

    if quiz.process(proposedAnswer: slip) == nil {
      #expect(practice.isEmpty)
      quiz.process(proposedAnswer: answer)
    }

    // cantar is regular, so a slip's repair moves its new pattern up as a right answer would.
    let item = try #require(PracticeItem.exercised(by: question))
    #expect(practice.record.entry(for: item)?.schedule.box == 1)
    #expect(practice.missedItems().isEmpty)
    quiz.quit()
  }

  @Test(arguments: [
    QuizScope.allVerbs,
    .myVerbs(["tener", "hablar"]),
    .verbPage("ir"),
    .collection(.goVerbs, title: ""),
    .custom(CustomQuiz(tenses: [.presenteDeIndicativo], verbSet: nil), myVerbs: [])
  ])
  func everyScopeWritesToTheRecord(scope: QuizScope) {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: scope))
    quiz.process(proposedAnswer: "zzzz")
    quiz.quit()

    #expect(practice.record.entries.count == 1)
  }

  /// Four verbs looked up ten days ago, each with a yo presente a Beginner is asked.
  private func practiceWithDueVerbs(_ verbs: [String] = ["tener", "ser", "ir", "hacer"]) -> PracticeStore {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    for (index, verb) in verbs.enumerated() {
      practice.recordLookup(verb, restarts: true, at: daysAgo(10 + Double(index)))
    }
    return practice
  }

  /// Whether a question asks the verb's yo presente, in any cell that shows it.
  private func asksYoPresente(of verb: String, in questions: some Sequence<QuizQuestion>) -> Bool {
    questions.contains { question in
      question.verb == verb && PracticeItem.exercise(by: question).map { $0.item == .keyConjugation(infinitive: verb, key: .yoPresente) && $0.mayRaise } == true
    }
  }

  /// The first round is ranked, so it is the level's own mix, and the due items wait for Ten More.
  @Test func tenMoreMixesInAtMostThreeDueItemsTheMostOverdueFirst() {
    let practice = practiceWithDueVerbs(["tener", "conocer", "ir", "hacer"])
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start())
    let firstRound = quiz.questions
    #expect(quiz.questionCount == QuizScope.roundLength)
    // Wrong answers move nothing a later round's due items depend on.
    for _ in 0..<(QuizScope.roundLength * 3) where quiz.quizState == .inProgress {
      if quiz.process(proposedAnswer: "zzzz") == nil {
        quiz.process(proposedAnswer: "zzzy")
      }
      quiz.continueAfterCorrection()
    }
    let firstRoundEnd = quiz.questions.count
    #expect(quiz.continueSession())

    let tenMore = quiz.questions.dropFirst(firstRoundEnd)
    #expect(tenMore.count == QuizScope.roundLength)
    // hacer, ir, and conocer were looked up longest ago; tener waits, unless the draw asks it anyway.
    for verb in ["hacer", "ir", "conocer"] where !asksYoPresente(of: verb, in: firstRound) {
      #expect(asksYoPresente(of: verb, in: tenMore), "\(verb)")
    }
    let due = practice.dueItems()
    #expect(QuizDraw.dueQuestions(for: due, band: .top100, asks: { _ in true }, using: &Self.generator).count == QuizDraw.dueItemLimit)
    quiz.quit()
  }

  @Test func dueItemsAskOnlyCellsTheLevelAsks() {
    let practice = practiceWithDueVerbs()
    let questions = QuizDraw.dueQuestions(for: practice.dueItems(), band: .top100, asks: { $0.tense == .presenteDeIndicativo }, using: &Self.generator)

    #expect(questions.count == 3)
    #expect(questions.allSatisfy { $0.tense == .presenteDeIndicativo })
    #expect(questions.allSatisfy { PracticeItem.exercised(by: $0)?.infinitive == $0.verb })
    // A Beginner is asked no pretérito, so ir's yo pretérito waits for a review.
    let pretérito = QuizDraw.dueQuestions(for: [.keyConjugation(infinitive: "ir", key: .yoPretérito)], band: .top100, asks: { $0.tense == .presenteDeIndicativo }, using: &Self.generator)
    #expect(pretérito.isEmpty)
  }

  @Test func aDueVerbBeyondTheBandWaits() {
    let practice = practiceWithDueVerbs(["contradecir"])
    #expect(!practice.dueItems().isEmpty)

    #expect(QuizDraw.dueQuestions(for: practice.dueItems(), band: .top100, asks: { _ in true }, using: &Self.generator).isEmpty)
    #expect(!QuizDraw.dueQuestions(for: practice.dueItems(), band: nil, asks: { _ in true }, using: &Self.generator).isEmpty)
  }

  @Test func aDuePatternAsksItsCellOfARegularVerbOfItsEnding() throws {
    let pattern = PracticeItem.pattern(tenseKey: "imperfecto_de_indicativo", person: "tp", ending: "er")
    for _ in 0..<5 {
      let question = try #require(QuizDraw.dueQuestions(for: [pattern], band: .top300, asks: { _ in true }, using: &Self.generator).first)
      #expect(question.tense == .imperfectoDeIndicativo)
      #expect(question.personNumber == .thirdPlural)
      #expect(question.verb.hasSuffix("er"))
      #expect(PracticeItem.exercised(by: question) == pattern)
      #expect(VerbMap.shared.entry(for: question.verb)?.isIn(.top300) == true)
    }
  }

  @Test func aScopedQuizAsksNoDueItems() {
    let practice = practiceWithDueVerbs()
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .myVerbs(["hablar"])))

    #expect(quiz.questions.allSatisfy { $0.verb == "hablar" })
    quiz.quit()
  }

  @Test func tenMoreMixesInWhatIsStillDue() {
    let verbs = ["tener", "ser", "ir", "hacer", "poner", "decir", "venir", "salir", "poder", "querer"]
    let practice = practiceWithDueVerbs(verbs)
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start())
    while quiz.quizState == .inProgress {
      quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
    }
    // The first round's right answers moved what it asked, so the rest is still due.
    let stillDue = practice.dueItems().compactMap { item -> String? in
      guard case let .keyConjugation(infinitive, .yoPresente) = item else {
        return nil
      }
      return infinitive
    }
    #expect(stillDue.count >= QuizDraw.dueItemLimit)
    #expect(quiz.continueSession())

    for verb in stillDue.prefix(QuizDraw.dueItemLimit) {
      #expect(asksYoPresente(of: verb, in: quiz.questions.dropFirst(QuizScope.roundLength)), "\(verb)")
    }
    quiz.quit()
  }

  private static var generator = SplitMix64(seed: 11)
}
