//
//  QuizGuardTests.swift
//  ConjugarTests
//
//  `Quiz` keeps its own order rather than trusting the view's: an answer while a correction holds
//  the question, or after the quiz ends, changes nothing; a typed answer to a choice changes
//  nothing; a quit is a state of its own; and a quiz whose sheet goes away mid-question quits,
//  sending `quitQuiz` and leaving no `QuizAbandonment` entry for the next launch to report.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizGuardTests {
  /// More answers than any quiz here takes, so that a refused answer fails a test rather than
  /// looping forever.
  private static let answerLimit = 40

  private func makeQuiz(level: QuizLevel = .beginner, seed: UInt64 = 1) -> Quiz {
    .test(level: level, seed: seed)
  }

  /// What an answer could change.
  private struct Snapshot: Equatable {
    let state: QuizState
    let index: Int
    let questions: [QuizQuestion]
    let proposedAnswers: [String]
    let results: [ConjugationResult]
    let isHeld: Bool
    let isAwaitingSecondAttempt: Bool
    let score: Int

    @MainActor init(_ quiz: Quiz) {
      state = quiz.quizState
      index = quiz.currentQuestionIndex
      questions = quiz.questions
      proposedAnswers = quiz.answers.map(\.given)
      results = quiz.results
      isHeld = quiz.isHeld
      isAwaitingSecondAttempt = quiz.isAwaitingSecondAttempt
      score = quiz.score
    }
  }

  private func abandonmentEntry(of quiz: Quiz) -> QuizAbandonment.Entry? {
    QuizAbandonment.entries(getterSetter: quiz.abandonmentGetterSetter)[quiz.abandonmentID]
  }

  @Test func anAnswerDuringAHeldCorrectionChangesNothing() throws {
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .myVerbs(["tener", "hablar", "ir"])))
    let missed = try #require(quiz.currentQuestion)
    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == .noMatch)
    #expect(quiz.isHeld)
    let held = Snapshot(quiz)

    #expect(quiz.process(proposedAnswer: missed.writtenAnswer?.lowercased() ?? "") == nil)
    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == nil)
    #expect(Snapshot(quiz) == held)
    #expect(quiz.questions.filter(\.isReask).count == 1)
    quiz.quit()
  }

  @Test func aNameTheFormAnswerDuringAHeldCorrectionChangesNothing() throws {
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .recognition()))
    let recognition = try #require(quiz.currentQuestion?.recognition)
    let wrong = RecognitionAnswer(infinitive: "zzzz", tense: .presenteDeIndicativo, personNumber: .firstSingular)
    // A part right earns one more try, which another wrong answer uses.
    if quiz.processRecognition(wrong) == nil {
      #expect(quiz.processRecognition(RecognitionAnswer(infinitive: "zzzy", tense: .presenteDeIndicativo, personNumber: .firstSingular)) == .noMatch)
    }
    #expect(quiz.isHeld)
    let held = Snapshot(quiz)

    let cell = try #require(recognition.cells.first)
    let right = RecognitionAnswer(infinitive: cell.verb, tense: cell.cell.tense, personNumber: cell.cell.personNumber)
    #expect(quiz.processRecognition(right) == nil)
    #expect(Snapshot(quiz) == held)
    quiz.quit()
  }

  // Typing into a choice once graded the typed form, and a wrong one inserted a re-ask that the
  // app never makes, since a choice of two is asked once.
  @Test func aTypedAnswerToAChoiceChangesNothing() throws {
    // Beginner asks no choice, and Elementary's round holds one.
    let quiz = makeQuiz(level: .elementary)
    #expect(quiz.start())
    let choiceIndex = try #require(quiz.questions.firstIndex { $0.choice != nil })
    for _ in 0..<Self.answerLimit where quiz.currentQuestionIndex < choiceIndex {
      #expect(quiz.process(proposedAnswer: quiz.rightAnswer) == .totalMatch)
    }
    let choice = try #require(quiz.currentQuestion)
    try #require(choice.choice != nil)
    #expect(!quiz.acceptsTypedAnswer)
    let before = Snapshot(quiz)

    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == nil)
    #expect(quiz.process(proposedAnswer: choice.writtenAnswer?.lowercased() ?? "") == nil)
    #expect(Snapshot(quiz) == before)
    quiz.quit()
  }

  @Test func anAnswerBeforeTheStartOrAfterTheEndChangesNothing() {
    let quiz = makeQuiz()
    #expect(quiz.process(proposedAnswer: "tengo") == nil)
    #expect(quiz.results.isEmpty)

    #expect(quiz.start(scope: .verbPage("tener")))
    for _ in 0..<Self.answerLimit where quiz.quizState == .inProgress {
      #expect(quiz.process(proposedAnswer: quiz.rightAnswer) == .totalMatch)
    }
    let finished = Snapshot(quiz)
    #expect(quiz.process(proposedAnswer: "tengo") == nil)
    #expect(Snapshot(quiz) == finished)

    let quit = makeQuiz()
    #expect(quit.start(scope: .verbPage("tener")))
    quit.quit()
    let quitSnapshot = Snapshot(quit)
    #expect(quit.process(proposedAnswer: "tengo") == nil)
    #expect(Snapshot(quit) == quitSnapshot)
  }

  // The view reaches the results, and applauds, only when a continue left a held question.
  @Test func aContinueThatHeldNothingSaysSo() {
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .verbPage("tener")))
    #expect(!quiz.continueAfterCorrection())
    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == .noMatch)
    #expect(quiz.continueAfterCorrection())
    #expect(!quiz.continueAfterCorrection())
    for _ in 0..<Self.answerLimit where quiz.quizState == .inProgress {
      if !quiz.continueAfterCorrection() {
        quiz.process(proposedAnswer: quiz.rightAnswer)
      }
    }
    #expect(quiz.quizState == .finished)
    #expect(!quiz.continueAfterCorrection())
  }

  @Test func aQuitIsAStateOfItsOwnAndOffersNoTenMore() {
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .myVerbs(["tener", "hablar", "ir"])))
    for _ in 0..<3 {
      quiz.process(proposedAnswer: quiz.rightAnswer)
    }
    quiz.quit()
    #expect(quiz.quizState == .quit)
    #expect(!quiz.canContinue)
    #expect(!quiz.isClockRunning)
  }

  @Test func quittingAFinishedQuizLeavesItsResults() {
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .myVerbs(["tener", "hablar", "ir"])))
    for _ in 0..<Self.answerLimit where quiz.quizState == .inProgress {
      quiz.process(proposedAnswer: quiz.rightAnswer)
    }
    #expect(quiz.canContinue)
    quiz.quit()
    #expect(quiz.quizState == .finished)
    #expect(quiz.canContinue)
  }

  // A sheet that goes away mid-question, as one a link once tore down did.
  @Test func aQuizDroppedMidQuestionQuitsAndIsNotReportedAsAbandoned() {
    let analytics = AnalyticsSpy()
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .verbPage("tener")))
    quiz.process(proposedAnswer: quiz.rightAnswer)
    #expect(abandonmentEntry(of: quiz) != nil)
    #expect(quiz.isClockRunning)

    #expect(quiz.quit(reportingTo: analytics))
    #expect(abandonmentEntry(of: quiz) == nil)
    #expect(!quiz.isClockRunning)
    #expect(quiz.quizState == .quit)
    #expect(analytics.signalNames == [.quitQuiz])
    #expect(analytics.signalParameters.first?[ParameterKey.questionNumber.rawValue] == "2")
    #expect(analytics.signalParameters.first?[ParameterKey.source.rawValue] == QuizScope.verbPage("tener").source.rawValue)

    // The sheet's closing after Quit sends nothing more.
    #expect(!quiz.quit(reportingTo: analytics))
    #expect(analytics.signalNames == [.quitQuiz])
  }

  // A sheet closed on its results has ended with `completeQuiz`, and is no quit.
  @Test func closingAFinishedQuizSendsNoQuit() {
    let analytics = AnalyticsSpy()
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .verbPage("tener")))
    for _ in 0..<Self.answerLimit where quiz.quizState == .inProgress {
      quiz.process(proposedAnswer: quiz.rightAnswer)
    }
    #expect(!quiz.quit(reportingTo: analytics))
    #expect(analytics.signalNames.isEmpty)
    #expect(quiz.quizState == .finished)
  }

  /// A fixture's name left in the simulator's defaults by a screenshot run would replace every
  /// question a test draws, so a unit test's quiz takes none.
  @Test func aFixtureLeftInTheDefaultsReachesNoTestsQuiz() {
    let key = "CONJUGAR_QUIZ_FIXTURE"
    let before = UserDefaults.standard.string(forKey: key)
    UserDefaults.standard.set(Quiz.Fixture.screenshot.rawValue, forKey: key)
    defer {
      if let before {
        UserDefaults.standard.set(before, forKey: key)
      } else {
        UserDefaults.standard.removeObject(forKey: key)
      }
    }
    #expect(Quiz.fixtureRun == nil)
    let quiz = makeQuiz()
    #expect(quiz.start())
    #expect(quiz.questions != Quiz.screenshotFixture)
  }
}
