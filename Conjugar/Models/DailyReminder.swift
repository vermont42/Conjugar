//
//  DailyReminder.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// Whether Conjugar reminds the learner each day to finish a daily session. Off by default:
/// notification permission is asked for only when the learner turns the reminder on.
enum DailyReminder: String, CaseIterable {
  case off
  case on

  var localizedDailyReminder: String {
    switch self {
    case .off:
      return L.DailyReminder.off
    case .on:
      return L.DailyReminder.on
    }
  }
}

/// One reminder to hand the system, fully worded, since a local notification's text is fixed when
/// it is scheduled.
struct ScheduledReminder: Equatable {
  let identifier: String
  let date: Date
  let title: String
  let body: String
}

/// Which reminders to schedule. Each day's reminder is its own notification rather than one that
/// repeats, so that each can say what that day will have due and whether its streak needs repair,
/// and so that a day whose session is done gets none.
enum DailyReminderPlan {
  static let identifierPrefix = "dailyReminder."
  /// Days ahead to schedule. A learner who does not open the app for two weeks stops being
  /// reminded, which seems kinder than reminding forever.
  static let dayCount = 14
  /// 18:00, in minutes after midnight.
  static let defaultMinutes = 18 * 60

  /// The reminders from `now` on, at `minutes` after midnight of each day, as the record and the
  /// streak would stand then were nothing more practiced. Today's is left out once its time has
  /// passed or its session is done. `asks` says which due items the daily session would ask, so
  /// that the count is of what that day's session holds, a round's length at most.
  static func reminders(
    record: PracticeRecord,
    streak: DailyStreak,
    minutes: Int,
    now: Date,
    asks: (PracticeItem) -> Bool,
    calendar: Calendar = .current
  ) -> [ScheduledReminder] {
    let today = calendar.startOfDay(for: now)
    return (0..<dayCount).compactMap { offset in
      guard let day = calendar.date(byAdding: .day, value: offset, to: today),
            let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
            date > now else {
        return nil
      }
      let status = streak.status(at: date, calendar: calendar)
      if case .active(_, isDoneToday: true) = status {
        return nil
      }
      return ScheduledReminder(
        identifier: identifier(for: date, calendar: calendar),
        date: date,
        title: L.DailyReminder.title,
        body: body(status: status, dueCount: min(record.dueItems(at: date).filter(asks).count, QuizScope.daily().questionCount))
      )
    }
  }

  /// The identifier of the reminder of `date`'s day, which names the day as the streak does.
  static func identifier(for date: Date, calendar: Calendar = .current) -> String {
    identifierPrefix + DailyStreak.dayKey(date, calendar: calendar)
  }

  private static func body(status: DailyStreak.Status, dueCount: Int) -> String {
    if case .repairable = status {
      return status.hubDetail
    }
    return dueCount > 0 ? L.DailyReminder.bodyDue(dueCount) : L.DailyReminder.body
  }

  /// Schedules the reminders anew, or none while the reminder is off. Called when the reminder's
  /// setting or time changes, when a daily session finishes, when the practice record is reset,
  /// and as the app becomes active or goes to the background, since what is due and the day
  /// itself have moved. The days are the practice store's, unless a test names a calendar.
  static func reschedule(
    with scheduler: ReminderScheduler,
    settings: Settings,
    practice: PracticeStore,
    now: Date = .now,
    calendar: Calendar? = nil
  ) {
    guard settings.dailyReminder == .on else {
      scheduler.schedule([])
      return
    }
    scheduler.schedule(reminders(
      record: practice.record,
      streak: practice.dailyStreak,
      minutes: settings.dailyReminderMinutes,
      now: now,
      asks: dailySessionAsks(settings: settings, practice: practice),
      calendar: calendar ?? practice.calendar
    ))
  }

  /// Whether the daily session would ask a due item: as the session draws it
  /// (`QuizDraw.dueQuestions`), in a cell the learner's level asks, in tú or vos and the region,
  /// and of a verb in the level's band.
  static func dailySessionAsks(settings: Settings, practice: PracticeStore) -> (PracticeItem) -> Bool {
    let level = settings.quizLevel
    let secondSingular: DisplayPersonNumber = settings.secondSingularQuiz == .tu ? .secondSingularTú : .secondSingularVos
    let region = settings.region
    let band = QuizScope.daily().band(level: level)
    return { item in
      QuizDraw.recordAsks(
        item,
        asks: { level.asks($0, secondSingular: secondSingular, region: region) },
        recordedVerbBand: band,
        missedCell: practice.missedCell(of: item)
      )
    }
  }
}

extension World {
  /// `DailyReminderPlan.reschedule` with this world's scheduler, settings, and record.
  func rescheduleReminders(now: Date = .now) {
    DailyReminderPlan.reschedule(with: reminderScheduler, settings: settings, practice: practice, now: now)
  }

  /// Settings' Reset Practice: the practice record and what `PracticeStore.reset()` forgets with
  /// it, the first opens that the review card's schedules start from, and the reminders, whose
  /// text and days counted on the record.
  func resetPractice(now: Date = .now) {
    practice.reset()
    learnerVerbs.forgetOpenHistory()
    rescheduleReminders(now: now)
  }
}
