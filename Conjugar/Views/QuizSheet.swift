//
//  QuizSheet.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// A quiz over a scope in a sheet, with a `Quiz` of its own: Test Me on a verb's page, a
/// collection's Quiz button, a model's practice, and a practice set. Each is a kind whose
/// `QuizScope.Kind.runsInSheet` says so. The sheet starts its quiz as it appears, shows the results
/// in place of the questions, and closes when the learner is done, onto the page it came from; a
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
  /// Pages opened from a held correction, pushed over the quiz, which waits beneath them.
  @State private var navigationPath = NavigationPath()
  /// Whether the scope found nothing to ask, which the sheet then says.
  @State private var hasNothingToAsk = false
  /// How long a new round's field waits for the keyboard, after the results.
  @State private var firstFocusDelay: Duration?
  @Environment(\.dismiss) private var dismiss
  @Environment(AppRouter.self) private var router

  var body: some View {
    NavigationStack(path: $navigationPath) {
      Group {
        switch quiz.quizState {
        case .inProgress:
          QuizView(quiz: quiz, navigationPath: $navigationPath, firstFocusDelay: firstFocusDelay, onFinish: finish) {
            dismiss()
          }
        case .finished:
          // No kind that runs here has another round to offer.
          ResultsView(quiz: quiz, onTenMore: continueSession)
        case .notStarted, .quit:
          if hasNothingToAsk {
            ContentUnavailableView(L.CustomQuiz.nothingToAsk, systemImage: "questionmark.square.dashed")
              .accessibilityIdentifier("quiz_sheet_nothing_to_ask")
          } else {
            // Something must be on screen for `onAppear` to start the quiz.
            Color.clear
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.customBackground.ignoresSafeArea())
      .navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .navigationDestination(for: QuizCorrectionModel.self) { destination in
        ModelView(model: destination.model, source: .quizCorrection)
      }
      .verbPageDestinations()
      .toolbar {
        if quiz.quizState != .inProgress {
          ToolbarItem(placement: .confirmationAction) {
            Button(L.Quiz.done) { dismiss() }
          }
        }
      }
      .onAppear {
        if quiz.quizState == .notStarted {
          hasNothingToAsk = !QuizRun.start(quiz, scope: scope)
        }
      }
    }
    // A correction's links, and the links on the pages they open, push onto this stack.
    .pushesVerbPages(onto: $navigationPath)
    .environment(\.isBeneathQuiz, quiz.quizState == .inProgress)
    .interactiveDismissDisabled(quiz.quizState == .inProgress)
    .onAppear {
      router.sheetQuizAppeared(id: quiz.abandonmentID)
    }
    .onDisappear {
      quiz.quit(reportingTo: Current.analytics)
      router.sheetQuizClosed(id: quiz.abandonmentID)
    }
  }

  /// A collection's name, or the verb Test Me asks about.
  private var title: String {
    scope.title ?? scope.verbs?.first.map { ReflexivePronoun.citationForm(of: $0) } ?? L.Quiz.localizedTitle
  }

  private func finish() {
    QuizRun.finish(quiz)
  }

  /// Ten More, from the results: the session's next round, typed into at once.
  private func continueSession() {
    guard quiz.continueSession() else {
      return
    }
    firstFocusDelay = AnswerFocus.popDelay
  }
}
