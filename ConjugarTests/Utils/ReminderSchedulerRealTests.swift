//
//  ReminderSchedulerRealTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  The real reminder scheduler against a notification center whose calls finish when the test
//  says, so that two plans scheduled in quick succession can be made to overlap.
//

import Foundation
import Testing
import UserNotifications
@testable import Conjugar

/// A notification center in memory whose first `add` waits until the test releases it, as a slow
/// system call would.
@MainActor
private final class ReminderCenterGated: ReminderCenter {
  private(set) var pending: [String] = []
  private(set) var delivered: [String] = ["dailyReminder.2026-11-23", "other"]
  private var gate: CheckedContinuation<Void, Never>?
  private var isGateUsed = false

  var isWaiting: Bool {
    gate != nil
  }

  func release() {
    gate?.resume()
    gate = nil
  }

  func pendingIdentifiers() async -> [String] {
    pending
  }

  func removePending(_ identifiers: [String]) {
    pending.removeAll { identifiers.contains($0) }
  }

  func add(_ request: UNNotificationRequest) async {
    if !isGateUsed {
      isGateUsed = true
      await withCheckedContinuation { gate = $0 }
    }
    pending.append(request.identifier)
  }

  func removeDelivered(_ identifiers: [String]) {
    delivered.removeAll { identifiers.contains($0) }
  }
}

@MainActor
struct ReminderSchedulerRealTests {
  private static func reminders(_ days: [Int]) -> [ScheduledReminder] {
    days.map { day in
      ScheduledReminder(
        identifier: "dailyReminder.2026-11-\(day)",
        date: Date(timeIntervalSinceReferenceDate: 816_000_000 + Double(day) * 86_400),
        title: "Title",
        body: "Body"
      )
    }
  }

  /// The first plan's add is held while the second is scheduled. Only the second plan's requests
  /// are left, since the second waits for the first rather than running beside it.
  @Test func twoPlansInQuickSuccessionLeaveOnlyTheSecondsRequests() async {
    let center = ReminderCenterGated()
    let scheduler = ReminderSchedulerReal(center: center)

    scheduler.schedule(Self.reminders([24, 25]))
    while !center.isWaiting {
      await Task.yield()
    }
    scheduler.schedule(Self.reminders([26, 27, 28]))
    // Room for the second plan to run, were it not waiting.
    for _ in 0..<50 {
      await Task.yield()
    }
    center.release()
    await scheduler.finishScheduling()
    // Room for the first plan's adds to land last, were the plans running side by side.
    for _ in 0..<50 {
      await Task.yield()
    }

    #expect(center.pending == ["dailyReminder.2026-11-26", "dailyReminder.2026-11-27", "dailyReminder.2026-11-28"])
  }

  @Test func aDeliveredReminderIsRemovedByName() {
    let center = ReminderCenterGated()
    let scheduler = ReminderSchedulerReal(center: center)

    scheduler.removeDelivered(["dailyReminder.2026-11-23"])

    #expect(center.delivered == ["other"])
  }
}
