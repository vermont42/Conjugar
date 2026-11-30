//
//  VerbBrowseReviewCardTests.swift
//  ConjugarTests
//
//  The review card above the verb list: its choice once per opening and again after Reset
//  Practice, Suppress Review Card, the reveal and the dismissal it records, and the signals it
//  sends once each.
//  `LookupAndRevealTests` covers how far a reveal moves an item and what a dismissal leaves due.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct VerbBrowseReviewCardTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }()

  /// The card's clock: noon on a fixed day, so that no test depends on the run's own date.
  private static let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 20, hour: 12)) ?? .distantPast

  private let analytics = AnalyticsSpy()
  private let practice = PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
  private let settings = Settings(getterSetter: GetterSetterFake())

  private func daysAgo(_ days: Int) -> Date {
    Self.calendar.date(byAdding: .day, value: -days, to: Self.now) ?? .distantPast
  }

  /// tener is longest overdue, then ir.
  private func makeCard() -> VerbBrowseReviewCard {
    practice.recordLookup("tener", restarts: true, at: daysAgo(10))
    practice.recordLookup("ir", restarts: true, at: daysAgo(5))
    return VerbBrowseReviewCard(
      practice: practice,
      settings: settings,
      analytics: analytics,
      now: { Self.now }
    )
  }

  private func count(_ name: AnalyticsName) -> Int {
    analytics.signalNames.filter { $0 == name }.count
  }

  @Test func nothingIsChosenBeforeTheListAppears() {
    let model = makeCard()
    #expect(model.card == nil)
    model.listAppeared()
    #expect(model.shownCard?.offer.entry.infinitive == "tener")
  }

  @Test func aRevealedCardSurvivesTheListsReappearance() {
    let model = makeCard()
    model.listAppeared()
    model.reveal()
    #expect(practice.cardOffer(at: Self.now)?.entry.infinitive == "ir")

    model.listAppeared()
    #expect(model.card?.offer.entry.infinitive == "tener")
    #expect(model.card?.isRevealed == true)
  }

  /// A card chosen before Reset Practice would offer a verb whose schedule is gone, so it hides at
  /// once, and the list's next appearance chooses from the empty record.
  @Test func aResetHidesTheCardAndTheListChoosesAgain() {
    let model = makeCard()
    model.listAppeared()
    #expect(model.shownCard?.offer.entry.infinitive == "tener")

    practice.reset()
    #expect(model.shownCard == nil)
    model.listAppeared()
    #expect(model.card == nil)

    practice.recordLookup("ir", restarts: true, at: daysAgo(5))
    model.listAppeared()
    #expect(model.shownCard == nil, "Only the first appearance after a reset chooses again.")
    model.appEnteredBackground()
    model.appBecameActive()
    #expect(model.shownCard?.offer.entry.infinitive == "ir")
  }

  @Test func aReturnFromTheBackgroundChoosesAgain() {
    let model = makeCard()
    model.listAppeared()
    model.reveal()

    model.appBecameActive()
    #expect(model.card?.offer.entry.infinitive == "tener", "Active without a background is no new opening.")

    model.appEnteredBackground()
    model.appBecameActive()
    #expect(model.card?.offer.entry.infinitive == "ir")
    #expect(model.card?.isRevealed == false)
  }

  @Test func suppressionHidesTheCardAndOffChoosesOne() {
    settings.reviewCardSuppression = .on
    let model = makeCard()
    model.listAppeared()
    #expect(model.card == nil)

    settings.reviewCardSuppression = .off
    model.suppressionChanged()
    #expect(model.shownCard?.offer.entry.infinitive == "tener")

    settings.reviewCardSuppression = .on
    model.suppressionChanged()
    #expect(model.shownCard == nil)
    #expect(model.card != nil, "Suppression hides the card and keeps it.")

    settings.reviewCardSuppression = .off
    model.suppressionChanged()
    #expect(model.shownCard?.offer.entry.infinitive == "tener")
  }

  @Test func aRevealRecordsTheReviewAndSignalsOnce() {
    let model = makeCard()
    model.listAppeared()
    model.reveal()
    let afterOne = practice.record
    model.reveal()

    #expect(practice.record == afterOne)
    #expect(count(.tapRevealReviewCard) == 1)
  }

  @Test func theCardSignalsItsViewOnceHoweverOftenItIsDrawn() {
    let model = makeCard()
    model.listAppeared()
    model.cardAppeared()
    model.cardAppeared()
    #expect(count(.viewReviewCard) == 1)

    model.appEnteredBackground()
    model.appBecameActive()
    model.cardAppeared()
    #expect(count(.viewReviewCard) == 2, "A new opening's card is a new card.")
  }

  @Test func aDismissalBeforeTheRevealHidesTheCardAndMovesNothing() {
    let model = makeCard()
    model.listAppeared()
    let before = practice.record
    model.dismiss()

    #expect(model.card == nil)
    #expect(practice.record == before, "tener's key conjugations stay due.")
    #expect(practice.cardOffer(at: Self.now) == nil, "No other verb's card replaces it that day.")
    #expect(count(.tapRevealReviewCard) == 0)
  }

  @Test func aDismissalAfterTheRevealChangesNothing() {
    let model = makeCard()
    model.listAppeared()
    model.reveal()
    let revealed = practice.record
    model.dismiss()

    #expect(model.card == nil)
    #expect(practice.record == revealed)
    #expect(practice.cardOffer(at: Self.now)?.entry.infinitive == "ir", "A dismissal after the reveal hides nothing.")
  }

  @Test func theRevealedCardOpensItsVerbFromTheCard() {
    let model = makeCard()
    model.listAppeared()
    #expect(model.destination == VerbDestination(infinitive: "tener", source: .reviewCard))
  }
}
