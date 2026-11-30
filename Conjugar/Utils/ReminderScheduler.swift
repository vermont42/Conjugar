//
//  ReminderScheduler.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

protocol ReminderScheduler {
  /// Asks for permission to notify, which the system asks the learner only once. False when it was
  /// refused, now or before.
  func requestAuthorization() async -> Bool
  /// Whether notifications are allowed, which the learner can change in the Settings app.
  func isAuthorized() async -> Bool
  /// Replaces every scheduled reminder with these.
  func schedule(_ reminders: [ScheduledReminder])
  /// Takes reminders already shown out of Notification Center, as a finished session does with
  /// its day's.
  func removeDelivered(_ identifiers: [String])
}
