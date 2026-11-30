//
//  PracticeRecord.swift
//  Conjugar
//
//  Shared between the app and the ConjugarWidget extension.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// What one quiz answer exercises, and what the review ladder schedules. A question whose cell is
/// irregular exercises one of its verb's key conjugations, the stem the cell is built on (tenga
/// exercises tengo). A question whose cell is regular exercises a pattern, a tense, a person, and
/// an ending that every verb regular in that cell shares, since a learner who can write hablaba
/// can write cantaba. The app decides which question maps to which item
/// (`PracticeItemMapping.swift`). This file only names items and needs no verb map, so the widget,
/// which has none, could read the record. Today it does not; it reads the snapshot the app writes.
nonisolated enum PracticeItem: Hashable, Sendable {
  // Semantic ordering: the order the key conjugations are shown in.
  /// The four key conjugations: tengo · tuve · tendré · tenido.
  enum Key: String, CaseIterable, Sendable {
    case yoPresente = "yo_presente"
    case yoPretérito = "yo_preterito"
    case yoFuturo = "yo_futuro"
    case participio
  }

  /// `infinitive` is bare, as the verb map keys it (arrepentir, not arrepentirse).
  case keyConjugation(infinitive: String, key: Key)
  /// `tenseKey` is the tense's permanent key (`CustomQuiz.key(for:)`), `person` a
  /// `DisplayPersonNumber` raw value, nil for the gerundio and participio, and `ending` ar, er, or
  /// ir.
  case pattern(tenseKey: String, person: String?, ending: String)

  static let endings = ["ar", "er", "ir"]

  /// The item's permanent name in the stored record: `key:tener:yo_presente` or
  /// `pattern:imperfecto_de_indicativo:fs:er`. Changing it would orphan every learner's schedule
  /// for the item.
  var key: String {
    switch self {
    case let .keyConjugation(infinitive, key):
      return [Self.keyConjugationPrefix, infinitive, key.rawValue].joined(separator: Self.separator)
    case let .pattern(tenseKey, person, ending):
      return ([Self.patternPrefix, tenseKey] + (person.map { [$0] } ?? []) + [ending]).joined(separator: Self.separator)
    }
  }

  init?(key: String) {
    let parts = key.components(separatedBy: Self.separator)
    switch parts.first {
    case Self.keyConjugationPrefix:
      guard parts.count == 3, !parts[1].isEmpty, let conjugation = Key(rawValue: parts[2]) else {
        return nil
      }
      self = .keyConjugation(infinitive: parts[1], key: conjugation)
    case Self.patternPrefix:
      guard parts.count == 3 || parts.count == 4, !parts[1].isEmpty, let ending = parts.last, Self.endings.contains(ending) else {
        return nil
      }
      self = .pattern(tenseKey: parts[1], person: parts.count == 4 ? parts[2] : nil, ending: ending)
    default:
      return nil
    }
  }

  /// A key conjugation's verb. Nil for a pattern.
  var infinitive: String? {
    if case let .keyConjugation(infinitive, _) = self {
      return infinitive
    }
    return nil
  }

  private static let separator = ":"
  private static let keyConjugationPrefix = "key"
  private static let patternPrefix = "pattern"
}

/// The learner's practice record: a box and a due date for each item a quiz answer, a lookup, or
/// the review card has touched, and how the last answer went. It is kept in the App Group's shared
/// defaults and is never sent itself. Only the progress of the achievements figured from it, such
/// as how many patterns are mastered, goes to Game Center, and only while the learner is signed in.
/// Only the app reads it: the reminders are scheduled from the app, and the widget reads the
/// snapshot that `WidgetSnapshotWriter` writes.
nonisolated struct PracticeRecord: Codable, Equatable, Sendable {
  // A field added later must be optional. Synthesized decoding ignores a default value and
  // requires the key, so any other field would fail to decode every record written before it,
  // and the learner's practice would silently vanish.
  struct Entry: Codable, Equatable, Sendable {
    var schedule: ReviewSchedule
    var lastAnswered: Date?
    /// Whether the item stands missed, which Practice My Mistakes reads: false after a wrong
    /// answer or a repaired diagnosis, true after a right first answer, and left as it was by a
    /// re-ask or a slip's repair.
    var lastAnswerWasRight: Bool?
    var lastLookedUp: Date?
    /// The cell of the miss that stands, which a review asks again. Nil once a right first answer
    /// clears the miss.
    var lastMissedCell: Cell?

    /// The later of the last answer and the last lookup.
    var lastActivity: Date? {
      [lastAnswered, lastLookedUp].compactMap { $0 }.max()
    }

    /// Whether the last thing to touch the item was a lookup rather than an answer.
    var wasLastLookedUp: Bool {
      guard let lastLookedUp else {
        return false
      }
      return lastAnswered.map { lastLookedUp >= $0 } ?? true
    }
  }

  /// A cell a quiz asked, in the record's permanent names: one key conjugation stands for dozens
  /// of cells, and a review of a miss on tengas should ask tengas, not tengo.
  struct Cell: Codable, Equatable, Sendable {
    /// The tense's permanent key, as a pattern's (`PracticeItem.tenseKey(for:)`).
    let tense: String
    /// A `DisplayPersonNumber` raw value, nil for the gerundio and participio.
    let person: String?
    /// The verb asked, for a pattern, whose verb the item does not name: pensar for pensamos,
    /// whose stem does not change there. Nil for a key conjugation.
    let verb: String?
  }

  /// How a quiz's final answer to a question was reached, which decides what it does to the item.
  enum Answer: Sendable {
    /// Right at the first attempt: the item moves up if due, and a miss is cleared.
    case right
    /// The item starts over and stands missed.
    case wrong
    /// Right at the second attempt after a typing slip: the item moves up if due, since a letter
    /// was all that stood in the way, but a miss stands.
    case repairedSlip
    /// Right at the second attempt after the quiz named the error: the item starts over and stands
    /// missed, since the learner was told what was wrong.
    case repairedDiagnosis
    /// Right at a re-ask of a question missed in the session, whose answer was just shown: the
    /// item keeps its place, and the miss stands.
    case rightReask
  }

  static let storageKey = "practiceRecord"
  /// Where `PracticeStore` copies a stored record that fails to decode, before anything
  /// overwrites it, as `PracticeStore.unreadableKey(for:)` names the copy of every value it keeps.
  static let unreadableKey = "practiceRecordUnreadable"

  /// Keyed by `PracticeItem.key`.
  private(set) var entries: [String: Entry] = [:]

  init() {}

  init?(json: String) {
    guard
      let data = json.data(using: .utf8),
      let decoded = try? JSONDecoder().decode(PracticeRecord.self, from: data)
    else {
      return nil
    }
    self = decoded
  }

  var json: String? {
    guard let data = try? JSONEncoder().encode(self) else {
      return nil
    }
    return String(data: data, encoding: .utf8)
  }

  var isEmpty: Bool {
    entries.isEmpty
  }

  func entry(for item: PracticeItem) -> Entry? {
    entries[item.key]
  }

  /// A quiz's answer, recorded as it is given, so that a quiz quit after six questions has still
  /// practiced six. `mayRaise` false is a right answer in a cell that does not show what the item
  /// shows (tienes for tengo), which moves nothing up: an item it enters waits in the first box.
  /// `cell` is the cell asked, which a wrong answer remembers.
  mutating func recordAnswer(
    _ item: PracticeItem,
    _ answer: Answer,
    mayRaise: Bool = true,
    cell: Cell? = nil,
    at date: Date,
    calendar: Calendar = .current
  ) {
    let existing = entries[item.key]
    var entry = existing ?? Entry(schedule: .new(at: date))
    switch answer {
    case .wrong, .repairedDiagnosis:
      entry.schedule = .start(at: date, calendar: calendar)
      entry.lastAnswerWasRight = false
      entry.lastMissedCell = cell
    case .right, .repairedSlip:
      if mayRaise {
        entry.schedule = entry.schedule.answered(correctly: true, at: date, calendar: calendar)
      } else if existing == nil {
        entry.schedule = .start(at: date, calendar: calendar)
      }
      if answer == .right {
        entry.lastAnswerWasRight = true
        entry.lastMissedCell = nil
      }
    case .rightReask:
      if existing == nil {
        entry.schedule = .start(at: date, calendar: calendar)
      }
    }
    entry.lastAnswered = date
    entries[item.key] = entry
  }

  /// The cell of the item's miss that stands, nil when none does.
  func missedCell(of item: PracticeItem) -> Cell? {
    guard let entry = entries[item.key], entry.lastAnswerWasRight == false else {
      return nil
    }
    return entry.lastMissedCell
  }

  /// A verb page was opened. An item not yet in the record enters the first box. With `restarts`,
  /// for a verb the learner had to search for, which suggests it was forgotten (Leitner's wrong
  /// answer), an item already there goes back to the first box too. Without it, as for a verb
  /// reached from a correction, a model, or the widget, which says nothing of what the learner
  /// remembers, the item keeps its place.
  mutating func recordLookup(_ items: [PracticeItem], at date: Date, restarts: Bool, calendar: Calendar = .current) {
    for item in items {
      var entry = entries[item.key] ?? Entry(schedule: .start(at: date, calendar: calendar))
      if restarts {
        entry.schedule = .start(at: date, calendar: calendar)
      }
      entry.lastLookedUp = date
      entries[item.key] = entry
    }
  }

  /// The review card's conjugations were revealed (`ReviewSchedule.revealed(at:calendar:)`), which
  /// moves each due item to the second box at most. An item not yet due keeps its place.
  mutating func recordReview(_ items: [PracticeItem], at date: Date, calendar: Calendar = .current) {
    updateDue(items, at: date) { $0.revealed(at: date, calendar: calendar) }
  }

  /// The items due at `date`, the longest overdue first. Equal due dates fall back to the key, so
  /// the order never depends on the dictionary's.
  func dueItems(at date: Date) -> [PracticeItem] {
    let due: [(key: String, due: Date)] = entries.compactMap { key, entry in
      entry.schedule.isDue(at: date) ? (key, entry.schedule.due) : nil
    }
    return due
      .sorted { lhs, rhs in
        lhs.due != rhs.due ? lhs.due < rhs.due : lhs.key < rhs.key
      }
      .compactMap { PracticeItem(key: $0.key) }
  }

  /// The items that stand missed, the most recently answered first. An item leaves the list once
  /// answered right at the first attempt, in a later question or in My Mistakes, and not by the
  /// re-ask that follows the miss or by a repaired second attempt.
  func missedItems() -> [PracticeItem] {
    let missed: [(key: String, answered: Date)] = entries.compactMap { key, entry in
      guard entry.lastAnswerWasRight == false, let answered = entry.lastAnswered else {
        return nil
      }
      return (key, answered)
    }
    return missed
      .sorted { lhs, rhs in
        lhs.answered != rhs.answered ? lhs.answered > rhs.answered : lhs.key < rhs.key
      }
      .compactMap { PracticeItem(key: $0.key) }
  }

  /// The earliest due date after `date` of the items `included` takes, for saying when a review
  /// will next have something to ask.
  func nextDue(after date: Date, of included: (PracticeItem) -> Bool = { _ in true }) -> Date? {
    entries
      .filter { $0.value.schedule.due > date && PracticeItem(key: $0.key).map(included) == true }
      .map(\.value.schedule.due)
      .min()
  }

  /// Whole days from `earlier` to `date`, counted by the calendar: 1 for yesterday.
  static func daysBetween(_ earlier: Date, and date: Date, calendar: Calendar = .current) -> Int? {
    calendar.dateComponents([.day], from: calendar.startOfDay(for: earlier), to: calendar.startOfDay(for: date)).day
  }

  mutating func reset() {
    entries = [:]
  }

  /// Folds in a schedule from before the record existed, which only the migration uses.
  mutating func adopt(_ item: PracticeItem, schedule: ReviewSchedule, lastLookedUp: Date?) {
    entries[item.key] = Entry(schedule: schedule, lastLookedUp: lastLookedUp)
  }

  private mutating func updateDue(_ items: [PracticeItem], at date: Date, _ change: (ReviewSchedule) -> ReviewSchedule) {
    for item in items {
      guard var entry = entries[item.key], entry.schedule.isDue(at: date) else {
        continue
      }
      entry.schedule = change(entry.schedule)
      entries[item.key] = entry
    }
  }
}
