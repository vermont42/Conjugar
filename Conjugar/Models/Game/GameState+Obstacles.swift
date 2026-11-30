//
//  GameState+Obstacles.swift
//  Conjugar
//

import CoreGraphics

extension GameState {
  func updateBull(dt: CGFloat) {
    if bullThrowTimer > 0 { bullThrowTimer -= Double(dt) }

    if serenataRemaining > 0 {
      updateSerenataDance(dt: dt)
      return
    }

    let half = Self.bullSize / 2
    let minX = screenSize.width * 0.15 + half
    let maxX = screenSize.width * 0.6
    bullX += bullDirection * Self.bullPaceSpeed * bullSpeedFactorNow * dt
    if bullX <= minX {
      bullX = minX
      bullDirection = 1
    } else if bullX >= maxX {
      bullX = maxX
      bullDirection = -1
    }
    bullFacing = bullDirection

    if Self.debugFlagsDisabled { return }

    obstacleSpawnTimer -= Double(dt)
    if obstacleSpawnTimer <= 0 {
      spawnObstacle()
      Current.soundPlayer.play(.moo, shouldDebounce: false, volume: 0.15)
      obstacleSpawnTimer = Self.obstacleSpawnInterval
      bullThrowTimer = Self.bullThrowDuration
    }
  }

  private func spawnObstacle() {
    let top = Self.levelCount - 1
    let emoji = stageEmojis[obstacleCounter % stageEmojis.count]
    let dir = rollDirection(top)
    obstacles.append(
      Obstacle(
        id: obstacleCounter,
        x: bullX,
        y: platforms[top].surfaceY - Self.obstacleSize / 2,
        velocityX: obstacleSpeed * dir,
        velocityY: 0,
        falling: false,
        level: top,
        emoji: emoji,
        rotation: 0,
        style: stageObstacleStyle,
        facing: dir
      )
    )
    obstacleCounter += 1
  }

  private func rollDirection(_ level: Int) -> CGFloat {
    level % 2 == 0 ? 1 : -1
  }

  private func dropX(_ level: Int) -> CGFloat {
    rollDirection(level) > 0 ? screenSize.width * 0.85 : screenSize.width * 0.15
  }

  func updateObstacles(dt: CGFloat) {
    if activeMechanic == .zombie {
      updateZombieObstacles(dt: dt)
      return
    }

    let half = Self.obstacleSize / 2
    for i in obstacles.indices {
      var f = obstacles[i]

      // Babies (`camada`), chasers/shiverers (`cortejo`), and fading obstacles are driven by
      // their own subsystems (`updateBabies` / `updateCortejo` / the fade ager) — leave them be.
      if f.isSpecial { continue }

      if f.falling {
        f.velocityY += Self.gravity * dt
        let prevFeet = f.y + half
        f.y += f.velocityY * dt
        let newFeet = f.y + half
        let target = f.level - 1
        if target >= 0 {
          let top = platforms[target].surfaceY
          if prevFeet <= top + 1 && newFeet >= top {
            f.y = top - half
            f.velocityY = 0
            f.falling = false
            f.level = target
            f.velocityX = obstacleSpeed * rollDirection(target)
            f.facing = f.velocityX > 0 ? 1 : -1
          }
        }
      } else if f.hopping {
        // Arcing over a finished terremoto gap: same gravity, but land back on the SAME
        // girder (past the hole) instead of falling to the level below.
        f.velocityY += Self.gravity * dt
        let prevFeet = f.y + half
        f.x += f.velocityX * dt
        f.y += f.velocityY * dt
        let newFeet = f.y + half
        if f.style == .spin { f.rotation += Double(f.velocityX) * Double(dt) * 0.6 }
        f.facing = f.velocityX > 0 ? 1 : -1
        let top = platforms[f.level].surfaceY
        if f.velocityY >= 0 && prevFeet <= top + 1 && newFeet >= top {
          f.y = top - half
          f.velocityY = 0
          f.hopping = false
        }
      } else {
        f.x += f.velocityX * dt
        if f.style == .spin {
          f.rotation += Double(f.velocityX) * Double(dt) * 0.6
        }
        f.facing = f.velocityX > 0 ? 1 : -1
        if hasFinishedGap(level: f.level, x: f.x) {
          f.hopping = true
          f.velocityY = -Self.gapHopImpulse
        } else {
          let dx = dropX(f.level)
          let reachedDrop = f.velocityX > 0 ? f.x >= dx : f.x <= dx
          if reachedDrop {
            if f.level - 1 < 0 {
              f.despawn = true
            } else {
              f.falling = true
              f.velocityY = 0
            }
          }
        }
      }

      obstacles[i] = f
    }

    obstacles.removeAll { $0.despawn || $0.y > screenSize.height + 120 }
  }

  func resolveCollisions() {
    for i in powerUps.indices where !powerUps[i].collected {
      if rectsIntersect(
        playerX, playerY, Self.playerWidth, Self.playerHeight,
        powerUps[i].x, powerUps[i].y, Self.capeSize, Self.capeSize
      ) {
        powerUps[i].collected = true
        collectPowerUp(powerUps[i].kind)
      }
    }

    for i in obstacles.indices {
      let f = obstacles[i]
      if f.fadeRemaining > 0 { continue }   // fading (caught/sympathetic) = harmless
      let hitSize = Self.obstacleHitSize * f.scale
      guard rectsIntersect(
        playerX, playerY, Self.playerWidth, Self.playerHeight,
        f.x, f.y, hitSize, hitSize
      ) else { continue }

      if isCaped {
        obstacles[i].despawn = true
        Current.soundPlayer.play(.chomp, shouldDebounce: true)
      } else if damageCooldown <= 0 {
        health -= 1
        damageCooldown = Self.damageCooldownDuration
        obstacles[i].fadeRemaining = Self.obstacleFadeDuration
        obstacles[i].velocityX = 0
        obstacles[i].velocityY = 0
        spawnHitParticles(x: f.x, y: f.y)
        if f.parentID != nil { startBabyFade() }
        if health <= 0 {
          Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: false)
          respawn()
          return
        }
        Current.soundPlayer.play(.soccerKick, shouldDebounce: false)
      }
    }

    obstacles.removeAll { $0.despawn }

    _ = didRespawnFromChargerCollisions()
  }
}
