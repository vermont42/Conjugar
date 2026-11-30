//
//  GameState+Stages.swift
//  Conjugar
//

import CoreGraphics
import Foundation

extension GameState {
  var stageEmojis: [String] {
    Self.stageObstacleEmojis[stageIndex]
  }

  var stageObstacleStyle: ObstacleStyle {
    Self.stageObstacleStyles[stageIndex]
  }

  var obstacleSpeed: CGFloat {
    Self.obstacleRollSpeed * pow(Self.stageSpeedFactor, CGFloat(stage - 1))
  }

  private var stageIndex: Int {
    min(max(stage - 1, 0), Self.stageCount - 1)
  }

  /// Guards `.climb` like `enterBossIntro`; a summit during `.escape` is impossible, but the guard is
  /// cheap.
  func enterEscape() {
    guard phase == .climb else { return }
    phase = .escape

    movingLeft = false
    movingRight = false
    movingUp = false
    movingDown = false
    playerClimbing = false
    climbingLadder = nil
    playerVelocityY = 0
    playerGrounded = true
    damageCooldown = 0
    // Active power-up timers (cape/speed/serenata) are deliberately not cleared here: they carry
    // across the escape beat into the next stage. Death clears them (`respawn`), a summit does not.
    obstacles.removeAll()
    // Any in-flight ❤️ missiles have no targets once the field clears; the flechazo
    // *timer* itself carries across the escape beat like the other power-ups. Their
    // matador hearts go with them (the escape pipeline doesn't age them, and he is about
    // to fly off-screen). The cosmetic 🍄s and 🎵s lose their subjects with the field.
    heartMissiles.removeAll()
    matadorHearts.removeAll()
    cortejoMushrooms.removeAll()
    serenataNotes.removeAll()
    obstacleSpawnTimer = Self.obstacleSpawnInterval
    bullThrowTimer = 0
    cancelActiveMechanic()

    Current.soundPlayer.play(Sound.randomApplause, shouldDebounce: false)
    Current.soundPlayer.play(.moo, shouldDebounce: false, volume: 0.3)
    bullAction = .walk
    bullPhase = 0
    playerAction = .idle
    playerPhase = 0
  }

  func updateEscape(dt: CGFloat) {
    playerPhase += Double(dt)
    bullPhase += Double(dt)
    bullAction = .walk

    let rise = Self.escapeRiseSpeed * dt
    bullY -= rise
    bullfighterY -= rise

    if bullY < -100 && bullfighterY < -100 {
      advanceToNextStage()
    }
  }

  private func advanceToNextStage() {
    let w = screenSize.width
    let top = Self.levelCount - 1
    stage = summitCount + 1
    // `summitCount` is the number of stages cleared, so it names the stage just finished.
    Current.analytics.signal(
      name: .completeStage,
      parameters: [ParameterKey.stage.rawValue: "\(summitCount)"]
    )

    playerX = w * 0.15
    playerY = platforms[0].surfaceY - Self.playerHeight / 2
    playerVelocityY = 0
    playerGrounded = true
    playerClimbing = false
    climbingLadder = nil
    playerLevel = 0
    playerFacing = 1
    playerPhase = 0
    playerAction = .idle
    health = Self.maxHealth
    damageCooldown = 0

    bullX = w * 0.4
    bullY = platforms[top].surfaceY - Self.bullSize / 2
    bullDirection = 1
    bullFacing = 1
    bullPhase = 0
    bullAction = .idle
    bullThrowTimer = 0
    bullfighterX = bullfighterHomeX
    bullfighterY = bullfighterHomeY

    obstacles.removeAll()
    obstacleCounter = 0
    obstacleSpawnTimer = Self.obstacleSpawnInterval
    assignStagePowerUp()
    assignStageMechanic()

    spawnJaleo(L.Game.nivel(stage), x: w / 2, y: screenSize.height * 0.4, size: 44, ttl: 2.0)

    phase = .climb
  }

  /// The sad trombone is played at the call site, once. There is no lose state.
  func respawn() {
    let w = screenSize.width
    health = Self.maxHealth

    playerX = w * 0.15
    playerY = platforms[0].surfaceY - Self.playerHeight / 2
    playerVelocityY = 0
    playerGrounded = true
    playerClimbing = false
    climbingLadder = nil
    playerLevel = 0
    playerFacing = 1
    playerPhase = 0
    playerAction = .idle

    movingLeft = false
    movingRight = false
    movingUp = false
    movingDown = false

    obstacles.removeAll()
    obstacleSpawnTimer = Self.obstacleSpawnInterval

    // The same mechanic is kept; it is still this stage's assignment.
    cancelActiveMechanic()
    armMechanicCountdown(firstDelay: true)

    capedRemaining = 0
    capeRotation = 0
    capeRotationDirection = 0
    speedRemaining = 0
    serenataRemaining = 0
    serenataDanceTimer = 0
    serenataNotes.removeAll()
    flechazoRemaining = 0
    flechazoCooldown = 0
    heartMissiles.removeAll()
    matadorHearts.removeAll()
    cortejoCharges = 0
    cortejoMushrooms.removeAll()
    damageCooldown = Self.respawnGrace
  }
}
