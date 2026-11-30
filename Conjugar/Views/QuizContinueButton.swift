//
//  QuizContinueButton.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// Continue, under a held correction or a choice's sentences: the next question, or the results.
/// The quiz scrolls it into sight by `id` as the question holds.
struct QuizContinueButton: View {
  let action: () -> Void

  static let id = "quiz_continue_button"
  /// As wide as an iPhone's card, and no wider on an iPad.
  static let maxWidth: CGFloat = 400

  var body: some View {
    Button(action: action) {
      Label(L.Quiz.continueAfterCorrection, systemImage: "arrow.right")
        .frame(maxWidth: Self.maxWidth)
    }
    .buttonStyle(PrimaryButtonStyle())
    .frame(maxWidth: .infinity)
    .accessibilityHint(L.Quiz.continueHint)
    .accessibilityIdentifier("quiz_continue_button")
    .id(Self.id)
  }
}
