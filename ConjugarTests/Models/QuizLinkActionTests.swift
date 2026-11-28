//
//  QuizLinkActionTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What a `quiz/start`, `quiz/daily`, or `quiz/challenge` request does to the Quiz tab, for every
//  combination of a quiz under way, results on screen, and a challenge taken already.
//

import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizLinkActionTests {
  private static let key = DailyChallenge.Key(day: "2026-11-28", level: .beginner, region: .spain)

  private static let requests: [(QuizLinkAction.Request, QuizScope)] = [
    (.start(source: .control), .allVerbs(source: .control)),
    (.daily(source: .reminder), .daily(source: .reminder)),
    (.challenge(key, source: .challengeLink), .challenge(key, source: .challengeLink))
  ]

  @Test func everyRequestInEveryState() {
    var checked = 0
    for (request, scope) in Self.requests {
      for isQuizInProgress in [false, true] {
        for isShowingResults in [false, true] {
          for isChallengeTaken in [false, true] {
            let action = QuizLinkAction.action(
              for: request,
              isQuizInProgress: isQuizInProgress,
              isShowingResults: isShowingResults,
              isChallengeTaken: isChallengeTaken
            )
            let expected: QuizLinkAction
            if isQuizInProgress {
              expected = .returnToQuiz
            } else if case .challenge = request, isChallengeTaken {
              expected = .showHub
            } else {
              expected = .start(scope, popsResults: isShowingResults)
            }
            #expect(action == expected, "\(request), in progress \(isQuizInProgress), results \(isShowingResults), taken \(isChallengeTaken)")
            checked += 1
          }
        }
      }
    }
    #expect(checked == 24)
  }

  // A quiz link over the results once started a quiz beneath them, which then listed its unasked
  // questions as missed.
  @Test func aQuizLinkOverTheResultsPopsThem() {
    let action = QuizLinkAction.action(for: .start(source: .deeplink), isQuizInProgress: false, isShowingResults: true, isChallengeTaken: false)
    #expect(action == .start(.allVerbs(source: .deeplink), popsResults: true))
  }

  // A link names no state of the challenge but its own, so a taken challenge is not one that
  // a start or a daily session waits on.
  @Test func aTakenChallengeDoesNotStopTheOtherRequests() {
    for request in [QuizLinkAction.Request.start(source: .deeplink), .daily(source: .reminder)] {
      let action = QuizLinkAction.action(for: request, isQuizInProgress: false, isShowingResults: false, isChallengeTaken: true)
      #expect(action != .showHub)
    }
  }
}
