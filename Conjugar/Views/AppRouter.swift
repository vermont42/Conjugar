//
//  AppRouter.swift
//  Conjugar
//
//  Tab selection and the routing of `conjugar://` links, whichever way they come in: a widget or
//  a Live Activity tapped, a control or a shortcut's stashed link, Look Up a Verb's answer, a
//  Spotlight result, a tapped reminder, a shared link or QR code, the Home Screen quick action,
//  Command-F, or `simctl openurl`. A link becomes a tab switch plus a pending request that the
//  destination screen consumes, or a cover or a sheet that `MainTabView` presents.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

enum AppTab: Hashable {
  case browseVerbs
  case models
  case quiz
  case info
  case settings
}

@Observable
final class AppRouter {
  /// The router the app runs on. `ConjugarApp` hands it to its views; the quick action's scene
  /// delegate, which SwiftUI creates and cannot hand a value, reaches it here. Tests make their own.
  static let shared = AppRouter()

  var selectedTab: AppTab = .browseVerbs
  /// A verb the Verbs tab should push, with the surface that asked for it. `VerbBrowseView`
  /// consumes and clears it.
  var pendingVerb: VerbDestination?
  /// A one-shot request for the Verbs tab to pop to its list and show its search field, set by
  /// Command-F, the Find a Verb control and quick action, and a `search` link.
  /// `VerbBrowseView` consumes and clears it.
  var pendingSearch: SearchRequest?
  /// An article the Info tab should push, from an `info` link. `InfoBrowseView` consumes and
  /// clears it.
  var pendingInfo: Info?
  /// A collection the Models tab should push, from a `list` link. `ModelBrowseView` consumes and
  /// clears it.
  var pendingCollection: CollectionRequest?
  /// A one-shot request for the Quiz tab to start a quiz, with the link's `source` (`deeplink` when
  /// it names none), which the quiz signals carry. `QuizView` consumes it.
  var pendingQuizStart: AnalyticsSource?
  /// A one-shot request for the Quiz tab to start a daily session, from a `quiz/daily` link, which
  /// a tapped reminder opens, with the link's `source`. `QuizView` consumes it.
  var pendingDailySession: AnalyticsSource?
  /// A one-shot request for the Quiz tab to start a daily challenge, from a `quiz/challenge` link,
  /// which shared text and the quiz widget open. `QuizView` consumes it.
  var pendingChallenge: DailyChallengeRequest?
  /// A practice set from a `quiz/set` link, which `MainTabView` shows in a sheet over whatever tab
  /// is open. Any other link replaces it with nil, so that what the link opens is not hidden.
  var pendingPracticeSet: PracticeSetRequest?
  /// The quizzes in sheets now on screen, by `Quiz.abandonmentID`: Test Me's, a collection's, a
  /// model's practice, and a practice set's. While any is, a link waits in `heldLinks`, since what
  /// it opens could pop or dismiss the sheet's host and end its quiz.
  private(set) var sheetQuizIDs: Set<String> = []
  /// The links that arrived while a sheet's quiz was on screen, in order, opened when the last such
  /// sheet closes as though they had arrived then.
  private(set) var heldLinks: [URL] = []
  /// Drives the full-screen `GameView` cover from `MainTabView`, which a `conjugar://game` link,
  /// Settings' Play button, and the tour's game preview all present. Any other link that resolves
  /// closes it, so that what the link opens is not hidden beneath the game.
  var showGame = false
  /// A one-shot request to start the game at the boss fight, set by the
  /// `conjugar://game/boss` debug deeplink. `GameView` consumes it after configure.
  var pendingBossEntry = false
  /// A one-shot request to jump straight to the boss's end scene, set by the
  /// `conjugar://game/end` debug deeplink. `GameView` consumes it after configure.
  var pendingEndScene = false
  /// Drives the onboarding cover from `MainTabView`: at the first launch, when
  /// `Settings.hasSeenOnboarding` is false (and the kill switch is on), and from Settings'
  /// Show Onboarding (`reshowOnboarding()`).
  var showOnboarding = false
  /// Whether the cover shown is Settings' reshow, which offers Done in place of Skip and leaves
  /// `hasSeenOnboarding` alone. Cleared when the cover goes.
  private(set) var isOnboardingReshow = false
  /// A one-shot request for the Info tab to push the conjugation tutor, set by the
  /// onboarding "Meet the Tutor" CTA. `InfoBrowseView` consumes and clears it.
  var pendingTutor = false
  /// Records that an onboarding game-preview CTA was tapped, so the presenting cover's
  /// `onDismiss` launches the game rather than the CTA itself — the game cover must
  /// never open over the still-dismissing onboarding cover (two covers can't share the
  /// anchor at once). Both onboarding presenters (`MainTabView`, `SettingsView`) route
  /// through this one flag + helper.
  var pendingGameAfterOnboarding = false

  /// The practice set `MainTabView`'s sheet shows: none while the tour or the game covers the
  /// tabs, since a sheet cannot present beneath a cover. The set waits, and shows once the cover
  /// is gone.
  var presentablePracticeSet: PracticeSetRequest? {
    get {
      showOnboarding || showGame || pendingGameAfterOnboarding ? nil : pendingPracticeSet
    }
    set {
      pendingPracticeSet = newValue
    }
  }

  /// Called by an onboarding game CTA just before it dismisses the tour.
  func requestGameAfterOnboarding() {
    pendingGameAfterOnboarding = true
  }

  /// Run from the onboarding cover's `onDismiss`: presents the game if a CTA requested it.
  func launchGameAfterOnboardingIfRequested() {
    guard pendingGameAfterOnboarding else { return }
    pendingGameAfterOnboarding = false
    showGame = true
  }

  /// Settings' Show Onboarding: the tour again, as a reshow.
  func reshowOnboarding() {
    isOnboardingReshow = true
    showOnboarding = true
  }

  /// The onboarding cover's `onDismiss`, whether it was the first launch's or a reshow.
  func onboardingDismissed() {
    isOnboardingReshow = false
    launchGameAfterOnboardingIfRequested()
  }

  /// Route a `conjugar://` deeplink. `docs/feature_architecture.md` § Deeplinks has the grammar
  /// and every route: `verb/<infinitive>` (bare or with "se", so `verb/arrepentirse` opens
  /// arrepentir, or `verb/random`), with `match`, a form the page marks, and `cells`, the cells it
  /// marks when `match` alone would mark more; `search`, with its text in `q`;
  /// `info/<stableKey>` (or a position); `list/<key>`, a collection; `quiz` (any target starts a
  /// quiz, except `quiz/set`, a practice set, `quiz/daily`, a daily session, `quiz/challenge`, a
  /// daily challenge, and `quiz/tab`, the tab alone); and `game`. The scheme and the route are compared
  /// without regard to case, and a target is not.
  /// A link to a verb page, a search, or a quiz may name the surface it came from in `source`
  /// (`?source=widget`); a link that names none reports `deeplink`. A practice set reports only
  /// `qrCode` or `sharedLink` (`PracticeSetRequest.source(of:)`). Unknown routes, unknown
  /// verbs, and unknown collections are ignored, and change nothing. A link that resolves
  /// replaces a waiting practice set, unless it is one, and closes the game, unless it opens it.
  /// A link that arrives while a sheet's quiz is on screen waits until the sheet closes.
  func handle(url: URL) {
    guard url.isDeeplink, let route = url.deeplinkRoute else { return }
    guard sheetQuizIDs.isEmpty else {
      heldLinks.append(url)
      return
    }
    if route == URL.quizHost, url.deeplinkTarget == URL.practiceSetTarget {
      pendingPracticeSet = PracticeSetRequest(practiceSet: PracticeSet(url: url), source: PracticeSetRequest.source(of: url))
      showGame = false
      return
    }
    guard open(route: route, of: url, source: url.analyticsSource ?? .deeplink) else { return }
    pendingPracticeSet = nil
    if route != URL.gameHost {
      showGame = false
    }
  }

  /// A sheet's quiz has come on screen, and links wait until it closes.
  func sheetQuizAppeared(id: String) {
    sheetQuizIDs.insert(id)
  }

  /// A sheet's quiz has closed. Once no other is on screen, the links that waited are opened.
  func sheetQuizClosed(id: String) {
    sheetQuizIDs.remove(id)
    guard sheetQuizIDs.isEmpty, !heldLinks.isEmpty else {
      return
    }
    let links = heldLinks
    heldLinks = []
    for link in links {
      handle(url: link)
    }
  }

  /// Sets what `url`'s route asks for, and says whether it resolved.
  private func open(route: String, of url: URL, source: AnalyticsSource) -> Bool {
    switch route {
    case URL.verbHost:
      guard let target = url.deeplinkTarget else { return false }
      if target == URL.randomVerbTarget {
        // From the frequent verbs or My Verbs, as the widget's verb of the day is.
        guard let random = VerbDraw.randomVerb(myVerbs: Current.learnerVerbs.myVerbs) else { return false }
        open(verb: random.infinitive, source: source)
      } else {
        guard let infinitive = Self.infinitive(named: target) else { return false }
        open(verb: infinitive, source: source, marks: Self.marks(of: url, on: infinitive))
      }
    case URL.searchHost:
      // The search route alone takes no target; its text travels in `q`.
      guard url.hasNoDeeplinkTarget else { return false }
      openSearch(text: url.deeplinkQueryValue(named: URL.searchTextQueryName) ?? "", source: source)
    case URL.infoHost:
      guard let target = url.deeplinkTarget, let info = Info.info(deeplinkTarget: target) else { return false }
      selectedTab = .info
      pendingInfo = info
    case URL.listHost:
      guard let target = url.deeplinkTarget, let collection = VerbCollection(key: target) else { return false }
      selectedTab = .models
      pendingCollection = CollectionRequest(collection: collection, source: source)
    case URL.quizHost:
      selectedTab = .quiz
      if url.deeplinkTarget == URL.quizTabTarget {
        // The Live Activity's link: the tab alone, showing the quiz under way or its results.
        break
      } else if url.deeplinkTarget == URL.dailySessionTarget {
        pendingDailySession = source
      } else if url.deeplinkTarget == URL.challengeTarget {
        pendingChallenge = DailyChallengeRequest(url: url, source: source)
      } else {
        // Any other target, `quiz/start` as the Quick Quiz control sends it, or none, starts a quiz.
        pendingQuizStart = source
      }
    case URL.gameHost:
      // `conjugar://game/boss` is the boss fight's debug entry and
      // `conjugar://game/end` jumps straight to its end scene (same host, one
      // path component); plain `conjugar://game` starts the climb as always.
      // The flags are consumed only by `GameView.onAppear`, so ignore them when the
      // game is already up — otherwise one lingers and hijacks the next plain `game`.
      if !showGame {
        switch url.lastPathComponent {
        case "boss": pendingBossEntry = true
        case "end": pendingEndScene = true
        default: break
        }
      }
      showGame = true
    default:
      return false
    }
    return true
  }

  /// Shows the Verbs tab's list with its search field. A nil `text` keeps what the field holds,
  /// as Command-F does, and focuses it. Empty text clears the field and focuses it, for typing.
  /// Other text is searched for, with the keyboard down so that the results show. Does nothing
  /// while a sheet's quiz is on screen, since the search pops the Verbs tab to its list, which
  /// could take Test Me's page with it.
  func openSearch(text: String?, source: AnalyticsSource) {
    guard sheetQuizIDs.isEmpty else {
      return
    }
    pendingVerb = nil
    selectedTab = .browseVerbs
    pendingSearch = SearchRequest(text: text, source: source)
  }

  /// The infinitive `VerbMap` keys a link's target on: the target itself, or for a pronominal
  /// citation form, arrepentirse, as the widgets name a reflexive-only verb, the bare one.
  private static func infinitive(named target: String) -> String? {
    if VerbMap.shared.entry(for: target) != nil {
      return target
    }
    if let bare = ReflexivePronoun.bareInfinitive(fromCitation: target), VerbMap.shared.entry(for: bare) != nil {
      return bare
    }
    return nil
  }

  /// The cells a verb link marks on `infinitive`'s page: those its `cells` names, or else those
  /// its `match` is, less the second-singular person the page hides where the other shares the
  /// form.
  private static func marks(of url: URL, on infinitive: String) -> Set<ConjugationCell> {
    let hidden = Current.settings.secondSingularBrowse.hiddenPersons
    if let cells = url.deeplinkCells {
      return Set(MatchedForm.shownCells(of: cells, hiding: hidden))
    }
    guard let match = url.deeplinkQueryValue(named: URL.matchQueryName) else {
      return []
    }
    return MatchedForm.marks(of: match, on: infinitive, hiding: hidden)
  }

  private func open(verb: String, source: AnalyticsSource, marks: Set<ConjugationCell> = []) {
    pendingSearch = nil
    selectedTab = .browseVerbs
    pendingVerb = VerbDestination(infinitive: verb, source: source, marks: marks)
  }
}

/// A request, from a link, a control, a quick action, or Command-F, that the verb list show its
/// search field.
struct SearchRequest: Equatable {
  /// Nil keeps what the field holds.
  let text: String?
  /// Where the search began, which `finishSearch` reports.
  let source: AnalyticsSource
}

/// A collection to open, from a `list` link or a row of the Models tab, with the surface that asked
/// for it, which `viewCollection` reports. A model's collection opens as the model's page.
struct CollectionRequest: Hashable {
  let collection: VerbCollection
  let source: AnalyticsSource
}
