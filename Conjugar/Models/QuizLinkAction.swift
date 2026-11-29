//
//  QuizLinkAction.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// What the Quiz tab does with a `quiz/start`, `quiz/daily`, or `quiz/challenge` request, decided
/// in one place for all three so that none can forget the results on screen. A link that arrives
/// while a sheet's quiz is on screen never reaches the tab: `AppRouter` holds it until the sheet
/// closes.
enum QuizLinkAction: Equatable {
  /// A quiz is under way, which the learner returns to, and the request is dropped.
  case returnToQuiz
  /// The challenge was taken already: the hub, with the results and any pushed page popped, and
  /// a note giving that challenge's result, which may be another day's or level's than the hub's.
  case showChallengeResult(DailyChallenge.Key)
  /// The challenge's day has begun nowhere yet: a note saying so, and nothing started.
  case challengeNotYet(DailyChallenge.Key)
  /// Starts `scope`, popping the results first when they are on screen, since they are pushed
  /// apart from the tab's path and would otherwise stay over the new quiz. `notesAnotherVersion`
  /// says that a challenge's link came from another version, which a note says before it starts.
  case start(QuizScope, popsResults: Bool, notesAnotherVersion: Bool = false)

  /// A request the router left for the Quiz tab.
  enum Request: Equatable {
    case start(source: AnalyticsSource)
    case daily(source: AnalyticsSource)
    case challenge(DailyChallenge.Key, source: AnalyticsSource, isFromAnotherVersion: Bool = false)
  }

  /// `isChallengeTaken` says whether a challenge request's day, level, and region have a result
  /// already, and `now` says which days have begun. The other requests ignore both.
  static func action(
    for request: Request,
    isQuizInProgress: Bool,
    isShowingResults: Bool,
    isChallengeTaken: Bool,
    now: Date = .now
  ) -> QuizLinkAction {
    guard !isQuizInProgress else {
      return .returnToQuiz
    }
    switch request {
    case .start(let source):
      return .start(.allVerbs(source: source), popsResults: isShowingResults)
    case .daily(let source):
      return .start(.daily(source: source), popsResults: isShowingResults)
    case .challenge(let key, let source, let isFromAnotherVersion):
      if isChallengeTaken {
        return .showChallengeResult(key)
      }
      if key.hasNotBegunAnywhere(now: now) {
        return .challengeNotYet(key)
      }
      return .start(.challenge(key, source: source), popsResults: isShowingResults, notesAnotherVersion: isFromAnotherVersion)
    }
  }
}
