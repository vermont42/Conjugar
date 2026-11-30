//
//  GameState+Animation.swift
//  Conjugar
//

import CoreGraphics

extension GameState {
  /// The boss dance actions are hand-keyed: the bull's stomp/rear/bow (`gen_bull_action.py`) at
  /// 3/4/4, and the dancer's ole/stomp (`gen_dancer_action.py`) at 3/3. They are one-shot bursts
  /// whose peak is the last frame.
  static let playerFrameCounts: [PlayerAction: Int] = [
    .idle: 2, .walk: 6, .climb: 4, .jump: 3, .cape: 4, .capeWalk: 6, .ole: 3, .stomp: 3
  ]
  static let bullFrameCounts: [BullAction: Int] = [
    .idle: 2, .walk: 6, .throw: 5, .stomp: 3, .rear: 4, .bow: 4
  ]

  /// Map a flipbook phase (seconds into the cycle) to a 1-based frame index that
  /// wraps at `count`.
  static func frame(phase: Double, count: Int) -> Int {
    guard count > 0 else { return 1 }
    return Int(phase * Double(fps)) % count + 1
  }

  var playerFrame: Int {
    Self.frame(phase: playerPhase, count: Self.playerFrameCounts[playerAction] ?? 1)
  }

  var bullFrame: Int {
    Self.frame(phase: bullPhase, count: Self.bullFrameCounts[bullAction] ?? 1)
  }

  func advanceAnimations(dt: CGFloat) {
    playerPhase += Double(dt)
    bullPhase += Double(dt)
    playerAction = derivedPlayerAction()
    bullAction = derivedBullAction()
  }

  private func derivedPlayerAction() -> PlayerAction {
    if playerClimbing { return .climb }
    if !playerGrounded { return .jump }
    if movingLeft != movingRight { return isCaped ? .capeWalk : .walk }
    if isCaped { return .cape }
    return .idle
  }

  private func derivedBullAction() -> BullAction {
    // During La Serenata the bull dances: show the commanded burst while it runs
    // (`bullMoveTimer > 0`, set by `updateSerenataDance`), idle between bursts.
    if serenataRemaining > 0 {
      return bullMoveTimer > 0 ? bullAction : .idle
    }
    return bullThrowTimer > 0 ? .throw : .walk
  }
}
