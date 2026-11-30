//
//  QuizTestSupport.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What the quiz suites share: a learner's settings, a quiz with a store and a generator of its
//  own, a fixed calendar and day, a driver that answers each kind of question as the app's
//  learner would, and a reader of the signals a spy kept.
//

import Foundation
@testable import Conjugar

/// The suites' fixed calendar and day, so that no test compares a date read from the wall clock.
/// Gregorian in GMT, which has no daylight-saving change to move an hour across a day.
enum TestDate {
  static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }()

  /// Noon on 24 November 2026, in GMT: the suites' "today".
  static let today = date(2026, 11, 24)

  static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0, second: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)) ?? .distantPast
  }

  /// The same hour `days` calendar days before `date`.
  static func daysAgo(_ days: Int, from date: Date = today) -> Date {
    calendar.date(byAdding: .day, value: -days, to: date) ?? .distantPast
  }
}

/// A clock a test sets and moves.
@MainActor
final class TestClock {
  var now: Date

  init(_ now: Date = TestDate.today) {
    self.now = now
  }

  func advance(_ seconds: TimeInterval) {
    now = now.addingTimeInterval(seconds)
  }

  func advance(days: Int) {
    now = TestDate.calendar.date(byAdding: .day, value: days, to: now) ?? now
  }
}

@MainActor
extension Settings {
  /// A learner's settings, kept in a store of their own.
  static func test(
    level: QuizLevel = .beginner,
    region: Region = .spain,
    secondSingular: SecondSingularQuiz = .tu,
    clock: QuizClock? = nil
  ) -> Settings {
    var dictionary = [
      Settings.quizLevelKey: level.rawValue,
      Settings.regionKey: region.rawValue,
      Settings.secondSingularQuizKey: secondSingular.rawValue
    ]
    if let clock {
      dictionary[Settings.quizClockKey] = clock.rawValue
    }
    return Settings(getterSetter: GetterSetterFake(dictionary: dictionary))
  }
}

@MainActor
extension PracticeStore {
  /// An empty store of its own, counting days in `TestDate.calendar`.
  static func test() -> PracticeStore {
    PracticeStore(getterSetter: GetterSetterFake(), calendar: TestDate.calendar)
  }
}

extension Quiz {
  /// A quiz with a practice store of its own, so that its answers never reach `Current.practice`,
  /// a store of its own for the note of a quiz under way, so that a test that never quits leaves
  /// nothing in `Current.getterSetter`, and a generator of its own, so that what it draws does not
  /// depend on which tests ran before.
  /// A shuffling quiz draws from `SplitMix64(seed:)`; an unshuffled one from the fixed generator
  /// `Quiz` gives it. `settings` replaces the level, region, and tú or vos.
  static func test(
    level: QuizLevel = .beginner,
    region: Region = .spain,
    secondSingular: SecondSingularQuiz = .tu,
    settings: Settings? = nil,
    practice: PracticeStore = .test(),
    gameCenter: GameCenter = GameCenterFake(),
    seed: UInt64 = 1,
    shouldShuffle: Bool = true,
    reminderScheduler: ReminderScheduler? = nil,
    abandonment: GetterSetter = GetterSetterFake(),
    now: @escaping () -> Date = { TestDate.today }
  ) -> Quiz {
    Quiz(
      settings: settings ?? .test(level: level, region: region, secondSingular: secondSingular),
      gameCenter: gameCenter,
      shouldShuffle: shouldShuffle,
      randomSource: shouldShuffle ? SplitMix64(seed: seed) : nil,
      practice: practice,
      reminderScheduler: reminderScheduler,
      abandonment: abandonment,
      now: now
    )
  }

  /// The written answer to the question on screen as a learner types it, or "" for none.
  var rightAnswer: String {
    currentQuestion?.writtenAnswer?.lowercased() ?? ""
  }

  /// An answer no question accepts and no second attempt forgives.
  static let wrongAnswer = "zzzzzz"

  /// Picks the choice question's right sentence, or its other one, and continues past the reason
  /// that holds the card. Returns false, doing nothing, when the question on screen is no choice.
  /// A typed answer to a choice changes nothing, so a driver that types an answer to whatever is
  /// on screen chooses here first, as the app's learner would.
  @discardableResult
  func chooseIfAsked(rightly: Bool = true) -> Bool {
    guard quizState == .inProgress, !isHeld, let choice = currentQuestion?.choice else {
      return false
    }
    submitChoice(rightly ? choice.rightIndex : 1 - choice.rightIndex)
    continueAfterCorrection()
    return true
  }

  /// Answers the question on screen as the app's learner would: a choice by choosing, a Name the
  /// Form by naming its verb, tense, and person, and any other by typing into its field, which a
  /// sentence's frame completes. A wrong answer that earns a second attempt is followed by a
  /// different wrong one, and a correction that holds the question is continued past, so the quiz
  /// is left on its next question or finished. Returns the answer's result, nil for a choice.
  @discardableResult
  func answerAsked(rightly: Bool = true) -> ConjugationResult? {
    if isHeld {
      continueAfterCorrection()
      return nil
    }
    guard quizState == .inProgress, let question = currentQuestion else {
      return nil
    }
    if chooseIfAsked(rightly: rightly) {
      return nil
    }
    var result: ConjugationResult?
    if let recognition = question.recognition {
      if rightly, let cell = recognition.cells.first {
        result = processRecognition(RecognitionAnswer(infinitive: cell.verb, tense: cell.cell.tense, personNumber: cell.cell.personNumber))
      } else {
        let wrong = RecognitionAnswer(infinitive: Self.wrongAnswer, tense: .infinitivo, personNumber: .none)
        result = processRecognition(wrong) ?? processRecognition(RecognitionAnswer(infinitive: Self.wrongAnswer + "z", tense: .infinitivo, personNumber: .none))
      }
    } else if rightly {
      result = process(proposedAnswer: question.answer(filling: rightAnswer))
    } else {
      result = process(proposedAnswer: question.answer(filling: Self.wrongAnswer)) ?? process(proposedAnswer: question.answer(filling: Self.wrongAnswer + "z"))
    }
    if isHeld {
      continueAfterCorrection()
    }
    return result
  }

  /// Answers until the round on screen ends, rightly or wrongly, at most `limit` answers, so that
  /// a driver that cannot move the quiz on fails rather than loops.
  func finishRound(rightly: Bool = true, limit: Int = 200) {
    for _ in 0..<limit where quizState == .inProgress {
      answerAsked(rightly: rightly)
    }
  }
}

extension AnalyticsSpy {
  /// The parameters of each signal of `name` sent, in order.
  func parameters(of name: AnalyticsName) -> [[String: String]] {
    zip(signalNames, signalParameters).filter { $0.0 == name }.map(\.1)
  }
}
