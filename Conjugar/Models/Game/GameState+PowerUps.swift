//
//  GameState+PowerUps.swift
//  Conjugar
//

import CoreGraphics

extension GameState {
  func powerUpVisible(remaining: Double) -> Bool {
    guard remaining > 0 else { return false }
    guard remaining <= Self.capeBlinkDuration else { return true }
    return Int(remaining * 10) % 2 == 0
  }

  var isSpeedBadgeVisible: Bool { powerUpVisible(remaining: speedRemaining) }

  var isSerenataBadgeVisible: Bool { powerUpVisible(remaining: serenataRemaining) }

  var speedFactorNow: CGFloat { speedRemaining > 0 ? Self.speedFactor : 1 }

  /// Applies to `updateBull`'s pace line only: his flipbook still runs at the fixed `fps`, so the
  /// walk animation is unaffected.
  var bullSpeedFactorNow: CGFloat { speedRemaining > 0 ? Self.speedFactor : 1 }

  /// The muleta is baked into the `.cape`/`.capeWalk` sprites, so the carried overlay shows only
  /// when those aren't, mid-jump and on a ladder, and the two are never on screen together.
  var isCarriedCapeVisible: Bool {
    isCaped && playerAction != .cape && playerAction != .capeWalk
  }

  func updateCapeRotation(dt: CGFloat) {
    let target = playerGrounded ? 0 : capeRotationDirection * Self.capeJumpRotation
    if capeRotation != target {
      let step = Self.capeRotationDegreesPerSecond * Double(dt)
      capeRotation = capeRotation < target
        ? min(target, capeRotation + step)
        : max(target, capeRotation - step)
    }
    if playerGrounded && capeRotation == 0 { capeRotationDirection = 0 }
  }

  func drawStagePowerUpKind() -> PowerUpKind {
    if let forced = Self.debugForcedPowerUp { return forced }
    if powerUpBag.isEmpty {
      powerUpBag = PowerUpKind.allCases.shuffled(using: &bossRNG)
    }
    return powerUpBag.removeLast()
  }

  func assignStagePowerUp() {
    stagePowerUpKind = drawStagePowerUpKind()
    rebuildPowerUps(kind: stagePowerUpKind)
  }

  func rebuildPowerUps(kind: PowerUpKind) {
    let w = screenSize.width
    powerUps = [
      PowerUp(id: 0, x: w * 0.4, y: platforms[1].surfaceY - Self.capeSize / 2, kind: kind, collected: false),
      PowerUp(id: 1, x: w * 0.6, y: platforms[3].surfaceY - Self.capeSize / 2, kind: kind, collected: false)
    ]
  }

  func collectPowerUp(_ kind: PowerUpKind) {
    switch kind {
    case .cape:
      capedRemaining = Self.capeDuration
      // A re-pickup while caped snaps any in-progress jump turn back to standard.
      capeRotation = 0
      capeRotationDirection = 0
      Current.soundPlayer.play(.shieldActivate, shouldDebounce: false)
    case .speed:
      speedRemaining = Self.speedDuration
      Current.soundPlayer.play(.speedWhoosh, shouldDebounce: false)
    case .serenata:
      serenataRemaining = Self.serenataDuration
      serenataDanceTimer = 0
      Current.soundPlayer.play(.guitarStrum, shouldDebounce: false)
    case .flechazo:
      flechazoRemaining = Self.flechazoDuration
      flechazoCooldown = 0
      Current.soundPlayer.play(.brainLockOn, shouldDebounce: false)
    case .cortejo:
      // Grant three charges (banks onto any remainder from an earlier mushroom) and fire one now if
      // idle; the rest wait for later jumps. If it banks (a chase is mid-flight), a distinct click
      // plays so the pickup still registers audibly.
      cortejoCharges += 3
      if !fireCortejoIfReady() {
        Current.soundPlayer.play(.castanetHigh, shouldDebounce: false)
      }
    }
  }

  /// The pickup's immediate fire and every jump-retrigger both wait for this to clear, so the
  /// chase and catch time is a natural cooldown between possessions.
  var isCortejoActive: Bool {
    obstacles.contains { $0.isChaser || $0.vibrateRemaining > 0 }
  }

  @discardableResult
  func fireCortejoIfReady() -> Bool {
    guard cortejoCharges > 0, !isCortejoActive else { return false }
    cortejoCharges -= 1
    startCortejo()
    Current.soundPlayer.play(.chime, shouldDebounce: false)
    return true
  }

  /// `bullMoveTimer` is decremented here because the climb pipeline otherwise never ticks it (only
  /// the boss path does).
  func updateSerenataDance(dt: CGFloat) {
    if bullMoveTimer > 0 { bullMoveTimer -= Double(dt) }
    serenataDanceTimer -= Double(dt)
    if serenataDanceTimer <= 0 {
      serenataDanceTimer = Self.serenataDanceInterval
      let move = Self.endSceneDanceMoves.randomElement(using: &bossRNG) ?? .stomp
      commandBullMove(move, duration: Self.danceBurstDuration)
    }
  }

  func strumSerenataIfActive() {
    guard serenataRemaining > 0 else { return }
    Current.soundPlayer.play(.chime, shouldDebounce: false)
    serenataNotes.append(
      SerenataNote(
        id: serenataNoteCounter,
        x: bullX, y: bullY - Self.serenataNoteLift,
        remaining: Self.serenataNoteLife
      )
    )
    serenataNoteCounter += 1
  }

  func updateSerenataNotes(dt: CGFloat) {
    guard !serenataNotes.isEmpty else { return }
    for i in serenataNotes.indices {
      serenataNotes[i].x = bullX
      serenataNotes[i].y = bullY - Self.serenataNoteLift
      serenataNotes[i].remaining -= Double(dt)
      if serenataNotes[i].remaining <= 0 {
        spawnFanfareParticles(x: serenataNotes[i].x, y: serenataNotes[i].y)
      }
    }
    serenataNotes.removeAll { $0.remaining <= 0 }
  }

  var isFlechazoBadgeVisible: Bool { powerUpVisible(remaining: flechazoRemaining) }

  func fireHeartMissileIfArmed() {
    guard isFlechazoActive, flechazoCooldown <= 0, let target = randomTargetableObstacle() else { return }
    let dx = target.x - playerX
    let dy = target.y - playerY
    let dist = max(1, (dx * dx + dy * dy).squareRoot())
    heartMissiles.append(
      HeartMissile(
        id: heartMissileCounter,
        x: playerX, y: playerY,
        velocityX: dx / dist * Self.heartMissileSpeed,
        velocityY: dy / dist * Self.heartMissileSpeed,
        targetID: target.id,
        lifeRemaining: Self.heartMissileLife
      )
    )
    // Every fired missile blooms a ❤️ beside the captive matador — the arrow is aimed at
    // an obstacle, but the *flechazo* is for him. It pops when this missile connects.
    matadorHearts.append(MatadorHeart(id: matadorHeartCounter, missileID: heartMissileCounter))
    matadorHeartCounter += 1
    heartMissileCounter += 1
    flechazoCooldown = Self.flechazoCooldownDuration
    Current.soundPlayer.play(.brainLockOn, shouldDebounce: false, volume: 0.6)
  }

  /// Derived from the matador's live position, so the pile rides him through an escape beat.
  func matadorHeartPosition(slot: Int) -> CGPoint {
    CGPoint(
      x: bullfighterX + Self.matadorHeartOffset.width + CGFloat(slot) * Self.matadorHeartSpacing,
      y: bullfighterY + Self.matadorHeartOffset.height
    )
  }

  func popMatadorHeart(missileID: Int) {
    guard let slot = matadorHearts.firstIndex(where: { $0.missileID == missileID }) else { return }
    let position = matadorHeartPosition(slot: slot)
    matadorHearts.remove(at: slot)
    spawnFanfareParticles(x: position.x, y: position.y)
  }

  /// A heart whose missile is gone without having struck (it expired mid-flight, or a summit cleared
  /// the field) fades rather than lingering forever.
  func updateMatadorHearts(dt: CGFloat) {
    guard !matadorHearts.isEmpty else { return }
    for i in matadorHearts.indices {
      matadorHearts[i].age += Double(dt)
      if let fade = matadorHearts[i].fadeRemaining {
        matadorHearts[i].fadeRemaining = fade - Double(dt)
      } else if !heartMissiles.contains(where: { $0.id == matadorHearts[i].missileID }) {
        matadorHearts[i].fadeRemaining = Self.matadorHeartFade
      }
    }
    matadorHearts.removeAll { ($0.fadeRemaining ?? 1) <= 0 }
  }

  func matadorHeartOpacity(_ heart: MatadorHeart) -> Double {
    let grow = min(1, heart.age / Self.matadorHeartGrow)
    guard let fade = heart.fadeRemaining else { return grow }
    return min(grow, max(0, fade / Self.matadorHeartFade))
  }

  /// A jump fires at a random obstacle, not the closest. Drawn through `bossRNG` so it stays
  /// deterministic under test.
  func randomTargetableObstacle() -> Obstacle? {
    obstacles.filter { $0.fadeRemaining <= 0 }.randomElement(using: &bossRNG)
  }

  func updateHeartMissiles(dt: CGFloat) {
    guard !heartMissiles.isEmpty else { return }
    let snapshot = obstacles
    for i in heartMissiles.indices {
      var missile = heartMissiles[i]
      missile.lifeRemaining -= Double(dt)

      var target = snapshot.first { $0.id == missile.targetID && $0.fadeRemaining <= 0 }
      if target == nil {
        target = snapshot
          .filter { $0.fadeRemaining <= 0 }
          .min { distSq(missile.x, missile.y, $0.x, $0.y) < distSq(missile.x, missile.y, $1.x, $1.y) }
        if let retarget = target { missile.targetID = retarget.id }
      }
      if let target {
        let dx = target.x - missile.x
        let dy = target.y - missile.y
        let dist = max(1, (dx * dx + dy * dy).squareRoot())
        missile.velocityX = dx / dist * Self.heartMissileSpeed
        missile.velocityY = dy / dist * Self.heartMissileSpeed
      }
      missile.x += missile.velocityX * dt
      missile.y += missile.velocityY * dt

      if let target, distSq(missile.x, missile.y, target.x, target.y) <= Self.heartMissileHitDistance * Self.heartMissileHitDistance {
        if let ti = obstacles.firstIndex(where: { $0.id == target.id }) {
          obstacles[ti].fadeRemaining = Self.obstacleFadeDuration
          obstacles[ti].velocityX = 0
          obstacles[ti].velocityY = 0
        }
        spawnHitParticles(x: target.x, y: target.y)
        popMatadorHeart(missileID: missile.id)
        Current.soundPlayer.play(.chomp, shouldDebounce: true)
        missile.lifeRemaining = -1
      }
      heartMissiles[i] = missile
    }
    obstacles.removeAll { $0.despawn }
    heartMissiles.removeAll { $0.lifeRemaining <= 0 }
  }

  /// With fewer than 2 obstacles it fizzles: the possessed one shivers, finds no quarry, and despawns.
  func startCortejo() {
    let candidates = obstacles.filter { $0.parentID == nil && !$0.isChaser && $0.fadeRemaining <= 0 && $0.vibrateRemaining <= 0 }
    guard let chaser = candidates.randomElement(using: &bossRNG),
          let ci = obstacles.firstIndex(where: { $0.id == chaser.id }) else { return }
    obstacles[ci].vibrateRemaining = Self.cortejoVibrateDuration
    obstacles[ci].velocityX = 0
    obstacles[ci].velocityY = 0
    let quarry = candidates.filter { $0.id != chaser.id }.randomElement(using: &bossRNG)
    obstacles[ci].chaseTargetID = quarry?.id
    spawnCortejoMushroom(targetID: chaser.id)
  }

  private func spawnCortejoMushroom(targetID: Int) {
    cortejoMushrooms.append(
      CortejoMushroom(
        id: cortejoMushroomCounter,
        x: playerX, y: playerY,
        targetID: targetID,
        lifeRemaining: Self.cortejoMushroomLife
      )
    )
    cortejoMushroomCounter += 1
  }

  /// No collision, no damage: the possession it illustrates is already under way.
  func updateCortejoMushrooms(dt: CGFloat) {
    guard !cortejoMushrooms.isEmpty else { return }
    let snapshot = obstacles
    for i in cortejoMushrooms.indices {
      cortejoMushrooms[i].lifeRemaining -= Double(dt)
      guard let target = snapshot.first(where: { $0.id == cortejoMushrooms[i].targetID }) else {
        cortejoMushrooms[i].lifeRemaining = -1
        continue
      }
      let dx = target.x - cortejoMushrooms[i].x
      let dy = target.y - cortejoMushrooms[i].y
      let dist = max(1, (dx * dx + dy * dy).squareRoot())
      if dist <= Self.cortejoMushroomHitDistance {
        cortejoMushrooms[i].lifeRemaining = -1
        continue
      }
      cortejoMushrooms[i].x += dx / dist * Self.cortejoMushroomSpeed * dt
      cortejoMushrooms[i].y += dy / dist * Self.cortejoMushroomSpeed * dt
    }
    cortejoMushrooms.removeAll { $0.lifeRemaining <= 0 }
  }

  func updateCortejo(dt: CGFloat) {
    guard obstacles.contains(where: { $0.isChaser || $0.vibrateRemaining > 0 }) else { return }

    for i in obstacles.indices where obstacles[i].vibrateRemaining > 0 && obstacles[i].fadeRemaining <= 0 {
      obstacles[i].vibrateRemaining = max(0, obstacles[i].vibrateRemaining - Double(dt))
      if obstacles[i].vibrateRemaining == 0 { obstacles[i].isChaser = true }
    }

    // Targets are read from a snapshot to avoid overlapping access.
    let snapshot = obstacles
    let speed = obstacleSpeed * Self.cortejoChaseFactor
    for i in obstacles.indices where obstacles[i].isChaser && obstacles[i].fadeRemaining <= 0 {
      var chaser = obstacles[i]
      let target = snapshot.first { $0.id == chaser.chaseTargetID && !$0.isChaser && $0.fadeRemaining <= 0 }
        ?? snapshot
          .filter { !$0.isChaser && $0.fadeRemaining <= 0 && $0.vibrateRemaining <= 0 && $0.parentID == nil }
          .min { distSq(chaser.x, chaser.y, $0.x, $0.y) < distSq(chaser.x, chaser.y, $1.x, $1.y) }
      guard let target else {
        chaser.despawn = true
        obstacles[i] = chaser
        continue
      }
      chaser.chaseTargetID = target.id
      let dx = target.x - chaser.x
      let dy = target.y - chaser.y
      let dist = max(1, (dx * dx + dy * dy).squareRoot())
      chaser.x += dx / dist * speed * dt
      chaser.y += dy / dist * speed * dt
      chaser.facing = dx > 0 ? 1 : -1
      if chaser.style == .spin { chaser.rotation += Double(speed) * Double(dt) * 0.6 }

      if distSq(chaser.x, chaser.y, target.x, target.y) <= Self.cortejoCatchDistance * Self.cortejoCatchDistance {
        chaser.fadeRemaining = Self.obstacleFadeDuration
        chaser.velocityX = 0
        chaser.velocityY = 0
        if let ti = obstacles.firstIndex(where: { $0.id == target.id }) {
          obstacles[ti].fadeRemaining = Self.obstacleFadeDuration
          obstacles[ti].velocityX = 0
          obstacles[ti].velocityY = 0
        }
        spawnCortejoConfetti(x: (chaser.x + target.x) / 2, y: (chaser.y + target.y) / 2)
        Current.soundPlayer.play(.coin, shouldDebounce: false)
      }
      obstacles[i] = chaser
    }
    obstacles.removeAll { $0.despawn }
  }

  /// Reuses `spawnJaleo` emoji pops; emoji keep their own red color regardless of the jaleo tint, so no
  /// new particle type is needed.
  func spawnCortejoConfetti(x: CGFloat, y: CGFloat) {
    let glyphs = ["🌹", "❤️", "🌹", "❤️", "🌹"]
    for (index, glyph) in glyphs.enumerated() {
      let column = CGFloat(index - glyphs.count / 2)
      spawnJaleo(glyph, x: x + column * 16, y: y - 8, size: index == 0 ? 30 : 24, riseRate: Self.jaleoDriftRise, ttl: 1.1)
    }
  }
}
