//
//  ReminderCenterReal.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import UserNotifications

/// The system's notification center, as `ReminderCenter` calls it.
final class ReminderCenterReal: ReminderCenter {
  private var center: UNUserNotificationCenter {
    UNUserNotificationCenter.current()
  }

  func pendingIdentifiers() async -> [String] {
    await center.pendingNotificationRequests().map(\.identifier)
  }

  func removePending(_ identifiers: [String]) {
    center.removePendingNotificationRequests(withIdentifiers: identifiers)
  }

  func add(_ request: UNNotificationRequest) async {
    try? await center.add(request)
  }

  func removeDelivered(_ identifiers: [String]) {
    center.removeDeliveredNotifications(withIdentifiers: identifiers)
  }
}
