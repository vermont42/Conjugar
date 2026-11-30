//
//  SpanishLetterKeyRow.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// The letters an English keyboard lacks, as a row of keys. The caller decides where a letter
/// goes, so that a field tracking its selection can insert at the cursor, as the quiz's answer
/// field does; the verb search appends.
struct SpanishLetterKeyRow: View {
  static let letters = ["á", "é", "í", "ó", "ú", "ü", "ñ"]

  let insert: (String) -> Void

  /// A key is the 44-point minimum target. Seven keys and their gaps take 338 points, which fits
  /// the narrowest iPhone iOS 26 runs on, the 375-point SE, with the keyboard toolbar's margins.
  /// Under the field of a narrow iPad window there may be less, so a key may narrow to
  /// `narrowestKey`, keeping its height.
  private static let keySide: CGFloat = 44
  private static let narrowestKey: CGFloat = 36
  private static let spacing: CGFloat = 5

  var body: some View {
    HStack(spacing: Self.spacing) {
      ForEach(Self.letters, id: \.self) { letter in
        Button {
          insert(letter)
        } label: {
          // Tagged Spanish, so that VoiceOver names ñ as eñe rather than spelling it in English.
          Text(spanish: letter)
            .font(.title3)
            .linguistic()
            .frame(minWidth: Self.narrowestKey, idealWidth: Self.keySide, maxWidth: Self.keySide, minHeight: Self.keySide)
        }
        // Seven .bordered keys overflow an iPhone, so the keys take the app's own tinted
        // rectangle, which has no padding of its own.
        .buttonStyle(LetterKeyButtonStyle())
        .accessibilityIdentifier("spanish_letter_key_\(letter)")
      }
    }
  }
}

/// Where the quiz puts the letter keys. iPadOS's keyboard shows no toolbar items, so an iPad has
/// them under the field. That is a fact about the device, not the window: an iPad in Split View,
/// Slide Over, or a narrow window, or a sheet on one, reports a compact width and still shows no
/// keyboard toolbar.
enum LetterKeysPlacement: Equatable {
  case keyboardToolbar
  case underField

  init(idiom: UIUserInterfaceIdiom) {
    self = idiom == .pad ? .underField : .keyboardToolbar
  }
}

private struct LetterKeyButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(Color.customYellow)
      .background(Color.customYellow.opacity(configuration.isPressed ? 0.3 : 0.12), in: RoundedRectangle(cornerRadius: Layout.defaultSpacing))
      .overlay(RoundedRectangle(cornerRadius: Layout.defaultSpacing).strokeBorder(Color.customYellow.opacity(0.35), lineWidth: 1))
      .contentShape(Rectangle())
  }
}

#Preview {
  SpanishLetterKeyRow { _ in }
}
