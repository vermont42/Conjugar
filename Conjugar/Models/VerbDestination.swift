//
//  VerbDestination.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// A verb page to push, with the way the learner reached it. Every stack that shows verb pages
/// pushes this rather than a bare infinitive, so that the page can report its `source`; each
/// registers it through `verbPageDestinations()`.
nonisolated struct VerbDestination: Hashable, Sendable {
  let infinitive: String
  let source: AnalyticsSource

  /// The cells that the search, link, or quiz correction which opened the page matched. The page
  /// scrolls to the first of them and marks them all. Empty for any other way in.
  let marks: Set<ConjugationCell>

  /// Whether opening the page sends the verb's key conjugations back to the first box of the
  /// practice record. See `restartsPractice(arrivingFrom:)`.
  let restartsPractice: Bool

  init(infinitive: String, source: AnalyticsSource, marks: Set<ConjugationCell> = []) {
    self.infinitive = infinitive
    self.source = source
    self.marks = marks
    restartsPractice = Self.restartsPractice(arrivingFrom: source)
  }

  /// The routes that say "I had to look this verb up": a search's result, its guess, and the Look
  /// Up a Verb shortcut. A page reached any other way, from a quiz's correction, My Verbs, a
  /// related verb, a model or a collection, the widget, Spotlight, or a link, says nothing of what
  /// the learner remembers, so it only enters the verb's items that are new. The switch has no
  /// default so that a new way in, or a source split in two, must be decided here rather than
  /// changing the review schedule silently.
  static func restartsPractice(arrivingFrom source: AnalyticsSource) -> Bool {
    switch source {
    case .search, .searchGuess, .lookup:
      return true
    case .browse, .challenge, .challengeLink, .challengeWidget, .control, .custom, .daily, .deeplink,
         .infoLink, .list, .mistakes, .model, .modelAlone, .modelMixed, .myVerbs, .qrCode,
         .quickAction, .quizCorrection, .recent, .recognition, .related, .reminder, .resume, .review,
         .reviewCard, .sentences, .sharedLink, .shortcut, .speedRound, .spotlight, .tab,
         .verbEssentials, .verbPage, .widget:
      return false
    }
  }
}
