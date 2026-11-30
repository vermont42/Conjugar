//
//  QuizTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 12/3/18.
//  Copyright © 2018 Josh Adams. All rights reserved.
//
//  Drives the @Observable quiz by answering the current question correctly in a loop
//  and asserting the maxed-out final score.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizTests {
  /// A perfect run (every answer a total match) scores 10 a question, 100 for a round of ten, at
  /// every level and in every region.
  @Test func perfectRunScoresTheMaximum() {
    let cases: [(region: Region, level: QuizLevel)] = Region.allCases.flatMap { region in
      QuizLevel.allCases.map { (region, $0) }
    }

    // Both shuffle modes, each from a fixed seed, so that a failure is reproduced on the next run
    // (a regression must not hide behind randomness, which is how `manecer` dodged CI); the
    // shuffled ones over five seeds. Each must score the maximum for a perfect run.
    for (shouldShuffle, seed) in [(false, UInt64(0))] + (UInt64(1)...5).map({ (true, $0) }) {
      for testCase in cases {
        let quiz = Quiz.test(level: testCase.level, region: testCase.region, seed: seed, shouldShuffle: shouldShuffle)
        quiz.start()

        let questionCount = quiz.questionCount
        #expect(questionCount == QuizScope.roundLength)

        while quiz.quizState == .inProgress {
          #expect(quiz.currentQuestionIndex >= 0 && quiz.currentQuestionIndex < questionCount)
          if quiz.chooseIfAsked() {
            continue
          }
          let result = TenseBridge.conjugate(infinitive: quiz.verb, tense: quiz.tense, personNumber: quiz.currentPersonNumber)
          guard case .success(let correct) = result else {
            Issue.record("Conjugation failed for \(quiz.verb) in \(testCase.region)/\(testCase.level) (shuffle \(shouldShuffle), seed \(seed)).")
            break
          }
          _ = quiz.process(proposedAnswer: correct)
          #expect(quiz.score >= 0 && quiz.score <= 100)
        }

        #expect(quiz.quizState == .finished)
        #expect(quiz.score == 100, "Wrong max for \(testCase.region)/\(testCase.level) (shuffle \(shouldShuffle), seed \(seed)).")
        #expect(quiz.answers.count == questionCount)
      }
    }
  }
}
