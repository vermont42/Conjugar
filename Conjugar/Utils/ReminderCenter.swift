//
//  ReminderCenter.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import UserNotifications

/// The calls `ReminderSchedulerReal` makes of the notification center. `ReminderCenterReal` is
/// the system's, and a test's own conformer completes the calls in the order the test chooses.
protocol ReminderCenter {
  func pendingIdentifiers() async -> [String]
  func removePending(_ identifiers: [String])
  func add(_ request: UNNotificationRequest) async
  func removeDelivered(_ identifiers: [String])
}
