//
//  GameView.swift
//  Conjugar
//
//  The flamenco/bull game, launched full-screen from the Settings tab. Pure SwiftUI:
//  `GeometryReader → TimelineView(.animation) → ZStack`, with the tick driven by
//  `.onChange(of: timeline.date)`. Platforms/ladders are drawn with SwiftUI
//  primitives in Conjugar's palette; the player and bull are rendered cel-shaded
//  sprite flipbooks (indexed by their current frame), with a numbered-box fallback
//  kept only as a safety net for an uncovered action.
//

import SwiftUI
import UIKit

struct GameView: View {
  /// Passed in explicitly because cover content does not inherit a custom `.environment` router,
  /// so the `conjugar://game/boss` deeplink's `pendingBossEntry` can be consumed after configure.
  /// `MainTabView`'s cover is the game's only presenter.
  let router: AppRouter

  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var gameState = GameState()
  @State private var jumpHeld = false
  @State private var heldDanceMoves: Set<DanceMove> = []
  /// The two end-scene images, decoded off the main thread as the end scene opens so
  /// the first wipe doesn't stall on a 3504×2336 JPEG decode. Until they arrive the
  /// slides fall back to the asset-catalog `Image`.
  @State private var preparedSlideImages = PreparedSlideImages()

  /// The play field is capped to a portrait column (width ≤ height × this) so the
  /// vertical climb never stretches into a wide, wrong-aspect field on iPad landscape
  /// or a resized window. Chosen above every iPhone aspect (~0.46–0.56) so phones are
  /// untouched, low enough to keep iPad any-orientation a phone-shaped column.
  private static let maxFieldAspect: CGFloat = 0.62
  private static func fieldSize(in available: CGSize) -> CGSize {
    guard available.width > 0, available.height > 0 else { return available }
    let cappedWidth = min(available.width, available.height * maxFieldAspect)
    return CGSize(width: cappedWidth, height: available.height)
  }

  private static let dirButtonSize: CGFloat = 40
  private static let jumpButtonSize: CGFloat = 51
  private static let bossMoveButtonSize: CGFloat = 52
  private static let bossRowFloorGap: CGFloat = 52
  /// Top of the phrase-success confetti band (field coordinates) — below the Duende
  /// meter and close button.
  private static let bossSuccessConfettiTop: CGFloat = 72

  // Rendered dancer sprites (tools/blender → Assets.xcassets/Game). The visual overhangs the
  // collision box, feet aligned to its bottom edge via dancerFeetOffset. All actions are held to
  // one visual HEIGHT and given their own rendered aspect ratio (widths differ with limb spread),
  // so the character stays one size with feet aligned as the action changes.
  // 57.3 is 56 × 173/169: the cel outline's Freestyle edge adds ~4px to every crop's HEIGHT
  // (169→173) without changing the body's rendered px (the outline is a post-process line outside
  // the mesh bounds), so the same ratio holds the character BODY at 56 pt.
  private static let dancerVisualHeight: CGFloat = 57.3
  private static let dancerFeetOffset: CGFloat = -(dancerVisualHeight - GameState.playerHeight) / 2

  /// The boss dance actions ole and stomp are hand-keyed (`gen_dancer_action.py`).
  private static let spriteActions: Set<PlayerAction> = [.idle, .walk, .climb, .jump, .cape, .capeWalk, .ole, .stomp]

  private static func actionName(_ action: PlayerAction) -> String {
    switch action {
    case .idle: return "idle"
    case .walk: return "walk"
    case .climb: return "climb"
    case .jump: return "jump"
    case .cape: return "cape"
    case .capeWalk: return "capeWalk"
    case .ole: return "ole"
    case .stomp: return "stomp"
    }
  }

  /// The aspect ratios are the rendered union crops' pixel dims (cel + outline), all ~226 tall.
  /// Keeping height fixed and width per-action means `.scaledToFit()` never letterboxes and the
  /// feet stay glued to the frame's bottom edge across actions.
  private static func dancerWidth(_ action: PlayerAction) -> CGFloat {
    let aspect: CGFloat
    switch action {
    case .idle: aspect = 104.0 / 225.0
    case .walk: aspect = 122.0 / 226.0
    case .climb: aspect = 172.0 / 228.0
    case .jump: aspect = 116.0 / 226.0     // apex raises the arms
    case .cape: aspect = 152.0 / 225.0        // wider: muleta held out in front
    case .capeWalk: aspect = 155.0 / 227.0
    case .ole: aspect = 116.0 / 229.0         // arms-up V
    case .stomp: aspect = 108.0 / 229.0       // weight drop + braceo
    }
    return dancerVisualHeight * aspect
  }

  /// Horizontal scale for facing. The renders face LEFT, so mirror (−1) when the
  /// player faces right. Climb is a back-view ladder pose (camera behind the
  /// figure) — left–right symmetric, so never mirror it, or the lean flips.
  private static func dancerMirror(_ action: PlayerAction, facing: CGFloat) -> CGFloat {
    if action == .climb { return 1 }
    return facing >= 0 ? -1 : 1
  }

  /// A subtle per-frame vertical "gait bob" for the walk cycles. With no vertical motion the
  /// gliding dancer reads as a ghost. The platform gap is too short for a true parabola (and the
  /// feet are glued to the platform), so frames 4–6 of the 6-frame walk are nudged up by
  /// `dancerWalkBobHeight`. The profile is indexed by 1-based frame. Returns a y offset in
  /// points, negative = up. Applies to both the plain and caped walks, which share the 6-frame
  /// leg cadence.
  private static let dancerWalkBobHeight: CGFloat = 1
  private static let dancerWalkBobProfile: [CGFloat] = [0, 0, 0, 1, 1, 1]
  private static func dancerWalkBob(_ action: PlayerAction, frame: Int) -> CGFloat {
    guard action == .walk || action == .capeWalk else { return 0 }
    guard (1...dancerWalkBobProfile.count).contains(frame) else { return 0 }
    return -dancerWalkBobProfile[frame - 1] * dancerWalkBobHeight
  }

  // The bull sprites are drawn at one constant scale rather than a fixed height. Every action's
  // crop spans the same body length, so a constant scale keeps the body one size while a throw's
  // reared head extends upward. Visual only; collision is `GameState.bullSize`.
  private static let bullScale: CGFloat = 0.314   // screen points per render-crop pixel

  /// Union-crop pixel dims (W, H) per action, from `pack_or_rename.sh` (512-render,
  /// cel + ivory-horn accents + outline-width 2).
  private static func bullCrop(_ action: BullAction) -> (w: CGFloat, h: CGFloat) {
    switch action {
    case .idle:  return (436, 230)
    case .walk:  return (452, 248)
    case .throw: return (452, 306)
    case .stomp: return (452, 306)
    case .rear:  return (452, 294)
    case .bow:   return (452, 232)
    }
  }

  /// Stomp, rear, and bow are hand-keyed (`gen_bull_action.py`).
  private static let bullSpriteActions: Set<BullAction> = [.idle, .walk, .throw, .stomp, .rear, .bow]

  private static func bullActionName(_ action: BullAction) -> String {
    switch action {
    case .idle: return "idle"
    case .walk: return "walk"
    case .throw: return "throw"
    case .stomp: return "stomp"
    case .rear: return "rear"
    case .bow: return "bow"
    }
  }

  private static func bullWidth(_ action: BullAction) -> CGFloat { bullCrop(action).w * bullScale }
  private static func bullHeight(_ action: BullAction) -> CGFloat { bullCrop(action).h * bullScale }

  /// Aligns the visual's bottom edge (the union crop's lowest foot) with the collision box
  /// bottom, which is the platform.
  private static func bullFeetOffset(_ action: BullAction) -> CGFloat {
    -(bullHeight(action) - GameState.bullSize) / 2
  }

  /// The renders face LEFT, so mirror (−1) when the bull faces right.
  private static func bullMirror(_ facing: CGFloat) -> CGFloat {
    facing >= 0 ? -1 : 1
  }

  // The matador is a static one-frame goal figure. The rendered sprite is taller than the 40pt
  // `bullfighterSize` collision box, so it overhangs upward with its feet (the crop's lowest
  // pixel) aligned to the box bottom. Rendered front-on (`--view back` = the face), hands on
  // hips, so unlike the dancer and bull side renders he is NEVER mirrored.
  //
  // Union-crop pixel dims (W, H) from `pack_or_rename.sh` (512-render, --matador cel +
  // outline-width 2); re-capture them if he is re-rendered.
  private static let matadorCrop: (w: CGFloat, h: CGFloat) = (188, 452)
  /// A standing man reads a touch taller than the bull's back (bull idle ≈ 72pt tall on
  /// screen), planted beside it. Tuned by eye against the bull in `conjugar://game`.
  private static let matadorVisualHeight: CGFloat = 74
  private static var matadorWidth: CGFloat { matadorVisualHeight * (matadorCrop.w / matadorCrop.h) }
  private static let matadorFeetOffset: CGFloat = -(matadorVisualHeight - GameState.bullfighterSize) / 2

  /// Sized to read as a held cloth beside the ~57 pt dancer without crowding her.
  private static let carriedCapeHeight: CGFloat = 22

  private static func vibrateJitter(_ obstacle: Obstacle) -> CGFloat {
    guard obstacle.vibrateRemaining > 0 else { return 0 }
    return CGFloat(sin(obstacle.vibrateRemaining * 40 + Double(obstacle.id))) * 2
  }

  var body: some View {
    GeometryReader { geo in
      let field = Self.fieldSize(in: geo.size)
      TimelineView(.animation) { timeline in
        gameField(size: field)
          .onChange(of: timeline.date) { _, now in
            gameState.update(currentTime: now)
          }
      }
      .frame(width: field.width, height: field.height)
      .clipped()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .onAppear {
        gameState.configure(screenSize: field)
        if router.pendingBossEntry {
          router.pendingBossEntry = false
          gameState.enterBossIntro()
        } else if router.pendingEndScene {
          router.pendingEndScene = false
          gameState.debugJumpToEndScene()
        }
      }
      .onChange(of: geo.size) { _, newSize in
        gameState.reconfigure(screenSize: Self.fieldSize(in: newSize))
      }
      .onDisappear { gameState.stopAudio() }
      .onChange(of: reduceMotion, initial: true) { _, reduce in
        gameState.endSceneCrossfade = reduce
      }
      .task(id: gameState.phase == .endScene) {
        await prepareSlideImages()
      }
    }
    .background(Color.customBackground.ignoresSafeArea())
    // The game is always a night scene (spotlights, flamenco stage): pin its whole
    // subtree to dark so the adaptive `Color.custom*` assets never resolve to their
    // light variants, even when the rest of the app is in light mode. Applied last so
    // the background above resolves dark too.
    .environment(\.colorScheme, .dark)
  }

  private func gameField(size: CGSize) -> some View {
    ZStack {
      Color.customBackground.ignoresSafeArea()

      // The playfield proper — everything that should judder on a llamada screen
      // shake. HUD/controls/cards sit outside the shaken group.
      ZStack {
        ForEach(gameState.platforms) { platform in
          Group {
            RoundedRectangle(cornerRadius: 3)
              .fill(Color.customRed)
              .frame(width: platform.rect.width, height: platform.rect.height)
              .position(x: platform.rect.midX, y: platform.rect.midY)
            // An explicitly-framed shape + a .position places the mortar line reliably (an
            // .overlay(alignment:) on the flexible rectangle ignored .top, and a bare Path in
            // the ZStack didn't render).
            HLine()
              .stroke(Color.customYellow,
                      style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 4]))
              .frame(width: platform.rect.width - 6, height: 2)
              .position(x: platform.rect.midX, y: platform.rect.minY + 1)
          }
          // The bottom girder is the boss's tablao floor; everything above fades out.
          .opacity(platform.level == 0 ? 1 : 1 - gameState.bossTransition)
        }

        ForEach(gameState.platformGaps) { gap in
          let level = min(max(gap.level, 0), gameState.platforms.count - 1)
          let rect = gameState.platforms.isEmpty ? .zero : gameState.platforms[level].rect
          Rectangle()
            .fill(Color.customBackground)
            .frame(width: gap.xRange.upperBound - gap.xRange.lowerBound, height: rect.height + 2)
            .position(x: (gap.xRange.lowerBound + gap.xRange.upperBound) / 2, y: rect.midY)
            .opacity((1 - gap.fadeRemaining) * (1 - gameState.bossTransition))
        }

        ForEach(gameState.ladders) { ladder in
          ladderView(ladder)
            .opacity(1 - gameState.bossTransition)
        }

        ForEach(gameState.powerUps) { powerUp in
          if !powerUp.collected {
            powerUpView(powerUp)
              .opacity(1 - gameState.bossTransition)
          }
        }

        ForEach(gameState.obstacles) { obstacle in
          // Glyphs render facing LEFT, so a `.face` obstacle moving right flips to −1.
          Text(obstacle.emoji)
            .font(.system(size: 28 * obstacle.scale))
            .rotationEffect(obstacle.style == .spin ? .degrees(obstacle.rotation) : .zero)
            .scaleEffect(x: obstacle.style == .face && obstacle.facing > 0 ? -1 : 1, y: 1)
            .offset(x: Self.vibrateJitter(obstacle))
            .position(x: obstacle.x, y: obstacle.y)
            .opacity((obstacle.fadeRemaining > 0 ? obstacle.fadeRemaining : 1) * (1 - gameState.bossTransition))
        }

        // The glyph faces LEFT, so mirror it (−1) when it charges right.
        ForEach(gameState.chargers) { charger in
          Text(verbatim: "🐂")
            .font(.system(size: 28))
            .scaleEffect(x: charger.direction > 0 ? -1 : 1, y: 1)
            .position(x: charger.x, y: charger.y)
            .opacity(1 - gameState.bossTransition)
        }

        stageDressing

        matadorSprite
        matadorHeartViews

        heartMissileViews
        cortejoMushroomViews
        hitParticleViews
        bullSprite
        // The serenade notes ride the bull, so they draw over him.
        serenataNoteViews
        playerSprite
        carriedCape
        speedBadge
        serenataBadge
        flechazoBadge
        cortejoBadge

        // Placed after the sprites (so they darken) but before the cue chips + jaleo pops (so an
        // announcement floats above the darkness); the HUD/controls live outside this shaken
        // group and stay lit.
        apagonOverlay

        cueChips
        jaleoPopViews
      }
      .offset(shakeOffset)
      .offset(y: gameState.earthquakeShakeOffsetY)

      if gameState.phase == .victory || gameState.phase == .endScene {
        confetti(count: 40, colors: [.customRed, .customYellow, .customBlue])
          .opacity(gameState.phase == .endScene ? gameState.endSceneOverlayOpacity : 1)
      } else if gameState.isPhraseSuccess {
        // Blue is the matador's color.
        confetti(count: 20, colors: [.customBlue], yRange: successConfettiRange)
      }

      if gameState.phase == .endScene {
        endSceneSlideLayer(size: size)
      }

      bossTapLayer

      quitButton
      if gameState.phase == .climb || gameState.phase == .escape {
        // Hearts stay up through the escape beat so the pips don't blink out mid-flee.
        healthPips
      } else if !gameState.hasWon {
        // The Duende meter is retired the moment the player wins, for a cleaner curtain call.
        bossHUD
      }
      bossCards
      controls
      bossControlRow
    }
    .accessibilityIdentifier("game_root")
  }

  private var playerSprite: some View {
    ZStack {
      if Self.spriteActions.contains(gameState.playerAction) {
        let action = gameState.playerAction
        Image("dancer_\(Self.actionName(action))_\(gameState.playerFrame)")
          .resizable()
          .scaledToFit()
          .frame(width: Self.dancerWidth(action), height: Self.dancerVisualHeight)
          .scaleEffect(x: Self.dancerMirror(action, facing: gameState.playerFacing), y: 1)
          .offset(y: Self.dancerFeetOffset + Self.dancerWalkBob(action, frame: gameState.playerFrame))
          // The muleta is part of the caped sprite, so the about-to-expire warning is a flash of
          // the whole caped pose: during the expiry blink `isCaped` stays true but
          // `isCapeVisible` toggles.
          .opacity(gameState.isCaped && !gameState.isCapeVisible ? 0.4 : 1)
      } else {
        // Numbered-box fallback (safety net; unused for the player today).
        RoundedRectangle(cornerRadius: 6)
          .fill(Color.customRed)
        Text(verbatim: "\(gameState.playerFrame)")
          .font(.system(size: 18, weight: .bold, design: .monospaced))
          .foregroundStyle(.white)
        facingChevron(gameState.playerFacing, tint: .white)
      }
    }
    .frame(width: GameState.playerWidth, height: GameState.playerHeight)
    .position(x: gameState.playerX, y: gameState.playerY)
  }

  private var bullSprite: some View {
    ZStack {
      if Self.bullSpriteActions.contains(gameState.bullAction) {
        let action = gameState.bullAction
        Image("bull_\(Self.bullActionName(action))_\(gameState.bullFrame)")
          .resizable()
          // The bull is displayed large, so its 512-render sprite must SCALE to the ~410 px @3x
          // display. `.none` (nearest-neighbor) frays the outline into spikes on that downscale;
          // smooth resampling keeps the cel edges + ivory horn clean.
          .interpolation(.high)
          .scaledToFit()
          .frame(width: Self.bullWidth(action), height: Self.bullHeight(action))
          .scaleEffect(x: Self.bullMirror(gameState.bullFacing), y: 1)
          .offset(y: Self.bullFeetOffset(action))
      } else {
        // Numbered-box fallback (safety net; every bull action is covered).
        RoundedRectangle(cornerRadius: 10)
          .fill(Color.customYellow)
        Text(verbatim: "\(gameState.bullFrame)")
          .font(.system(size: 32, weight: .bold, design: .monospaced))
          .foregroundStyle(Color.customBackground)
        facingChevron(gameState.bullFacing, tint: Color.customBackground)
      }
    }
    .frame(width: GameState.bullSize, height: GameState.bullSize)
    .position(x: gameState.bullX, y: gameState.bullY)
  }

  /// During an escape beat he rides upward with the bull off the top of the screen
  /// (`GameState.updateEscape`); the boss end scene later frees him. `.interpolation(.high)`
  /// smooths the 512→display downscale, as for the bull.
  private var matadorSprite: some View {
    Image("matador")
      .resizable()
      .interpolation(.high)
      .scaledToFit()
      .frame(width: Self.matadorWidth, height: Self.matadorVisualHeight)
      .offset(y: Self.matadorFeetOffset)
      .position(x: gameState.bullfighterX, y: gameState.bullfighterY)
  }

  /// The collision box stays the full `capeSize` centered on `y`.
  @ViewBuilder
  private func powerUpView(_ powerUp: PowerUp) -> some View {
    switch powerUp.kind {
    case .cape:
      // Drawn at 60% of capeSize so it matches the carried cape's apparent size, hem
      // sitting on the platform surface.
      let pickupHeight = GameState.capeSize * 0.6
      Image("cape_pickup")
        .resizable()
        .scaledToFit()
        .frame(width: pickupHeight * (188.0 / 229.0), height: pickupHeight)
        .position(x: powerUp.x, y: powerUp.y + GameState.capeSize * 0.2)
    case .speed:
      Text(verbatim: "⚡")
        .font(.system(size: GameState.capeSize))
        .position(x: powerUp.x, y: powerUp.y)
    case .serenata:
      Text(verbatim: "🎸")
        .font(.system(size: GameState.capeSize))
        .position(x: powerUp.x, y: powerUp.y)
    case .flechazo:
      Text(verbatim: "❤️")
        .font(.system(size: GameState.capeSize))
        .position(x: powerUp.x, y: powerUp.y)
    case .cortejo:
      Text(verbatim: "🍄")
        .font(.system(size: GameState.capeSize))
        .position(x: powerUp.x, y: powerUp.y)
    }
  }

  private var speedBadge: some View {
    Group {
      if gameState.speedRemaining > 0 {
        Text(verbatim: "⚡")
          .font(.system(size: 20))
          .opacity(gameState.isSpeedBadgeVisible ? 1 : 0.25)
          // Hovers on her LEADING side (the way she faces), at the dancer sprite's VERTICAL
          // center (playerY is the short collision box's center, ~13.6 pt below the sprite's).
          .position(x: gameState.playerX + gameState.playerFacing * (GameState.playerWidth / 2), y: gameState.playerY + Self.dancerFeetOffset)
      }
    }
  }

  /// The cape carried beside the dancer whenever her sprite isn't already holding the muleta:
  /// mid-jump and on a ladder, where the `.jump`/`.climb` renders are capeless
  /// (`isCarriedCapeVisible`). SwiftUI's positive `rotationEffect` is clockwise, so
  /// `capeRotation`'s sign maps straight through.
  private var carriedCape: some View {
    Group {
      if gameState.isCarriedCapeVisible {
        Image("cape_pickup")
          .resizable()
          .scaledToFit()
          .frame(width: Self.carriedCapeHeight * (188.0 / 229.0), height: Self.carriedCapeHeight)
          .rotationEffect(.degrees(gameState.capeRotation))
          .opacity(gameState.isCapeVisible ? 1 : 0.25)
          .position(x: gameState.playerX + gameState.playerFacing * (GameState.playerWidth / 2), y: gameState.playerY + Self.dancerFeetOffset)
      }
    }
  }

  /// Apple draws the guitar diagonally with its neck toward the upper RIGHT (confirmed on
  /// device), so facing right needs no transform and facing left mirrors the glyph, which keeps
  /// the neck pointing up and AWAY from her, out over the side she faces.
  private var serenataBadge: some View {
    Group {
      if gameState.serenataRemaining > 0 {
        Text(verbatim: "🎸")
          .font(.system(size: 20))
          .scaleEffect(x: gameState.playerFacing >= 0 ? 1 : -1, y: 1)
          .opacity(gameState.isSerenataBadgeVisible ? 1 : 0.25)
          .position(x: gameState.playerX + gameState.playerFacing * (GameState.playerWidth / 2), y: gameState.playerY + Self.dancerFeetOffset)
      }
    }
  }

  private var flechazoBadge: some View {
    Group {
      if gameState.flechazoRemaining > 0 {
        Text(verbatim: "❤️")
          .font(.system(size: 18))
          .opacity(gameState.isFlechazoBadgeVisible ? 1 : 0.25)
          .position(x: gameState.playerX + gameState.playerFacing * (GameState.playerWidth / 2), y: gameState.playerY + Self.dancerFeetOffset)
      }
    }
  }

  /// No expiry blink: cortejo is a charge COUNT, not a timed envelope, so it shows solid until
  /// spent.
  private var cortejoBadge: some View {
    Group {
      if gameState.cortejoCharges > 0 {
        Text(verbatim: "🍄")
          .font(.system(size: 18))
          .position(x: gameState.playerX + gameState.playerFacing * (GameState.playerWidth / 2), y: gameState.playerY + Self.dancerFeetOffset)
      }
    }
  }

  /// The love/serenade bursts (`spawnFanfareParticles`) reuse the same dots in alternating
  /// yellow and blue, carried per particle by `tint`.
  private var hitParticleViews: some View {
    ForEach(gameState.hitParticles) { particle in
      Circle()
        .fill(particle.tint == .blue ? Color.customBlue : Color.customYellow)
        .frame(width: particle.size, height: particle.size)
        .opacity((particle.ttl / particle.initialTTL) * (1 - gameState.bossTransition))
        .position(x: particle.x, y: particle.y)
    }
  }

  private var heartMissileViews: some View {
    ForEach(gameState.heartMissiles) { missile in
      Text(verbatim: "❤️")
        .font(.system(size: 14))
        .position(x: missile.x, y: missile.y)
        .opacity(1 - gameState.bossTransition)
    }
  }

  /// Position comes from `GameState.matadorHeartPosition(slot:)` (his live position, so the
  /// pile rides him).
  private var matadorHeartViews: some View {
    ForEach(Array(gameState.matadorHearts.enumerated()), id: \.element.id) { slot, heart in
      let point = gameState.matadorHeartPosition(slot: slot)
      Text(verbatim: "❤️")
        .font(.system(size: GameState.matadorHeartSize))
        .opacity(gameState.matadorHeartOpacity(heart) * (1 - gameState.bossTransition))
        .position(x: point.x, y: point.y)
    }
  }

  private var cortejoMushroomViews: some View {
    ForEach(gameState.cortejoMushrooms) { mushroom in
      Text(verbatim: "🍄")
        .font(.system(size: 14))
        .position(x: mushroom.x, y: mushroom.y)
        .opacity(1 - gameState.bossTransition)
    }
  }

  /// Each note is re-seated on the bull every frame, half a glyph above his center (the lift is
  /// in `GameState`, so the burst blooms where the note was), so it tracks his dance.
  private var serenataNoteViews: some View {
    ForEach(gameState.serenataNotes) { note in
      Text(verbatim: "🎵")
        .font(.system(size: GameState.serenataNoteSize))
        .position(x: note.x, y: note.y)
        .opacity(1 - gameState.bossTransition)
    }
  }

  /// The `compositingGroup` + `.destinationOut` blend is required: a plain overlay can't cut a
  /// *soft* hole (the mask idiom). It sits inside the shaken playfield so it moves with the
  /// field, and `allowsHitTesting(false)` keeps the controls beneath it responsive.
  @ViewBuilder
  private var apagonOverlay: some View {
    if gameState.apagonDim > 0 {
      Color.black.opacity(GameState.apagonDimOpacity * Double(gameState.apagonDim))
        .mask {
          ZStack {
            Rectangle()
            RadialGradient(
              colors: [.black, .clear], center: .center,
              startRadius: GameState.apagonSpotlightRadius * 0.55,
              endRadius: GameState.apagonSpotlightRadius
            )
            .frame(
              width: GameState.apagonSpotlightRadius * 2,
              height: GameState.apagonSpotlightRadius * 2
            )
            .position(x: gameState.playerX, y: gameState.playerY)
            .blendMode(.destinationOut)
          }
          .compositingGroup()
        }
        .allowsHitTesting(false)
    }
  }

  /// A mirrored digit looks wrong, so the numbered box shows facing with a chevron.
  private func facingChevron(_ facing: CGFloat, tint: Color) -> some View {
    Image(systemName: facing >= 0 ? "arrowtriangle.right.fill" : "arrowtriangle.left.fill")
      .font(.system(size: 10, weight: .bold))
      .foregroundStyle(tint)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: facing >= 0 ? .topTrailing : .topLeading)
      .padding(3)
  }

  private func ladderView(_ ladder: Ladder) -> some View {
    let height = ladder.bottomY - ladder.topY
    let midY = (ladder.topY + ladder.bottomY) / 2
    let width = GameState.ladderWidth
    let rungCount = max(2, Int(height / 18))
    return ZStack {
      HStack {
        Capsule().fill(Color.customBlue).frame(width: 4)
        Spacer()
        Capsule().fill(Color.customBlue).frame(width: 4)
      }
      VStack(spacing: 0) {
        ForEach(0..<rungCount, id: \.self) { _ in
          Rectangle().fill(Color.customBlue).frame(height: 3)
          Spacer(minLength: 0)
        }
      }
    }
    .frame(width: width, height: height)
    .position(x: ladder.x, y: midY)
  }

  /// A brief deterministic sin-decay judder on llamadas, driven by the game clock so
  /// the view has no per-frame randomness.
  private var shakeOffset: CGSize {
    let shake = gameState.screenShake
    guard shake > 0 else { return .zero }
    let intensity = CGFloat(shake / GameState.screenShakeDuration)
    let magnitude = GameState.screenShakeMagnitude * intensity
    return CGSize(
      width: CGFloat(sin(gameState.sineTime * 47)) * magnitude,
      height: CGFloat(cos(gameState.sineTime * 53)) * magnitude
    )
  }

  /// There is no emoji crowd row: its glyph style would clash with the rendered
  /// bull/dancer/matador sprites, so the jaleo pops carry the crowd's voice instead.
  private var stageDressing: some View {
    RoundedRectangle(cornerRadius: 3)
      .fill(Color.customRed)
      .frame(width: GameState.bossPedestalSize.width, height: GameState.bossPedestalSize.height)
      .overlay(
        HLine()
          .stroke(Color.customYellow, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 4]))
          .frame(height: 2), alignment: .top
      )
      .position(x: gameState.pedestalCenterX, y: gameState.pedestalTopY + GameState.bossPedestalSize.height / 2)
      .opacity(gameState.bossTransition)
  }

  private var demoStep: Int? {
    guard gameState.phase == .duel, case .bullDemo(let step) = gameState.duelState else { return nil }
    return step
  }

  /// The full sequence lingers a recall beat (`demoRecallHold`) after the last move, then
  /// vanishes at ¡Tu turno!, because echoing is from memory.
  private var cueChips: some View {
    Group {
      if let step = demoStep, !gameState.phraseSequence.isEmpty {
        HStack(spacing: 4) {
          ForEach(0...min(step, gameState.phraseSequence.count - 1), id: \.self) { index in
            moveChip(gameState.phraseSequence[index])
          }
        }
        .position(x: gameState.bullX, y: gameState.bullY - 74)
      }
    }
  }

  private func moveChip(_ move: DanceMove) -> some View {
    moveIcon(move, spriteSide: 16)
      .font(.system(size: 13, weight: .bold))
      .foregroundStyle(Color.customYellow)
      .frame(width: 26, height: 26)
      .background(Color.customRed.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
      .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.customYellow.opacity(0.5), lineWidth: 1))
  }

  /// Symbols arrive unstyled so the call site's font applies; a sprite is framed to
  /// `spriteSide`; an emoji (the freeze flame, which has no pad button) keeps its own fixed size.
  @ViewBuilder
  private func moveIcon(_ move: DanceMove, spriteSide: CGFloat) -> some View {
    switch move.glyph {
    case .systemSymbol(let name):
      Image(systemName: name)
    case .customSymbol(let name):
      Image(name)
    case .sprite(let name):
      Image(name)
        .resizable()
        .scaledToFit()
        .frame(width: spriteSide, height: spriteSide)
    case .emoji(let text):
      Text(verbatim: text)
        .font(.system(size: 14))
    }
  }

  /// The mechanic bull-speech announcements can be long (the two-line "Your obstacles are now
  /// zombies!"). They are `.position`-centered at the bull, so a wide line would overflow
  /// whichever edge the bull is nearer. Bounding each pop's wrap width to twice the distance from
  /// its center to the NEARER edge (less a margin) keeps the center-aligned box fully on-screen
  /// wherever the bull speaks from; short shouts sit well inside that bound, so their
  /// single-line layout is unchanged.
  private var jaleoPopViews: some View {
    ForEach(gameState.jaleoPops) { pop in
      let age = pop.initialTTL - pop.ttl
      let fadeAge = max(0, age - pop.hold)
      let fadeSpan = max(0.0001, pop.initialTTL - pop.hold)
      let opacity = min(1, max(0, (pop.initialTTL - age) / fadeSpan))
      let margin = Layout.defaultHorizontalMargin
      let halfRoom = max(0, min(pop.x, gameState.screenSize.width - pop.x) - margin)
      Text(verbatim: pop.text)
        .font(.system(size: pop.size, weight: .heavy, design: .rounded))
        .foregroundStyle(Color.customYellow)
        .multilineTextAlignment(.center)
        .frame(maxWidth: max(1, halfRoom * 2))
        .fixedSize(horizontal: false, vertical: true)
        .shadow(color: .black.opacity(0.4), radius: 1, y: 1)
        .opacity(opacity)
        .position(x: pop.x, y: pop.y - CGFloat(fadeAge) * pop.riseRate)
    }
  }

  private var bossHUD: some View {
    VStack(spacing: 6) {
      HStack(spacing: 5) {
        Image("dancer")
          .font(.system(size: 16))
          .foregroundStyle(Color.customYellow)
        ForEach(0..<GameState.meterNotches, id: \.self) { index in
          RoundedRectangle(cornerRadius: 3)
            .fill(index < gameState.banked ? Color.customYellow : Color.customYellow.opacity(0.15))
            .frame(width: 20, height: 10)
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.customYellow.opacity(0.4), lineWidth: 1))
        }
        Image("bull")
          .font(.system(size: 18))
          .foregroundStyle(Color.customYellow)
      }
      .accessibilityLabel(Text(verbatim: L.Game.duendeMeter))

      if gameState.isEchoActive {
        let fraction = max(0, min(1, gameState.echoRemaining / gameState.echoTotal))
        ZStack(alignment: .leading) {
          Capsule().fill(Color.customYellow.opacity(0.15))
          Capsule().fill(Color.customRed).frame(width: 160 * CGFloat(fraction))
        }
        .frame(width: 160, height: 7)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .padding(.top, Layout.doubleDefaultSpacing)
    .opacity(gameState.bossTransition)
  }

  /// Hit-testing is off because the full-screen tap layer underneath handles skip and advance.
  private var bossCards: some View {
    Group {
      switch gameState.phase {
      case .bossIntro:
        bossTitle(L.Game.duelTitle)
      case .victory:
        victoryTitle
      case .endScene:
        VStack(spacing: Layout.doubleDefaultSpacing) {
          victoryTitle
          Text(verbatim: L.Game.bullImpressed)
            .font(.system(size: 18, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.customYellow)
            .multilineTextAlignment(.center)
            .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
            .padding(.horizontal, Layout.tripleDefaultSpacing)
        }
        // The title sits where the portraits' faces are, so it fades with the iris.
        .opacity(gameState.endSceneOverlayOpacity)
      case .climb, .escape, .duel:
        EmptyView()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .padding(.top, 100)
    .allowsHitTesting(false)
  }

  private func bossTitle(_ text: String) -> some View {
    Text(verbatim: text)
      .font(.system(size: 44, weight: .black, design: .rounded))
      .foregroundStyle(Color.customYellow)
      .padding(.horizontal, Layout.doubleDefaultSpacing)
      .padding(.vertical, Layout.defaultSpacing)
      .background(Color.customRed.opacity(0.75), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
      .shadow(radius: 4)
  }

  private var victoryTitle: some View {
    Text(verbatim: L.Game.victoria)
      .font(.system(size: 54, weight: .black, design: .rounded))
      .fontWidth(.condensed)
      .foregroundStyle(Color.customYellow)
      .shadow(color: Color.customYellow.opacity(0.5), radius: 8)
      .padding(.horizontal, Layout.tripleDefaultSpacing)
      .padding(.vertical, Layout.defaultSpacing)
      .background(Color.customRed.opacity(0.8), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
      .shadow(radius: 5)
  }

  /// The seed (a multiple of the golden angle, 137.508) spreads the dots into diagonal rows, and
  /// `colors` cycles by index down those rows. `yRange` (in the field's coordinate space) bounds
  /// the dots to a vertical band; nil means the full-screen celebration.
  private func confetti(count: Int, colors: [Color], yRange: ClosedRange<CGFloat>? = nil) -> some View {
    let field = TimelineView(.animation) { timeline in
      let time = timeline.date.timeIntervalSince1970
      Canvas { context, size in
        let minY = yRange?.lowerBound ?? 0
        let spanY = max(1, (yRange?.upperBound ?? size.height) - minY)
        for i in 0..<count {
          let seed = Double(i) * 137.508
          let baseX = (seed.truncatingRemainder(dividingBy: 1.0) + Double(i) * 0.025).truncatingRemainder(dividingBy: 1.0) * size.width
          let baseY = minY + (seed * 0.618).truncatingRemainder(dividingBy: 1.0) * spanY
          let floatOffset = sin(time * 1.5 + seed) * 20
          let radius = 3.0 + (seed * 0.3).truncatingRemainder(dividingBy: 5.0)
          let rect = CGRect(x: baseX - radius, y: baseY + floatOffset - radius, width: radius * 2, height: radius * 2)
          context.fill(Path(ellipseIn: rect), with: .color(colors[i % colors.count]))
        }
      }
    }
    .allowsHitTesting(false)

    // The full-screen celebration ignores the safe area; the banded success burst stays
    // in the field's coordinate space so its bounds line up with the bull and the HUD.
    return Group {
      if yRange == nil {
        field.ignoresSafeArea()
      } else {
        field
      }
    }
  }

  private var successConfettiRange: ClosedRange<CGFloat> {
    let top = Self.bossSuccessConfettiTop
    let bottom = max(top + 1, gameState.stageFloorY - Self.bullHeight(.idle) - 8)
    return top...bottom
  }

  /// Sits under the quit button and controls so those stay tappable. The end scene has none: a
  /// tap there does nothing, and only the X button leaves.
  private var bossTapLayer: some View {
    Group {
      if gameState.phase == .bossIntro || gameState.phase == .victory {
        Color.clear
          .contentShape(Rectangle())
          .ignoresSafeArea()
          .onTapGesture {
            gameState.handleBossTap()
          }
      }
    }
  }

  private static let slideAspect: CGFloat = 3.0 / 2.0
  private static let irisRingWidth: CGFloat = 3
  /// The ring fades out over this last fraction of the wipe.
  private static let irisRingFadeSpan = 0.2
  private static let captionFontSize: CGFloat = 15

  private static func slideAssetName(_ slide: EndSceneSlide) -> String? {
    switch slide {
    case .live: return nil
    case .toreros: return "endScene_toreros"
    case .familia: return "endScene_familia"
    }
  }

  /// A wipe back to the live scene has nothing to draw on top (the playfield is already
  /// underneath), so it cuts a growing hole in the outgoing image instead.
  private func endSceneSlideLayer(size: CGSize) -> some View {
    let current = gameState.endSceneSlide
    let incoming = gameState.endSceneIncomingSlide
    let eased = gameState.endSceneIrisEased
    let crossfade = gameState.endSceneCrossfade
    let diameter = eased * hypot(size.width, size.height)
    return ZStack {
      if current.isImage {
        let isClosing = incoming == .live
        slideView(current, size: size)
          .mask {
            if isClosing && !crossfade {
              IrisMask(diameter: diameter, inverted: true).fill(style: FillStyle(eoFill: true))
            } else {
              Rectangle()
            }
          }
          .opacity(isClosing && crossfade ? 1 - eased : 1)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(current == .familia ? L.Game.familyImageLabel : L.Game.torerosImageLabel)
          .accessibilityAddTraits(.isImage)
      }

      if let incoming, incoming.isImage {
        slideView(incoming, size: size)
          .mask {
            if crossfade {
              Rectangle()
            } else {
              IrisMask(diameter: diameter, inverted: false).fill(style: FillStyle(eoFill: true))
            }
          }
          .opacity(crossfade ? eased : 1)
          .accessibilityHidden(true)
      }

      if incoming != nil && !crossfade {
        Circle()
          .stroke(Color.customYellow, lineWidth: Self.irisRingWidth)
          .frame(width: diameter, height: diameter)
          .opacity(min(1, (1 - gameState.endSceneIrisProgress) / Self.irisRingFadeSpan))
          .accessibilityHidden(true)
      }
    }
    .frame(width: size.width, height: size.height)
  }

  private func slideView(_ slide: EndSceneSlide, size: CGSize) -> some View {
    ZStack(alignment: .bottom) {
      Color.customBackground
      confetti(count: 40, colors: [.customRed, .customYellow, .customBlue])
      ForEach(Array(gameState.endSceneShots(for: slide).enumerated()), id: \.offset) { _, shot in
        framedSlideImage(slide, framing: shot.framing, size: size)
          .opacity(shot.opacity)
      }
      slideCaption(slide)
    }
    .frame(width: size.width, height: size.height)
    .clipped()
  }

  /// Zoom is interpolated on a log scale so the push-in feels even rather than rushing at
  /// the start.
  private func framedSlideImage(_ slide: EndSceneSlide, framing: EndSceneFraming, size: CGSize) -> some View {
    let wideHeight = min(size.height, size.width / Self.slideAspect)
    let fullHeight = max(size.height, size.width / Self.slideAspect)
    let height = wideHeight * pow(fullHeight / wideHeight, framing.zoom)
    let width = height * Self.slideAspect
    let visible = size.width / width
    let centerX = visible >= 1 ? 0.5 : min(max(framing.focusX, visible / 2), 1 - visible / 2)
    return slideImage(slide)
      .resizable()
      .interpolation(.high)
      .frame(width: width, height: height)
      .offset(x: (0.5 - centerX) * width)
      .frame(width: size.width, height: size.height)
  }

  private func slideImage(_ slide: EndSceneSlide) -> Image {
    if let prepared = preparedSlideImages.images[slide] {
      return Image(uiImage: prepared)
    }
    return Image(Self.slideAssetName(slide) ?? "")
  }

  private func prepareSlideImages() async {
    guard gameState.phase == .endScene, preparedSlideImages.images.isEmpty else { return }
    let slides = EndSceneSlide.allCases.filter(\.isImage)
    let names = slides.compactMap(Self.slideAssetName)
    let images = await Task.detached(priority: .userInitiated) {
      names.map { UIImage(named: $0)?.preparingForDisplay() }
    }.value
    for (slide, image) in zip(slides, images) {
      preparedSlideImages.images[slide] = image
    }
  }

  private static func captionNames(_ slide: EndSceneSlide) -> [String] {
    switch slide {
    case .live: return []
    case .toreros: return [L.Game.dancerName, L.Game.bullName, L.Game.matadorName]
    case .familia: return [L.Game.amandaName, L.Game.vegasName, L.Game.joshName]
    }
  }

  /// Hidden from VoiceOver: the image's label already names everyone.
  @ViewBuilder
  private func slideCaption(_ slide: EndSceneSlide) -> some View {
    if let caption = captionText(slide) {
      Text(caption)
        .font(Self.captionFont(boldness: 0))
        .foregroundStyle(Color.customYellow)
        .multilineTextAlignment(.center)
        .padding(.horizontal, Layout.doubleDefaultSpacing)
        .padding(.vertical, Layout.defaultSpacing)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.55))
        .accessibilityHidden(true)
    }
  }

  private func captionText(_ slide: EndSceneSlide) -> AttributedString? {
    let names = Self.captionNames(slide)
    guard !names.isEmpty else { return nil }
    let boldness = gameState.endSceneCaptionBoldness(for: slide)
    var caption = AttributedString()
    for (index, name) in names.enumerated() {
      if index > 0 {
        caption += AttributedString(", ")
      }
      var part = AttributedString(name)
      part.font = Self.captionFont(boldness: index < boldness.count ? boldness[index] : 0)
      caption += part
    }
    return caption
  }

  /// SF is a variable font, so an in-between weight renders as a true intermediate weight
  /// rather than snapping to a named one. That is what lets a name thicken smoothly.
  private static func captionFont(boldness: Double) -> Font {
    let weight = UIFont.Weight(rawValue: CGFloat(boldness) * UIFont.Weight.bold.rawValue)
    let system = UIFont.systemFont(ofSize: captionFontSize, weight: weight)
    let rounded = system.fontDescriptor.withDesign(.rounded) ?? system.fontDescriptor
    return Font(UIFont(descriptor: rounded, size: captionFontSize))
  }

  private var bossControlRow: some View {
    Group {
      if gameState.phase == .duel {
        HStack(spacing: Layout.defaultSpacing) {
          danceButton(.pasoLeft, label: L.Game.pasoLeftMove, size: Self.bossMoveButtonSize, isCircle: true) {
            moveIcon(.pasoLeft, spriteSide: 24)
          }
          danceButton(.ole, label: L.Game.oleMove, size: Self.bossMoveButtonSize, isCircle: true) {
            moveIcon(.ole, spriteSide: 24)
          }
          danceButton(.stomp, label: L.Game.stompMove, size: Self.bossMoveButtonSize, isCircle: true) {
            moveIcon(.stomp, spriteSide: 24)
              .font(.system(size: 24, weight: .bold))
          }
          danceButton(.cape, label: L.Game.capeMove, size: Self.bossMoveButtonSize, isCircle: true) {
            moveIcon(.cape, spriteSide: 24)
          }
          danceButton(.pasoRight, label: L.Game.pasoRightMove, size: Self.bossMoveButtonSize, isCircle: true) {
            moveIcon(.pasoRight, spriteSide: 24)
          }
        }
        .position(x: gameState.screenSize.width / 2,
                  y: gameState.stageFloorY + Self.bossRowFloorGap)
      }
    }
  }

  /// A boss dance button: fires once on touch-down, re-arms on lift (a held paso
  /// must not fire twice). Dimmed while input is locked (demo/result/showboat);
  /// `danceInput` also guards, so a dimmed tap is harmless.
  private func danceButton<Icon: View>(
    _ move: DanceMove,
    label: String,
    size: CGFloat = GameView.dirButtonSize,
    isCircle: Bool = false,
    @ViewBuilder icon: () -> Icon
  ) -> some View {
    icon()
      .font(.system(size: 22, weight: .bold))
      .foregroundStyle(Color.customYellow)
      .frame(width: size, height: size)
      .background {
        if isCircle {
          Circle().fill(Color.customRed.opacity(0.18))
        } else {
          RoundedRectangle(cornerRadius: 10).fill(Color.customYellow.opacity(0.18))
        }
      }
      .overlay {
        if isCircle {
          Circle().strokeBorder(Color.customYellow, lineWidth: 2)
        } else {
          RoundedRectangle(cornerRadius: 10).strokeBorder(Color.customYellow.opacity(0.35), lineWidth: 1)
        }
      }
      .contentShape(Rectangle())
      .opacity(gameState.isEchoActive ? 1 : 0.35)
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { _ in
            if !heldDanceMoves.contains(move) {
              heldDanceMoves.insert(move)
              gameState.danceInput(move)
            }
          }
          .onEnded { _ in heldDanceMoves.remove(move) }
      )
      .accessibilityLabel(Text(verbatim: label))
  }

  private var quitButton: some View {
    Button { dismiss() } label: {
      Image(systemName: "xmark.circle.fill")
        .font(.system(size: 32))
        .foregroundStyle(Color.customYellow)
        .shadow(radius: 2)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .padding(.leading, Layout.defaultHorizontalMargin)
    .padding(.top, Layout.doubleDefaultSpacing)
    .accessibilityLabel(L.Game.quit)
  }

  private var healthPips: some View {
    HStack(spacing: 6) {
      ForEach(0..<GameState.maxHealth, id: \.self) { index in
        Image(systemName: index < gameState.health ? "heart.fill" : "heart")
          .font(.system(size: 20))
          .foregroundStyle(Color.customRed)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    .padding(.trailing, Layout.defaultHorizontalMargin)
    .padding(.top, Layout.doubleDefaultSpacing)
    .accessibilityLabel(L.Game.health)
  }

  private var controls: some View {
    // The duel's dance pad is `bossControlRow`; the boss's other phases (intro, victory, end
    // scene) have no controls at all (intro and victory taps go to the tap layer; end-scene
    // taps do nothing).
    HStack(alignment: .center) {
      switch gameState.phase {
      case .climb:
        dPad
        Spacer()
        jumpButton
      case .escape, .duel, .bossIntro, .victory, .endScene:
        // No player controls during the escape beat (the bull flees on its own).
        Spacer()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    .padding(.horizontal, Layout.tripleDefaultSpacing)
    .padding(.bottom, Layout.defaultSpacing)
  }

  private var dPad: some View {
    VStack(spacing: Layout.defaultSpacing / 2) {
      if gameState.canClimbUp {
        directionButton("arrowtriangle.up.fill", label: L.Game.moveUp) { gameState.movingUp = $0 }
      } else {
        dPadSlot
      }
      HStack(spacing: Layout.defaultSpacing / 2) {
        directionButton("arrowtriangle.left.fill", label: L.Game.moveLeft) { gameState.movingLeft = $0 }
        dPadSlot
        directionButton("arrowtriangle.right.fill", label: L.Game.moveRight) { gameState.movingRight = $0 }
      }
      if gameState.canClimbDown {
        directionButton("arrowtriangle.down.fill", label: L.Game.moveDown) { gameState.movingDown = $0 }
      } else {
        dPadSlot
      }
    }
  }

  /// An empty, non-interactive placeholder that keeps the D-pad cross from shifting
  /// when the up/down buttons hide themselves.
  private var dPadSlot: some View {
    Color.clear.frame(width: Self.dirButtonSize, height: Self.dirButtonSize)
  }

  private func directionButton(
    _ symbol: String,
    label: String,
    setPressed: @escaping (Bool) -> Void
  ) -> some View {
    Image(systemName: symbol)
      .font(.system(size: 22, weight: .bold))
      .foregroundStyle(Color.customYellow)
      .frame(width: Self.dirButtonSize, height: Self.dirButtonSize)
      .background(Color.customYellow.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
      .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.customYellow.opacity(0.35), lineWidth: 1))
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { _ in setPressed(true) }
          .onEnded { _ in setPressed(false) }
      )
      .accessibilityLabel(label)
  }

  /// Jump is an impulse, not a held intent: fire once on touch-down, re-arm on lift.
  private var jumpButton: some View {
    // `figure.jump` is not a real SF Symbol (renders nothing); `figure.gymnastics` reads as "jump".
    Image(systemName: "figure.gymnastics")
      .font(.system(size: 26, weight: .bold))
      .foregroundStyle(Color.customYellow)
      .frame(width: Self.jumpButtonSize, height: Self.jumpButtonSize)
      .background(Color.customRed.opacity(0.18), in: Circle())
      .overlay(Circle().strokeBorder(Color.customYellow, lineWidth: 2))
      .contentShape(Circle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { _ in
            if !jumpHeld {
              jumpHeld = true
              gameState.jump()
            }
          }
          .onEnded { _ in jumpHeld = false }
      )
      .accessibilityLabel(L.Game.jump)
  }
}

/// The end-scene iris: a circle of `diameter` centered in its frame, or (inverted) the
/// frame with that circle cut out, for the wipe that reveals the live scene beneath an
/// outgoing portrait. Fill with `eoFill` so the inverted hole stays empty.
private struct IrisMask: Shape {
  var diameter: CGFloat
  var inverted: Bool

  func path(in rect: CGRect) -> Path {
    var path = inverted ? Path(rect) : Path()
    path.addEllipse(in: CGRect(
      x: rect.midX - diameter / 2,
      y: rect.midY - diameter / 2,
      width: diameter,
      height: diameter
    ))
    return path
  }
}

private struct HLine: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX, y: rect.midY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
    return path
  }
}

/// A reference type because the slideshow is drawn inside `TimelineView`'s content
/// closure, which captures the view value from the `body` pass that built it. A plain
/// `@State` dictionary read there kept returning its empty initial value. Reads through
/// this object see the current images, and observation redraws when they land.
@Observable
final class PreparedSlideImages {
  var images: [EndSceneSlide: UIImage] = [:]
}
