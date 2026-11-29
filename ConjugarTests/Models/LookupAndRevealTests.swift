//
//  LookupAndRevealTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What opening a verb's page and the review card do to the practice record: only a search sends
//  a verb's key conjugations back to the first box, a reveal raises an item to the second box at
//  most, and a card dismissed before its reveal hides for the day and leaves its items due.
//

import Foundation
import Testing
@testable import Conjugar

/// A clock a test moves from day to day.
@MainActor
private final class LookupClock {
  var now: Date

  init(_ now: Date) {
    self.now = now
  }
}

@MainActor
struct LookupAndRevealTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }()

  /// Noon on a day of March 2026, far from the run's own date, so that anything recorded by the
  /// wall clock rather than the clock given lands on another day.
  private static func day(_ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 3, day: 10 + day, hour: hour)) ?? .distantPast
  }

  private func key(_ infinitive: String, _ key: PracticeItem.Key) -> PracticeItem {
    .keyConjugation(infinitive: infinitive, key: key)
  }

  private func makeStore() -> PracticeStore {
    PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
  }

  private func box(of item: PracticeItem, in store: PracticeStore) -> Int? {
    store.record.entry(for: item)?.schedule.box
  }

  /// Each of the verb's key conjugations answered right at its own cell on each of `days`, so that
  /// they climb a box a day given: days 0, 3, and 10 put them in the fourth box, due on day 24.
  private func climb(_ infinitive: String, on days: [Int], in store: PracticeStore) {
    let cells: [PracticeItem.Key: QuizQuestion] = [
      .yoPresente: QuizQuestion(infinitive, .presenteDeIndicativo, .firstSingular),
      .yoPretérito: QuizQuestion(infinitive, .pretérito, .firstSingular),
      .yoFuturo: QuizQuestion(infinitive, .futuroDeIndicativo, .firstSingular),
      .participio: QuizQuestion(infinitive, .participio, .none)
    ]
    for day in days {
      for item in PracticeItem.keyConjugations(of: infinitive) {
        if case let .keyConjugation(_, itemKey) = item, let question = cells[itemKey] {
          store.recordAnswer(to: question, .right, at: Self.day(day))
        }
      }
    }
  }

  /// Opens the verb's page by `source`, as `VerbView` does on the page's arrival.
  private func open(_ infinitive: String, from source: AnalyticsSource, in store: PracticeStore, on day: Int) {
    let destination = VerbDestination(infinitive: infinitive, source: source)
    store.recordLookup(destination.infinitive, restarts: destination.restartsPractice, at: Self.day(day))
  }

  // Which routes restart a verb.

  /// Every way into a verb's page that is not a search: a correction, My Verbs, a related verb, a
  /// model, a collection, the widget, Spotlight, a link, a control, a shortcut, the recents, the
  /// list, the review card, and a model's pill.
  nonisolated private static let routesThatKeep: [AnalyticsSource] = [
    .quizCorrection, .myVerbs, .related, .model, .list, .widget, .spotlight, .deeplink, .infoLink,
    .control, .shortcut, .quickAction, .recent, .browse, .reviewCard, .verbPage
  ]

  @Test(arguments: routesThatKeep)
  func aMasteredVerbKeepsItsBoxWhenOpenedOtherThanBySearch(_ source: AnalyticsSource) {
    let store = makeStore()
    climb("tener", on: [0, 3, 10], in: store)
    let before = store.record
    #expect(box(of: key("tener", .yoPresente), in: store) == 3)

    open("tener", from: source, in: store, on: 20)

    for item in PracticeItem.keyConjugations(of: "tener") {
      #expect(store.record.entry(for: item)?.schedule == before.entry(for: item)?.schedule, "\(source) moved \(item.key).")
      #expect(store.record.masteryState(of: item) == .mastered)
    }
  }

  @Test(arguments: [AnalyticsSource.search, .searchGuess, .lookup])
  func aSearchSendsTheVerbBackToTheFirstBox(_ source: AnalyticsSource) {
    let store = makeStore()
    climb("tener", on: [0, 3, 10], in: store)

    open("tener", from: source, in: store, on: 20)

    for item in PracticeItem.keyConjugations(of: "tener") {
      #expect(store.record.entry(for: item)?.schedule == ReviewSchedule(box: 0, due: Self.day(21, hour: 0)))
    }
  }

  @Test func onlyTheSearchRoutesRestart() {
    let restarting = AnalyticsSource.allCases.filter(VerbDestination.restartsPractice(arrivingFrom:))
    #expect(restarting == [.lookup, .search, .searchGuess])
  }

  @Test func anOpenOtherThanBySearchEntersANewVerbInTheFirstBox() {
    let store = makeStore()

    open("tener", from: .widget, in: store, on: 0)

    for item in PracticeItem.keyConjugations(of: "tener") {
      #expect(store.record.entry(for: item)?.schedule == ReviewSchedule(box: 0, due: Self.day(1, hour: 0)))
      #expect(store.record.entry(for: item)?.lastLookedUp == Self.day(0))
    }
  }

  @Test func aCorrectionsLinkLeavesTheKeysThatWereNotMissed() {
    let store = makeStore()
    climb("tener", on: [0, 3, 10], in: store)

    store.recordAnswer(to: QuizQuestion("tener", .pretérito, .thirdSingular), .wrong, at: Self.day(20))
    open("tener", from: .quizCorrection, in: store, on: 20)

    #expect(box(of: key("tener", .yoPretérito), in: store) == 0)
    #expect(box(of: key("tener", .yoPresente), in: store) == 3)
    #expect(box(of: key("tener", .yoFuturo), in: store) == 3)
  }

  @Test func testMesRightAnswersRaiseADueItemOnAVerbJustOpened() throws {
    // Three right answers on day 24, when every key conjugation is due in the fourth box, raise
    // each item asked from a cell that shows it. Seeds are tried until one asks such a cell.
    var raisedSomething = false
    for seed in UInt64(1)...20 where !raisedSomething {
      let store = makeStore()
      climb("tener", on: [0, 3, 10], in: store)
      let clock = LookupClock(Self.day(24))
      open("tener", from: .model, in: store, on: 24)
      #expect(store.dueItems(at: clock.now).count == 3, "The open left the due items due.")

      let quiz = makeQuiz(practice: store, clock: clock, seed: seed)
      try #require(quiz.start(scope: .verbPage("tener")))
      let asked = quiz.questions
      var answers = 0
      while quiz.quizState == .inProgress, answers < 10 {
        if !quiz.chooseIfAsked() {
          quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
        }
        answers += 1
      }

      for question in asked {
        guard let exercise = PracticeItem.exercise(by: question), exercise.item.infinitive == "tener" else {
          continue
        }
        if exercise.mayRaise {
          #expect(box(of: exercise.item, in: store) == 4, "\(question) did not raise \(exercise.item.key).")
          raisedSomething = true
        }
      }
    }
    #expect(raisedSomething)
  }

  private func makeQuiz(practice: PracticeStore, clock: LookupClock, seed: UInt64) -> Quiz {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: QuizLevel.advanced.rawValue,
      Settings.regionKey: Region.spain.rawValue
    ]))
    return Quiz(
      settings: settings,
      gameCenter: GameCenterFake(),
      shouldShuffle: true,
      randomSource: SplitMix64(seed: seed),
      practice: practice,
      now: { clock.now }
    )
  }

  // The reveal.

  @Test func aLookupAndTwoRevealsLeaveAVerbInTheSecondBoxWithNoAchievement() throws {
    let store = makeStore()
    open("tener", from: .search, in: store, on: 0)

    let first = try #require(store.cardOffer(at: Self.day(1)))
    store.recordReview(first, at: Self.day(1))
    let second = try #require(store.cardOffer(at: Self.day(4)))
    store.recordReview(second, at: Self.day(4))

    for item in PracticeItem.keyConjugations(of: "tener") {
      #expect(store.record.entry(for: item)?.schedule == ReviewSchedule(box: 1, due: Self.day(7, hour: 0)))
      #expect(store.record.masteryState(of: item) == .learning)
    }
    let progress = Achievement.progress(in: store.record, secondSingular: .secondSingularTú, region: .spain)
    #expect(progress.values.allSatisfy { $0.mastered == 0 })
  }

  @Test func aRevealReschedulesAnItemAboveTheSecondBoxAtItsOwnBox() throws {
    let store = makeStore()
    climb("tener", on: [0, 3, 10], in: store)

    let offer = try #require(store.cardOffer(at: Self.day(24)))
    store.recordReview(offer, at: Self.day(24))

    for item in PracticeItem.keyConjugations(of: "tener") {
      #expect(store.record.entry(for: item)?.schedule == ReviewSchedule(box: 3, due: Self.day(38, hour: 0)))
    }
  }

  // The dismissal.

  @Test func aCardDismissedUnrevealedLeavesItsItemsDueAndDoesNotReturnThatDay() throws {
    let store = makeStore()
    open("tener", from: .search, in: store, on: 0)
    open("ir", from: .search, in: store, on: 0)
    let clock = LookupClock(Self.day(3, hour: 9))
    let card = VerbBrowseReviewCard(
      practice: store,
      settings: Settings(getterSetter: GetterSetterFake()),
      analytics: AnalyticsSpy(),
      now: { clock.now }
    )
    let quiz = makeQuiz(practice: store, clock: clock, seed: 1)
    let dueBefore = quiz.askableCount(for: .review)
    #expect(dueBefore > 0)

    card.listAppeared()
    #expect(card.shownCard != nil)
    card.dismiss()

    #expect(quiz.askableCount(for: .review) == dueBefore)
    #expect(store.dueItems(at: clock.now).count == dueBefore)

    clock.now = Self.day(3, hour: 23)
    card.appEnteredBackground()
    card.appBecameActive()
    #expect(card.card == nil, "No card returns the day it was dismissed, not even another verb's.")

    clock.now = Self.day(4, hour: 0)
    card.appEnteredBackground()
    card.appBecameActive()
    #expect(card.card != nil, "The card returns the next day.")
  }

  @Test func aDismissalSurvivesARelaunch() {
    let getterSetter = GetterSetterFake()
    let store = PracticeStore(getterSetter: getterSetter, calendar: Self.calendar)
    store.recordLookup("tener", restarts: true, at: Self.day(0))
    store.dismissCard(at: Self.day(3))

    let relaunched = PracticeStore(getterSetter: getterSetter, calendar: Self.calendar)
    #expect(relaunched.cardOffer(at: Self.day(3, hour: 20)) == nil)
    #expect(relaunched.cardOffer(at: Self.day(4))?.entry.infinitive == "tener")
  }
}
