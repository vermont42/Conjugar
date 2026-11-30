//
//  QuizCountLineTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

@MainActor
struct QuizCountLineTests {
  @Test func theSecondTryIsCountedOnlyWhenThereWasOne() {
    #expect(QuizCountLine.parts(correctCount: 8, questionCount: 10, secondAttemptCount: 0) == ["\(L.Results.correct): 8 / 10"])
    #expect(QuizCountLine.parts(correctCount: 7, questionCount: 10, secondAttemptCount: 2) == ["\(L.Results.correct): 7 / 10", "\(L.Results.secondTry): 2"])
  }
}
