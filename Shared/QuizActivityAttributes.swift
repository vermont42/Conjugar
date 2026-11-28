//
//  QuizActivityAttributes.swift
//  Conjugar
//
//  The Live Activity contract shared by the app (which drives the activity from
//  Quiz.swift via LiveActivitiesReal) and the widget (which renders the Lock Screen
//  + Dynamic Island presentations in QuizLiveActivity).
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import ActivityKit
import Foundation

nonisolated struct QuizActivityAttributes: ActivityAttributes {
  /// Static for the life of the activity, which is one round. `level` is a `QuizLevel`'s raw
  /// value.
  let level: String

  nonisolated struct ContentState: Codable, Hashable, Sendable {
    /// The question reached, 1-based, counting the session's earlier rounds and no re-ask.
    let currentQuestion: Int
    /// The session's questions so far, re-asks not counted, so that a wrong answer does not grow
    /// a round's ten.
    let totalQuestions: Int
    let score: Int
    let correctCount: Int
    /// Pre-formatted m:ss elapsed time, or nil while the quiz clock is hidden.
    let elapsedTime: String?
    /// The round reached its results, which the activity shows as finished while it lingers.
    let isFinished: Bool
  }
}
