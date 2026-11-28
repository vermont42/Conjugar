//
//  QuizSheet.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// A quiz over a scope in a sheet, with a `Quiz` of its own: Test Me on a verb's page, a
/// collection's Quiz button, a model's practice, and a practice set. Each is a kind whose
/// `QuizScope.Kind.runsInSheet` says so. The learner closes it onto the page it came from, and a
/// quiz in progress in the Quiz tab is a separate quiz and carries on. While a question waits, a
/// swipe cannot close the sheet, and a link waits in `AppRouter` until the sheet closes, so that
/// nothing the link opens can pop the sheet's host. Should the sheet go away mid-quiz all the
/// same, its quiz quits as Quit would, sending `quitQuiz`. It starts no Live Activity
/// (`QuizScope.startsLiveActivity`) and posts no score (`QuizScope.isRanked`).
struct QuizSheet: View {
  let scope: QuizScope
  @State private var quiz = Quiz(
    settings: Current.settings,
    gameCenter: Current.gameCenter,
    shouldShuffle: Current.quiz.shouldShuffle
  )
  @Environment(AppRouter.self) private var router

  var body: some View {
    QuizView(quiz: quiz, sheetScope: scope)
      .interactiveDismissDisabled(quiz.quizState == .inProgress)
      .onAppear {
        router.sheetQuizAppeared(id: quiz.abandonmentID)
      }
      .onDisappear {
        quiz.quit(reportingTo: Current.analytics)
        router.sheetQuizClosed(id: quiz.abandonmentID)
      }
  }
}
