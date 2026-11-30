//
//  AnsweredQuestion.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// What one answer gave and what was right, as the results show them: a typed form, Name the
/// Form's summary and prompt, or a choice's chosen and right sentences.
nonisolated struct AnsweredQuestion: Equatable, Sendable {
  let given: String
  let correct: String
  /// The grade the answer earned. The results read it rather than regrade, because a
  /// reflexive-only verb accepts two answers and `correct` holds only the one shown.
  let result: ConjugationResult
  /// The first attempt when it earned a second, a slip or an error the quiz named, else nil.
  let firstAttempt: String?
}
