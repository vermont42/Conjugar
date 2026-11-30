//
//  GameState+Mechanics.swift
//  Conjugar
//

import CoreGraphics

extension GameState {
  func drawStageMechanic() -> ChallengeMechanic {
    if let forced = Self.debugForcedMechanic { return forced }
    if mechanicBag.isEmpty {
      mechanicBag = ChallengeMechanic.allCases.shuffled(using: &bossRNG)
    }
    return mechanicBag.removeLast()
  }

  func assignStageMechanic() {
    assignedMechanic = drawStageMechanic()
    armMechanicCountdown(firstDelay: true)
  }

  func armMechanicCountdown(firstDelay: Bool) {
    if Self.debugForcedMechanic != nil {
      mechanicCountdown = 2.0
    } else if firstDelay {
      mechanicCountdown = Double.random(in: Self.mechanicFirstDelay, using: &bossRNG)
    } else {
      mechanicCountdown = Self.mechanicRepeatDelay
    }
  }

  func updateMechanicScheduler(dt: CGFloat) {
    if activeMechanic != nil {
      mechanicRemaining -= Double(dt)
      if mechanicRemaining <= 0 {
        endMechanic()
      }
    } else {
      mechanicCountdown -= Double(dt)
      if mechanicCountdown <= 0 {
        startMechanic()
      }
    }
    updateApagon()
  }

  func startMechanic() {
    activeMechanic = assignedMechanic
    mechanicRemaining = mechanicDuration(assignedMechanic)
    switch assignedMechanic {
    case .zombie:
      spawnBullSpeech(L.Game.zombieAnnouncement)
      Current.soundPlayer.play(.zombieGroan, shouldDebounce: false)
    case .encierro:
      spawnBullSpeech(L.Game.encierroAnnouncement)
      Current.soundPlayer.play(.stampede, shouldDebounce: false)
      chargerSpawnTimer = 0
      encierroCoveredPlayerLevel = false
    case .apagon:
      spawnBullSpeech(L.Game.apagonAnnouncement)
      Current.soundPlayer.play(.lightsOut, shouldDebounce: false)
    case .terremoto:
      spawnBullSpeech(L.Game.earthquakeAnnouncement)
      Current.soundPlayer.play(.stampede, shouldDebounce: false)   // shared w/ encierro: literally a rumble
      Current.hapticPlayer.prepare()
      earthquakePhase = 0
      quakeHapticTimer = 0
      openPlatformGaps()
    case .camada:
      // `camadaDuration` is just long enough for the birth slide before the scheduler re-arms; the babies
      // then live on independently.
      spawnBullSpeech(L.Game.multiplyAnnouncement)
      Current.soundPlayer.play(.chirp, shouldDebounce: false)      // a light "poof" (not .pop — the jump cue)
      spawnBabies()
    }
  }

  /// A natural apagón end pops the lights back on; a cancel (escape, boss, respawn) does not, so a
  /// between-stage or death transition isn't punctuated by the pop.
  func endMechanic() {
    let ending = activeMechanic
    finishActiveMechanic()
    if ending == .apagon {
      Current.soundPlayer.play(.pop, shouldDebounce: false)
    }
    armMechanicCountdown(firstDelay: false)
  }

  /// Does not re-arm the countdown, because escape, boss entry, and respawn each rebuild or re-arm
  /// the scheduler on their own. Unlike a natural end, it also clears any 🐂 chargers still crossing,
  /// which belong to the interrupted climb.
  func cancelActiveMechanic() {
    finishActiveMechanic()
    chargers.removeAll()
  }

  private func finishActiveMechanic() {
    switch activeMechanic {
    case .zombie:
      reintegrateZombieObstacles()
    case .terremoto:
      platformGaps.removeAll()
    default:
      break
    }
    activeMechanic = nil
    mechanicRemaining = 0
    apagonDim = 0
  }

  func mechanicDuration(_ mechanic: ChallengeMechanic) -> Double {
    switch mechanic {
    case .zombie: return Self.zombieDuration
    case .encierro: return Self.encierroDuration
    case .apagon: return Self.apagonDuration
    case .terremoto: return Self.terremotoDuration
    case .camada: return Self.camadaDuration
    }
  }

  func spawnBullSpeech(_ text: String) {
    // Held fully opaque and stationary for 1 s so it is readable, then fades and rises over the
    // usual 2 s.
    spawnJaleo(text, x: bullX, y: bullY + Self.bullSize, size: 30, riseRate: Self.jaleoDriftRise, ttl: 3.0, hold: 1.0)
  }

  func updateZombieObstacles(dt: CGFloat) {
    let speed = obstacleSpeed * Self.zombieSpeedFactor
    for i in obstacles.indices {
      var f = obstacles[i]
      if f.isSpecial { continue }
      let dx = playerX - f.x
      let dy = playerY - f.y
      let dist = max(1, (dx * dx + dy * dy).squareRoot())
      let velocityX = dx / dist * speed
      let velocityY = dy / dist * speed
      f.x += velocityX * dt
      f.y += velocityY * dt
      f.velocityX = velocityX
      f.velocityY = velocityY
      if f.style == .spin {
        f.rotation += Double(velocityX) * Double(dt) * 0.6
      }
      if abs(velocityX) > 0.001 {
        f.facing = velocityX > 0 ? 1 : -1
      }
      obstacles[i] = f
    }
  }

  func reintegrateZombieObstacles() {
    for i in obstacles.indices {
      relevel(&obstacles[i])
    }
    obstacles.removeAll { $0.despawn }
  }

  /// Sets `level` one above the nearest girder at or below its feet and `falling = true`, so the
  /// landing code in `updateObstacles` snaps it down and re-rolls its horizontal speed and facing.
  func relevel(_ obstacle: inout Obstacle) {
    let feet = obstacle.y + Self.obstacleSize / 2
    guard let target = platforms
      .filter({ $0.surfaceY >= feet })
      .min(by: { $0.surfaceY < $1.surfaceY }) else {
      obstacle.despawn = true
      return
    }
    obstacle.level = target.level + 1
    obstacle.falling = true
    obstacle.velocityY = 0
  }

  func updateChargers(dt: CGFloat) {
    if activeMechanic == .encierro {
      chargerSpawnTimer -= Double(dt)
      if chargerSpawnTimer <= 0 {
        spawnCharger()
        chargerSpawnTimer = Self.chargerSpawnInterval
      }
    }

    guard !chargers.isEmpty else { return }
    let speed = obstacleSpeed * Self.chargerSpeedFactor
    for i in chargers.indices {
      chargers[i].x += chargers[i].direction * speed * dt
    }
    let margin = Self.chargerSize
    chargers.removeAll { $0.x < -margin || $0.x > screenSize.width + margin }
  }

  private func spawnCharger() {
    let top = Self.levelCount - 1
    let level: Int
    if !encierroCoveredPlayerLevel && (0..<top).contains(playerLevel) {
      level = playerLevel
      encierroCoveredPlayerLevel = true
    } else {
      level = Int.random(in: 0..<top, using: &bossRNG)
    }
    let direction: CGFloat = Bool.random(using: &bossRNG) ? 1 : -1
    let y = platforms[level].surfaceY - Self.chargerSize / 2
    let startX = direction > 0 ? -Self.chargerSize / 2 : screenSize.width + Self.chargerSize / 2
    chargers.append(Charger(id: chargerCounter, x: startX, y: y, level: level, direction: direction))
    chargerCounter += 1
    Current.soundPlayer.play(.snort, shouldDebounce: true, volume: 0.3)
  }

  func didRespawnFromChargerCollisions() -> Bool {
    for i in chargers.indices {
      let c = chargers[i]
      guard rectsIntersect(
        playerX, playerY, Self.playerWidth, Self.playerHeight,
        c.x, c.y, Self.chargerHitSize, Self.chargerHitSize
      ) else { continue }

      if isCaped {
        chargers[i].despawn = true
        Current.soundPlayer.play(.chomp, shouldDebounce: true)
      } else if damageCooldown <= 0 {
        health -= 1
        damageCooldown = Self.damageCooldownDuration
        chargers[i].despawn = true
        if health <= 0 {
          Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: false)
          respawn()
          return true
        }
        Current.soundPlayer.play(.soccerKick, shouldDebounce: false)
      }
    }
    chargers.removeAll { $0.despawn }
    return false
  }

  /// Purely a function of `mechanicRemaining`, with no per-frame randomness and no `dt`
  /// accumulation, so it's deterministic and self-correcting.
  func updateApagon() {
    guard activeMechanic == .apagon else { return }
    let elapsed = Self.apagonDuration - mechanicRemaining
    if elapsed < Self.apagonFadeIn {
      apagonDim = CGFloat(max(0, elapsed) / Self.apagonFadeIn)
    } else if mechanicRemaining < Self.apagonFadeOut {
      apagonDim = CGFloat(max(0, mechanicRemaining) / Self.apagonFadeOut)
    } else {
      apagonDim = 1
    }
  }

  func updateTerremoto(dt: CGFloat) {
    guard activeMechanic == .terremoto || !platformGaps.isEmpty else { return }

    if activeMechanic == .terremoto {
      earthquakePhase += Double(dt) * Self.earthquakeJiggleRate
      quakeHapticTimer -= Double(dt)
      if quakeHapticTimer <= 0 {
        quakeHapticTimer = Self.quakeHapticInterval
        Current.hapticPlayer.play(.impactMedium)   // pulsed rumble (no CoreHaptics continuous)
      }
    }

    for i in platformGaps.indices where platformGaps[i].fadeRemaining > 0 {
      platformGaps[i].fadeRemaining = max(0, platformGaps[i].fadeRemaining - Double(dt))
    }
  }

  func openPlatformGaps() {
    platformGaps.removeAll()
    let gapWidth = (Self.earthquakeGapFraction / CGFloat(Self.earthquakeGapCount))
    // Keep every hole clear of a ladder mouth (a ladder rising FROM or arriving AT this
    // girder), so the quake never severs a climb route and the player can always stand at
    // a ladder base. Clearance = half the ladder + half the dancer, so she fits at the foot.
    let ladderClearance = Self.ladderWidth / 2 + Self.playerWidth / 2
    // A dancer standing still can't step off a hole that opens under her, so keep the holes
    // clear of her footprint on her girder (only while idle — a moving player can dodge).
    let standingStill = playerGrounded && !playerClimbing && !movingLeft && !movingRight
    let playerClearance = Self.playerWidth / 2 + 4
    for platform in platforms {
      let rect = platform.rect
      let width = gapWidth * rect.width
      var forbidden = ladders
        .filter { $0.lowerLevel == platform.level || $0.upperLevel == platform.level }
        .map { ($0.x - ladderClearance)...($0.x + ladderClearance) }
      if standingStill && platform.level == playerLevel {
        forbidden.append((playerX - playerClearance)...(playerX + playerClearance))
      }
      var placed: [ClosedRange<CGFloat>] = []
      for _ in 0..<Self.earthquakeGapCount {
        let minX = rect.minX + width
        let maxX = rect.maxX - width * 2
        guard maxX > minX else { continue }
        // Gives up quietly only if the beam is too crowded to place a hole.
        guard let start = Self.gapStart(width: width, in: minX...maxX, avoiding: forbidden + placed, using: &bossRNG) else {
          continue
        }
        let range = start...(start + width)
        placed.append(range)
        platformGaps.append(
          PlatformGap(id: platformGapCounter, level: platform.level, xRange: range, fadeRemaining: Self.earthquakeGapFade)
        )
        platformGapCounter += 1
      }
    }
  }

  /// A start in `bounds` for a hole `width` wide that overlaps none of `blocked`, drawn evenly
  /// from every such start; nil when none is left. Choosing among the free starts, rather than
  /// drawing a start and retrying when it lands on a ladder mouth, never gives up on a girder
  /// with room. Twelve random tries left about one girder in 95 a hole short (2026-11-27).
  static func gapStart(
    width: CGFloat,
    in bounds: ClosedRange<CGFloat>,
    avoiding blocked: [ClosedRange<CGFloat>],
    using generator: inout some RandomNumberGenerator
  ) -> CGFloat? {
    // A hole starting at s overlaps a closed range a...b when s is in (a - width)...b. The
    // free starts are what is left of `bounds`, kept a hair from each blocked stretch's ends,
    // where the hole would touch a neighbor, and `overlaps` counts touching.
    let margin: CGFloat = 0.5
    let starts = blocked
      .map { ($0.lowerBound - width - margin, $0.upperBound + margin) }
      .sorted { $0.0 < $1.0 }
    var free: [(lower: CGFloat, upper: CGFloat)] = []
    var cursor = bounds.lowerBound
    for (lower, upper) in starts {
      if lower > cursor {
        free.append((cursor, min(lower, bounds.upperBound)))
      }
      cursor = max(cursor, upper)
      if cursor >= bounds.upperBound {
        break
      }
    }
    if cursor < bounds.upperBound {
      free.append((cursor, bounds.upperBound))
    }
    free.removeAll { $0.upper <= $0.lower }
    let total = free.reduce(0) { $0 + ($1.upper - $1.lower) }
    guard total > 0 else {
      return nil
    }
    var roll = CGFloat.random(in: 0..<total, using: &generator)
    for stretch in free {
      let length = stretch.upper - stretch.lower
      if roll < length {
        return stretch.lower + roll
      }
      roll -= length
    }
    return free.last?.lower
  }

  /// A gap stays solid while it fades and is a true hole only once `fadeRemaining` reaches 0.
  func hasFinishedGap(level: Int, x: CGFloat) -> Bool {
    platformGaps.contains { $0.level == level && $0.fadeRemaining <= 0 && $0.xRange.contains(x) }
  }

  /// Lighter than `respawn()`: it keeps the obstacles, power-ups, and stage state. A lethal fall
  /// routes to the full `respawn()`.
  func fellThroughFloor() {
    let w = screenSize.width
    if damageCooldown <= 0 {
      health -= 1
      if health <= 0 {
        Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: false)
        respawn()
        return
      }
      Current.soundPlayer.play(.soccerKick, shouldDebounce: false)
    }
    playerX = w * 0.15
    playerY = platforms[0].surfaceY - Self.playerHeight / 2
    playerVelocityY = 0
    playerGrounded = true
    playerLevel = 0
    playerClimbing = false
    climbingLadder = nil
    damageCooldown = Self.respawnGrace
  }

  /// Babies and chasers are excluded as parents, so a baby can't beget a baby.
  func spawnBabies() {
    let parents = obstacles.filter { $0.parentID == nil && !$0.isChaser && $0.fadeRemaining <= 0 && $0.vibrateRemaining <= 0 }
    for parent in parents {
      let offset = babyBirthOffset(for: parent)
      obstacles.append(
        Obstacle(
          id: obstacleCounter,
          x: parent.x,
          y: parent.y,
          velocityX: parent.velocityX,
          velocityY: parent.velocityY,
          falling: parent.falling,
          level: parent.level,
          emoji: parent.emoji,
          rotation: parent.rotation,
          style: parent.style,
          facing: parent.facing,
          scale: Self.babyScale,
          parentID: parent.id,
          birthRemaining: Self.babyBirthSlide,
          birthOffset: offset
        )
      )
      obstacleCounter += 1
    }
  }

  private func babyBirthOffset(for parent: Obstacle) -> CGSize {
    let magnitude = Self.obstacleSize
    if parent.falling {
      return CGSize(width: 0, height: -magnitude)
    }
    let sign: CGFloat = parent.velocityX >= 0 ? -1 : 1
    return CGSize(width: sign * magnitude, height: 0)
  }

  func updateBabies(dt: CGFloat) {
    guard obstacles.contains(where: { $0.parentID != nil }) else { return }
    // Snapshot so a baby can read its (already-moved) parent without overlapping access.
    let snapshot = obstacles
    for i in obstacles.indices where obstacles[i].parentID != nil {
      var baby = obstacles[i]
      if baby.fadeRemaining > 0 { continue }   // caught in a sympathetic fade — left to the ager
      if baby.birthRemaining > 0 {
        baby.birthRemaining = max(0, baby.birthRemaining - Double(dt))
      }
      guard let parent = snapshot.first(where: { $0.id == baby.parentID }) else {
        baby.despawn = true
        obstacles[i] = baby
        continue
      }
      let progress: CGFloat = baby.birthRemaining > 0 ? CGFloat(1 - baby.birthRemaining / Self.babyBirthSlide) : 1
      baby.x = parent.x + baby.birthOffset.width * progress
      baby.y = parent.y + baby.birthOffset.height * progress
      obstacles[i] = baby
    }
    obstacles.removeAll { $0.despawn }
  }

  /// All babies fade out sympathetically; the parents are untouched.
  func startBabyFade() {
    for i in obstacles.indices where obstacles[i].parentID != nil {
      obstacles[i].fadeRemaining = Self.obstacleFadeDuration
      obstacles[i].velocityX = 0
      obstacles[i].velocityY = 0
    }
  }

  /// Vibrate windows (cortejo pre-chase) are owned by `updateCortejo`, not here.
  func updateObstacleFades(dt: CGFloat) {
    guard obstacles.contains(where: { $0.fadeRemaining > 0 }) else { return }
    for i in obstacles.indices where obstacles[i].fadeRemaining > 0 {
      obstacles[i].fadeRemaining = max(0, obstacles[i].fadeRemaining - Double(dt))
      if obstacles[i].fadeRemaining == 0 { obstacles[i].despawn = true }
    }
    obstacles.removeAll { $0.despawn }
  }
}
