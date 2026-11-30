//
//  QuestionPhase.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// Where the question on screen stands. One value, so that a correction and a chosen sentence,
/// or a held question still waiting on a second attempt, cannot both be true.
nonisolated enum QuestionPhase: Equatable, Sendable {
  /// Waiting for an answer, the clock running.
  case answering
  /// A first attempt earned one more, the clock still running, since the learner is answering.
  case awaitingSecondAttempt(FirstAttempt)
  /// A wrong answer held with its correction, the clock stopped, until the learner continues.
  case corrected(QuizCorrection)
  /// A choice between two sentences held with its reason, right or wrong, the clock stopped: a
  /// choice of two can be a lucky guess, and the reason is the lesson.
  case chosen(Int)

  /// A first attempt that earned a second, and why.
  struct FirstAttempt: Equatable, Sendable {
    /// As typed, or for Name the Form its answer's summary.
    let text: String
    let reason: Reason
  }

  enum Reason: Equatable, Sendable {
    /// Right but for its accents or a letter (`QuizQuestion.isSlip(_:askedTenses:)`).
    case slip
    /// An error the engine can name (`QuizQuestion.diagnosis(of:askedTenses:)`).
    case diagnosis(AnswerDiagnosis)
    /// A Name the Form answer with some part right, and which parts are wrong.
    case recognition(RecognitionGrade)
  }

  /// Whether the question waits for the learner to continue.
  var isHeld: Bool {
    switch self {
    case .corrected, .chosen:
      return true
    case .answering, .awaitingSecondAttempt:
      return false
    }
  }

  var firstAttempt: FirstAttempt? {
    if case let .awaitingSecondAttempt(attempt) = self {
      return attempt
    }
    return nil
  }
}
