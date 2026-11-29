//
//  PracticeStore.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import Observation

/// The app's view of `PracticeRecord` (`Current.practice`): it maps questions and lookups to
/// items, saves each change to the App Group's defaults, and answers in verbs for the review card.
/// It also keeps the last quiz's results, which the Quiz tab shows, the Speed Round's best, the
/// best ranked score at each level, and the daily session's streak.
/// Observable, so Settings' Reset Practice shows once there is something to reset.
@Observable
final class PracticeStore {
  private(set) var record: PracticeRecord
  private(set) var lastResult: LastQuizResult?
  /// The most right answers in one Speed Round, kept on the device and sent nowhere.
  private(set) var speedRoundBest: Int?
  /// The best ranked score at each level, by the level's raw value: the points of a default quiz's
  /// first ten questions, which the leaderboard takes. Kept on the device; the leaderboard is sent
  /// its own copy only while the learner is signed in to Game Center.
  private(set) var levelBests: [String: Int] = [:]
  /// The days a daily session was finished, kept on the device and sent nowhere but as a band.
  private(set) var dailyStreak = DailyStreak()
  /// The challenges taken, one result for each key, the earliest day first, kept on the device and
  /// sent nowhere. Reset Practice keeps them, since each is a day's result rather than part of the
  /// record. Forgetting one would let its challenge be taken again, so only the earliest days are
  /// dropped, and only beyond `DailyChallengeResult.keptCount`.
  private(set) var challengeResults: [DailyChallengeResult] = []
  /// When the review card was last dismissed before its reveal, which hides the card for the rest
  /// of that day and leaves its items due. Kept apart from the record, whose due dates Review and
  /// the daily session read.
  private var cardDismissal: Date?
  @ObservationIgnored private let getterSetter: GetterSetter
  /// The calendar the record's days and the streak's are counted in, which the reminders' plan
  /// shares. In the app it follows the device's, so that a change of time zone while the app is
  /// suspended moves the days at once.
  @ObservationIgnored let calendar: Calendar

  /// The verb the review card offers, and what to say about it.
  struct CardOffer: Equatable {
    let entry: VerbMapEntry
    /// The verb's key conjugations that are due, in the card's order, which a reveal moves up.
    let items: [PracticeItem]
    /// Whole days since a key conjugation of the verb was last looked up or answered.
    let daysSinceActivity: Int?
    /// Whether that was a lookup rather than a quiz answer.
    let wasLookedUp: Bool
  }

  /// `getterSetter` must be the store that holds `LearnerVerbs`, since the first launch with a
  /// practice record migrates the review card's schedules from it. A stored record that fails to
  /// decode is not a first launch: it is copied to `PracticeRecord.unreadableKey`, and the store
  /// starts empty rather than migrating again.
  init(getterSetter: GetterSetter, calendar: Calendar = .autoupdatingCurrent) {
    self.getterSetter = getterSetter
    self.calendar = calendar
    let stored = getterSetter.get(key: PracticeRecord.storageKey)
    if let decoded = stored.flatMap(PracticeRecord.init(json:)) {
      record = decoded
    } else if let stored {
      getterSetter.backUpUnreadable(stored, to: PracticeRecord.unreadableKey)
      record = PracticeRecord()
      save()
    } else {
      record = Self.migrated(from: getterSetter, calendar: calendar)
      save()
    }
    lastResult = getterSetter.get(key: LastQuizResult.storageKey).flatMap(LastQuizResult.init(json:))
    speedRoundBest = getterSetter.get(key: Self.speedRoundBestKey).flatMap { Int($0) }
    levelBests = getterSetter.get(key: Self.levelBestsKey)
      .flatMap { $0.data(using: .utf8) }
      .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) } ?? [:]
    dailyStreak = getterSetter.get(key: DailyStreak.storageKey).flatMap(DailyStreak.init(json:)) ?? DailyStreak()
    challengeResults = getterSetter.get(key: DailyChallengeResult.storageKey)
      .flatMap { $0.data(using: .utf8) }
      .flatMap { try? JSONDecoder().decode([DailyChallengeResult].self, from: $0) } ?? []
    cardDismissal = getterSetter.get(key: Self.cardDismissalKey)
      .flatMap { Double($0) }
      .map { Date(timeIntervalSinceReferenceDate: $0) }
  }

  static let speedRoundBestKey = "speedRoundBest"
  static let levelBestsKey = "levelBests"
  static let cardDismissalKey = "reviewCardDismissal"

  var isEmpty: Bool {
    record.isEmpty && lastResult == nil && speedRoundBest == nil && levelBests.isEmpty && dailyStreak.isEmpty
  }

  /// A round's results, as they appear: after Ten More, the session's so far.
  func recordResult(_ result: LastQuizResult) {
    lastResult = result
    if let json = result.json {
      getterSetter.set(key: LastQuizResult.storageKey, value: json)
    }
  }

  /// A finished Speed Round's right answers, kept when they beat the best. Returns whether they
  /// did. A round with none right sets no best.
  @discardableResult
  func recordSpeedRound(correctCount: Int) -> Bool {
    guard correctCount > (speedRoundBest ?? 0) else {
      return false
    }
    speedRoundBest = correctCount
    getterSetter.set(key: Self.speedRoundBestKey, value: "\(correctCount)")
    return true
  }

  func levelBest(at level: QuizLevel) -> Int? {
    levelBests[level.rawValue]
  }

  /// A ranked session's first-round score, kept when it beats the level's best. Returns whether it
  /// did. A score of 0 sets no best.
  @discardableResult
  func recordRankedScore(_ score: Int, level: QuizLevel) -> Bool {
    guard score > (levelBest(at: level) ?? 0) else {
      return false
    }
    levelBests[level.rawValue] = score
    if let data = try? JSONEncoder().encode(levelBests), let json = String(data: data, encoding: .utf8) {
      getterSetter.set(key: Self.levelBestsKey, value: json)
    }
    return true
  }

  /// A daily session was finished at `date`. Returns the streak it leaves.
  @discardableResult
  func recordDailySession(at date: Date = .now) -> DailyStreak.Status {
    dailyStreak.recordSession(at: date, calendar: calendar)
    if let json = dailyStreak.json {
      getterSetter.set(key: DailyStreak.storageKey, value: json)
    }
    return dailyStreak.status(at: date, calendar: calendar)
  }

  func streakStatus(at date: Date = .now) -> DailyStreak.Status {
    dailyStreak.status(at: date, calendar: calendar)
  }

  func challengeResult(for key: DailyChallenge.Key) -> DailyChallengeResult? {
    challengeResults.last { $0.key == key }
  }

  /// A challenge's result as it stands, which replaces the result kept for its key. Only the quiz
  /// that took the challenge records it, from its first answer on, since `Quiz.start` refuses a
  /// challenge already taken.
  func recordChallenge(_ result: DailyChallengeResult) {
    var results = challengeResults.filter { $0.key != result.key } + [result]
    // A stable sort, so that results of one day keep the order they were taken in.
    results = results.enumerated()
      .sorted { ($0.element.key.day, $0.offset) < ($1.element.key.day, $1.offset) }
      .map(\.element)
    challengeResults = Array(results.suffix(DailyChallengeResult.keptCount))
    if let data = try? JSONEncoder().encode(challengeResults), let json = String(data: data, encoding: .utf8) {
      getterSetter.set(key: DailyChallengeResult.storageKey, value: json)
    }
  }

  /// A quiz's final answer to a question, and how it was reached (`PracticeRecord.Answer`): a
  /// slip's repair moves the item as a right answer does, a diagnosis's repair as a wrong one, and
  /// only a right first answer that is no re-ask clears a miss. A right answer moves a key
  /// conjugation up only from a cell that shows it (`PracticeItem.mayRaise(_:of:in:)`).
  func recordAnswer(to question: QuizQuestion, _ answer: PracticeRecord.Answer, at date: Date = .now) {
    guard let exercise = PracticeItem.exercise(by: question) else {
      return
    }
    record.recordAnswer(exercise.item, answer, mayRaise: exercise.mayRaise, cell: exercise.cell, at: date, calendar: calendar)
    save()
  }

  /// The cell of the item's miss that stands, which a review asks again, nil when none does.
  func missedCell(of item: PracticeItem) -> PracticeRecord.Cell? {
    record.missedCell(of: item)
  }

  /// A verb page was opened. `restarts` sends the verb's key conjugations back to the first box,
  /// which only a search does (`VerbDestination.restartsPractice`). Otherwise only those not yet
  /// in the record enter it.
  func recordLookup(_ infinitive: String, restarts: Bool, at date: Date = .now) {
    let items = PracticeItem.keyConjugations(of: infinitive)
    guard !items.isEmpty else {
      return
    }
    record.recordLookup(items, at: date, restarts: restarts, calendar: calendar)
    save()
  }

  /// The items due at `date`, the longest overdue first.
  func dueItems(at date: Date = .now) -> [PracticeItem] {
    record.dueItems(at: date)
  }

  /// Whole days from `date` to the next item of `included` to fall due, 1 for tomorrow. Nil when
  /// no such item in the record waits.
  func daysUntilNextDue(at date: Date = .now, of included: (PracticeItem) -> Bool = { _ in true }) -> Int? {
    record.nextDue(after: date, of: included).flatMap { PracticeRecord.daysBetween(date, and: $0, calendar: calendar) }
  }

  /// The items whose last answer was wrong, the most recently missed first.
  func missedItems() -> [PracticeItem] {
    record.missedItems()
  }

  /// The irregular verb whose key conjugation is longest overdue, with each of its due key
  /// conjugations, since the card shows all four. Nil on a day the card was dismissed.
  func cardOffer(at date: Date = .now) -> CardOffer? {
    if let cardDismissal, calendar.isDate(cardDismissal, inSameDayAs: date) {
      return nil
    }
    let due = record.dueItems(at: date)
    guard let infinitive = due.lazy.compactMap(\.infinitive).first(where: PracticeItem.isReviewable),
          let entry = VerbMap.shared.entry(for: infinitive) else {
      return nil
    }
    let items = PracticeItem.Key.allCases
      .map { PracticeItem.keyConjugation(infinitive: infinitive, key: $0) }
      .filter(due.contains)
    let entries = PracticeItem.Key.allCases.compactMap { key in
      record.entry(for: .keyConjugation(infinitive: infinitive, key: key))
    }
    let latest = entries.max { ($0.lastActivity ?? .distantPast) < ($1.lastActivity ?? .distantPast) }
    return CardOffer(
      entry: entry,
      items: items,
      daysSinceActivity: latest?.lastActivity.flatMap { PracticeRecord.daysBetween($0, and: date, calendar: calendar) },
      wasLookedUp: latest?.wasLastLookedUp ?? true
    )
  }

  func recordReview(_ offer: CardOffer, at date: Date = .now) {
    record.recordReview(offer.items, at: date, calendar: calendar)
    save()
  }

  /// The review card was dismissed before its reveal. That is no review, so the items stay due
  /// for Review and the daily session, and the card offers nothing more that day.
  func dismissCard(at date: Date = .now) {
    cardDismissal = date
    getterSetter.set(key: Self.cardDismissalKey, value: "\(date.timeIntervalSinceReferenceDate)")
  }

  /// Settings' Reset Practice, which forgets the last quiz's results, the Speed Round's best, the
  /// level bests, and the daily streak too, and keeps the challenges' results. The record is saved empty rather than removed, so that
  /// the next launch does not migrate the old schedules again. `GetterSetter` cannot remove a key,
  /// so the last result, the bests, and the streak are saved as empty strings, which read as none.
  func reset() {
    record.reset()
    save()
    lastResult = nil
    getterSetter.set(key: LastQuizResult.storageKey, value: "")
    speedRoundBest = nil
    getterSetter.set(key: Self.speedRoundBestKey, value: "")
    levelBests = [:]
    getterSetter.set(key: Self.levelBestsKey, value: "")
    dailyStreak = DailyStreak()
    getterSetter.set(key: DailyStreak.storageKey, value: "")
  }

  private func save() {
    if let json = record.json {
      getterSetter.set(key: PracticeRecord.storageKey, value: json)
    }
  }

  /// Before the practice record, `LearnerVerbs.Entry.review` kept one review schedule per
  /// irregular verb, and an entry with no schedule, which predates that field, counts as looked up
  /// on its last open. Each irregular verb's schedule becomes its key conjugations' schedule. A
  /// regular verb never had one.
  private static func migrated(from getterSetter: GetterSetter, calendar: Calendar) -> PracticeRecord {
    var record = PracticeRecord()
    guard let json = getterSetter.get(key: LearnerVerbs.storageKey),
          let data = json.data(using: .utf8),
          let legacy = try? JSONDecoder().decode(LegacyLearnerVerbs.self, from: data) else {
      return record
    }
    for entry in legacy.entries.values {
      guard let schedule = entry.review ?? entry.lastOpened.map({ ReviewSchedule.start(at: $0, calendar: calendar) }) else {
        continue
      }
      for item in PracticeItem.keyConjugations(of: entry.infinitive) {
        record.adopt(item, schedule: schedule, lastLookedUp: entry.lastOpened)
      }
    }
    return record
  }

  /// The fields of a `LearnerVerbs` record that the migration reads. Decoding ignores the rest.
  private struct LegacyLearnerVerbs: Decodable {
    struct Entry: Decodable {
      let infinitive: String
      let lastOpened: Date?
      let review: ReviewSchedule?
    }

    let entries: [String: Entry]
  }
}
