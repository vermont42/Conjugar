//
//  ReminderSchedulerReal.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import UserNotifications

/// Schedules the daily reminders as local notifications. Each carries the link that starts a daily
/// session, which `ReminderNotificationDelegate` opens when the reminder is tapped.
final class ReminderSchedulerReal: ReminderScheduler {
  nonisolated static let deeplinkKey = "deeplink"

  private let center: ReminderCenter
  /// The last call's work. Each call's waits for the one before, since a call awaits the center
  /// between fetching, removing, and adding, and two at once could interleave, an older plan's
  /// reminders landing after a newer plan removed them.
  private var scheduling: Task<Void, Never>?
  /// Counts the calls, so that a call superseded before its turn does nothing.
  private var generation = 0

  init(center: ReminderCenter = ReminderCenterReal()) {
    self.center = center
  }

  func requestAuthorization() async -> Bool {
    (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
  }

  func isAuthorized() async -> Bool {
    let settings = await UNUserNotificationCenter.current().notificationSettings()
    switch settings.authorizationStatus {
    case .authorized, .ephemeral, .provisional:
      return true
    case .denied, .notDetermined:
      return false
    @unknown default:
      return false
    }
  }

  func schedule(_ reminders: [ScheduledReminder]) {
    let link = URL.dailySessionDeeplink(source: .reminder)?.absoluteString ?? ""
    let requests = reminders.map { reminder in
      let content = UNMutableNotificationContent()
      content.title = reminder.title
      content.body = reminder.body
      content.sound = .default
      content.userInfo = [Self.deeplinkKey: link]
      let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
      return UNNotificationRequest(
        identifier: reminder.identifier,
        content: content,
        trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
      )
    }
    generation += 1
    let call = generation
    let previous = scheduling
    let center = center
    scheduling = Task {
      await previous?.value
      // A newer call replaces everything this one would schedule.
      guard call == generation else {
        return
      }
      let pending = await center.pendingIdentifiers()
        .filter { $0.hasPrefix(DailyReminderPlan.identifierPrefix) }
      center.removePending(pending)
      for request in requests {
        await center.add(request)
      }
    }
  }

  func removeDelivered(_ identifiers: [String]) {
    center.removeDelivered(identifiers)
  }

  /// Returns once every call so far has reached the center, for tests.
  func finishScheduling() async {
    await scheduling?.value
  }
}
