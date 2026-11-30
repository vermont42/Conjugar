//
//  QuizHubModelTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  The Quiz tab's hub as its model draws it at a given date: which rows start a session, which
//  only explain, and what a taken challenge offers.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct QuizHubModelTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    return calendar
  }()

  /// Noon UTC on 2026-11-24, so that a day later is the next day in every time zone.
  private static let today = Date(timeIntervalSince1970: 1_795_521_600)

  private static func days(_ days: Double, from date: Date = today) -> Date {
    date.addingTimeInterval(days * 86_400)
  }

  private static func key(_ infinitive: String, _ key: PracticeItem.Key) -> PracticeItem {
    .keyConjugation(infinitive: infinitive, key: key)
  }

  private static func pattern(_ tense: DisplayTense, _ personNumber: DisplayPersonNumber, _ ending: RegularRoot) -> PracticeItem {
    PracticeItem.pattern(of: ConjugationCell(tense: tense, personNumber: personNumber), ending: ending)!
  }

  /// Five items Beginner asks: two key conjugations and three patterns.
  private static let fiveItems: [PracticeItem] = [
    key("tener", .yoPresente),
    key("ser", .yoPresente),
    pattern(.presenteDeIndicativo, .firstSingular, .ar),
    pattern(.presenteDeIndicativo, .thirdPlural, .er),
    pattern(.presenteDeIndicativo, .firstPlural, .ir)
  ]

  @MainActor
  private struct Hub {
    let quiz: Quiz
    let practice: PracticeStore
    let settings: Settings

    func model(at date: Date = QuizHubModelTests.today) -> QuizHubModel {
      QuizHubModel(quiz: quiz, practice: practice, settings: settings, date: date)
    }
  }

  /// A hub over a record built by `record`, at Beginner in Spain, its quiz's clock at `today`.
  private func makeHub(_ record: (inout PracticeRecord) -> Void = { _ in }) -> Hub {
    var practiceRecord = PracticeRecord()
    record(&practiceRecord)
    let getterSetter = GetterSetterFake()
    if let json = practiceRecord.json {
      getterSetter.set(key: PracticeRecord.storageKey, value: json)
    }
    let practice = PracticeStore(getterSetter: getterSetter, calendar: Self.calendar)
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: QuizLevel.beginner.rawValue,
      Settings.regionKey: Region.spain.rawValue
    ]))
    let quiz = Quiz(
      settings: settings,
      gameCenter: GameCenterFake(),
      randomSource: SplitMix64(seed: 1),
      practice: practice,
      now: { Self.today }
    )
    return Hub(quiz: quiz, practice: practice, settings: settings)
  }

  /// Right twelve days ago, then right again once due, which reaches the mastered box.
  private static func master(_ items: [PracticeItem], in record: inout PracticeRecord) {
    for item in items {
      record.recordAnswer(item, .right, at: days(-12), calendar: calendar)
      record.recordAnswer(item, .right, at: days(-8), calendar: calendar)
    }
  }

  private func review(in model: QuizHubModel) throws -> QuizHubModel.Row {
    try #require(model.recordSessions.first { $0.id == "quiz_review" })
  }

  private func mistakes(in model: QuizHubModel) throws -> QuizHubModel.Row {
    try #require(model.recordSessions.first { $0.id == "quiz_mistakes" })
  }

  @Test func reviewAndMistakesAreOffWithNothingToAsk() throws {
    let model = makeHub().model()

    #expect(try review(in: model).action == nil)
    #expect(try review(in: model).detail == L.PracticeSession.reviewEmpty)
    #expect(try mistakes(in: model).action == nil)
    #expect(try mistakes(in: model).detail == L.PracticeSession.mistakesEmpty)
  }

  @Test func reviewStartsOnceAnItemIsDueAndSaysWhenOneWillBe() throws {
    let hub = makeHub { record in
      record.recordAnswer(Self.key("tener", .yoPresente), .wrong, at: Self.today, calendar: Self.calendar)
    }

    let beforeDue = try review(in: hub.model())
    #expect(beforeDue.action == nil)
    #expect(beforeDue.detail == L.PracticeSession.reviewNextDue(days: 1))

    let due = try review(in: hub.model(at: Self.days(1)))
    #expect(due.action == .start(.recordSession(.review)))
    #expect(due.detail == L.PracticeSession.reviewCount(count: 1))

    let missed = try mistakes(in: hub.model())
    #expect(missed.action == .start(.recordSession(.mistakes)))
  }

  @Test func theSpeedRoundIsLockedBelowFiveMasteredItems() {
    let model = makeHub { Self.master(Array(Self.fiveItems.prefix(4)), in: &$0) }.model()

    #expect(model.speedRound.action == nil)
    #expect(model.speedRound.detail == L.SpeedRound.locked(needed: SpeedRound.minimumMasteredCount, mastered: 4))
  }

  @Test func theSpeedRoundOpensAtFiveMasteredItems() {
    let model = makeHub { Self.master(Self.fiveItems, in: &$0) }.model()

    #expect(model.speedRound.action == .start(.speedRound()))
    #expect(model.speedRound.detail == L.SpeedRound.description)
  }

  @Test func anUntakenChallengeStartsTodaysChallenge() {
    let model = makeHub().model()
    let key = DailyChallenge.Key(date: Self.today, level: .beginner, region: .spain)

    #expect(model.challenge.action == .start(.challenge(key)))
    #expect(model.challenge.id == "quiz_challenge")
    #expect(model.challenge.outcomes == nil)
  }

  @Test func aTakenChallengeOffersShare() {
    let hub = makeHub()
    let key = DailyChallenge.Key(date: Self.today, level: .beginner, region: .spain)
    let result = DailyChallengeResult(key: key, outcomes: [.right, .right, .secondTry, .wrong, .right])
    hub.practice.recordChallenge(result)

    let row = hub.model().challenge

    #expect(row.action == .shareChallenge(result))
    #expect(row.id == "quiz_challenge_share")
    #expect(row.outcomes == result.outcomes)
    #expect(row.detail == L.DailyChallenge.doneToday(result.pointsLine))
  }

  /// A hub drawn on the next day offers the next day's challenge, not the result of the one taken.
  @Test func theNextDayOffersTheNextChallenge() {
    let hub = makeHub()
    hub.practice.recordChallenge(DailyChallengeResult(key: DailyChallenge.Key(date: Self.today, level: .beginner, region: .spain), outcomes: [.right]))
    let tomorrow = Self.days(1)

    #expect(hub.model(at: tomorrow).challenge.action == .start(.challenge(DailyChallenge.Key(date: tomorrow, level: .beginner, region: .spain))))
  }

  @Test func masteryAndVerbModelsOpenLists() {
    let model = makeHub().model()

    #expect(model.mastery.action == .openMastery)
    #expect(model.modelPractice.action == .openModelPractice)
    #expect(model.mastery.action?.opensList == true)
    #expect(model.verbEssentials.action?.opensList == false)
  }

  @Test func theLastResultIsCountedInDaysFromTheModelsDate() {
    let hub = makeHub()
    hub.practice.recordResult(LastQuizResult(kind: .allVerbs, subject: nil, level: .beginner, score: 80, correctCount: 8, secondAttemptCount: 0, questionCount: 10, date: Self.today))

    #expect(hub.model().daysSinceLastResult(in: Self.calendar) == 0)
    #expect(hub.model(at: Self.days(2)).daysSinceLastResult(in: Self.calendar) == 2)
    // A clock set back does not make the last quiz tomorrow's.
    #expect(hub.model(at: Self.days(-1)).daysSinceLastResult(in: Self.calendar) == 0)
  }
}
