//
//  VerbChips.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// The verbs a quiz will ask about, as gold chips, so that the learner sees them before starting:
/// the first twelve, then "+N more".
struct VerbChips: View {
  /// Each verb as the learner reads it, a reflexive one with its "se".
  let citationForms: [String]
  var isLarge = false

  static let limit = 12

  var body: some View {
    let shown = citationForms.prefix(Self.limit)
    let hiddenCount = citationForms.count - shown.count
    FlowLayout(spacing: Layout.defaultSpacing, centersRows: true) {
      ForEach(Array(shown.enumerated()), id: \.offset) { _, citationForm in
        Text(spanish: citationForm)
          .font(isLarge ? .title3 : .subheadline)
          .fontDesign(.serif)
          .foregroundStyle(Color.customYellow)
          .goldCapsule()
      }
      if hiddenCount > 0 {
        Text(L.Quiz.moreVerbs(count: hiddenCount))
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .padding(.vertical, 6)
      }
    }
    .frame(maxWidth: .infinity)
  }
}
