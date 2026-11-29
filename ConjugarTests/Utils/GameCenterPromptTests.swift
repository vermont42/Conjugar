//
//  GameCenterPromptTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  Pins the Game Center opt-in gating: a fresh install is asked, a user who said No is
//  never prompted or authenticated, nothing is asked over a quiz, and an inverted guard would
//  fail these cases. The
//  suite is nonisolated (the decision is pure `nonisolated` logic), so it runs in parallel.
//

import Testing
@testable import Conjugar

@Suite("GameCenterPrompt")
struct GameCenterPromptTests {
  @Test func alreadyAuthenticatedDoesNothing() {
    #expect(GameCenterPrompt.decision(isAuthenticated: true, userRejected: false, didShowDialog: false, isHubCovered: false) == .doNothing)
    #expect(GameCenterPrompt.decision(isAuthenticated: true, userRejected: false, didShowDialog: true, isHubCovered: false) == .doNothing)
  }

  @Test func rejectedUserIsNeverTouched() {
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: true, didShowDialog: false, isHubCovered: false) == .doNothing)
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: true, didShowDialog: true, isHubCovered: false) == .doNothing)
  }

  @Test func freshInstallShowsDialog() {
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: false, didShowDialog: false, isHubCovered: false) == .showDialog)
  }

  @Test func priorOptInAuthenticatesSilently() {
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: false, didShowDialog: true, isHubCovered: false) == .authenticate)
  }

  @Test func aCoveredHubWaitsForTheHub() {
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: false, didShowDialog: false, isHubCovered: true) == .waitForHub)
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: false, didShowDialog: true, isHubCovered: true) == .waitForHub)
  }

  @Test func aCoveredHubStillLeavesTheSignedInAndTheRejectedAlone() {
    #expect(GameCenterPrompt.decision(isAuthenticated: true, userRejected: false, didShowDialog: false, isHubCovered: true) == .doNothing)
    #expect(GameCenterPrompt.decision(isAuthenticated: false, userRejected: true, didShowDialog: false, isHubCovered: true) == .doNothing)
  }
}
