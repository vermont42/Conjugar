//
//  GameState.swift
//  Conjugar
//

import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class GameState {
  static let levelCount = 6
  static let sideMargin: CGFloat = 8
  static let platformThickness: CGFloat = 14
  static let ladderWidth: CGFloat = 34

  static let playerWidth: CGFloat = 44
  static let playerHeight: CGFloat = 30
  static let bullSize: CGFloat = 70
  static let bullfighterSize: CGFloat = 40
  static let obstacleSize: CGFloat = 30
  /// Collision size for an obstacle — deliberately smaller than its drawn box.
  /// Obstacle emoji sit inside transparent glyph padding, so the full 30 pt box
  /// registers "phantom" hits when a jump has visually cleared the obstacle. This
  /// tighter box makes the rule honest: if the player's arc doesn't touch the
  /// obstacle, it doesn't cost health.
  static let obstacleHitSize: CGFloat = 20
  static let capeSize: CGFloat = 34

  static let gravity: CGFloat = 1400
  static let playerSpeed: CGFloat = 150
  static let climbSpeed: CGFloat = 110
  // Jumping is for dodging enemies only — deliberately too weak to reach the
  // next platform up (max hop ≈ jumpImpulse² / 2·gravity, kept below the gap).
  static let jumpImpulse: CGFloat = 360
  static let climbTolerance: CGFloat = 34

  static let obstacleRollSpeed: CGFloat = 95
  static let obstacleSpawnInterval: Double = 2.0
  static let bullThrowDuration: Double = 0.5
  static let bullPaceSpeed: CGFloat = 42

  static let stageCount = 5
  static let stageSpeedFactor: CGFloat = 1.05
  static let escapeRiseSpeed: CGFloat = 260
  static let respawnGrace: Double = 1.0

  static let capeDuration: Double = 7
  static let capeBlinkDuration: Double = 2
  static let maxHealth = 4
  static let damageCooldownDuration: Double = 1.0

  static let speedDuration: Double = 7
  static let speedFactor: CGFloat = 2
  static let serenataDuration: Double = 7
  static let serenataDanceInterval: Double = 1.2
  static let serenataNoteLife: Double = 1.0
  /// The note rides half a glyph above the bull's center, so it reads as sounding over him
  /// rather than out of him. The lift lives here rather than in the view so the burst blooms
  /// exactly where the note was.
  static let serenataNoteSize: CGFloat = 22
  static let serenataNoteLift: CGFloat = serenataNoteSize / 2

  static let capeJumpRotation: Double = 90
  static let capeRotationDegreesPerSecond: Double = 360

  static let mechanicFirstDelay: ClosedRange<Double> = 10...18
  static let mechanicRepeatDelay: Double = 25
  static let zombieDuration: Double = 3
  static let zombieSpeedFactor: CGFloat = 0.5
  static let encierroDuration: Double = 4
  static let chargerSpeedFactor: CGFloat = 2
  static let chargerSize: CGFloat = 30
  /// Collision size for a charger, deliberately smaller than its drawn box for the reason
  /// `obstacleHitSize` is: a jump that visually clears the 🐂 costs no health.
  static let chargerHitSize: CGFloat = 20
  static let chargerSpawnInterval: Double = 0.8
  static let apagonDuration: Double = 3.5
  static let apagonFadeIn: Double = 0.3
  static let apagonFadeOut: Double = 0.4
  static let apagonDimOpacity: Double = 0.88
  static let apagonSpotlightRadius: CGFloat = 120

  static let terremotoDuration: Double = 5
  static let earthquakeJiggle: CGFloat = 5
  /// How fast the jiggle phase advances (rad/s) — ~5 Hz.
  static let earthquakeJiggleRate: Double = 32
  static let earthquakeGapFraction: CGFloat = 0.10
  static let earthquakeGapCount = 2
  static let earthquakeGapFade: Double = 1.0
  static let quakeHapticInterval: Double = 0.18
  /// Upward launch given to a rolling obstacle so it arcs over a finished gap (tuned to
  /// clear a `earthquakeGapFraction / earthquakeGapCount`-width gap).
  static let gapHopImpulse: CGFloat = 300

  /// La Camada (obstacles multiply): the one-shot "window" is just long enough for the
  /// babies' birth slide before the scheduler re-arms; the babies then live on their own.
  static let camadaDuration: Double = 0.6
  static let babyScale: CGFloat = 0.5
  static let babyBirthSlide: Double = 0.5
  static let obstacleFadeDuration: Double = 1.0

  static let hitParticleCount = 10
  static let hitParticleLife: Double = 0.5
  static let hitParticleSpeed: CGFloat = 180
  static let hitParticleGravity: CGFloat = 520
  static let hitParticleSize: CGFloat = 6

  static let flechazoDuration: Double = 7
  /// Minimum seconds between fired missiles. A jump inside this window fires none.
  static let flechazoCooldownDuration: Double = 1.0
  static let heartMissileSpeed: CGFloat = 400
  static let heartMissileLife: Double = 1.5
  static let heartMissileHitDistance: CGFloat = 22

  static let matadorHeartGrow: Double = 0.3
  static let matadorHeartFade: Double = 0.3
  static let matadorHeartSize: CGFloat = 18
  /// Where the first heart sits relative to the matador: just off his RIGHT side, at
  /// his sprite's vertical center. `bullfighterY` is the center of the short
  /// `bullfighterSize` collision box while the sprite overhangs it upward by
  /// `GameView.matadorFeetOffset` (−17), so the visual center is that far above it.
  static let matadorHeartOffset = CGSize(width: 26, height: -17)
  static let matadorHeartSpacing: CGFloat = 16

  static let cortejoVibrateDuration: Double = 1.5
  static let cortejoChaseFactor: CGFloat = 1.5
  static let cortejoCatchDistance: CGFloat = 24
  static let cortejoMushroomSpeed: CGFloat = 400
  static let cortejoMushroomLife: Double = 1.5
  static let cortejoMushroomHitDistance: CGFloat = 18

  static let fps = 10

  static let summitsToBoss = 5
  static let bossTransitionDuration = 0.8
  static let introDuration = 2.0
  /// Bull-demo seconds per move, indexed by round (0-based).
  static let demoStepDurations = [0.9, 0.75, 0.6]
  /// After the bull demos the LAST move, the full sequence of cue chips lingers this much longer
  /// before "¡Tu turno!" clears them, a recall beat that matters most for the 5-step round-3
  /// phrases.
  static let demoRecallHold = 1.0
  static let echoTimePerMove = 1.5
  static let echoGrace = 2.0
  static let freezeHold = 1.2
  static let phraseResultHold = 0.9
  static let showboatDuration = 2.0
  static let showboatLiteDuration = 1.0
  static let meterNotches = 6
  /// Phrase length per round (0-based). Round 3 (index 2) is freeze-eligible.
  static let phraseLengths = [3, 4, 5]
  static let movePoints = 50
  static let phraseBonus = 200
  static let bossClearBonus = 2_000
  static let danceBurstDuration = 0.5
  static let screenShakeDuration = 0.25
  static let screenShakeMagnitude: CGFloat = 9
  static let jaleoPopDuration = 1.2
  static let jaleoDriftRise: CGFloat = 26
  /// The dancer's spoken jaleos float up to this fraction of the screen height (the sight-line),
  /// filling the otherwise-dead upper field.
  static let jaleoRiseTargetFraction: CGFloat = 0.42
  /// The slower fade for the dancer's spoken jaleos, so a word stays legible the whole
  /// long climb to the sight-line.
  static let jaleoSpeechDuration = 2.6
  static let victoryHold = 1.5
  /// A held beat after the end scene opens, so the applause and confetti land before the freed
  /// matador starts walking over.
  static let matadorSlideDelay = 0.6
  static let matadorSlideDuration = 2.0
  static let endSceneMusicFade = 1.0
  static let endSceneDancerTurnDelay = 2.0
  static let endSceneDanceInterval = 2.0
  static let endSceneDanceMoveDuration = 1.6
  static let endSceneMooIntervalRange = 4.0...8.0
  /// Every animated move the bull has, including `walk` (danced in place).
  static let endSceneDanceMoves: [BullAction] = [.walk, .stomp, .rear, .bow, .throw]
  static let endSceneBurstIntervalRange = 2.0...4.0
  static let endSceneLiveHold = 5.0
  static let endSceneWideHold = 1.0
  static let endScenePushInDuration = 2.0
  static let endSceneFirstDwell = 0.75
  static let endScenePanLegDuration = 1.5
  static let endSceneMiddleDwell = 1.0
  static let endSceneLastDwell = 1.25
  static let endSceneImageHold = endSceneWideHold + endScenePushInDuration + endSceneFirstDwell
    + endScenePanLegDuration + endSceneMiddleDwell + endScenePanLegDuration + endSceneLastDwell
  static let endSceneIrisDuration = 0.9
  static let endSceneCrossfadeDuration = 0.4
  static let endSceneCaptionFadeDuration = 1.0
  static let bossPedestalSize = CGSize(width: 48, height: 12)

  /// Global time multiplier for the game loop — 1 in normal play. Setting the
  /// `CONJUGAR_GAME_TIME_SCALE` launch environment variable (e.g. `0.1`) slows
  /// the whole simulation down uniformly, so individual animation frames (a
  /// jump's apex, a climb/cape pose) can be caught in a screenshot.
  static let debugTimeScale: CGFloat = {
    if let raw = ProcessInfo.processInfo.environment["CONJUGAR_GAME_TIME_SCALE"],
       let value = Double(raw), value > 0 {
      return CGFloat(value)
    }
    return 1
  }()

  static let debugFlagsDisabled = ProcessInfo.processInfo.environment["CONJUGAR_GAME_DISABLE_FLAGS"] != nil

  static let debugStartAtBoss = ProcessInfo.processInfo.environment["CONJUGAR_GAME_START_BOSS"] != nil

  static let debugStartAtEnd = ProcessInfo.processInfo.environment["CONJUGAR_GAME_START_END"] != nil

  static let debugBossBanked: Int? = {
    guard let raw = ProcessInfo.processInfo.environment["CONJUGAR_GAME_BOSS_BANKED"],
          let value = Int(raw) else {
      return nil
    }
    return value
  }()

  static let debugStartStage: Int? = {
    guard let raw = ProcessInfo.processInfo.environment["CONJUGAR_GAME_STAGE"],
          let value = Int(raw), (1...stageCount).contains(value) else {
      return nil
    }
    return value
  }()

  static let debugForcedPowerUp: PowerUpKind? = {
    switch ProcessInfo.processInfo.environment["CONJUGAR_GAME_POWERUP"] {
    case "cape": return .cape
    case "speed": return .speed
    case "serenata": return .serenata
    case "flechazo": return .flechazo
    case "cortejo": return .cortejo
    default: return nil
    }
  }()

  static let debugForcedMechanic: ChallengeMechanic? = {
    switch ProcessInfo.processInfo.environment["CONJUGAR_GAME_MECHANIC"] {
    case "zombie": return .zombie
    case "encierro": return .encierro
    case "apagon": return .apagon
    case "terremoto": return .terremoto
    case "camada", "multiply": return .camada
    default: return nil
    }
  }()

  // No obstacle set may contain plain ⚡, the speed pickup.
  static let flagEmojis = [
    "🇪🇸", "🇲🇽", "🇦🇷", "🇨🇴", "🇵🇪", "🇨🇱", "🇻🇪", "🇪🇨", "🇬🇹", "🇨🇺",
    "🇧🇴", "🇩🇴", "🇭🇳", "🇵🇾", "🇸🇻", "🇳🇮", "🇨🇷", "🇺🇾", "🇵🇦"
  ]
  static let animalEmojis = ["🐎", "🐖", "🐑", "🐐", "🐄"]
  static let ballEmojis = ["⚽", "🏀", "🎾", "⚾", "🏐", "🏉"]
  static let vehicleEmojis = ["🚗", "🚕", "🚌", "🏎️", "🛵", "🚜"]
  static let skyEmojis = ["☀️", "⛅", "☁️", "🌧️", "🌩️", "🌪️"]

  static let stageObstacleEmojis: [[String]] = [flagEmojis, animalEmojis, ballEmojis, vehicleEmojis, skyEmojis]
  static let stageObstacleStyles: [ObstacleStyle] = [.spin, .face, .spin, .face, .upright]

  var screenSize: CGSize = .zero
  var didConfigure = false
  var platforms: [Platform] = []
  var ladders: [Ladder] = []
  var obstacles: [Obstacle] = []
  var powerUps: [PowerUp] = []
  var obstacleCounter = 0
  var stagePowerUpKind: PowerUpKind = .cape
  var powerUpBag: [PowerUpKind] = []
  /// The current stage, 1…`stageCount`. Invariant during the climb: `stage == summitCount + 1`.
  var stage = 1

  var assignedMechanic: ChallengeMechanic = .zombie
  var mechanicBag: [ChallengeMechanic] = []
  /// The mechanic currently disrupting the climb. While non-nil the scheduler counts down
  /// `mechanicRemaining` instead of `mechanicCountdown`.
  var activeMechanic: ChallengeMechanic?
  var mechanicCountdown: Double = 0
  var mechanicRemaining: Double = 0

  var chargers: [Charger] = []
  var chargerCounter = 0
  var chargerSpawnTimer: Double = 0
  /// Whether this encierro window has already sent a charger down the player's girder. The
  /// window's first charger targets it (the stampede must threaten the player at least once), the
  /// rest pick a random girder. Reset at each window start.
  var encierroCoveredPlayerLevel = false

  var apagonDim: CGFloat = 0

  var platformGaps: [PlatformGap] = []
  var platformGapCounter = 0
  var earthquakePhase: Double = 0
  var quakeHapticTimer: Double = 0

  var flechazoRemaining: Double = 0
  var flechazoCooldown: Double = 0
  var heartMissiles: [HeartMissile] = []
  var heartMissileCounter = 0
  var matadorHearts: [MatadorHeart] = []
  var matadorHeartCounter = 0

  var hitParticles: [HitParticle] = []
  var hitParticleCounter = 0

  // El Cortejo (mushroom chaser): banked jump-retrigger charges. A pickup grants 3 (one
  // spent at once if idle, the rest on later jumps once each chase finishes); a second
  // pickup banks onto the remainder. Persist across stage summits like the power-up timers;
  // cleared on death/new game.
  var cortejoCharges = 0
  var cortejoMushrooms: [CortejoMushroom] = []
  var cortejoMushroomCounter = 0

  var playerX: CGFloat = 0
  var playerY: CGFloat = 0
  var playerVelocityY: CGFloat = 0
  var playerGrounded = true
  var playerClimbing = false
  var climbingLadder: Int?
  var playerLevel = 0
  var playerFacing: CGFloat = 1
  var playerPhase: Double = 0
  var playerAction: PlayerAction = .idle

  var movingLeft = false
  var movingRight = false
  var movingUp = false
  var movingDown = false

  var capedRemaining: Double = 0
  var capeRotation: Double = 0
  /// Which way the current jump turns the cape: +1 clockwise (facing right), −1
  /// counter-clockwise (facing left), 0 while it is unwinding back to standard.
  var capeRotationDirection: Double = 0
  var speedRemaining: Double = 0
  var serenataRemaining: Double = 0
  var serenataDanceTimer: Double = 0
  var serenataNotes: [SerenataNote] = []
  var serenataNoteCounter = 0
  var health = GameState.maxHealth
  var damageCooldown: Double = 0

  var isCaped: Bool { capedRemaining > 0 }

  /// Gameplay (`isCaped`) stays true for the whole `capeDuration`; only the *visual* blinks.
  var isCapeVisible: Bool { powerUpVisible(remaining: capedRemaining) }

  var isFlechazoActive: Bool { flechazoRemaining > 0 }

  var earthquakeShakeOffsetY: CGFloat {
    activeMechanic == .terremoto ? CGFloat(sin(earthquakePhase)) * Self.earthquakeJiggle : 0
  }

  var canClimbUp: Bool {
    if playerClimbing { return true }
    guard playerGrounded else { return false }
    return ladders.contains { abs(playerX - $0.x) < Self.climbTolerance && $0.lowerLevel == playerLevel }
  }

  var canClimbDown: Bool {
    if playerClimbing { return true }
    guard playerGrounded else { return false }
    return ladders.contains { abs(playerX - $0.x) < Self.climbTolerance && $0.upperLevel == playerLevel }
  }

  var bullX: CGFloat = 0
  var bullY: CGFloat = 0
  var bullDirection: CGFloat = 1
  var bullFacing: CGFloat = 1
  var bullPhase: Double = 0
  var bullAction: BullAction = .idle
  var bullThrowTimer: Double = 0
  var obstacleSpawnTimer: Double = GameState.obstacleSpawnInterval

  var bullfighterX: CGFloat = 0
  var bullfighterY: CGFloat = 0
  var bullfighterHomeX: CGFloat = 0
  var bullfighterHomeY: CGFloat = 0

  var phase: GamePhase = .climb
  var summitCount = 0
  /// Accumulating score, undisplayed for now.
  var score = 0
  /// Banked phrases 0…meterNotches — the Duende meter AND the fight's progress.
  var banked = 0
  var duelState: DuelState = .bullDemo(step: 0)
  var phraseSequence: [DanceMove] = []
  var bossTransition: Double = 0
  var introTimer: Double = 0
  var didLlamada = false
  var duelTimer: Double = 0
  var echoRemaining: Double = 0
  var echoTotal: Double = 1
  var freezeTimer: Double = 0
  var showboatDidRear = false
  /// The 🔥 freeze fake-out's correct input is *nothing*, and no button says so, so the first
  /// freeze slot of each boss run pops a "🔥 = ¡quieta!" hint.
  var didShowFreezeHint = false
  var playerMoveTimer: Double = 0
  var bullMoveTimer: Double = 0
  var screenShake: Double = 0
  var sineTime: Double = 0
  var jaleoPops: [JaleoPop] = []
  var jaleoCounter = 0
  var victoryTimer: Double = 0
  var endSceneTime: Double = 0
  var bossMusicStarted = false
  var endSceneMusicStarted = false
  var endSceneBurstDone = false
  var endSceneDanceTimer: Double = 0
  var endSceneMooTimer: Double = 0
  var endSceneBurstTimer: Double = 0
  /// `endSceneSlideTime` stands still during an iris wipe, and the view sets `endSceneCrossfade`
  /// under Reduce Motion.
  var endSceneSlide: EndSceneSlide = .live
  var endSceneIncomingSlide: EndSceneSlide?
  var endSceneIrisProgress: Double = 0
  var endSceneSlideTime: Double = 0
  var endSceneCallsPlayed = 0
  var endSceneCrossfade = false
  /// Latches true the moment the player wins, hiding the Duende meter for the rest of the boss
  /// sequence. Cleared by `reset()`.
  var hasWon = false
  var introFromPlayerX: CGFloat = 0
  var introFromPlayerY: CGFloat = 0
  var introFromBullX: CGFloat = 0
  var introFromBullY: CGFloat = 0
  var introFromMatadorX: CGFloat = 0
  var introFromMatadorY: CGFloat = 0
  /// Injectable RNG so tests can script exact phrases (seeded `SplitMix64`).
  var bossRNG: any RandomNumberGenerator = SystemRandomNumberGenerator()

  private var lastUpdateTime: Date?

  func configure(screenSize: CGSize) {
    guard !didConfigure, screenSize.width > 0, screenSize.height > 0 else { return }
    self.screenSize = screenSize
    buildLevel()
    reset()
    if let startStage = Self.debugStartStage {
      summitCount = startStage - 1
      stage = startStage
    }
    didConfigure = true
    Current.analytics.signal(name: .startGame)
    startAudio()
    if Self.debugStartAtEnd {
      debugJumpToEndScene()
    } else if Self.debugStartAtBoss {
      enterBossIntro()
      if let prefill = Self.debugBossBanked {
        banked = min(max(prefill, 0), Self.meterNotches - 1)
      }
    }
  }

  /// Re-deal the level for a new field size (device rotation, Split View / Stage Manager resize
  /// on iPad). A climbing player soft-respawns to the bottom of the current stage; stage, summit,
  /// and score survive. A no-op before the first `configure` and when the size hasn't
  /// meaningfully changed.
  func reconfigure(screenSize newSize: CGSize) {
    guard didConfigure, newSize.width > 0, newSize.height > 0 else { return }
    guard abs(newSize.width - screenSize.width) >= 1 || abs(newSize.height - screenSize.height) >= 1 else { return }
    self.screenSize = newSize
    buildLevel()
    if phase == .climb {
      respawn()
      rebuildPowerUps(kind: stagePowerUpKind)
      reseatClimbBull()
    } else {
      reseatForResize()
    }
  }

  /// `respawn()` and `buildLevel()` re-place the player and the matador, but the bull's stored
  /// `bullX`/`bullY` are only set per stage, so after a resize its Y is stale (it hangs below the
  /// new platform). Restores Y to the top girder and clamps X into `updateBull`'s pacing range,
  /// keeping its horizontal progress.
  private func reseatClimbBull() {
    let top = Self.levelCount - 1
    let half = Self.bullSize / 2
    bullY = platforms[top].surfaceY - half
    bullX = min(max(bullX, screenSize.width * 0.15 + half), screenSize.width * 0.6)
  }

  /// Drops the old-width obstacles and chargers; they respawn on their own timers.
  private func reseatForResize() {
    obstacles.removeAll()
    chargers.removeAll()
    playerX = dancerStageX
    playerY = dancerStageY
    bullX = bullStageX
    bullY = bullStageY
    bullfighterX = matadorStageX
    bullfighterY = matadorStageY
  }

  /// Warms the SFX players and the emoji glyphs off the main thread so the first flag thrown
  /// never stalls the render or audio path.
  private func startAudio() {
    Current.soundPlayer.warmUpSounds()

    // Pre-rasterize the emoji this game rains into the process-wide glyph cache, off the main
    // actor, so the first frame that draws one is a cache hit. Obstacles are the worst first-draw
    // offender. (The jaleo pops are Spanish words, not emoji.)
    let obstacleGlyphs = Self.stageObstacleEmojis.flatMap { $0 }
    // ❤️ is also in `bossGlyphs`, harmlessly warmed twice.
    let subidaGlyphs = obstacleGlyphs + ["🐂", "⚡", "🎸", "❤️", "🍄", "🎵"]
    let bossGlyphs: [(String, CGFloat)] = ["🔥", "✨", "🌹", "❤️"].map { ($0, 30) }
    let glyphs: [(String, CGFloat)] = subidaGlyphs.map { ($0, 28) } + bossGlyphs
    Task.detached(priority: .userInitiated) {
      GlyphWarmer.warm(glyphs)
    }

    Current.soundPlayer.startMusic(.gameLoop)
  }

  func stopAudio() {
    if phase == .endScene {
      Current.soundPlayer.stopMusic(fadeDuration: Self.endSceneMusicFade)
    } else {
      Current.soundPlayer.stopMusic()
    }
  }

  private func buildLevel() {
    let w = screenSize.width
    let h = screenSize.height

    let topY = h * 0.16
    let bottomY = h * 0.78
    let spacing = (bottomY - topY) / CGFloat(Self.levelCount - 1)
    let platformWidth = w - 2 * Self.sideMargin
    platforms = (0..<Self.levelCount).map { level in
      let centerY = bottomY - CGFloat(level) * spacing
      let rect = CGRect(
        x: Self.sideMargin,
        y: centerY - Self.platformThickness / 2,
        width: platformWidth,
        height: Self.platformThickness
      )
      return Platform(id: level, level: level, rect: rect)
    }

    // Ladders: one per gap, staggered left/right so the player must traverse each
    // level to reach the next ladder.
    ladders = (0..<(Self.levelCount - 1)).map { gap in
      let x = w * (gap % 2 == 0 ? 0.75 : 0.25)
      return Ladder(
        id: gap,
        lowerLevel: gap,
        upperLevel: gap + 1,
        x: x,
        topY: platforms[gap + 1].surfaceY,
        bottomY: platforms[gap].surfaceY
      )
    }

    bullfighterHomeX = w * 0.72
    bullfighterHomeY = platforms[Self.levelCount - 1].surfaceY - Self.bullfighterSize / 2
    bullfighterX = bullfighterHomeX
    bullfighterY = bullfighterHomeY
  }

  /// Death doesn't route here; it soft-respawns via `respawn()`, which keeps
  /// `stage`/`summitCount`/`score`.
  func reset() {
    let w = screenSize.width
    let top = Self.levelCount - 1
    stage = 1
    summitCount = 0
    score = 0

    phase = .climb
    banked = 0
    duelState = .bullDemo(step: 0)
    phraseSequence = []
    bossTransition = 0
    introTimer = 0
    didLlamada = false
    duelTimer = 0
    echoRemaining = 0
    echoTotal = 1
    freezeTimer = 0
    showboatDidRear = false
    didShowFreezeHint = false
    playerMoveTimer = 0
    bullMoveTimer = 0
    screenShake = 0
    jaleoPops.removeAll()
    victoryTimer = 0
    endSceneTime = 0
    bossMusicStarted = false
    endSceneMusicStarted = false
    endSceneBurstDone = false
    endSceneDanceTimer = 0
    endSceneMooTimer = 0
    endSceneBurstTimer = 0
    resetEndSceneSlideshow()
    hasWon = false
    bullfighterX = bullfighterHomeX
    bullfighterY = bullfighterHomeY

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

    capedRemaining = 0
    capeRotation = 0
    capeRotationDirection = 0
    speedRemaining = 0
    serenataRemaining = 0
    serenataDanceTimer = 0
    serenataNotes.removeAll()
    health = Self.maxHealth
    damageCooldown = 0

    obstacles.removeAll()
    obstacleCounter = 0
    obstacleSpawnTimer = Self.obstacleSpawnInterval
    powerUpBag.removeAll()
    mechanicBag.removeAll()
    activeMechanic = nil
    mechanicRemaining = 0
    apagonDim = 0
    chargers.removeAll()
    chargerCounter = 0
    platformGaps.removeAll()
    earthquakePhase = 0
    quakeHapticTimer = 0
    flechazoRemaining = 0
    flechazoCooldown = 0
    heartMissiles.removeAll()
    matadorHearts.removeAll()
    hitParticles.removeAll()
    cortejoCharges = 0
    cortejoMushrooms.removeAll()
    assignStagePowerUp()
    assignStageMechanic()

    bullX = w * 0.4
    bullY = platforms[top].surfaceY - Self.bullSize / 2
    bullDirection = 1
    bullFacing = 1
    bullPhase = 0
    bullAction = .idle
    bullThrowTimer = 0

    lastUpdateTime = nil
  }

  func update(currentTime: Date) {
    let rawDt: CGFloat
    if let last = lastUpdateTime {
      rawDt = CGFloat(currentTime.timeIntervalSince(last))
    } else {
      rawDt = 0
    }
    lastUpdateTime = currentTime

    // Skip the first frame and any big hitch (returning from background).
    guard didConfigure, rawDt > 0, rawDt < 1 else { return }

    // Clamp so a sub-second hitch isn't applied in one giant step (prevents
    // tunneling through platform/flag collision tests).
    let dt = min(rawDt, 1.0 / 30.0) * Self.debugTimeScale

    sineTime += Double(dt)

    // The climb pipeline runs only in `.climb`, so its derived actions never stomp the escape
    // rise (`updateEscape`) or the boss's commanded dance bursts (`updateBoss`).
    guard phase == .climb else {
      if phase == .escape {
        updateEscape(dt: dt)
      } else {
        updateBoss(dt: dt)
      }
      return
    }

    if damageCooldown > 0 { damageCooldown = max(0, damageCooldown - Double(dt)) }
    if capedRemaining > 0 { capedRemaining = max(0, capedRemaining - Double(dt)) }
    if speedRemaining > 0 { speedRemaining = max(0, speedRemaining - Double(dt)) }
    if flechazoRemaining > 0 { flechazoRemaining = max(0, flechazoRemaining - Double(dt)) }
    if flechazoCooldown > 0 { flechazoCooldown = max(0, flechazoCooldown - Double(dt)) }
    if serenataRemaining > 0 {
      serenataRemaining = max(0, serenataRemaining - Double(dt))
      if serenataRemaining == 0 {
        Current.soundPlayer.play(.snort, shouldDebounce: false, volume: 0.4)
      }
    }

    // The up/down buttons vanish when not at a ladder; if one is removed mid-press
    // its gesture may never fire `.onEnded`, so clear a stranded climb intent here.
    if !canClimbUp { movingUp = false }
    if !canClimbDown { movingDown = false }

    updatePlayer(dt: dt)
    // The carried cape's quarter-turn tracks `playerGrounded`, so it ages after the
    // physics step that sets it.
    updateCapeRotation(dt: dt)
    updateBull(dt: dt)
    // The mechanic scheduler runs before the obstacles move: an active zombie window re-routes
    // `updateObstacles` to homing.
    updateMechanicScheduler(dt: dt)
    updateObstacles(dt: dt)
    // La Camada babies mirror their parents' post-move positions.
    updateBabies(dt: dt)
    updateCortejo(dt: dt)
    updateHeartMissiles(dt: dt)
    updateCortejoMushrooms(dt: dt)
    updateSerenataNotes(dt: dt)
    updateMatadorHearts(dt: dt)
    updateObstacleFades(dt: dt)
    updateTerremoto(dt: dt)
    updateHitParticles(dt: dt)
    updateChargers(dt: dt)
    advanceAnimations(dt: dt)
    // Age any drifting jaleo pops during the climb too (the "¡Nivel N!" stage banner is spawned
    // here); otherwise they never fade and stack across stages.
    advanceJaleoPops(dt: Double(dt))
    resolveCollisions()
    checkReachedBull()
  }

  /// Shared by the climb pipeline and the boss cosmetics.
  func advanceJaleoPops(dt: Double) {
    for i in jaleoPops.indices {
      jaleoPops[i].ttl -= dt
    }
    jaleoPops.removeAll { $0.ttl <= 0 }
  }

  /// Centered-rectangle AABB overlap test.
  func rectsIntersect(
    _ ax: CGFloat, _ ay: CGFloat, _ aw: CGFloat, _ ah: CGFloat,
    _ bx: CGFloat, _ by: CGFloat, _ bw: CGFloat, _ bh: CGFloat
  ) -> Bool {
    abs(ax - bx) < (aw + bw) / 2 && abs(ay - by) < (ah + bh) / 2
  }

  /// Lets the homing subsystems (missiles, chasers) pick nearest targets and test hits without a
  /// `squareRoot` per comparison.
  func distSq(_ ax: CGFloat, _ ay: CGFloat, _ bx: CGFloat, _ by: CGFloat) -> CGFloat {
    let dx = ax - bx
    let dy = ay - by
    return dx * dx + dy * dy
  }

  func spawnHitParticles(x: CGFloat, y: CGFloat) {
    spawnParticleFan(x: x, y: y) { _ in .yellow }
  }

  func spawnFanfareParticles(x: CGFloat, y: CGFloat) {
    spawnParticleFan(x: x, y: y) { $0.isMultiple(of: 2) ? .yellow : .blue }
  }

  /// A deterministic radial spread (with a slight upward bias) so a burst needs no RNG and stays
  /// reproducible under test.
  private func spawnParticleFan(x: CGFloat, y: CGFloat, tint: (Int) -> ParticleTint) {
    for i in 0..<Self.hitParticleCount {
      let angle = 2 * Double.pi * Double(i) / Double(Self.hitParticleCount)
      let speed = Self.hitParticleSpeed * (i % 2 == 0 ? 1.0 : 0.65)
      hitParticles.append(
        HitParticle(
          id: hitParticleCounter,
          x: x, y: y,
          velocityX: CGFloat(cos(angle)) * speed,
          velocityY: CGFloat(sin(angle)) * speed - Self.hitParticleSpeed * 0.3,
          ttl: Self.hitParticleLife,
          initialTTL: Self.hitParticleLife,
          size: Self.hitParticleSize,
          tint: tint(i)
        )
      )
      hitParticleCounter += 1
    }
  }

  func updateHitParticles(dt: CGFloat) {
    guard !hitParticles.isEmpty else { return }
    for i in hitParticles.indices {
      hitParticles[i].velocityY += Self.hitParticleGravity * dt
      hitParticles[i].x += hitParticles[i].velocityX * dt
      hitParticles[i].y += hitParticles[i].velocityY * dt
      hitParticles[i].ttl -= Double(dt)
    }
    hitParticles.removeAll { $0.ttl <= 0 }
  }
}
