//
//  QuizCountLine.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// The count a round's results and the hub's last result both begin with: "Correct: 8 / 10 ·
/// Second Try: 1", the second part only when an answer was right on its second attempt. Each adds
/// its own parts after these.
enum QuizCountLine {
  static func parts(correctCount: Int, questionCount: Int, secondAttemptCount: Int) -> [String] {
    var parts = ["\(L.Results.correct): \(correctCount) / \(questionCount)"]
    if secondAttemptCount > 0 {
      parts.append("\(L.Results.secondTry): \(secondAttemptCount)")
    }
    return parts
  }
}
