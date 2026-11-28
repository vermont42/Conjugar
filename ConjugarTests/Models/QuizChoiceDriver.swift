//
//  QuizChoiceDriver.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

@testable import Conjugar

extension Quiz {
  /// Picks the choice question's right sentence, or its other one, and continues past the reason
  /// that holds the card. Returns false, doing nothing, when the question on screen is no choice.
  /// A typed answer to a choice changes nothing, so a driver that types an answer to whatever is
  /// on screen chooses here first, as the app's learner would.
  @discardableResult
  func chooseIfAsked(rightly: Bool = true) -> Bool {
    guard quizState == .inProgress, !isHeld, let choice = currentQuestion?.choice else {
      return false
    }
    submitChoice(rightly ? choice.rightIndex : 1 - choice.rightIndex)
    continueAfterCorrection()
    return true
  }
}
