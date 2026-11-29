//
//  QuizLinkActionTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What a `quiz/start`, `quiz/daily`, or `quiz/challenge` request does to the Quiz tab, for every
//  combination of a quiz under way, results on screen, and a challenge taken already, and what a
//  challenge's day and version change.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizLinkActionTests {
  private static let key = DailyChallenge.Key(day: "2026-11-28", level: .beginner, region: .spain)
  /// Noon of the key's day.
  private static let now = DailyChallenge.date(fromDayString: "2026-11-28") ?? .distantPast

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
              isChallengeTaken: isChallengeTaken,
              now: Self.now
            )
            let expected: QuizLinkAction
            if isQuizInProgress {
              expected = .returnToQuiz
            } else if case .challenge = request, isChallengeTaken {
              expected = .showChallengeResult(Self.key)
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
    let action = QuizLinkAction.action(for: .start(source: .deeplink), isQuizInProgress: false, isShowingResults: true, isChallengeTaken: false, now: Self.now)
    #expect(action == .start(.allVerbs(source: .deeplink), popsResults: true))
  }

  // A link names no state of the challenge but its own, so a taken challenge is not one that
  // a start or a daily session waits on.
  @Test func aTakenChallengeDoesNotStopTheOtherRequests() {
    for request in [QuizLinkAction.Request.start(source: .deeplink), .daily(source: .reminder)] {
      let action = QuizLinkAction.action(for: request, isQuizInProgress: false, isShowingResults: false, isChallengeTaken: true, now: Self.now)
      #expect(action != .showChallengeResult(Self.key))
    }
  }

  /// A link dated after the learner's today would show a day's questions before the day, so it
  /// starts nothing and says so. Today's and an earlier day's start.
  @Test func aLinkDatedTomorrowStartsNothing() {
    let tomorrow = DailyChallenge.Key(day: "2026-11-29", level: .beginner, region: .spain)
    let late = DailyChallenge.calendar.date(byAdding: .hour, value: 11, to: Self.now) ?? Self.now
    for now in [Self.now, late] {
      let action = QuizLinkAction.action(for: .challenge(tomorrow, source: .challengeLink), isQuizInProgress: false, isShowingResults: false, isChallengeTaken: false, now: now)
      #expect(action == .challengeNotYet(tomorrow))
    }
    for day in ["2026-11-28", "2026-11-01"] {
      let key = DailyChallenge.Key(day: day, level: .beginner, region: .spain)
      let action = QuizLinkAction.action(for: .challenge(key, source: .challengeLink), isQuizInProgress: false, isShowingResults: false, isChallengeTaken: false, now: Self.now)
      #expect(action == .start(.challenge(key, source: .challengeLink), popsResults: false))
    }
  }

  /// A link from another version says so before its challenge starts.
  @Test func aLinkFromAnotherVersionNotesItBeforeStarting() {
    let action = QuizLinkAction.action(
      for: .challenge(Self.key, source: .challengeLink, isFromAnotherVersion: true),
      isQuizInProgress: false,
      isShowingResults: true,
      isChallengeTaken: false,
      now: Self.now
    )
    #expect(action == .start(.challenge(Self.key, source: .challengeLink), popsResults: true, notesAnotherVersion: true))
  }
}
