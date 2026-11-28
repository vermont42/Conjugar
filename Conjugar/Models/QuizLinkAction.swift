//
//  QuizLinkAction.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// What the Quiz tab does with a `quiz/start`, `quiz/daily`, or `quiz/challenge` request, decided
/// in one place for all three so that none can forget the results on screen. A link that arrives
/// while a sheet's quiz is on screen never reaches the tab: `AppRouter` holds it until the sheet
/// closes.
enum QuizLinkAction: Equatable {
  /// A quiz is under way, which the learner returns to, and the request is dropped.
  case returnToQuiz
  /// The challenge was taken already: the hub, which shows today's result, with the results and
  /// any pushed page popped.
  case showHub
  /// Starts `scope`, popping the results first when they are on screen, since they are pushed
  /// apart from the tab's path and would otherwise stay over the new quiz.
  case start(QuizScope, popsResults: Bool)

  /// A request the router left for the Quiz tab.
  enum Request: Equatable {
    case start(source: AnalyticsSource)
    case daily(source: AnalyticsSource)
    case challenge(DailyChallenge.Key, source: AnalyticsSource)
  }

  /// `isChallengeTaken` says whether a challenge request's day, level, and region have a result
  /// already. The other requests ignore it.
  static func action(
    for request: Request,
    isQuizInProgress: Bool,
    isShowingResults: Bool,
    isChallengeTaken: Bool
  ) -> QuizLinkAction {
    guard !isQuizInProgress else {
      return .returnToQuiz
    }
    let scope: QuizScope
    switch request {
    case .start(let source):
      scope = .allVerbs(source: source)
    case .daily(let source):
      scope = .daily(source: source)
    case .challenge(let key, let source):
      guard !isChallengeTaken else {
        return .showHub
      }
      scope = .challenge(key, source: source)
    }
    return .start(scope, popsResults: isShowingResults)
  }
}
