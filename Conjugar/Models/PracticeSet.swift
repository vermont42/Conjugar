//
//  PracticeSet.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// A custom quiz shared as a link or a QR code, so that a teacher can hand a class one practice
/// set without accounts or a server. Opening one shows the set with Start rather than starting a
/// quiz unasked.
nonisolated struct PracticeSet: Equatable, Sendable {
  var custom: CustomQuiz

  /// The sharer's level, carried only while a part of the choice is left to the level, so that
  /// everyone who opens the set is asked the same tenses and verbs.
  var level: QuizLevel?

  init(custom: CustomQuiz, level: QuizLevel?) {
    self.custom = custom
    self.level = level
  }

  /// Whether the list is the sharer's starred verbs, which the summary says, so that the sharer
  /// knows what goes. A link does not carry it, so an opened set's list is a list.
  private(set) var isStarredVerbs = false

  /// The set a learner shares from the Quiz tab. Their My Verbs are their own, so the link carries
  /// the verbs themselves: the starred ones alone, the most recently starred first, the first
  /// `maximumListCount` of them. My Verbs also lists the verbs opened lately, and a teacher who
  /// starred this week's verbs does not mean to hand the class whatever else they looked up. No
  /// starred verb leaves the verbs to the level.
  @MainActor
  init(sharing custom: CustomQuiz, level: QuizLevel, learnerVerbs: LearnerVerbStore) {
    var shared = custom
    if custom.verbSet == .myVerbs {
      shared.verbSet = QuizVerbSet(infinitives: learnerVerbs.starredVerbs.prefix(Self.maximumListCount).map(\.infinitive))
      isStarredVerbs = shared.verbSet != nil
    }
    self.custom = shared
    self.level = shared.tenses.isEmpty || shared.verbSet == nil ? level : nil
  }

  /// The most verbs a list carries in a link, which has no limit but the reader's patience, and
  /// the most a link opened from anywhere may hand the quiz and Keep.
  static let maximumListCount = 100

  /// The most verbs a list carries in a QR code, which must stay coarse enough to scan from the
  /// back of a classroom when projected.
  static let maximumQRCodeListCount = 30

  /// The set as its QR code carries it: a list's first `maximumQRCodeListCount` verbs.
  var forQRCode: PracticeSet {
    guard let listCount, listCount > Self.maximumQRCodeListCount, case .list(let infinitives) = custom.verbSet else {
      return self
    }
    var code = self
    code.custom.verbSet = .list(Array(infinitives.prefix(Self.maximumQRCodeListCount)))
    return code
  }

  /// How many verbs the list names. Nil for a set whose verbs are a collection, a band, all of
  /// them, or the level's.
  var listCount: Int? {
    if case .list(let infinitives) = custom.verbSet {
      return infinitives.count
    }
    return nil
  }

  /// What the share menu says a shared My Verbs carries, since My Verbs also lists the verbs opened
  /// lately, which do not go. Nil for a custom quiz whose verbs are not My Verbs.
  static func starredVerbsNote(for custom: CustomQuiz, starredCount: Int) -> String? {
    guard custom.verbSet == .myVerbs else {
      return nil
    }
    if starredCount == 0 {
      return L.PracticeSet.sharesNoStarredVerbs
    }
    if starredCount > maximumListCount {
      return L.PracticeSet.sharesLatestStarredVerbs(sharedCount: maximumListCount, starredCount: starredCount)
    }
    return L.PracticeSet.sharesStarredVerbs(count: starredCount)
  }

  /// `conjugar://quiz/set?tenses=preterito&verbs=goVerbs&source=sharedLink`. Nil for any other
  /// link, and for a `quiz/set` link that names no tense or verb set this version knows. A link
  /// naming My Verbs would ask the opener's own, which no sharer means, so that part is dropped. A
  /// list longer than `maximumListCount`, which no sharer's link holds, keeps its first verbs.
  init?(url: URL) {
    guard
      url.isDeeplink,
      url.deeplinkRoute == URL.quizHost,
      url.deeplinkTarget == URL.practiceSetTarget,
      let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedQuery,
      var custom = CustomQuiz(rawValue: query)
    else {
      return nil
    }
    if custom.verbSet == .myVerbs {
      custom.verbSet = nil
    }
    if case .list(let infinitives) = custom.verbSet, infinitives.count > Self.maximumListCount {
      custom.verbSet = .list(Array(infinitives.prefix(Self.maximumListCount)))
    }
    guard !custom.isEmpty else {
      return nil
    }
    self.custom = custom
    level = url.deeplinkQueryValue(named: URL.levelQueryName).flatMap(QuizLevel.init(rawValue:))
  }

  /// `source` is `sharedLink` in shared text and `qrCode` in a QR code, so that `startQuiz` can
  /// tell which reached the learner. A QR code's link is the code's set, so that no caller can draw
  /// a code too fine to scan.
  func deeplink(source: AnalyticsSource) -> URL? {
    let carried = source == .qrCode ? forQRCode : self
    return URL.practiceSetDeeplink(custom: carried.custom, level: carried.level, source: source)
  }

  /// What a quiz over this set asks: the custom quiz's rules, at the set's level, a round of ten
  /// and then Ten More, never ranked. `title` is the quiz sheet's.
  func scope(source: AnalyticsSource, title: String? = nil) -> QuizScope {
    QuizScope(
      kind: .practiceSet,
      verbs: custom.verbSet?.infinitives(myVerbs: []),
      questionCount: QuizScope.roundLength,
      source: source,
      title: title,
      collection: custom.verbSet?.collection,
      custom: custom,
      level: level
    )
  }

  static let linkMethod = "link"
  static let qrCodeMethod = "qrCode"
}

extension PracticeSet {
  /// The tenses on one line and the verbs on the next, for the share text and the QR code's
  /// caption. One line read ambiguously, since a list's title holds a separator of its own.
  func summary(levelFallback: QuizLevel) -> String {
    "\(tensesSummary(levelFallback: levelFallback))\n\(verbsSummary(levelFallback: levelFallback))"
  }

  /// The chosen tenses' Spanish names, or the level that sets them.
  func tensesSummary(levelFallback: QuizLevel) -> String {
    custom.tenses.isEmpty
      ? "\(L.PracticeSet.byLevel): \((level ?? levelFallback).localizedName)"
      : custom.orderedTenses.map(\.titleCaseName).joined(separator: ", ")
  }

  /// The verb set's title, or "Starred Verbs" and their count for a shared My Verbs, or the level
  /// that sets them.
  func verbsSummary(levelFallback: QuizLevel) -> String {
    if isStarredVerbs, let listCount {
      return "\(L.PracticeSet.starredVerbs) · \(L.BrowseVerbs.verbCount(count: listCount))"
    }
    return custom.verbSet?.title ?? "\(L.PracticeSet.byLevel): \(CustomQuiz.levelVerbsDescription(level ?? levelFallback))"
  }

  /// The summary, a link that opens the set for someone who has the app, and the App Store link
  /// for someone who does not. There is no web domain, so there is no universal link.
  func shareText(levelFallback: QuizLevel) -> String {
    L.PracticeSet.shareText(
      summary: summary(levelFallback: levelFallback),
      link: deeplink(source: .sharedLink)?.absoluteString ?? "",
      appStoreLink: URL.appStore.absoluteString
    )
  }

  /// Says how the set was shared and what kind of choice it is, never which tenses or verbs.
  func signalShare(method: String) {
    Current.analytics.signal(name: .tapSharePracticeSet, parameters: [
      ParameterKey.customChoice.rawValue: custom.choiceParameter,
      ParameterKey.method.rawValue: method
    ])
  }
}

/// A practice-set link to show, from `AppRouter.handle(url:)`. A nil set is a `quiz/set` link that
/// names nothing, which shows a sheet saying so rather than doing nothing.
struct PracticeSetRequest: Identifiable, Equatable {
  let id = UUID()
  let practiceSet: PracticeSet?
  let source: AnalyticsSource

  /// A set reached the learner as a QR code or as a link, whatever else its link says, since a
  /// link edited to say `source=tab` would otherwise report the Quiz tab on `viewPracticeSet` and
  /// on the quiz's signals.
  static func source(of url: URL) -> AnalyticsSource {
    url.analyticsSource == .qrCode ? .qrCode : .sharedLink
  }
}
