//
//  QuizTab.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Combine
import SwiftUI

/// The Quiz tab: the hub (`QuizHubView`) while no quiz runs, the questions (`QuizView`) while one
/// does, and the results pushed when a round ends. It owns the stack, starts the quizzes that the
/// quiz links ask for (`QuizLinkAction`), and asks once about Game Center.
struct QuizTab: View {
  @State private var quiz: Quiz
  /// The date the hub's rows are drawn at, moved on when the day changes or the tab returns, so
  /// that a hub left open across midnight shows the new day's challenge and due items.
  @State private var hubDate = Date.now
  @State private var showingResults = false
  @State private var showingGameCenterPrompt = false
  /// The Game Center opt-in waits for the hub (`GameCenterPrompt.waitForHub`).
  @State private var isGameCenterPromptWaiting = false
  /// The challenge row's frame, which the popover of a taken challenge's share anchors to.
  @State private var challengeRowFrame = CGRect.zero
  /// What a challenge's link needs said before, or in place of, a challenge.
  @State private var challengeNote: ChallengeNote?
  /// Pages pushed over the hub, or over a held correction, which waits beneath them.
  @State private var navigationPath = NavigationPath()
  /// How long a new quiz's field waits for the keyboard: after the results pop, long enough for
  /// the pop to end.
  @State private var firstFocusDelay: Duration?
  @Environment(\.scenePhase) private var scenePhase
  @Environment(AppRouter.self) private var router

  init(quiz: Quiz = Current.quiz) {
    _quiz = State(initialValue: quiz)
  }

  var body: some View {
    NavigationStack(path: $navigationPath) {
      Group {
        if quiz.quizState == .inProgress {
          QuizView(quiz: quiz, navigationPath: $navigationPath, firstFocusDelay: firstFocusDelay, onFinish: finish)
        } else {
          QuizHubView(
            quiz: quiz,
            date: hubDate,
            navigationPath: $navigationPath,
            isCovered: isHubCovered,
            challengeRowFrame: $challengeRowFrame,
            start: { startQuiz(scope: $0) }
          )
          .onAppear { hubDate = .now }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.customBackground.ignoresSafeArea())
      .navigationTitle(L.Quiz.localizedTitle)
      // Inline while a quiz runs: a large title would cost the answer field 54 points of height
      // above the keyboard, and a session's name would not fit it at large text sizes.
      .navigationBarTitleDisplayMode(quiz.quizState == .inProgress ? .inline : .automatic)
      .navigationDestination(isPresented: $showingResults) {
        ResultsView(quiz: quiz, onTenMore: continueSession, onAnotherRound: anotherRound)
      }
      .navigationDestination(for: QuizCorrectionModel.self) { destination in
        ModelView(model: destination.model, source: .quizCorrection)
      }
      .navigationDestination(for: ModelPracticeDestination.self) { _ in
        ModelPracticeListView()
      }
      .navigationDestination(for: MasteryDestination.self) { _ in
        MasteryView()
      }
      .navigationDestination(for: CustomQuizDestination.self) { destination in
        switch destination {
        case .editor:
          CustomQuizEditor()
        case .models:
          CustomQuizModelList()
        }
      }
      .verbPageDestinations()
      .onAppear {
        Current.analytics.signal(name: .viewQuizView)
        maybePromptGameCenter()
        // Name the Form finds a prompt's verbs in the map, and a challenge's link carries the
        // content version, which draws a challenge at every level. Each takes a moment.
        Task.detached(priority: .utility) {
          _ = ConjugationMap.bundled
          _ = DailyChallenge.contentVersion
        }
      }
      .onChange(of: router.pendingQuizStart, initial: true) { _, linkSource in
        guard let linkSource else { return }
        router.pendingQuizStart = nil
        handleQuizLink(.start(source: linkSource))
      }
      // A tapped reminder's daily session.
      .onChange(of: router.pendingDailySession, initial: true) { _, linkSource in
        guard let linkSource else { return }
        router.pendingDailySession = nil
        handleQuizLink(.daily(source: linkSource))
      }
      // A shared link's or the quiz widget's challenge.
      .onChange(of: router.pendingChallenge, initial: true) { _, request in
        guard let request else { return }
        router.pendingChallenge = nil
        let key = request.key(now: .now, level: Current.settings.quizLevel, region: Current.settings.region)
        handleQuizLink(.challenge(key, source: request.source, isFromAnotherVersion: request.isFromAnotherVersion()))
      }
      .alert(L.DailyChallenge.title, isPresented: isShowingChallengeNote, presenting: challengeNote) { note in
        switch note {
        case .anotherVersion(let scope, let popsResults):
          Button(L.DailyChallenge.takeIt) {
            start(scope, popsResults: popsResults)
          }
          Button(L.DailyChallenge.notNow, role: .cancel) {}
        case .notYet:
          Button(L.Quiz.done, role: .cancel) {}
        case .taken(let result):
          Button(L.DailyChallenge.share) {
            result.share(anchorRect: challengeRowFrame)
          }
          Button(L.Quiz.done, role: .cancel) {}
        }
      } message: { note in
        Text(note.message)
      }
      .onChange(of: isHubCovered) { _, isCovered in
        guard !isCovered, isGameCenterPromptWaiting else { return }
        isGameCenterPromptWaiting = false
        maybePromptGameCenter()
      }
      .alert(L.Quiz.gameCenter, isPresented: $showingGameCenterPrompt) {
        Button(L.Quiz.no, role: .destructive) {
          Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: true)
          Current.settings.userRejectedGameCenter = true
        }
        Button(L.Quiz.yes) { authenticateGameCenter() }
      } message: {
        Text(L.Quiz.gameCenterMessage)
      }
    }
    // A correction's links, and the links on the pages they open, push onto this stack.
    .pushesVerbPages(onto: $navigationPath)
    .environment(\.isBeneathQuiz, quiz.quizState == .inProgress)
    // A Speed Round's minute ends the round, whatever the learner is typing. Here rather than on
    // the questions, which leave the screen as the quiz finishes.
    .onChange(of: quiz.isSpeedRoundTimeUp) { _, isTimeUp in
      guard isTimeUp, quiz.quizState == .finished else {
        return
      }
      finish()
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        hubDate = .now
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
      hubDate = .now
    }
  }

  /// Returns false, starting nothing, when the scope has nothing to ask.
  @discardableResult
  private func startQuiz(scope: QuizScope, firstFocusDelay: Duration? = nil) -> Bool {
    guard QuizRun.start(quiz, scope: scope) else {
      return false
    }
    self.firstFocusDelay = firstFocusDelay
    navigationPath = NavigationPath()
    return true
  }

  private func finish() {
    QuizRun.finish(quiz)
    showingResults = true
  }

  /// Ten More, from the results: the session's next round, typed into at once.
  private func continueSession() {
    guard quiz.continueSession() else {
      return
    }
    firstFocusDelay = AnswerFocus.popDelay
    showingResults = false
  }

  /// Another Round, from a Speed Round's results, a fresh minute, or Another Session, from a daily
  /// session's while a repair waits for its second.
  private func anotherRound() {
    guard let scope = quiz.scope.anotherRound else {
      return
    }
    startFromResults(scope: scope)
  }

  /// A new session from the results, typed into at once.
  private func startFromResults(scope: QuizScope) {
    showingResults = false
    startQuiz(scope: scope, firstFocusDelay: AnswerFocus.popDelay)
  }

  private func start(_ scope: QuizScope, popsResults: Bool) {
    if popsResults {
      startFromResults(scope: scope)
    } else {
      startQuiz(scope: scope)
    }
  }

  /// A quiz link's request, as `QuizLinkAction` decides it.
  private func handleQuizLink(_ request: QuizLinkAction.Request) {
    var isChallengeTaken = false
    if case .challenge(let key, _, _) = request {
      isChallengeTaken = Current.practice.challengeResult(for: key) != nil
    }
    let action = QuizLinkAction.action(
      for: request,
      isQuizInProgress: quiz.quizState == .inProgress,
      isShowingResults: showingResults,
      isChallengeTaken: isChallengeTaken
    )
    switch action {
    case .returnToQuiz:
      break
    case .showChallengeResult(let key):
      showingResults = false
      navigationPath = NavigationPath()
      challengeNote = Current.practice.challengeResult(for: key).map(ChallengeNote.taken)
    case .challengeNotYet(let key):
      challengeNote = .notYet(key)
    case .start(let scope, let popsResults, let notesAnotherVersion):
      if notesAnotherVersion {
        challengeNote = .anotherVersion(scope, popsResults: popsResults)
      } else {
        start(scope, popsResults: popsResults)
      }
    }
  }

  private var isShowingChallengeNote: Binding<Bool> {
    Binding {
      challengeNote != nil
    } set: { isShown in
      if !isShown {
        challengeNote = nil
      }
    }
  }

  /// Whether something other than the hub is on the tab, or a link is about to start a quiz:
  /// either order of `onAppear` and a link's `onChange` then finds the hub covered.
  private var isHubCovered: Bool {
    quiz.quizState == .inProgress || showingResults || challengeNote != nil
      || router.pendingQuizStart != nil || router.pendingDailySession != nil || router.pendingChallenge != nil
  }

  private func maybePromptGameCenter() {
    switch GameCenterPrompt.decision(
      isAuthenticated: Current.gameCenter.isAuthenticated,
      userRejected: Current.settings.userRejectedGameCenter,
      didShowDialog: Current.settings.didShowGameCenterDialog,
      isHubCovered: isHubCovered
    ) {
    case .doNothing:
      break
    case .waitForHub:
      isGameCenterPromptWaiting = true
    case .showDialog:
      Current.settings.didShowGameCenterDialog = true
      showingGameCenterPrompt = true
    case .authenticate:
      authenticateGameCenter()
    }
  }

  private func authenticateGameCenter() {
    // Fire-and-forget: GameKit's authenticateHandler presents its own login sheet
    // against the live window and publishes `isAuthenticated` when it settles.
    Current.gameCenter.authenticate()
  }
}

/// What the Quiz tab says about a challenge's link: that it came from another version, before the
/// challenge starts; that its day has not begun here; or that it was taken, with its result.
private enum ChallengeNote {
  case anotherVersion(QuizScope, popsResults: Bool)
  case notYet(DailyChallenge.Key)
  case taken(DailyChallengeResult)

  var message: String {
    switch self {
    case .anotherVersion:
      return L.DailyChallenge.anotherVersion
    case .notYet(let key):
      return L.DailyChallenge.notYet(date: key.longDate())
    case .taken(let result):
      return L.DailyChallenge.taken(date: result.key.longDate(), level: result.key.level.localizedName, result: result.pointsLine)
    }
  }
}
