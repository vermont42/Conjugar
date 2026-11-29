//
//  VerbCollection+Text.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// What a collection says about itself, which needs `L` and so the main actor, apart from the
/// `nonisolated` membership in `VerbCollection.swift`.
@MainActor
extension VerbCollection {
  var title: String {
    switch self {
    case .top100:
      return L.VerbCollection.top100Title
    case .goVerbs:
      return L.VerbCollection.goVerbsTitle
    case .strongPreterite:
      return L.VerbCollection.strongPreteriteTitle
    case .irregularFuture:
      return L.VerbCollection.irregularFutureTitle
    case .irregularParticiple:
      return L.VerbCollection.irregularParticipleTitle
    case .model(let classNumber):
      return L.VerbCollection.modelTitle(exemplar: ModelCatalog.exemplar(forClass: classNumber) ?? classNumber)
    }
  }

  /// A model has none: its page is its description.
  var shortDescription: String {
    switch self {
    case .top100:
      return L.VerbCollection.top100Description
    case .goVerbs:
      return L.VerbCollection.goVerbsDescription
    case .strongPreterite:
      return L.VerbCollection.strongPreteriteDescription
    case .irregularFuture:
      return L.VerbCollection.irregularFutureDescription
    case .irregularParticiple:
      return L.VerbCollection.irregularParticipleDescription
    case .model:
      return ""
    }
  }

  /// Whether the collection's page adds `L.VerbCollection.patternNote`: a pattern list's verbs are
  /// a band's base verbs.
  var isPatternList: Bool {
    switch self {
    case .goVerbs, .strongPreterite, .irregularFuture, .irregularParticiple:
      return true
    case .top100, .model:
      return false
    }
  }

  var systemImageName: String {
    switch self {
    case .top100:
      return "chart.bar.fill"
    case .goVerbs:
      return "g.circle.fill"
    case .strongPreterite:
      return "bolt.fill"
    case .irregularFuture:
      return "arrow.forward.circle.fill"
    case .irregularParticiple:
      return "p.circle.fill"
    case .model:
      return "square.grid.3x3.fill"
    }
  }

  /// `conjugar://list/goVerbs?source=sharedLink`.
  var deeplink: URL? {
    URL.listDeeplink(key: key, source: .sharedLink)
  }

  static let shareSampleCount = 6

  /// What the share button sends: the title, the count, the most frequent verbs, a link that opens
  /// the list for someone who has the app, and the App Store link for someone who does not.
  var shareText: String {
    let verbs = self.verbs
    let sample = verbs.prefix(Self.shareSampleCount).map(\.citationForm)
    let more = verbs.count > sample.count ? " …" : ""
    return L.VerbCollection.shareText(
      title: title,
      verbCount: L.BrowseVerbs.verbCount(count: verbs.count),
      sample: sample.joined(separator: ", ") + more,
      link: deeplink?.absoluteString ?? "",
      appStoreLink: URL.appStore.absoluteString
    )
  }

  /// What `startQuiz` and `tapShareCollection` say of any model.
  nonisolated static let modelSignalValue = "model"

  /// What a signal's `collection` parameter says of this collection, or nil for nothing, so that
  /// no signal reads `key` itself. A fixed list is named by its key. Twenty-nine models hold one
  /// verb, so a model's key can be a verb: a quiz or a share says only that it was over a model,
  /// and a view names the model. Nothing names a collection reached from a quiz's correction,
  /// which follows a wrong answer and would say which model, or which verb, the learner missed.
  nonisolated func signalValue(for name: AnalyticsName, source: AnalyticsSource) -> String? {
    guard source != .quizCorrection else {
      return nil
    }
    switch self {
    case .model:
      return name == .viewCollection ? key : Self.modelSignalValue
    case .top100, .goVerbs, .strongPreterite, .irregularFuture, .irregularParticiple:
      return key
    }
  }

  /// `tapShareCollection`, from the bar on a page reached from `source`. A page opened from a
  /// quiz's correction says nothing of its collection.
  func signalShare(source: AnalyticsSource, analytics: Analytics = Current.analytics) {
    var parameters: [String: String] = [:]
    parameters[ParameterKey.collection.rawValue] = signalValue(for: .tapShareCollection, source: source)
    analytics.signal(name: .tapShareCollection, parameters: parameters)
  }

  /// `viewCollection`: once for each opening of a collection's page or a model's page.
  func signalView(source: AnalyticsSource, analytics: Analytics = Current.analytics) {
    var parameters = [ParameterKey.source.rawValue: source.rawValue]
    parameters[ParameterKey.collection.rawValue] = signalValue(for: .viewCollection, source: source)
    analytics.signal(name: .viewCollection, parameters: parameters)
  }
}
