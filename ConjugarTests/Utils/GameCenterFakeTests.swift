//
//  GameCenterFakeTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 4/24/19.
//  Copyright © 2019 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

// Swift Testing (not XCTest) — see SettingsTests for the isolated-deinit rationale.
@Suite("GameCenterFake")
@MainActor
struct GameCenterFakeTests {
  @Test func authenticateIsIdempotent() {
    let gameCenter = GameCenterFake()
    #expect(!gameCenter.isAuthenticated)

    gameCenter.authenticate()
    #expect(gameCenter.isAuthenticated)

    // Re-authenticating keeps the player authenticated instead of surprisingly
    // reporting failure.
    gameCenter.authenticate()
    #expect(gameCenter.isAuthenticated)
  }

  @Test func startsAuthenticatedWhenSeeded() {
    let gameCenter = GameCenterFake(isAuthenticated: true)
    #expect(gameCenter.isAuthenticated)
  }

  /// The fake's other calls do nothing a test can see but leave the sign-in as it was, signed in
  /// or not, so that a suite driving a quiz with it never finds the player signed in by a score.
  @Test(arguments: [false, true])
  func theOtherCallsLeaveTheSignInAsItWas(isAuthenticated: Bool) {
    let gameCenter = GameCenterFake(isAuthenticated: isAuthenticated)
    gameCenter.submitScore(42, level: .beginner)
    gameCenter.showLeaderboard(level: .advanced)
    gameCenter.showLeaderboards()
    gameCenter.reportAchievementProgress([.patternsBeginner: 50])
    gameCenter.showAchievements()
    #expect(gameCenter.isAuthenticated == isAuthenticated)
  }
}
