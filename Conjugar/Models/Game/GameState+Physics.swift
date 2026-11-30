//
//  GameState+Physics.swift
//  Conjugar
//
//  Player physics: horizontal move from intent booleans, gravity + platform snap,
//  ladder climbing, jump impulse, and the "reached the bull" check.
//

import CoreGraphics

extension GameState {
  func updatePlayer(dt: CGFloat) {
    if movingRight && !movingLeft {
      playerFacing = 1
    } else if movingLeft && !movingRight {
      playerFacing = -1
    }

    if playerClimbing {
      updateClimb(dt: dt)
      return
    }

    if (movingUp || movingDown) && tryEnterLadder() {
      return
    }

    let dir: CGFloat = (movingRight ? 1 : 0) - (movingLeft ? 1 : 0)
    playerX += dir * Self.playerSpeed * speedFactorNow * dt
    let halfW = Self.playerWidth / 2
    playerX = min(max(playerX, Self.sideMargin + halfW), screenSize.width - Self.sideMargin - halfW)

    let prevFeet = playerY + Self.playerHeight / 2
    playerVelocityY += Self.gravity * dt
    playerY += playerVelocityY * dt
    let newFeet = playerY + Self.playerHeight / 2

    playerGrounded = false
    if playerVelocityY >= 0 {
      for platform in platforms {
        let top = platform.surfaceY
        let overlapsX = playerX >= platform.rect.minX - halfW && playerX <= platform.rect.maxX + halfW
        if overlapsX && prevFeet <= top + 1 && newFeet >= top {
          if hasFinishedGap(level: platform.level, x: playerX) { continue }
          playerY = top - Self.playerHeight / 2
          playerVelocityY = 0
          playerGrounded = true
          playerLevel = platform.level
          break
        }
      }
    }

    // Terremoto only: the player is never below the bottom platform otherwise.
    if !platformGaps.isEmpty && !playerGrounded && newFeet > platforms[0].surfaceY + 4 {
      fellThroughFloor()
    }
  }

  func jump() {
    guard playerGrounded, !playerClimbing else { return }
    playerVelocityY = -Self.jumpImpulse
    playerGrounded = false
    Current.soundPlayer.play(.pop, shouldDebounce: false)
    if isCaped { capeRotationDirection = playerFacing >= 0 ? 1 : -1 }
    strumSerenataIfActive()
    fireHeartMissileIfArmed()
    fireCortejoIfReady()
  }

  private func tryEnterLadder() -> Bool {
    guard playerGrounded else { return false }
    for ladder in ladders where abs(playerX - ladder.x) < Self.climbTolerance {
      let goingUp = movingUp && ladder.lowerLevel == playerLevel
      let goingDown = movingDown && ladder.upperLevel == playerLevel
      if goingUp || goingDown {
        playerClimbing = true
        climbingLadder = ladder.id
        playerX = ladder.x
        playerVelocityY = 0
        playerGrounded = false
        return true
      }
    }
    return false
  }

  private func updateClimb(dt: CGFloat) {
    guard let lid = climbingLadder, let ladder = ladders.first(where: { $0.id == lid }) else {
      playerClimbing = false
      return
    }

    let dir: CGFloat = (movingDown ? 1 : 0) - (movingUp ? 1 : 0)   // +y is down
    playerY += dir * Self.climbSpeed * speedFactorNow * dt

    // Debounced (~1/sec) and low-volume so the per-frame call can't machine-gun the effect.
    if dir != 0 {
      Current.soundPlayer.play(.chirp, shouldDebounce: true, volume: 0.4)
    }

    let topCenter = ladder.topY - Self.playerHeight / 2
    let bottomCenter = ladder.bottomY - Self.playerHeight / 2

    if playerY <= topCenter {
      land(on: ladder.upperLevel, centerY: topCenter)
    } else if playerY >= bottomCenter {
      land(on: ladder.lowerLevel, centerY: bottomCenter)
    }
  }

  private func land(on level: Int, centerY: CGFloat) {
    playerY = centerY
    playerClimbing = false
    climbingLadder = nil
    playerGrounded = true
    playerLevel = level
    playerVelocityY = 0
  }

  func checkReachedBull() {
    if rectsIntersect(
      playerX, playerY, Self.playerWidth, Self.playerHeight,
      bullX, bullY, Self.bullSize, Self.bullSize
    ) {
      summitCount += 1
      if summitCount >= Self.summitsToBoss {
        enterBossIntro()
      } else {
        enterEscape()
      }
    }
  }
}
