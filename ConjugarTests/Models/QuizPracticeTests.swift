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
    .test(level: level, practice: practice, seed: seed)
  }

  private func items(of quiz: Quiz) -> [PracticeItem?] {
    quiz.questions.map(PracticeItem.exercised(by:))
  }

  @Test func eachAnswerIsRecordedAsItIsGivenAndAQuitKeepsThem() throws {
    let practice = PracticeStore.test()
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
    let practice = PracticeStore.test()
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
    let practice = PracticeStore.test()
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: scope))
    quiz.process(proposedAnswer: "zzzz")
    quiz.quit()

    #expect(practice.record.entries.count == 1)
  }

  /// Verbs looked up ten days ago or more, the last the longest ago, each with a yo presente a
  /// Beginner is asked.
  private func practiceWithDueVerbs(_ verbs: [String] = ["tener", "ser", "ir", "hacer"]) -> PracticeStore {
    let practice = PracticeStore.test()
    for (index, verb) in verbs.enumerated() {
      practice.recordLookup(verb, restarts: true, at: TestDate.daysAgo(10 + index))
    }
    return practice
  }

  /// Whether a question asks the verb's yo presente, in any cell that shows it.
  private func asksYoPresente(of verb: String, in questions: some Sequence<QuizQuestion>) -> Bool {
    questions.contains { question in
      question.verb == verb && PracticeItem.exercise(by: question).map { $0.item == .keyConjugation(infinitive: verb, key: .yoPresente) && $0.mayRaise } == true
    }
  }

  /// The first round is ranked, so it is the level's own mix, and the due items wait for Ten More,
  /// which asks exactly three of those still due, the three looked up longest ago. A miss in the
  /// first round can move a verb's item (a wrong vamos sends voy back to the first box), so the
  /// three are read from the record after it.
  @Test func tenMoreMixesInAtMostThreeDueItemsTheMostOverdueFirst() {
    let verbs = ["tener", "conocer", "dar", "ver", "saber", "poner", "ir", "hacer"]
    let practice = practiceWithDueVerbs(verbs)
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start())
    #expect(quiz.questionCount == QuizScope.roundLength)
    #expect(verbs.allSatisfy { !asksYoPresente(of: $0, in: quiz.questions) })
    quiz.finishRound(rightly: false)
    let due = Set(practice.dueItems(at: TestDate.today))
    // Looked up longest ago first.
    let stillDue = verbs.reversed().filter { due.contains(.keyConjugation(infinitive: $0, key: .yoPresente)) }
    #expect(stillDue.count > QuizDraw.dueItemLimit)
    let firstRoundEnd = quiz.questions.count
    #expect(quiz.continueSession())

    let tenMore = quiz.questions.dropFirst(firstRoundEnd)
    #expect(tenMore.count == QuizScope.roundLength)
    let asked = verbs.filter { asksYoPresente(of: $0, in: tenMore) }
    #expect(asked.count == QuizDraw.dueItemLimit, "\(asked)")
    #expect(Set(asked) == Set(stillDue.prefix(QuizDraw.dueItemLimit)), "\(asked), still due \(stillDue)")
    quiz.quit()
  }

  @Test func dueItemsAskOnlyCellsTheLevelAsks() {
    var generator = SplitMix64(seed: 11)
    let practice = practiceWithDueVerbs()
    let questions = QuizDraw.dueQuestions(for: practice.dueItems(at: TestDate.today), band: .top100, asks: { $0.tense == .presenteDeIndicativo }, using: &generator)

    #expect(questions.count == 3)
    #expect(questions.allSatisfy { $0.tense == .presenteDeIndicativo })
    #expect(questions.allSatisfy { PracticeItem.exercised(by: $0)?.infinitive == $0.verb })
    // A Beginner is asked no pretérito, so ir's yo pretérito waits for a review.
    let pretérito = QuizDraw.dueQuestions(for: [.keyConjugation(infinitive: "ir", key: .yoPretérito)], band: .top100, asks: { $0.tense == .presenteDeIndicativo }, using: &generator)
    #expect(pretérito.isEmpty)
  }

  @Test func aDueVerbBeyondTheBandWaits() {
    var generator = SplitMix64(seed: 11)
    let practice = practiceWithDueVerbs(["contradecir"])
    #expect(!practice.dueItems(at: TestDate.today).isEmpty)

    #expect(QuizDraw.dueQuestions(for: practice.dueItems(at: TestDate.today), band: .top100, asks: { _ in true }, using: &generator).isEmpty)
    #expect(!QuizDraw.dueQuestions(for: practice.dueItems(at: TestDate.today), band: nil, asks: { _ in true }, using: &generator).isEmpty)
  }

  @Test func aDuePatternAsksItsCellOfARegularVerbOfItsEnding() throws {
    var generator = SplitMix64(seed: 11)
    let pattern = PracticeItem.pattern(tenseKey: "imperfecto_de_indicativo", person: "tp", ending: "er")
    for _ in 0..<5 {
      let question = try #require(QuizDraw.dueQuestions(for: [pattern], band: .top300, asks: { _ in true }, using: &generator).first)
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
    quiz.finishRound()
    // The first round's right answers moved what it asked, so the rest is still due.
    let stillDue = practice.dueItems(at: TestDate.today).compactMap { item -> String? in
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
}
