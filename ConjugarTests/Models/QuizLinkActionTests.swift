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

  /// A link to a day that has begun nowhere would show its questions before the day, so it starts
  /// nothing and says so. A day that has begun anywhere opens, wherever the learner is: at 09:59
  /// UTC it is 23:59 on the 28th at UTC+14, where days begin first, and at 10:00 it is the 29th.
  @Test func aLinkToADayBegunNowhereStartsNothing() throws {
    let beforeTheLineIslands = try #require(ISO8601DateFormatter().date(from: "2026-11-28T09:59:00Z"))
    let atTheLineIslands = try #require(ISO8601DateFormatter().date(from: "2026-11-28T10:00:00Z"))
    func key(_ day: String) -> DailyChallenge.Key {
      DailyChallenge.Key(day: day, level: .beginner, region: .spain)
    }
    func action(_ day: String, now: Date) -> QuizLinkAction {
      QuizLinkAction.action(for: .challenge(key(day), source: .challengeLink), isQuizInProgress: false, isShowingResults: false, isChallengeTaken: false, now: now)
    }
    func starts(_ day: String) -> QuizLinkAction {
      .start(.challenge(key(day), source: .challengeLink), popsResults: false)
    }

    #expect(action("2026-11-29", now: beforeTheLineIslands) == .challengeNotYet(key("2026-11-29")))
    #expect(action("2026-11-28", now: beforeTheLineIslands) == starts("2026-11-28"))
    #expect(action("2026-11-29", now: atTheLineIslands) == starts("2026-11-29"))
    #expect(action("2026-11-30", now: atTheLineIslands) == .challengeNotYet(key("2026-11-30")))
    #expect(action("2026-11-01", now: atTheLineIslands) == starts("2026-11-01"))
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
