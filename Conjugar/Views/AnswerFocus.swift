//
//  AnswerFocus.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// Gives the quiz's answer field the keyboard once it can take it. A request clears the focus
/// state at once and sets it after a pause, if the question still wants it: a field that took or
/// lost the keyboard without telling the state (Return resigns it while the state can still read
/// true, and a pop gives it back while the state reads false) only answers a state that changes.
/// Each request cancels the one still waiting, so that none lands on a later question.
struct AnswerFocus {
  private var task: Task<Void, Never>?

  /// The keyboard now, for a field already on screen.
  mutating func focus(_ isFocused: FocusState<Bool>.Binding) {
    task?.cancel()
    isFocused.wrappedValue = true
  }

  mutating func release(_ isFocused: FocusState<Bool>.Binding) {
    task?.cancel()
    isFocused.wrappedValue = false
  }

  /// Clears the state, waits `delay`, or only for the next turn of the run loop when it is nil,
  /// and focuses the field if `canFocus` still holds. `settles` clears the state once more and
  /// waits a moment before focusing, for a field coming back on screen.
  mutating func request(
    _ isFocused: FocusState<Bool>.Binding,
    after delay: Duration? = nil,
    settles: Bool = false,
    when canFocus: @escaping @MainActor () -> Bool
  ) {
    task?.cancel()
    isFocused.wrappedValue = false
    task = Task { @MainActor in
      if let delay {
        try? await Task.sleep(for: delay)
      }
      guard !Task.isCancelled, canFocus() else {
        return
      }
      if settles {
        isFocused.wrappedValue = false
        try? await Task.sleep(for: Self.settleDelay)
        guard !Task.isCancelled, canFocus() else {
          return
        }
      }
      isFocused.wrappedValue = true
    }
  }

  /// The pause after which a field that has just appeared takes the keyboard.
  static let settleDelay = Duration.milliseconds(50)
  /// The pause after which a field under a popping page takes it: one that is focused before
  /// the pop ends never takes the keyboard.
  static let popDelay = Duration.milliseconds(450)
}
