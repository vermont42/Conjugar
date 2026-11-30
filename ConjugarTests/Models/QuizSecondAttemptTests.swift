//
//  QuizSecondAttemptTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  One more try: a slip waits on its question with the clock running, a right second attempt
//  earns half points and is counted apart, and a wrong one goes to the correction. The quizzes
//  here are Test Me's, which start no Live Activity.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizSecondAttemptTests {
  private func startedQuiz() -> Quiz {
    let quiz = Quiz(settings: Settings(getterSetter: GetterSetterFake()), gameCenter: GameCenterFake(), shouldShuffle: false, practice: PracticeStore(getterSetter: GetterSetterFake()))
    #expect(quiz.start(scope: .verbPage("hablar")))
    #expect(quiz.questionCount > 1)
    return quiz
  }

  private func rightAnswer(_ quiz: Quiz) -> String {
    quiz.currentQuestion?.writtenAnswer?.lowercased() ?? ""
  }

  /// The right answer with a letter added, a slip of every hablar cell, none of which ends in x.
  private func slip(_ quiz: Quiz) -> String {
    rightAnswer(quiz) + "x"
  }

  @Test func aSlipWaitsOnItsQuestionWithTheClockRunning() {
    let quiz = startedQuiz()
    let answer = slip(quiz)
    #expect(quiz.process(proposedAnswer: answer) == nil)
    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.firstAttempt == answer)
    #expect(!quiz.isHeld)
    #expect(quiz.isClockRunning)
    #expect(quiz.currentQuestionIndex == 0)
    #expect(quiz.results.isEmpty)
    #expect(quiz.answers.map(\.given).isEmpty)
    #expect(quiz.score == 0)
    quiz.quit()
  }

  @Test func aRightSecondAttemptEarnsHalfAndIsCountedApart() {
    let quiz = startedQuiz()
    let first = slip(quiz)
    quiz.process(proposedAnswer: first)
    #expect(quiz.process(proposedAnswer: rightAnswer(quiz)) == .secondAttemptMatch)
    #expect(quiz.currentQuestionIndex == 1)
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(quiz.score == ConjugationResult.secondAttemptMatch.rawValue)
    #expect(quiz.correctCount == 0)
    #expect(quiz.secondAttemptCount == 1)
    #expect(quiz.answers.map(\.firstAttempt) == [first])
    quiz.quit()
  }

  @Test func aSecondSlipGoesToTheCorrection() {
    let quiz = startedQuiz()
    let answer = slip(quiz)
    quiz.process(proposedAnswer: answer)
    // Another slip, since the same answer again is not a second attempt.
    #expect(quiz.process(proposedAnswer: rightAnswer(quiz) + "y") == .noMatch)
    #expect(quiz.isHeld)
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(!quiz.isClockRunning)
    #expect(quiz.answers.map(\.firstAttempt) == [answer])
    #expect(quiz.score == 0)
    quiz.quit()
  }

  @Test func aFarWrongAnswerGoesToTheCorrectionAtOnce() {
    let quiz = startedQuiz()
    #expect(quiz.process(proposedAnswer: "zzzz") == .noMatch)
    #expect(quiz.isHeld)
    #expect(quiz.answers.map(\.firstAttempt) == [nil])
    quiz.quit()
  }

  @Test func aRightFirstAttemptRecordsNoFirstAttempt() {
    let quiz = startedQuiz()
    #expect(quiz.process(proposedAnswer: rightAnswer(quiz)) == .totalMatch)
    #expect(quiz.answers.map(\.firstAttempt) == [nil])
    #expect(quiz.correctCount == 1)
    #expect(quiz.secondAttemptCount == 0)
    quiz.quit()
  }

  @Test func quittingOrRestartingClearsTheFirstAttempt() {
    let quiz = startedQuiz()
    quiz.process(proposedAnswer: slip(quiz))
    quiz.quit()
    #expect(!quiz.isAwaitingSecondAttempt)

    #expect(quiz.start(scope: .verbPage("hablar")))
    quiz.process(proposedAnswer: slip(quiz))
    #expect(quiz.start(scope: .verbPage("hablar")))
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(quiz.answers.map(\.firstAttempt).isEmpty)
    quiz.quit()
  }

  @Test func theSlipsFixtureBehavesAsItsCommentsSay() {
    let slips: [(QuizQuestion, String)] = [
      (QuizQuestion("cantar", .condicional, .firstSingular), "cantaria"),
      (QuizQuestion("tener", .presenteDeIndicativo, .firstSingular), "tengp"),
      (QuizQuestion("ir", .futuroDeIndicativo, .firstSingular), "ire"),
      (QuizQuestion("enseñar", .condicional, .thirdSingular), "ensenaria"),
      (QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú), "no hablez"),
      (QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural), "han dicjo"),
      (QuizQuestion("saber", .presenteDeIndicativo, .firstSingular), "sè"),
      (QuizQuestion("estar", .presenteDeIndicativo, .thirdSingular), "esta")
    ]
    let errors: [(QuizQuestion, String)] = [
      (QuizQuestion("hablar", .pretérito, .thirdSingular), "hablo"),
      (QuizQuestion("comer", .pretérito, .firstSingular), "comio"),
      (QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular), "hablé"),
      (QuizQuestion("ser", .presenteDeIndicativo, .firstSingular), "sot"),
      (QuizQuestion("dar", .imperativoNegativo, .secondSingularTú), "ds"),
      (QuizQuestion("atrever", .imperativoPositivo, .secondSingularTú), "atreve")
    ]
    let hablaré = QuizQuestion("hablar", .futuroDeIndicativo, .firstSingular)
    #expect(Quiz.slipsFixture == slips.map(\.0) + errors.map(\.0) + [hablaré])
    for (question, answer) in slips {
      #expect(question.isSlip(question.answer(filling: answer)), "\(answer)")
    }
    for (question, answer) in errors {
      #expect(!question.isSlip(question.answer(filling: answer)), "\(answer)")
    }
    let soy = QuizQuestion("ser", .presenteDeIndicativo, .firstSingular)
    #expect(soy.grade(soy.answer(filling: "soy.")) == .totalMatch)
    #expect(hablaré.isSlip("hablare", askedTenses: Set(QuizLevel.elementary.pool.map(\.tense))))
    #expect(!hablaré.isSlip("hablare", askedTenses: Set(QuizLevel.advanced.pool.map(\.tense))))
  }
}
