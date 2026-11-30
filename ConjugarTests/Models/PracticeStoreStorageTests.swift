//
//  PracticeStoreStorageTests.swift
//  ConjugarTests
//
//  What the practice store keeps on the device: today's stored format of each value, pinned; a
//  value that fails to decode, copied aside before anything saves over it; and Reset Practice,
//  which erases those copies but the challenges'. MainActor because the store is.
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct PracticeStoreStorageTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    return calendar
  }()

  private func date(_ day: Int) -> Date {
    Self.calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12)) ?? .distantPast
  }

  private func store(_ getterSetter: GetterSetter) -> PracticeStore {
    PracticeStore(getterSetter: getterSetter, calendar: Self.calendar)
  }

  /// Every key the store writes, written out, since the keys are part of the stored format too.
  nonisolated private static let keys = [
    "practiceRecord", "lastQuizResult", "speedRoundBest", "levelBests", "dailyStreak", "dailyChallengeResults", "reviewCardDismissal"
  ]

  /// Written by the store on 2026-11-29. Dates are seconds since 2001-01-01 UTC, `JSONEncoder`'s
  /// default: 815227200 is 2026-11-01 at noon. The record holds a wrong answer with its cell and a
  /// lookup of tener, whose yo pretérito fell due at the start of 2026-11-03.
  private static let pinnedFormat: [String: String] = [
    "practiceRecord": #"{"entries":{"pattern:imperfecto_de_indicativo:fs:er":{"lastMissedCell":{"tense":"imperfecto_de_indicativo","person":"fs","verb":"comer"},"schedule":{"box":0,"due":815270400},"lastAnswered":815227200,"lastAnswerWasRight":false},"key:tener:yo_preterito":{"schedule":{"box":0,"due":815356800},"lastLookedUp":815313600}}}"#,
    "lastQuizResult": #"{"date":815486400,"score":30,"secondAttemptCount":0,"questionCount":5,"levelKey":"beginner","correctCount":3,"kind":"daily"}"#,
    "speedRoundBest": "12",
    "levelBests": #"{"beginner":40}"#,
    "dailyStreak": #"{"sessions":{"2026-11-03":1}}"#,
    "dailyChallengeResults": #"[{"key":{"regionKey":"spain","levelKey":"elementary","day":"2026-11-04"},"outcomes":["right","secondTry","wrong"]}]"#,
    "reviewCardDismissal": "815572800"
  ]

  @Test func theKeysAreTheStoresOwn() {
    #expect(Set(Self.keys) == Set(PracticeStore.valueKeys + [PracticeRecord.storageKey]))
    #expect(Set(Self.pinnedFormat.keys) == Set(Self.keys))
  }

  /// A change that stops a value decoding, such as a new field that is not optional, fails here
  /// rather than emptying a learner's record.
  @Test func todaysStoredFormatDecodes() {
    let getterSetter = GetterSetterFake(dictionary: Self.pinnedFormat)
    let practice = store(getterSetter)

    var record = PracticeRecord()
    let imperfecto = PracticeItem.pattern(tenseKey: "imperfecto_de_indicativo", person: "fs", ending: "er")
    let cell = PracticeRecord.Cell(tense: "imperfecto_de_indicativo", person: "fs", verb: "comer")
    record.recordAnswer(imperfecto, .wrong, cell: cell, at: date(1), calendar: Self.calendar)
    record.recordLookup([.keyConjugation(infinitive: "tener", key: .yoPretérito)], at: date(2), restarts: true, calendar: Self.calendar)
    #expect(practice.record == record)
    #expect(practice.lastResult == LastQuizResult(kind: .daily, level: .beginner, score: 30, correctCount: 3, secondAttemptCount: 0, questionCount: 5, date: date(4)))
    #expect(practice.speedRoundBest == 12)
    #expect(practice.levelBest(at: .beginner) == 40)
    var streak = DailyStreak()
    streak.recordSession(at: date(3), calendar: Self.calendar)
    #expect(practice.dailyStreak == streak)
    let key = DailyChallenge.Key(day: "2026-11-04", level: .elementary, region: .spain)
    #expect(practice.challengeResults == [DailyChallengeResult(key: key, outcomes: [.right, .secondTry, .wrong])])
    // Dismissed on the 5th, so the card offers tener again only on the 6th.
    #expect(practice.cardOffer(at: date(5)) == nil)
    #expect(practice.cardOffer(at: date(6))?.entry.infinitive == "tener")
    #expect(!getterSetter.dictionary.keys.contains { $0.hasSuffix("Unreadable") })
  }

  /// The dismissal was once written as a number's text, which still reads.
  @Test func aDismissalWrittenAsTextStillDecodes() {
    var format = Self.pinnedFormat
    format["reviewCardDismissal"] = "815572800.0"
    let practice = store(GetterSetterFake(dictionary: format))
    #expect(practice.cardOffer(at: date(5)) == nil)
    #expect(practice.cardOffer(at: date(6)) != nil)
  }

  /// A value that a later build cannot read must not be lost when the next save writes over it,
  /// so its bytes are copied to a second key first.
  @Test(arguments: keys)
  func aValueThatFailsToDecodeIsBackedUpBeforeAnythingSavesOverIt(key: String) throws {
    let malformed = #"{"aFieldNoBuildWrote": true}"#
    let getterSetter = GetterSetterFake(dictionary: [key: malformed])
    let practice = store(getterSetter)
    #expect(getterSetter.get(key: "\(key)Unreadable") == malformed)

    practice.recordLookup("tener", restarts: true, at: date(1))
    practice.recordResult(LastQuizResult(kind: .daily, level: .beginner, score: 10, correctCount: 1, secondAttemptCount: 0, questionCount: 1, date: date(1)))
    practice.recordSpeedRound(correctCount: 3)
    practice.recordRankedScore(10, level: .beginner)
    practice.recordDailySession(at: date(1))
    practice.recordChallenge(DailyChallengeResult(key: DailyChallenge.Key(day: "2026-11-01", level: .beginner, region: .spain), outcomes: [.right]))
    practice.dismissCard(at: date(1))
    #expect(getterSetter.get(key: key) != malformed)
    #expect(getterSetter.get(key: "\(key)Unreadable") == malformed)

    _ = store(getterSetter)
    #expect(getterSetter.get(key: "\(key)Unreadable") == malformed, "A readable value leaves the copy as it was.")
  }

  @Test func whatDecodesIsNotBackedUp() {
    let getterSetter = GetterSetterFake()
    let practice = store(getterSetter)
    practice.recordLookup("tener", restarts: true, at: date(1))
    practice.recordDailySession(at: date(1))
    practice.recordSpeedRound(correctCount: 3)
    practice.reset()
    _ = store(getterSetter)
    #expect(!getterSetter.dictionary.keys.contains { $0.hasSuffix("Unreadable") })
  }

  /// A copy is an older form of what Reset Practice erases. Reset Practice keeps the challenges'
  /// results, so it keeps their copy too.
  @Test func aResetErasesEveryCopyButTheChallenges() {
    let getterSetter = GetterSetterFake(dictionary: Dictionary(uniqueKeysWithValues: Self.keys.map { ($0, "[") }))
    let practice = store(getterSetter)
    #expect(Self.keys.allSatisfy { getterSetter.get(key: "\($0)Unreadable") == "[" })

    practice.reset()

    let kept = getterSetter.dictionary.filter { $0.key.hasSuffix("Unreadable") && !$0.value.isEmpty }
    #expect(kept == ["dailyChallengeResultsUnreadable": "["])
  }
}
