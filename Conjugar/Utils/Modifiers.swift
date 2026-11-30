//
//  Modifiers.swift
//  Conjugar
//
//  Created by Joshua Adams on 11/3/19.
//  Copyright © 2019 Josh Adams. All rights reserved.
//

import SwiftUI
import UIKit

// The shared design-system primitives. They all read from the adaptive color assets
// (`.customBackground`, `.customCardBackground`, `.customYellow`, `.customGreen`, …),
// so every one supports light **and** dark mode automatically. Point new SwiftUI
// screens at these convenience methods rather than re-deriving card/pill/serif
// treatments per view.

extension View {
  /// Wrap content in a rounded card: `customCardBackground` fill with a subtle
  /// `customCardBorder` rim. The workhorse surface behind quiz cards, conjugation
  /// sections, results summaries, settings groups, and the model header.
  func card(cornerRadius: CGFloat = Layout.cornerRadius) -> some View {
    modifier(Card(cornerRadius: cornerRadius))
  }

  /// A `card()` with a colored accent bar down its leading edge — used to key
  /// conjugation-section cards to their tense.
  func cardWithAccentBar(_ color: Color = .customYellow, cornerRadius: CGFloat = Layout.cornerRadius) -> some View {
    modifier(CardWithAccentBar(color: color, cornerRadius: cornerRadius))
  }

  /// Just the card's rim — for content that already draws its own fill.
  func cardRim(cornerRadius: CGFloat = Layout.cornerRadius) -> some View {
    modifier(CardRim(cornerRadius: cornerRadius))
  }

  /// Set linguistic content (Spanish infinitives, conjugation forms, tense
  /// headings, article titles) in a serif face to distinguish "language" from
  /// "UI chrome".
  func linguistic() -> some View {
    fontDesign(.serif)
  }

  /// Constrain long-form reading content to a comfortable measure and center the
  /// capped block, so Info articles, conjugation columns, chat bubbles, and form
  /// cards don't sprawl on iPad / large type. `alignment` positions the content
  /// *within* the capped width (`.leading` for left-aligned article bodies);
  /// iPhone is narrower than the cap, so this is a no-op there.
  func readingWidth(_ maxWidth: CGFloat = Layout.readingWidth, alignment: Alignment = .center) -> some View {
    frame(maxWidth: maxWidth, alignment: alignment)
      .frame(maxWidth: .infinity)
  }

  /// Stabilize changing numbers (score, progress, elapsed time) so the layout
  /// stops jittering per tick.
  func numeric() -> some View {
    monospacedDigit()
      .contentTransition(.numericText())
  }

  /// A tinted, capsule-shaped badge for metadata (irregularity percent, verb
  /// count, participio/gerundio).
  func metadataPill(tint: Color = .customYellow) -> some View {
    modifier(MetadataPill(tint: tint))
  }

  /// The serif gold title of a verb's, a model's, or a collection's row or card.
  func serifTitle() -> some View {
    font(.title3)
      .fontDesign(.serif)
      .foregroundStyle(Color.customYellow)
  }

  /// A light selection haptic keyed to `trigger`. Attach to sort controls and
  /// pickers.
  func selectionFeedback(trigger: some Equatable) -> some View {
    sensoryFeedback(.selection, trigger: trigger)
  }

  /// Speak `text` on tap and flash a brief background to confirm the tap landed
  /// (skipped under VoiceOver, which has its own affordance).
  func speakOnTapFlash(_ text: String, locale: String? = nil, flash: Color = .customYellow) -> some View {
    modifier(SpeakOnTapFlash(text: text, locale: locale, flash: flash))
  }

  /// A long press, or a right-click on a Mac, offers to copy `text` from a context menu.
  /// VoiceOver gets the same choice as a named action. Nil offers nothing.
  func copyOnLongPress(_ text: String?) -> some View {
    modifier(CopyOnLongPress(text: text))
  }

  /// A faint gold capsule around a short label: a verb's chip, a correction's link.
  func goldCapsule() -> some View {
    padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(Color.customYellow.opacity(0.08), in: Capsule())
  }

  /// The Quiz tab's tile: a faint gold fill and a gold rim, for its facts and its rows.
  func hubTile(cornerRadius: CGFloat = Layout.cornerRadius) -> some View {
    background(Color.customYellow.opacity(0.06), in: RoundedRectangle(cornerRadius: cornerRadius))
      .overlay {
        RoundedRectangle(cornerRadius: cornerRadius)
          .strokeBorder(Color.customYellow.opacity(0.25), lineWidth: 1)
      }
  }

  /// A gentle pulse, 1.0 to 1.1 and back, that draws the eye to a Start button without a jarring
  /// jump. Still under Reduce Motion, and while `isActive` is false.
  func breathing(_ isActive: Bool = true) -> some View {
    modifier(Breathing(isActive: isActive))
  }

  /// The large gold symbol that heads the Quiz tab's hub and a practice set.
  func heroSymbol(size: CGFloat) -> some View {
    font(.system(size: size, weight: .semibold))
      .foregroundStyle(
        LinearGradient(colors: [.customYellow, .customYellow.opacity(0.6)], startPoint: .top, endPoint: .bottom)
      )
  }
}

/// The primary call-to-action: a filled, accent-tinted capsule that scales
/// slightly on press and shrinks to fit large Dynamic Type rather than clipping.
/// Primary CTAs take the yellow/accent tint — red is reserved for destructive /
/// error.
struct PrimaryButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.button)
      .lineLimit(1)
      .minimumScaleFactor(0.7)
      .foregroundStyle(Color.customBackground)
      .padding(.vertical, Layout.defaultSpacing)
      .padding(.horizontal, Layout.tripleDefaultSpacing)
      .background(Color.customYellow, in: Capsule())
      .opacity(configuration.isPressed ? 0.85 : 1)
      .scaleEffect(configuration.isPressed ? 0.97 : 1)
      .animation(.snappy(duration: 0.15), value: configuration.isPressed)
  }
}

/// A subtle, tinted capsule for secondary actions that live inside a card —
/// "Enable", "Rate or Review". Reads as tappable (tinted fill + rim, press
/// feedback) without the visual weight of `PrimaryButtonStyle`'s filled CTA, and
/// keys itself to a per-action `tint` so it matches its section's icon.
struct TintedCapsuleButtonStyle: ButtonStyle {
  var tint: Color = .customYellow

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.callout.weight(.semibold))
      .lineLimit(1)
      .minimumScaleFactor(0.7)
      .foregroundStyle(tint)
      .padding(.vertical, Layout.defaultSpacing)
      .padding(.horizontal, Layout.doubleDefaultSpacing)
      .background(tint.opacity(0.15), in: Capsule())
      .overlay(Capsule().strokeBorder(tint.opacity(0.35), lineWidth: 1))
      .opacity(configuration.isPressed ? 0.7 : 1)
      .scaleEffect(configuration.isPressed ? 0.97 : 1)
      .animation(.snappy(duration: 0.15), value: configuration.isPressed)
  }
}

/// A text-only action link in the brand link color — for non-destructive
/// actions like "Enable" and "Rate or Review" that today render in red.
struct LinkButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.button)
      .foregroundStyle(Color.customBlue)
      .opacity(configuration.isPressed ? 0.6 : 1)
  }
}

private struct Card: ViewModifier {
  let cornerRadius: CGFloat

  func body(content: Content) -> some View {
    content
      .padding()
      .background(Color.customCardBackground)
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius)
          .strokeBorder(Color.customCardBorder, lineWidth: 1)
      )
  }
}

private struct CardWithAccentBar: ViewModifier {
  let color: Color
  let cornerRadius: CGFloat

  func body(content: Content) -> some View {
    content
      .card(cornerRadius: cornerRadius)
      .overlay(alignment: .leading) {
        Rectangle()
          .fill(color)
          .frame(width: 3)
          .clipShape(RoundedRectangle(cornerRadius: 1.5))
      }
  }
}

private struct CardRim: ViewModifier {
  let cornerRadius: CGFloat

  func body(content: Content) -> some View {
    content
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius)
          .strokeBorder(Color.customCardBorder, lineWidth: 1)
      )
  }
}

private struct MetadataPill: ViewModifier {
  let tint: Color

  func body(content: Content) -> some View {
    content
      .font(.caption.weight(.semibold))
      .foregroundStyle(tint)
      .padding(.vertical, 4)
      .padding(.horizontal, Layout.defaultSpacing)
      .background(tint.opacity(0.15), in: Capsule())
  }
}

private struct Breathing: ViewModifier {
  let isActive: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    if isActive, !reduceMotion {
      content.phaseAnimator([1.0, 1.1]) { content, scale in
        content.scaleEffect(scale)
      } animation: { _ in
        .easeInOut(duration: 0.9)
      }
    } else {
      content
    }
  }
}

private struct SpeakOnTapFlash: ViewModifier {
  let text: String
  let locale: String?
  let flash: Color
  @State private var isSpeaking = false

  func body(content: Content) -> some View {
    content
      .background(flash.opacity(isSpeaking ? 0.15 : 0))
      .animation(.easeOut(duration: 0.15), value: isSpeaking)
      .onTapGesture {
        guard !UIAccessibility.isVoiceOverRunning else { return }
        speak()
      }
      // The tap gesture above is skipped under VoiceOver (which owns the tap), so
      // expose the same "hear it pronounced" affordance as a named accessibility
      // action.
      .accessibilityAction(named: Text(L.Accessibility.speak)) {
        speak()
      }
  }

  private func speak() {
    Utterer.utter(text, locale: locale)
    isSpeaking = true
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(300))
      isSpeaking = false
    }
  }
}

private struct CopyOnLongPress: ViewModifier {
  let text: String?

  func body(content: Content) -> some View {
    // The margin goes on before the menu and comes off after it, so the lifted preview does not
    // crop the first and last letters while the layout stays as it was.
    if let text {
      content
        .padding(.horizontal, Self.previewMargin)
        .padding(.vertical, Self.previewMargin / 2)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 8))
        .contextMenu {
          Button {
            UIPasteboard.general.string = text
          } label: {
            Label(L.Verb.copy, systemImage: "doc.on.doc")
          }
        }
        .accessibilityAction(named: Text(L.Verb.copy)) {
          UIPasteboard.general.string = text
        }
        .padding(.horizontal, -Self.previewMargin)
        .padding(.vertical, -Self.previewMargin / 2)
    } else {
      content
    }
  }

  private static let previewMargin: CGFloat = 8
}

extension Color {
  /// The background of the list row at `index`: every other row faintly gold, so that a long list
  /// is easy to follow across the width of the screen.
  static func zebraStripe(_ index: Int) -> Color {
    index.isMultiple(of: 2) ? .clear : .customYellow.opacity(0.03)
  }

  /// The background of the row the arrow keys have highlighted.
  static let keyboardSelection = Color.customRed.opacity(0.2)

  /// The background of `AdaptiveRows`' row at `index`: the highlight's tint, or else the stripe if
  /// the list has one.
  static func listRow(_ index: Int, isStriped: Bool, isHighlighted: Bool) -> Color {
    if isHighlighted {
      return .keyboardSelection
    }
    return isStriped ? .zebraStripe(index) : .clear
  }
}

/// A screen's title as the first item of its scroll content, where a long one wraps. The system's
/// large title neither wraps nor shrinks, so "Irregular Participles" at a large text size on a
/// 375-point screen came out "Irregular Particip…". Pair it with `wrappingTitleBar`, which keeps
/// the bar inline and shows the title there once this one has scrolled away, as a large title
/// does.
struct WrappingTitle: View {
  let title: String
  /// A verb or an exemplar, which VoiceOver reads in a Spanish voice.
  var isSpanish = false
  /// Whether the title is on screen, which `wrappingTitleBar` reads.
  @Binding var isVisible: Bool

  var body: some View {
    Text(isSpanish ? AttributedString(spanish: title) : AttributedString(title))
      .font(.largeTitle.bold())
      .foregroundStyle(.primary)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityAddTraits(.isHeader)
      .onScrollVisibilityChange(threshold: 0.5) { isVisible = $0 }
  }
}

extension View {
  /// The bar of a screen whose title is a `WrappingTitle`: inline, with the title shown in the bar
  /// only while the `WrappingTitle` is off screen, so that it is never shown, or read by
  /// VoiceOver, twice. `navigationTitle` stays for the next screen's back button.
  func wrappingTitleBar(_ title: String, isSpanish: Bool = false, isTitleVisible: Bool) -> some View {
    navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .principal) {
          Text(isSpanish ? AttributedString(spanish: title) : AttributedString(title))
            .font(.headline)
            .lineLimit(1)
            .opacity(isTitleVisible ? 0 : 1)
            .animation(.easeInOut(duration: 0.2), value: isTitleVisible)
            .accessibilityHidden(isTitleVisible)
            .accessibilityAddTraits(.isHeader)
        }
      }
  }
}
