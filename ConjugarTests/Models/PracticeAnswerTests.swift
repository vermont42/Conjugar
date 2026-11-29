//
//  PracticeAnswerTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What an answer does to the practice record: how the answer was reached (a right first answer,
//  a wrong one, a slip's or a diagnosis's repair, a re-ask), which cells may move a key
//  conjugation up, the cell missed that a review asks again, and the quiz's clock, by which every
//  answer is recorded.
//

import Foundation
import Testing
@testable import Conjugar

/// A clock a test moves from day to day.
@MainActor
private final class AnswerClock {
  var now: Date

  init(_ now: Date) {
    self.now = now
  }
}

@MainActor
struct PracticeAnswerTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }()

  /// Noon on a day of March 2026, far from the run's own date, so that an answer recorded by the
  /// wall clock rather than the quiz's lands on another day.
  private static func day(_ day: Int) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 3, day: 10 + day, hour: 12)) ?? .distantPast
  }

  private func key(_ infinitive: String, _ key: PracticeItem.Key) -> PracticeItem {
    .keyConjugation(infinitive: infinitive, key: key)
  }

  private func makeStore() -> PracticeStore {
    PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
  }

  private func makeQuiz(practice: PracticeStore, clock: AnswerClock, seed: UInt64 = 7) -> Quiz {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: QuizLevel.beginner.rawValue,
      Settings.regionKey: Region.spain.rawValue
    ]))
    return Quiz(
      settings: settings,
      gameCenter: GameCenterFake(),
      shouldShuffle: true,
      randomSource: SplitMix64(seed: seed),
      practice: practice,
      now: { clock.now }
    )
  }

  private func answerRight(_ quiz: Quiz) {
    if quiz.chooseIfAsked() {
      return
    }
    quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
  }

  private func finishRight(_ quiz: Quiz) {
    var answers = 0
    while quiz.quizState == .inProgress, answers < 40 {
      answerRight(quiz)
      answers += 1
    }
  }

  /// Misses the question on screen with an answer that is neither a slip nor a diagnosed error,
  /// and continues past the correction.
  private func miss(_ quiz: Quiz) {
    #expect(quiz.process(proposedAnswer: "zzzz") == .noMatch)
    quiz.continueAfterCorrection()
  }

  /// A quiz of tener's pretérito alone, so that its yo pretérito comes within a round.
  private static let tenerPretérito = QuizScope.custom(CustomQuiz(tenses: [.pretérito], verbSet: .list(["tener"])), myVerbs: [])

  /// Answers right until the question is on screen.
  private func reach(_ question: QuizQuestion, in quiz: Quiz) throws {
    var answers = 0
    while quiz.currentQuestion != question, quiz.quizState == .inProgress, answers < 20 {
      answerRight(quiz)
      answers += 1
    }
    try #require(quiz.currentQuestion == question)
  }

  private static let tuveQuestion = QuizQuestion("tener", .pretérito, .firstSingular)

  /// Every askable cell, as a quiz with the tú setting and Spain's persons asks them.
  private static func asksAll(_ cell: ConjugationCell) -> Bool {
    cell.personNumber != .secondSingularVos
  }

  // The record's own rules, one answer of each kind.

  @Test func aRightReaskLeavesTheItemAndItsMissAsTheyWere() {
    var record = PracticeRecord()
    let item = key("tener", .yoPresente)
    let cell = PracticeRecord.Cell(tense: "presente_de_indicativo", person: "ss", verb: nil)
    record.recordAnswer(item, .wrong, cell: cell, at: Self.day(0), calendar: Self.calendar)
    let missed = record.entry(for: item)

    record.recordAnswer(item, .rightReask, at: Self.day(0), calendar: Self.calendar)

    #expect(record.entry(for: item)?.schedule == missed?.schedule)
    #expect(record.missedItems() == [item])
    #expect(record.missedCell(of: item) == cell)
  }

  @Test func aSlipsRepairMovesADueItemUpAndLeavesItsMiss() {
    var record = PracticeRecord()
    let item = key("tener", .yoPresente)
    record.recordAnswer(item, .wrong, at: Self.day(0), calendar: Self.calendar)

    record.recordAnswer(item, .repairedSlip, at: Self.day(1), calendar: Self.calendar)

    #expect(record.entry(for: item)?.schedule.box == 1)
    #expect(record.missedItems() == [item])
  }

  @Test func aDiagnosissRepairStartsADueItemOverAndStandsMissed() {
    var record = PracticeRecord()
    let item = key("tener", .yoPretérito)
    record.recordAnswer(item, .right, at: Self.day(0), calendar: Self.calendar)
    #expect(record.entry(for: item)?.schedule.box == 1)

    // Due in the second box, where a right answer would master it.
    record.recordAnswer(item, .repairedDiagnosis, at: Self.day(3), calendar: Self.calendar)

    #expect(record.entry(for: item)?.schedule == .start(at: Self.day(3), calendar: Self.calendar))
    #expect(record.missedItems() == [item])
  }

  @Test func aRightFirstAnswerClearsTheMissAndItsCell() {
    var record = PracticeRecord()
    let item = key("tener", .yoPresente)
    record.recordAnswer(item, .wrong, cell: PracticeRecord.Cell(tense: "presente_de_subjuntivo", person: "ss", verb: nil), at: Self.day(0), calendar: Self.calendar)

    record.recordAnswer(item, .right, at: Self.day(1), calendar: Self.calendar)

    #expect(record.missedItems().isEmpty)
    #expect(record.entry(for: item)?.lastMissedCell == nil)
    #expect(record.entry(for: item)?.schedule.box == 1)
  }

  @Test func aRightAnswerThatCannotRaiseMovesNothingButClearsTheMiss() {
    var record = PracticeRecord()
    let item = key("tener", .yoPresente)
    record.recordAnswer(item, .wrong, at: Self.day(0), calendar: Self.calendar)

    record.recordAnswer(item, .right, mayRaise: false, at: Self.day(1), calendar: Self.calendar)

    #expect(record.entry(for: item)?.schedule.box == 0)
    #expect(record.missedItems().isEmpty)
    // An item such an answer enters waits in the first box, due tomorrow.
    let new = key("ser", .yoPresente)
    record.recordAnswer(new, .right, mayRaise: false, at: Self.day(1), calendar: Self.calendar)
    #expect(record.entry(for: new)?.schedule == .start(at: Self.day(1), calendar: Self.calendar))
  }

  @Test func aRecordWrittenBeforeTheMissedCellDecodes() throws {
    let json = """
    {"entries":{"key:tener:yo_presente":{"schedule":{"box":1,"due":795000000},"lastAnswered":794900000,"lastAnswerWasRight":false}}}
    """
    let record = try #require(PracticeRecord(json: json))
    let item = key("tener", .yoPresente)

    #expect(record.entry(for: item)?.schedule.box == 1)
    #expect(record.missedItems() == [item])
    #expect(record.missedCell(of: item) == nil)

    var written = record
    let cell = PracticeRecord.Cell(tense: "imperfecto_de_indicativo", person: "ts", verb: "comer")
    written.recordAnswer(.pattern(tenseKey: "imperfecto_de_indicativo", person: "ts", ending: "er"), .wrong, cell: cell, at: Self.day(0), calendar: Self.calendar)
    let roundTripped = try #require(written.json.flatMap(PracticeRecord.init(json:)))
    #expect(roundTripped == written)
  }

  // Which cells may move a key conjugation up.

  nonisolated static let raises: [(verb: String, tense: DisplayTense, person: DisplayPersonNumber, key: PracticeItem.Key, raises: Bool)] = [
    ("tener", .presenteDeIndicativo, .firstSingular, .yoPresente, true),
    ("tener", .presenteDeSubjuntivo, .secondSingularTú, .yoPresente, true),
    ("tener", .imperativoNegativo, .secondSingularTú, .yoPresente, true),
    ("tener", .presenteDeIndicativo, .secondSingularTú, .yoPresente, false),
    ("tener", .imperativoPositivo, .secondSingularTú, .yoPresente, false),
    ("decir", .presenteDeIndicativo, .secondSingularTú, .yoPresente, false),
    ("seguir", .presenteDeIndicativo, .thirdSingular, .yoPresente, false),
    ("ser", .imperfectoDeIndicativo, .thirdSingular, .yoPresente, false),
    ("ser", .imperfectoDeIndicativo, .thirdPlural, .yoPresente, false),
    ("pensar", .presenteDeIndicativo, .secondSingularTú, .yoPresente, true),
    ("empezar", .presenteDeSubjuntivo, .thirdSingular, .yoPresente, true),
    ("tener", .pretérito, .thirdSingular, .yoPretérito, true),
    ("tener", .imperfectoDeSubjuntivo1, .thirdPlural, .yoPretérito, true),
    ("decir", .gerundio, .none, .yoPretérito, false),
    ("dormir", .pretérito, .thirdSingular, .yoPretérito, true),
    ("tener", .condicional, .firstPlural, .yoFuturo, true),
    ("abrir", .perfectoDeIndicativo, .firstSingular, .participio, true)
  ]

  @Test(arguments: raises)
  func aKeyIsRaisedOnlyByACellThatShowsIt(_ example: (verb: String, tense: DisplayTense, person: DisplayPersonNumber, key: PracticeItem.Key, raises: Bool)) {
    let question = QuizQuestion(example.verb, example.tense, example.person)
    let exercise = PracticeItem.exercise(by: question)

    #expect(exercise?.item == key(example.verb, example.key))
    #expect(exercise?.mayRaise == example.raises)
  }

  @Test func tienesAndTenDoNotMasterTengoAndTengoTwiceDoes() {
    let tengo = key("tener", .yoPresente)
    let shows = makeStore()
    shows.recordAnswer(to: QuizQuestion("tener", .presenteDeIndicativo, .firstSingular), .right, at: Self.day(0))
    shows.recordAnswer(to: QuizQuestion("tener", .presenteDeIndicativo, .firstSingular), .right, at: Self.day(3))
    #expect(shows.record.masteryState(of: tengo) == .mastered)

    let near = makeStore()
    near.recordAnswer(to: QuizQuestion("tener", .presenteDeIndicativo, .secondSingularTú), .right, at: Self.day(0))
    near.recordAnswer(to: QuizQuestion("tener", .imperativoPositivo, .secondSingularTú), .right, at: Self.day(3))
    #expect(near.record.masteryState(of: tengo) == .learning)
    #expect(near.record.entry(for: tengo)?.schedule.box == 0)
  }

  @Test func aWrongTienesSendsTengoBack() {
    let tengo = key("tener", .yoPresente)
    let practice = makeStore()
    practice.recordAnswer(to: QuizQuestion("tener", .presenteDeIndicativo, .firstSingular), .right, at: Self.day(0))
    #expect(practice.record.entry(for: tengo)?.schedule.box == 1)

    practice.recordAnswer(to: QuizQuestion("tener", .presenteDeIndicativo, .secondSingularTú), .wrong, at: Self.day(1))

    #expect(practice.record.entry(for: tengo)?.schedule.box == 0)
    #expect(practice.missedItems() == [tengo])
  }

  // The cell missed, asked again.

  @Test func aReviewAsksTheCellMissed() throws {
    let practice = makeStore()
    let missed = [
      QuizQuestion("tener", .presenteDeSubjuntivo, .secondSingularTú),
      QuizQuestion("ser", .imperfectoDeIndicativo, .thirdSingular),
      QuizQuestion("pensar", .presenteDeIndicativo, .firstPlural),
      QuizQuestion("tener", .imperfectoDeSubjuntivo1, .thirdPlural)
    ]
    for (index, question) in missed.enumerated() {
      practice.recordAnswer(to: question, .wrong, at: Self.day(index))
    }
    // pensamos is regular, so its miss is filed under a pattern that every -ar verb shares.
    #expect(PracticeItem.exercised(by: missed[2]) == .pattern(tenseKey: "presente_de_indicativo", person: "fp", ending: "ar"))

    for seed in UInt64(0)..<5 {
      var generator = SplitMix64(seed: seed)
      let questions = QuizDraw.sessionQuestions(
        for: practice.missedItems(),
        band: .top100,
        asks: Self.asksAll,
        missedCell: practice.missedCell(of:),
        using: &generator
      )
      #expect(questions.count == missed.count)
      for question in missed {
        #expect(questions.contains(question), "\(question.verb) \(question.tense)")
      }
    }

    // A right first answer clears the miss, and the next review draws a cell that shows tengo.
    practice.recordAnswer(to: missed[0], .right, at: Self.day(9))
    var generator = SplitMix64(seed: 1)
    let next = try #require(QuizDraw.sessionQuestions(
      for: [key("tener", .yoPresente)],
      band: nil,
      asks: Self.asksAll,
      missedCell: practice.missedCell(of:),
      using: &generator
    ).first)
    #expect(PracticeItem.exercise(by: next)?.mayRaise == true)
  }

  // Through the quiz, with its clock.

  /// The index of a question whose item no other question of the round exercises, so that only
  /// its re-ask answers it again.
  private func loneQuestion(in quiz: Quiz, last: Bool) -> Int? {
    let items = quiz.questions.map(PracticeItem.exercised(by:))
    let indices = last ? [quiz.questions.count - 1] : Array(quiz.questions.indices.dropLast())
    return indices.first { index in
      items[index] != nil && quiz.questions[index].writtenAnswer != nil && items.filter { $0 == items[index] }.count == 1
    }
  }

  @Test(arguments: [false, true])
  func aRightReaskLeavesTheMissInMyMistakes(last: Bool) throws {
    var found = false
    for seed in UInt64(1)...20 {
      let clock = AnswerClock(Self.day(0))
      let practice = makeStore()
      let quiz = makeQuiz(practice: practice, clock: clock, seed: seed)
      #expect(quiz.start())
      guard let index = loneQuestion(in: quiz, last: last) else {
        quiz.quit()
        continue
      }
      found = true
      let item = try #require(PracticeItem.exercised(by: quiz.questions[index]))
      while quiz.currentQuestionIndex < index {
        answerRight(quiz)
      }
      miss(quiz)
      finishRight(quiz)

      #expect(quiz.quizState == .finished)
      #expect(quiz.reaskCorrectCount == 1)
      #expect(practice.missedItems() == [item])

      // A right first answer the next day, in My Mistakes, takes it off.
      clock.now = Self.day(1)
      let mistakes = makeQuiz(practice: practice, clock: clock, seed: seed)
      #expect(mistakes.start(scope: .recordSession(.mistakes)))
      #expect(mistakes.questions.count == 1)
      finishRight(mistakes)
      #expect(practice.missedItems().isEmpty)
      break
    }
    #expect(found)
  }

  @Test func teniThenTuveStartsTheItemOverWithFivePoints() throws {
    let clock = AnswerClock(Self.day(3))
    let practice = makeStore()
    let tuve = key("tener", .yoPretérito)
    // Due in the second box, where a right answer would master it.
    practice.recordAnswer(to: QuizQuestion("tener", .pretérito, .firstSingular), .right, at: Self.day(0))
    let quiz = makeQuiz(practice: practice, clock: clock)
    #expect(quiz.start(scope: Self.tenerPretérito))
    try reach(Self.tuveQuestion, in: quiz)
    let index = quiz.currentQuestionIndex

    #expect(quiz.process(proposedAnswer: "tení") == nil)
    #expect(quiz.process(proposedAnswer: "tuve") == .secondAttemptMatch)
    quiz.quit()

    #expect(quiz.points(at: index) == 5)
    #expect(practice.record.entry(for: tuve)?.schedule.box == 0)
    #expect(practice.missedItems() == [tuve])
    #expect(practice.record.masteryState(of: tuve) == .learning)
  }

  @Test func aSlipsRepairInMyMistakesRaisesTheItemAndLeavesTheMiss() throws {
    let clock = AnswerClock(Self.day(0))
    let practice = makeStore()
    let tuve = key("tener", .yoPretérito)
    let quiz = makeQuiz(practice: practice, clock: clock)
    #expect(quiz.start(scope: Self.tenerPretérito))
    try reach(Self.tuveQuestion, in: quiz)
    miss(quiz)
    quiz.quit()
    #expect(practice.record.entry(for: tuve)?.schedule.box == 0)

    clock.now = Self.day(1)
    let mistakes = makeQuiz(practice: practice, clock: clock)
    #expect(mistakes.start(scope: .recordSession(.mistakes)))
    // The cell missed, not another built on tuve.
    #expect(mistakes.questions == [QuizQuestion("tener", .pretérito, .firstSingular)])
    #expect(mistakes.process(proposedAnswer: "tuvw") == nil)
    #expect(mistakes.process(proposedAnswer: "tuve") == .secondAttemptMatch)

    #expect(practice.record.entry(for: tuve)?.schedule.box == 1)
    #expect(practice.missedItems() == [tuve])
  }

  @Test func aMissOnDayZeroIsAskedInDayOnesDailySession() throws {
    let clock = AnswerClock(Self.day(0))
    let practice = makeStore()
    let quiz = makeQuiz(practice: practice, clock: clock)
    let scope = QuizScope.custom(CustomQuiz(tenses: [.presenteDeIndicativo], verbSet: .list(["tener"])), myVerbs: [])
    #expect(quiz.start(scope: scope))
    // tengo, which a Beginner's daily session asks.
    let missed = QuizQuestion("tener", .presenteDeIndicativo, .firstSingular)
    try reach(missed, in: quiz)
    miss(quiz)
    quiz.quit()
    let item = try #require(PracticeItem.exercised(by: missed))
    #expect(practice.record.entry(for: item)?.lastAnswered == Self.day(0))

    clock.now = Self.day(1)
    let daily = makeQuiz(practice: practice, clock: clock)
    #expect(daily.start(scope: .daily()))
    #expect(daily.questions.contains(missed))
    daily.quit()
  }
}
