//
//  QuizView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import TipKit

struct QuizView: View {
  /// Nil for the Quiz tab. A scope makes this Test Me's sheet (`QuizSheet`), which starts that
  /// quiz as it appears, shows the results in place, and closes when the learner is done.
  private let sheetScope: QuizScope?
  @State private var quiz: Quiz
  /// What the tab's picker offers. The choice is not stored, so the tab opens on All Verbs.
  @State private var tabScope = TabQuizScope.allVerbs
  @State private var answer = ""
  @State private var answerSelection: TextSelection?
  /// A Name the Form question's chosen tense and person, cleared for each question.
  @State private var recognitionTense: DisplayTense?
  @State private var recognitionPerson: DisplayPersonNumber?
  /// The haptic for the last answer: a light tap for a slip, which waits for one more attempt.
  @State private var lastFeedback: SensoryFeedback?
  /// Whether the check for the last answer, which was right, shows under the next question.
  @State private var showsRightAnswer = false
  @State private var answerToken = 0
  @State private var showingResults = false
  @State private var showingGameCenterPrompt = false
  /// The Game Center opt-in waits for the hub (`GameCenterPrompt.waitForHub`).
  @State private var isGameCenterPromptWaiting = false
  /// Whether the hub is on screen, uncovered by a pushed page or another tab. A popover tip
  /// attached to a view that outlives the screen would float over whatever replaced it, pointing
  /// at nothing, when its rule is met there, as `ChangeLevelTip`'s is at a round's results.
  @State private var isHubOnScreen = false
  private let changeLevelTip = ChangeLevelTip()
  @State private var isShowingQRCode = false
  /// The Share menu's frame in window coordinates, which an iPad's share popover anchors to.
  @State private var shareButtonFrame = CGRect.zero
  /// The challenge row's frame, which the popover of a taken challenge's share anchors to.
  @State private var challengeRowFrame = CGRect.zero
  /// What a challenge's link needs said before, or in place of, a challenge.
  @State private var challengeNote: ChallengeNote?
  @FocusState private var fieldFocused: Bool
  /// The top of the letter keys over the keyboard, and the bottom of the in-progress scroll view,
  /// in global coordinates. See `letterKeysPadding`.
  @State private var letterKeysTop = CGFloat.infinity
  @State private var scrollViewBottom: CGFloat = 0
  /// Between the keyboard's did-show and will-hide, when the letter keys sit over it. Before that,
  /// the keyboard toolbar lays them out at the top of the screen, which no padding should follow.
  @State private var isKeyboardShown = false
  /// Whether the sheet's quiz found nothing to ask, which the sheet then says.
  @State private var sheetHasNothingToAsk = false
  @AccessibilityFocusState private var correctionHasAccessibilityFocus: Bool
  @AccessibilityFocusState private var choiceReasonHasAccessibilityFocus: Bool
  /// Pages opened from a held correction, pushed over the quiz, which waits beneath them.
  @State private var navigationPath = NavigationPath()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.horizontalSizeClass) private var sizeClass
  @Environment(\.dismiss) private var dismiss
  @Environment(AppRouter.self) private var router

  init(quiz: Quiz = Current.quiz, sheetScope: QuizScope? = nil) {
    _quiz = State(initialValue: quiz)
    self.sheetScope = sheetScope
  }

  var body: some View {
    NavigationStack(path: $navigationPath) {
      Group {
        switch quiz.quizState {
        case .notStarted, .finished, .quit:
          if sheetScope == nil {
            startScreen
          } else if quiz.quizState == .finished {
            ResultsView(quiz: quiz, onTenMore: continueSession, onAnotherRound: anotherRound)
          } else if sheetHasNothingToAsk {
            ContentUnavailableView(L.CustomQuiz.nothingToAsk, systemImage: "questionmark.square.dashed")
              .accessibilityIdentifier("quiz_sheet_nothing_to_ask")
          } else {
            // Something must be on screen for `onAppear` to start the sheet's quiz.
            Color.clear
          }
        case .inProgress:
          inProgress
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.customBackground.ignoresSafeArea())
      .navigationTitle(sheetTitle ?? L.Quiz.localizedTitle)
      // Inline while a quiz runs: a large title would cost the answer field 54 points of height
      // above the keyboard, and a session's name would not fit it at large text sizes.
      .navigationBarTitleDisplayMode(sheetScope == nil && quiz.quizState != .inProgress ? .automatic : .inline)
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
      .toolbar {
        if quiz.quizState == .inProgress {
          ToolbarItem(placement: .cancellationAction) {
            Button(L.Quiz.quit, role: .destructive) { quit() }
              .tint(.customRed)
          }
          if Self.letterKeysPlacement == .keyboardToolbar {
            ToolbarItem(placement: .keyboard) {
              letterKeys
            }
          }
        } else if sheetScope != nil {
          ToolbarItem(placement: .confirmationAction) {
            Button(L.Quiz.done) { dismiss() }
          }
        }
      }
      .onAppear {
        if let sheetScope {
          if quiz.quizState == .notStarted {
            sheetHasNothingToAsk = !startQuiz(scope: sheetScope)
          }
          return
        }
        Current.analytics.signal(name: .viewQuizView)
        maybePromptGameCenter()
        // Name the Form finds a prompt's verbs in the map, and a challenge's link carries the
        // content version, which draws a challenge at every level. Each takes a moment.
        Task.detached(priority: .utility) {
          _ = ConjugationMap.bundled
          _ = DailyChallenge.contentVersion
        }
      }
      // The tab's view handles the quiz links, never a sheet's. See `QuizLinkAction`.
      .onChange(of: router.pendingQuizStart, initial: true) { _, linkSource in
        guard let linkSource, sheetScope == nil else { return }
        router.pendingQuizStart = nil
        handleQuizLink(.start(source: linkSource))
      }
      // A tapped reminder's daily session.
      .onChange(of: router.pendingDailySession, initial: true) { _, linkSource in
        guard let linkSource, sheetScope == nil else { return }
        router.pendingDailySession = nil
        handleQuizLink(.daily(source: linkSource))
      }
      // A shared link's or the quiz widget's challenge.
      .onChange(of: router.pendingChallenge, initial: true) { _, request in
        guard let request, sheetScope == nil else { return }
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
        guard !isCovered, isGameCenterPromptWaiting, sheetScope == nil else { return }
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
    // Only on the quiz itself: on a page pushed from a held correction, a Magic Tap would
    // continue the quiz beneath it, restart its clock, and focus a field off screen.
    .accessibilityAction(.magicTap) {
      if Self.magicTapContinues(isHeld: quiz.isHeld, isOnQuiz: navigationPath.isEmpty) {
        continueAfterCorrection()
      }
    }
    // A Speed Round's minute ends the round, whatever the learner is typing.
    .onChange(of: quiz.isSpeedRoundTimeUp) { _, isTimeUp in
      guard isTimeUp, quiz.quizState == .finished else {
        return
      }
      answer = ""
      answerSelection = nil
      finish()
    }
    // The clock is read from the time, not counted by a timer that a suspended app never fires,
    // so a Speed Round whose minute ran out while the app was away ends as it returns.
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        quiz.refreshClock()
      }
    }
    // Back from a page opened from the correction, the keyboard returns, so Return continues.
    .onChange(of: navigationPath.isEmpty) { _, isEmpty in
      if isEmpty, quiz.isHeld {
        refocusAnswer(after: .milliseconds(450))
      }
    }
  }

  /// The sheet's title: a collection's name, or the verb Test Me asks about. Nil on the tab.
  private var sheetTitle: String? {
    sheetScope?.title ?? sheetScope?.verbs?.first.map { ReflexivePronoun.citationForm(of: $0) }
  }

  /// A Review's, My Mistakes', or Verb Essentials' name while it runs on the tab, since its
  /// questions look like any quiz's. It heads the content rather than the bar, whose inline title
  /// beside Quit has no room for "Complete the Sentence" at large text sizes, and in Spanish, beside
  /// "Abandonar", little room for anything.
  private var sessionTitle: String? {
    guard sheetScope == nil, quiz.quizState == .inProgress else {
      return nil
    }
    if quiz.scope.isVerbEssentials {
      return L.VerbEssentials.title
    }
    if quiz.scope.isRecognition {
      return L.Recognition.title
    }
    if quiz.scope.isSentences {
      return L.Sentences.title
    }
    if quiz.scope.isSpeedRound {
      return L.SpeedRound.title
    }
    if quiz.scope.isDaily {
      return L.DailySession.title
    }
    if quiz.scope.isChallenge {
      return L.DailyChallenge.title
    }
    return quiz.scope.recordSession?.title
  }

  private var myVerbs: [VerbMapEntry] {
    Current.learnerVerbs.myVerbs
  }

  /// The scope the picker's choice starts.
  private var chosenScope: QuizScope {
    switch tabScope {
    case .allVerbs:
      return .allVerbs
    case .myVerbs:
      return .myVerbs(myVerbs.map(\.infinitive))
    case .custom:
      return .custom(customQuiz, myVerbs: myVerbs.map(\.infinitive))
    }
  }

  private var customQuiz: CustomQuiz {
    Current.settings.customQuiz
  }

  /// A custom quiz kept from an earlier launch may name My Verbs after they have been cleared.
  private var customQuizLacksMyVerbs: Bool {
    customQuiz.verbSet == .myVerbs && myVerbs.isEmpty
  }

  private var canStart: Bool {
    switch tabScope {
    case .allVerbs:
      return true
    case .myVerbs:
      return !myVerbs.isEmpty
    case .custom:
      return !customQuiz.isEmpty && !customQuizLacksMyVerbs && quiz.hasQuestion(in: chosenScope)
    }
  }

  /// An iPad's start screen has room for a bigger composition.
  private var isLarge: Bool {
    sizeClass == .regular
  }

  private static let letterKeysPlacement = LetterKeysPlacement(idiom: UIDevice.current.userInterfaceIdiom)

  /// The practice hub: what a session is and how long it takes, the level, Start, what the record
  /// has due or missed, the last result, the exercises beside the quiz, and the leaderboard last. For Custom, what the quiz asks
  /// and the way to change it take the facts' place; for My Verbs, its verbs follow them.
  private var startScreen: some View {
    GeometryReader { geometry in
      ScrollView {
        VStack(spacing: isLarge ? Layout.tripleDefaultSpacing * 2 : Layout.doubleDefaultSpacing) {
          scopeHero

          VStack(spacing: Layout.doubleDefaultSpacing) {
            Picker(L.Quiz.scope, selection: $tabScope.animation(.snappy)) {
              ForEach(TabQuizScope.allCases, id: \.self) { scope in
                Text(scope.displayName)
                  .tag(scope)
              }
            }
            .pickerStyle(.segmented)
            .controlSize(isLarge ? .large : .regular)
            .accessibilityIdentifier("quiz_scope_picker")

            if tabScope == .custom {
              customQuizSummary
            } else {
              factTiles
            }

            if tabScope == .myVerbs, !myVerbs.isEmpty {
              myVerbChips
            }

            startButton
              // `PrimaryButtonStyle` fixes its own font, so a scale is the way to enlarge it.
              .scaleEffect(isLarge ? 1.4 : 1)
              .padding(.vertical, isLarge ? Layout.defaultSpacing : 0)
              .disabled(!canStart)
              .opacity(canStart ? 1 : 0.4)

            if tabScope == .allVerbs, let best = Current.practice.levelBest(at: Current.settings.quizLevel) {
              Label(L.PersonalBest.hubLine(best), systemImage: "star.fill")
                .font(isLarge ? .body : .subheadline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("quiz_level_best")
            }
          }

          practiceSection

          exercisesSection

          if Current.gameCenter.isAuthenticated {
            // A flow, since the two labels need more than an iPhone's line at large sizes.
            FlowLayout(spacing: Layout.defaultSpacing, centersRows: true) {
              leaderboardButton
              achievementsButton
            }
          }
        }
        .padding(.horizontal, Layout.doubleDefaultSpacing)
        .padding(.vertical, Layout.doubleDefaultSpacing)
        .frame(maxWidth: isLarge ? Layout.readingWidth : 560)
        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .onAppear { isHubOnScreen = true }
    .onDisappear { isHubOnScreen = false }
  }

  /// How many questions, how long they take, and the level, which a tap changes here rather than
  /// in Settings. The minutes are a fixed estimate, since showing the learner's own times would
  /// undo the hidden clock.
  ///
  /// A level's name is one word and cannot wrap, so when it would not fit a third of the row, the
  /// level takes a row of its own under the other two, and at the largest sizes each tile does.
  /// `EqualWidthRow` makes that measurement honest.
  private var factTiles: some View {
    let settings = Current.settings
    return ViewThatFits(in: .horizontal) {
      EqualWidthRow(spacing: Layout.defaultSpacing) {
        questionsTile
        minutesTile
        levelMenu
      }
      VStack(spacing: Layout.defaultSpacing) {
        EqualWidthRow(spacing: Layout.defaultSpacing) {
          questionsTile
          minutesTile
        }
        levelMenu
      }
      VStack(spacing: Layout.defaultSpacing) {
        questionsTile
        minutesTile
        levelMenu
      }
    }
    // The tiles' natural heights, which `EqualWidthRow` evens out within a row.
    .fixedSize(horizontal: false, vertical: true)
    .sensoryFeedback(.selection, trigger: settings.quizLevel)
    .onChange(of: settings.quizLevel) {
      ChangeLevelTip().invalidate(reason: .actionPerformed)
    }
    .transition(.opacity)
  }

  private var questionsTile: some View {
    QuizFactTile(systemImage: "list.number", value: "\(QuizScope.roundLength)", label: L.Quiz.questionsLabel, isLarge: isLarge)
  }

  private var minutesTile: some View {
    QuizFactTile(
      systemImage: "timer",
      value: L.Quiz.sessionMinutes,
      label: L.Quiz.minutesLabel,
      accessibilityLabel: L.Quiz.sessionLength,
      isLarge: isLarge
    )
  }

  private var levelMenu: some View {
    let settings = Current.settings
    return Menu {
      Picker(L.Settings.level, selection: Binding(get: { settings.quizLevel }, set: { settings.quizLevel = $0 })) {
        ForEach(QuizLevel.allCases, id: \.self) { level in
          Label(level.localizedName, systemImage: level.systemImage)
            .tag(level)
        }
      }
    } label: {
      QuizFactTile(
        systemImage: settings.quizLevel.systemImage,
        value: settings.quizLevel.localizedName,
        label: L.Settings.level,
        showsMenuIndicator: true,
        isLarge: isLarge
      )
    }
    .buttonStyle(.plain)
    .accessibilityHint(L.Quiz.levelMenuHint)
    .accessibilityIdentifier("quiz_level_menu")
    .popoverTip(isHubOnScreen && !isHubCovered ? changeLevelTip : nil)
  }

  /// A modest control below everything else, since the leaderboard is beside the point of
  /// practice, though one tap away.
  private var leaderboardButton: some View {
    Button {
      let level = Current.settings.quizLevel
      Current.gameCenter.showLeaderboard(level: level)
      Current.analytics.signal(name: .tapViewLeaderboard, parameters: [
        ParameterKey.level.rawValue: level.rawValue,
        ParameterKey.source.rawValue: AnalyticsSource.tab.rawValue
      ])
    } label: {
      Label(L.GameCenter.viewLeaderboard, systemImage: "trophy")
        .font(isLarge ? .body : .subheadline)
        // A regular bezel is 33 points tall, so the label's padding makes the 44-point target.
        .padding(.vertical, 6)
    }
    .buttonStyle(.bordered)
    .tint(.customYellow)
    .controlSize(.regular)
    .accessibilityHint(L.GameCenter.viewLeaderboardHint)
    .accessibilityIdentifier("quiz_leaderboard_button")
  }

  private var achievementsButton: some View {
    Button {
      Current.gameCenter.showAchievements()
      Current.analytics.signal(name: .tapViewAchievements, parameters: [ParameterKey.source.rawValue: AnalyticsSource.tab.rawValue])
    } label: {
      Label(L.GameCenter.viewAchievements, systemImage: "rosette")
        .font(isLarge ? .body : .subheadline)
        // A regular bezel is 33 points tall, so the label's padding makes the 44-point target.
        .padding(.vertical, 6)
    }
    .buttonStyle(.bordered)
    .tint(.customYellow)
    .controlSize(.regular)
    .accessibilityHint(L.GameCenter.viewAchievementsHint)
    .accessibilityIdentifier("quiz_achievements_button")
  }

  /// What a custom quiz will ask, and the way to change it, one tap from Start.
  private var customQuizSummary: some View {
    VStack(spacing: Layout.doubleDefaultSpacing) {
      if !customQuiz.isEmpty {
        CustomQuizSummaryCard(custom: customQuiz, level: Current.settings.quizLevel, isLarge: isLarge)
          .accessibilityIdentifier("custom_quiz_summary")
      }

      HStack(spacing: Layout.defaultSpacing) {
        NavigationLink(value: CustomQuizDestination.editor) {
          Label(customQuiz.isEmpty ? L.CustomQuiz.choose : L.CustomQuiz.change, systemImage: "slider.horizontal.3")
            .font(isLarge ? .title3.bold() : .headline)
            .padding(.horizontal, Layout.defaultSpacing)
            .padding(.vertical, 4)
            .frame(maxHeight: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(.customYellow)
        .accessibilityHint(L.CustomQuiz.chooseHint)
        .accessibilityIdentifier("custom_quiz_choose_button")

        if canStart {
          practiceSetShareMenu
        }
      }
      // Equal heights, since a Menu's bordered label sits a little taller than a NavigationLink's.
      .fixedSize(horizontal: false, vertical: true)
    }
    .transition(.opacity)
    .fullScreenCover(isPresented: $isShowingQRCode) {
      PracticeSetQRView(practiceSet: sharedPracticeSet)
    }
  }

  /// The custom quiz as a practice set, for a teacher to hand a class.
  private var sharedPracticeSet: PracticeSet {
    PracticeSet(sharing: customQuiz, level: Current.settings.quizLevel, learnerVerbs: Current.learnerVerbs)
  }

  /// A shared My Verbs carries the starred verbs alone, which the menu's header says.
  private var practiceSetShareMenu: some View {
    Menu {
      Section {
        Button {
          sharedPracticeSet.signalShare(method: PracticeSet.linkMethod)
          ShareSheet.present(
            text: sharedPracticeSet.shareText(levelFallback: Current.settings.quizLevel),
            title: L.PracticeSet.title,
            icon: UIImage(named: Current.settings.appIcon.previewAssetName),
            anchorLabel: L.Verb.share,
            anchorRect: shareButtonFrame == .zero ? nil : shareButtonFrame
          )
        } label: {
          Label(L.PracticeSet.shareLink, systemImage: "link")
        }
        .accessibilityIdentifier("practice_set_share_link")

        Button {
          sharedPracticeSet.signalShare(method: PracticeSet.qrCodeMethod)
          isShowingQRCode = true
        } label: {
          Label(L.PracticeSet.showQRCode, systemImage: "qrcode")
        }
        .accessibilityIdentifier("practice_set_show_qr_code")
      } header: {
        if let note = PracticeSet.starredVerbsNote(for: customQuiz, starredCount: Current.learnerVerbs.starredVerbs.count) {
          Text(note)
        }
      }
    } label: {
      Label(L.Verb.share, systemImage: "square.and.arrow.up")
        .font(isLarge ? .title3.bold() : .headline)
        .padding(.horizontal, Layout.defaultSpacing)
        .padding(.vertical, 4)
        .frame(maxHeight: .infinity)
    }
    .buttonStyle(.bordered)
    .tint(.customYellow)
    .onGeometryChange(for: CGRect.self) { proxy in
      proxy.frame(in: .global)
    } action: { frame in
      shareButtonFrame = frame
    }
    .accessibilityHint(L.PracticeSet.shareHint)
    .accessibilityIdentifier("custom_quiz_share_button")
  }

  /// The scope's symbol, its name, and a line saying what the quiz will ask about.
  private var scopeHero: some View {
    VStack(spacing: Layout.defaultSpacing) {
      Image(systemName: heroSymbol)
        .font(.system(size: isLarge ? 180 : 64, weight: .semibold))
        .foregroundStyle(
          LinearGradient(colors: [.customYellow, .customYellow.opacity(0.6)], startPoint: .top, endPoint: .bottom)
        )
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.bounce, value: reduceMotion ? TabQuizScope.allVerbs : tabScope)
        .frame(height: isLarge ? 220 : 76)
        .accessibilityHidden(true)

      Text(heroTitle)
        .font(isLarge ? .largeTitle.bold() : .title.bold())
        .fontDesign(.serif)
        .foregroundStyle(Color.customForeground)
        .contentTransition(.opacity)

      Text(heroDescription)
        .font(isLarge ? .title3 : .subheadline)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("quiz_scope_note")
    }
    .accessibilityElement(children: .combine)
  }

  private var heroSymbol: String {
    switch tabScope {
    case .allVerbs:
      return "books.vertical.fill"
    case .myVerbs:
      return myVerbs.isEmpty ? "star" : "star.fill"
    case .custom:
      return "slider.horizontal.3"
    }
  }

  private var heroTitle: String {
    switch tabScope {
    case .allVerbs:
      return L.BrowseVerbs.verbCount(count: VerbMap.shared.entries.count)
    case .myVerbs:
      return L.MyVerbs.title
    case .custom:
      return L.CustomQuiz.title
    }
  }

  private var heroDescription: String {
    switch tabScope {
    case .allVerbs:
      return L.Quiz.briefing
    case .myVerbs:
      return myVerbs.isEmpty ? L.Quiz.myVerbsEmpty : L.Quiz.myVerbsCount(count: myVerbs.count)
    case .custom:
      if customQuiz.isEmpty {
        return L.CustomQuiz.emptyDescription
      }
      if customQuizLacksMyVerbs {
        return L.Quiz.myVerbsEmpty
      }
      return quiz.hasQuestion(in: chosenScope) ? L.CustomQuiz.description : L.CustomQuiz.nothingToAsk
    }
  }

  /// The daily session with its streak, Review and Practice My Mistakes, on every segment, each
  /// saying why it is empty when it is, the Mastery page, and the last round's results once a quiz
  /// has finished.
  private var practiceSection: some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      Text(L.PracticeSession.heading)
        .font(isLarge ? .title3.bold() : .headline)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)

      let streak = Current.practice.streakStatus()
      QuizPracticeRow(
        title: L.DailySession.title,
        detail: streak.hubDetail,
        systemImage: streak.length > 0 ? "flame.fill" : "calendar",
        hint: L.DailySession.startHint,
        identifier: "quiz_daily",
        isLarge: isLarge,
        start: { startQuiz(scope: .daily()) }
      )

      challengeRow

      ForEach(QuizRecordSession.allCases, id: \.self) { session in
        let count = quiz.askableCount(for: session)
        QuizPracticeRow(
          title: session.title,
          detail: session.detail(count: count, daysUntilNextDue: quiz.daysUntilNextReview()),
          systemImage: session.systemImage,
          hint: session.hint,
          identifier: session.identifier,
          isLarge: isLarge,
          start: count > 0 ? { startQuiz(scope: .recordSession(session)) } : nil
        )
      }

      let mastery = Mastery.current()
      QuizPracticeRow(
        title: L.Mastery.title,
        detail: L.Mastery.hubSummary(
          masteredPatterns: mastery.masteredPatternCount,
          patterns: mastery.patternCount,
          masteredVerbs: mastery.masteredVerbCount,
          verbs: mastery.verbCount
        ),
        systemImage: "circle.grid.3x3.fill",
        hint: L.Mastery.hubHint,
        identifier: "quiz_mastery",
        isLarge: isLarge,
        opensList: true,
        start: { navigationPath.append(MasteryDestination()) }
      )

      if let lastResult = Current.practice.lastResult {
        LastQuizResultRow(result: lastResult, isLarge: isLarge)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  /// Today's challenge at the learner's level and region, which starts it, or, once it is taken,
  /// shows its result and shares it.
  private var challengeRow: some View {
    let key = todaysChallengeKey
    let result = Current.practice.challengeResult(for: key)
    return QuizPracticeRow(
      title: L.DailyChallenge.title,
      detail: result.map { L.DailyChallenge.doneToday($0.pointsLine) } ?? L.DailyChallenge.description,
      systemImage: result == nil ? "flag.2.crossed" : "flag.2.crossed.fill",
      hint: result == nil ? L.DailyChallenge.startHint : L.DailyChallenge.shareHint,
      identifier: result == nil ? "quiz_challenge" : "quiz_challenge_share",
      isLarge: isLarge,
      outcomes: result?.outcomes,
      accessibilityDetail: result.map { L.DailyChallenge.doneToday($0.spokenSummary) },
      trailingSystemImage: result == nil ? nil : "arrowshape.turn.up.right.circle.fill",
      start: {
        // The key of the tap, not of the render, so that a hub left open across midnight starts
        // today's challenge rather than yesterday's.
        let key = todaysChallengeKey
        if let result = Current.practice.challengeResult(for: key) {
          result.share(anchorRect: challengeRowFrame)
        } else {
          startQuiz(scope: .challenge(key))
        }
      }
    )
    .onGeometryChange(for: CGRect.self) { proxy in
      proxy.frame(in: .global)
    } action: { frame in
      challengeRowFrame = frame
    }
  }

  private var todaysChallengeKey: DailyChallenge.Key {
    DailyChallenge.Key(date: .now, level: Current.settings.quizLevel, region: Current.settings.region)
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

  private func start(_ scope: QuizScope, popsResults: Bool) {
    if popsResults {
      startFromResults(scope: scope)
    } else {
      startQuiz(scope: scope)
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

  /// Ways to practice beside the quiz, at the learner's level.
  private var exercisesSection: some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      Text(L.Quiz.exercises)
        .font(isLarge ? .title3.bold() : .headline)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)

      QuizPracticeRow(
        title: L.VerbEssentials.title,
        detail: L.VerbEssentials.description,
        systemImage: "square.stack.3d.up.fill",
        hint: L.VerbEssentials.startHint,
        identifier: "quiz_verb_essentials",
        isLarge: isLarge,
        start: { startQuiz(scope: .verbEssentials()) }
      )

      QuizPracticeRow(
        title: L.ModelPractice.title,
        detail: L.ModelPractice.hubDescription,
        systemImage: "square.grid.3x3.square",
        hint: L.ModelPractice.hubHint,
        identifier: "quiz_model_practice",
        isLarge: isLarge,
        opensList: true,
        start: { navigationPath.append(ModelPracticeDestination()) }
      )

      QuizPracticeRow(
        title: L.Recognition.title,
        detail: L.Recognition.description,
        systemImage: "text.magnifyingglass",
        hint: L.Recognition.startHint,
        identifier: "quiz_recognition",
        isLarge: isLarge,
        start: { startQuiz(scope: .recognition()) }
      )

      let hasSentences = !GapSentences.askable(at: Current.settings.quizLevel).isEmpty
      QuizPracticeRow(
        title: L.Sentences.title,
        detail: hasSentences ? L.Sentences.description : L.Sentences.noneAtLevel,
        systemImage: "character.cursor.ibeam",
        hint: L.Sentences.startHint,
        identifier: "quiz_sentences",
        isLarge: isLarge,
        start: hasSentences ? { startQuiz(scope: .sentences()) } : nil
      )

      let masteredCount = quiz.speedRoundItems().count
      let opensSpeedRound = masteredCount >= SpeedRound.minimumMasteredCount
      QuizPracticeRow(
        title: L.SpeedRound.title,
        detail: opensSpeedRound
          ? Current.practice.speedRoundBest.map { L.SpeedRound.descriptionWithBest($0) } ?? L.SpeedRound.description
          : L.SpeedRound.locked(needed: SpeedRound.minimumMasteredCount, mastered: masteredCount),
        systemImage: "bolt.fill",
        hint: L.SpeedRound.startHint,
        identifier: "quiz_speed_round",
        isLarge: isLarge,
        start: opensSpeedRound ? { startQuiz(scope: .speedRound()) } : nil
      )
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private static let chipLimit = 12

  /// The verbs a My Verbs quiz will ask about, so the learner sees the list before starting.
  private var myVerbChips: some View {
    let shown = myVerbs.prefix(Self.chipLimit)
    let hiddenCount = myVerbs.count - shown.count
    return FlowLayout(spacing: Layout.defaultSpacing, centersRows: true) {
      ForEach(Array(shown), id: \.infinitive) { entry in
        Text(spanish: entry.citationForm)
          .font(isLarge ? .title3 : .subheadline)
          .fontDesign(.serif)
          .foregroundStyle(Color.customYellow)
          .padding(.horizontal, 10)
          .padding(.vertical, 6)
          .background(Color.customYellow.opacity(0.08), in: Capsule())
      }
      if hiddenCount > 0 {
        Text(L.Quiz.moreVerbs(count: hiddenCount))
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .padding(.vertical, 6)
      }
    }
    .frame(maxWidth: .infinity)
    .transition(.opacity.combined(with: .move(edge: .bottom)))
    .accessibilityIdentifier("quiz_my_verbs_chips")
  }

  /// The primary Start CTA has a subtle "breathing" pulse: the button gently
  /// scales 1.0 ↔ 1.1 to draw the eye without jarring >1.5× jumps. Suppressed
  /// under Reduce Motion.
  @ViewBuilder
  private var startButton: some View {
    let base = Button(L.Quiz.start) { startQuiz(scope: chosenScope) }
      .buttonStyle(PrimaryButtonStyle())
      .accessibilityIdentifier("quiz_start_button")  // screenshot-driver anchor

    if reduceMotion {
      base
    } else {
      base.phaseAnimator([1.0, 1.1]) { content, scale in
        content.scaleEffect(scale)
      } animation: { _ in
        .easeInOut(duration: 0.9)
      }
    }
  }

  /// Scrolls rather than compresses: with the keyboard up at a large Dynamic Type size,
  /// a plain VStack squeezed the question card until the tense name truncated (e.g.
  /// "presente de ind…"), hiding exactly the words that distinguish subjuntivo 1 from 2.
  /// SwiftUI's own keyboard avoidance can leave the field half-covered at accessibility
  /// sizes, so the field is scrolled into view whenever the keyboard or question changes, and
  /// `letterKeysPadding` makes "into view" mean above the letter keys on an iPhone.
  private var inProgress: some View {
    ScrollViewReader { proxy in
      ScrollView {
        VStack(spacing: Layout.doubleDefaultSpacing) {
          if let sessionTitle {
            Text(sessionTitle)
              .font(.title2.bold())
              .foregroundStyle(Color.customForeground)
              .fixedSize(horizontal: false, vertical: true)
              .frame(maxWidth: .infinity, alignment: .leading)
              .accessibilityAddTraits(.isHeader)
              .accessibilityIdentifier("quiz_session_title")
          }

          if quiz.scope.isSpeedRound {
            // A Speed Round's questions are drawn as it goes, so its bar is the minute.
            ProgressView(value: Double(min(quiz.elapsedTime, SpeedRound.duration)), total: Double(SpeedRound.duration))
              .tint(isSpeedRoundWarning ? .customRed : .customYellow)
              .accessibilityHidden(true)
          } else {
            // Over the session so far, so that Ten More and a re-ask lengthen the bar's road.
            ProgressView(value: Double(quiz.currentQuestionIndex), total: Double(max(quiz.questions.count, 1)))
              .tint(.customYellow)
          }

          questionCard

          // A Verb Essentials verb shows its rows, with the answer field in the current one. The
          // rows before and after the field are separate children around it, so that the field
          // keeps its place in the hierarchy, and the keyboard its focus, as it moves down a row.
          let essentialsRows = quiz.essentialsRows
          let currentRowIndex = essentialsRows?.firstIndex { $0.content == .current }
          if let essentialsRows, let currentRowIndex, currentRowIndex > 0 {
            VStack(spacing: Layout.doubleDefaultSpacing) {
              ForEach(essentialsRows.prefix(currentRowIndex)) { row in
                VerbEssentialsRowView(row: row)
              }
            }
          }

          // The choices come before the field, so that they stay in sight above the keyboard and
          // Return can check the answer once the infinitive is typed.
          if let recognition = quiz.currentQuestion?.recognition {
            RecognitionChoicesView(
              recognition: recognition,
              tense: $recognitionTense,
              personNumber: $recognitionPerson,
              isLocked: quiz.isHeld
            )
          }

          answerSection(essentialsRows: essentialsRows, currentRowIndex: currentRowIndex)

          if quiz.isAwaitingSecondAttempt {
            secondAttemptLine
              .frame(minHeight: 44)
              .id(QuizView.secondAttemptLineID)
          } else if let question = quiz.currentQuestion, let correction = quiz.correction {
            QuizCorrectionView(
              question: question,
              correction: correction,
              showsVerbLink: quiz.scope.showsVerbLink,
              model: correctionModel(for: question),
              accessibilityIsFocused: $correctionHasAccessibilityFocus,
              onOpen: { navigationPath.append($0) },
              onContinue: continueAfterCorrection
            )
            .transition(.opacity)
          } else if let miss = quiz.speedRoundMiss {
            SpeedRoundMissLine(question: miss)
              .frame(minHeight: 44)
          } else if essentialsRows == nil, !quiz.isHeld {
            // A Verb Essentials row shows how its answer went, and a held choice its sentences.
            rightAnswerReveal
              .frame(minHeight: 44)
          }

          if let question = quiz.currentQuestion, question.recognition != nil, !quiz.isHeld {
            Button {
              submit()
            } label: {
              Label(L.Recognition.check, systemImage: "checkmark")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(recognitionAnswer(for: question) == nil)
            .opacity(recognitionAnswer(for: question) == nil ? 0.4 : 1)
            .accessibilityHint(L.Recognition.checkHint)
            .accessibilityIdentifier("recognition_check_button")
            .id(QuizView.checkButtonID)
          }

          if let essentialsRows, let currentRowIndex, currentRowIndex < essentialsRows.count - 1 {
            VStack(spacing: Layout.doubleDefaultSpacing) {
              ForEach(essentialsRows.dropFirst(currentRowIndex + 1)) { row in
                VerbEssentialsRowView(row: row)
              }
            }
          }

          statusStrip
        }
        .padding()
        .frame(maxWidth: Layout.readingWidth)
        .frame(maxWidth: .infinity)
      }
      .scrollDismissesKeyboard(.never)
      .scrollBounceBehavior(.basedOnSize)
      .safeAreaPadding(.bottom, letterKeysPadding)
      .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
        isKeyboardShown = true
        revealWhatComesNext(proxy)
      }
      .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
        isKeyboardShown = false
      }
      // The padding arrives as the keys settle over the keyboard, which can be after the keyboard
      // has shown, so the field is revealed again against it.
      .onChange(of: letterKeysPadding) { _, padding in
        if padding > 0 {
          revealWhatComesNext(proxy)
        }
      }
      .onChange(of: quiz.currentQuestionIndex) {
        recognitionTense = nil
        recognitionPerson = nil
        revealAnswerField(proxy)
        // A re-ask's later blanks in Verb Essentials are not announced again.
        if quiz.currentQuestion?.isReask == true, !quiz.isMidStep {
          AccessibilityNotification.Announcement(L.Quiz.askedAgain).post()
        }
      }
      // Name the Form's chips push its field low: a choice brings the field and Check back into
      // sight, as a second attempt's line does its line.
      .onChange(of: recognitionTense) {
        revealCheckButton(proxy)
      }
      // The field returns after a choice, and takes the keyboard once it is on screen.
      .onChange(of: quiz.currentQuestion?.choice != nil) { _, isChoice in
        guard !isChoice, quiz.quizState == .inProgress else {
          return
        }
        fieldFocused = false
        Task { @MainActor in
          try? await Task.sleep(for: .milliseconds(50))
          if quiz.quizState == .inProgress {
            fieldFocused = true
          }
        }
      }
      .onChange(of: recognitionPerson) {
        revealCheckButton(proxy)
      }
      .onChange(of: quiz.isAwaitingSecondAttempt) { _, isAwaiting in
        guard isAwaiting else {
          return
        }
        withAnimation(reduceMotion ? nil : .snappy) {
          proxy.scrollTo(QuizView.secondAttemptLineID, anchor: .bottom)
        }
      }
      .onChange(of: quiz.isHeld) { _, isHeld in
        guard isHeld else {
          return
        }
        if quiz.currentQuestion?.choice != nil {
          choiceReasonHasAccessibilityFocus = true
        } else {
          correctionHasAccessibilityFocus = true
          refocusAnswer(after: .milliseconds(50))
        }
        withAnimation(reduceMotion ? nil : .snappy) {
          proxy.scrollTo(QuizCorrectionView.continueButtonID, anchor: .bottom)
        }
      }
    }
    // Measured out here, around the scroll view, because the padding changes the scroll view's
    // own frame, and measuring that fed the padding back into itself.
    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { scrollViewBottom = $0 }
    // A link's quiz starts as the tab appears, before the field exists, so the field takes the
    // keyboard again once it is on screen, or the letter keys never join the keyboard.
    .onAppear {
      fieldFocused = false
      Task { @MainActor in
        fieldFocused = true
      }
    }
    .sensoryFeedback(trigger: answerToken) { _, _ in
      lastFeedback
    }
  }

  /// The answer field, with its labels and the letter keys under it on an iPad, or a choice's
  /// sentences in its place.
  @ViewBuilder
  private func answerSection(essentialsRows: [VerbEssentialsRow]?, currentRowIndex: Int?) -> some View {
    // A choice has no field, and so no keyboard, until its Continue.
    if let choice = quiz.currentQuestion?.choice {
      ChoiceQuestionView(
        choice: choice,
        chosenOption: quiz.chosenOption,
        reasonIsFocused: $choiceReasonHasAccessibilityFocus,
        onChoose: choose,
        onContinue: continueAfterCorrection
      )
    } else {
      VStack(alignment: .leading, spacing: 4) {
        if let essentialsRows, let currentRowIndex {
          VerbEssentialsRowLabel(tense: essentialsRows[currentRowIndex].cell.tense)
            .accessibilityHidden(true)
        }
        if quiz.currentQuestion?.recognition != nil {
          Text(L.Recognition.infinitiveHeading)
            .font(.subheadline.bold())
            .foregroundStyle(Color.customYellow)
            .accessibilityHidden(true)
        }
        answerField(spokenPrefix: currentRowIndex.flatMap { essentialsRows?[$0].cell.tense.displayName })
        if let sentence = quiz.currentQuestion?.sentence {
          Text(sentence.en)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("quiz_sentence_english")
        }
      }
      .id(QuizView.answerFieldID)

      if Self.letterKeysPlacement == .underField {
        letterKeys
      }
    }
  }

  private var questionCard: some View {
    VStack(spacing: Layout.defaultSpacing) {
      if quiz.currentQuestion?.isReask == true {
        Label(L.Quiz.askedAgain, systemImage: "arrow.counterclockwise")
          .labelStyle(.titleAndIcon)
          .metadataPill(tint: .customYellow)
          .accessibilityIdentifier("quiz_asked_again")
      }

      #if DEBUG
      if let sentence = quiz.currentQuestion?.sentence, !sentence.reviewed {
        Text(L.Sentences.draft)
          .metadataPill(tint: .customRed)
          .accessibilityIdentifier("quiz_sentence_draft")
      }
      #endif

      if let recognition = quiz.currentQuestion?.recognition {
        RecognitionPromptView(prompt: recognition.prompt, showsIrregularity: quiz.isHeld)
      } else {
        let gloss = VerbMap.shared.entry(for: quiz.verb)?.gloss ?? ""
        // The person asked is in the answer's frame, below, a Verb Essentials row names its own
        // tense, and a choice's sentences name theirs.
        let tenseName: String? = quiz.essentialsRows == nil && quiz.currentQuestion?.choice == nil
          ? (quiz.currentQuestion?.sentence == nil ? quiz.tense.displayName : quiz.tense.sentenceDisplayName)
          : nil
        VStack(spacing: Layout.defaultSpacing) {
          Text(ReflexivePronoun.citationForm(of: quiz.verb))
            .font(.largeTitle.bold())
            .fontDesign(.serif)
            .foregroundStyle(Color.customYellow)

          if !gloss.isEmpty {
            Text(gloss)
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }

          if let tenseName {
            Text(verbatim: tenseName)
              .font(.title3.weight(.semibold))
              .fontDesign(.serif)
              .foregroundStyle(Color.customForeground)
              .multilineTextAlignment(.center)
              .fixedSize(horizontal: false, vertical: true)
          }
        }
        // One element, the verb and the tense read in Spanish.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.spokenPrompt(citationForm: ReflexivePronoun.citationForm(of: quiz.verb), gloss: gloss, tenseName: tenseName)))
        .accessibilityIdentifier("quiz_prompt")
      }

      // An item true in one region only says which, since the answer is that region's usage.
      if let region = quiz.currentQuestion?.choice?.question.choiceRegion {
        Label(region == .spain ? L.Choice.inSpain : L.Choice.inLatinAmerica, systemImage: "globe")
          .labelStyle(.titleAndIcon)
          .metadataPill(tint: .customBlue)
          .accessibilityIdentifier("choice_region")
      }
    }
    .frame(maxWidth: .infinity)
    .card()
  }

  /// Whether a Magic Tap continues past a held correction: only while the quiz, not a page pushed
  /// over it, is on screen.
  static func magicTapContinues(isHeld: Bool, isOnQuiz: Bool) -> Bool {
    isHeld && isOnQuiz
  }

  /// "hablar, to speak, Presente de Indicativo", the verb and the tense in a Spanish voice and the
  /// gloss in the device's language.
  static func spokenPrompt(citationForm: String, gloss: String, tenseName: String?) -> AttributedString {
    var spoken = AttributedString(spanish: citationForm)
    if !gloss.isEmpty {
      spoken += AttributedString(", " + gloss)
    }
    if let tenseName {
      spoken += AttributedString(", ") + AttributedString(spanish: tenseName)
    }
    return spoken
  }

  private static let answerFieldID = "answerField"
  private static let secondAttemptLineID = "secondAttemptLine"
  private static let checkButtonID = "recognitionCheckButton"

  private func revealCheckButton(_ proxy: ScrollViewProxy) {
    guard recognitionTense != nil else {
      return
    }
    withAnimation(reduceMotion ? nil : .snappy) {
      proxy.scrollTo(QuizView.checkButtonID, anchor: .bottom)
    }
  }

  /// A nil anchor scrolls the minimum distance, so this is a no-op whenever the field is
  /// already fully visible (the usual case at default text sizes). "Visible" means above the
  /// letter keys, because `letterKeysPadding` extends the scroll view's safe area over them.
  private func revealAnswerField(_ proxy: ScrollViewProxy) {
    withAnimation(reduceMotion ? nil : .snappy) {
      proxy.scrollTo(QuizView.answerFieldID)
    }
  }

  /// What the keyboard's arrival should bring into sight: a held correction's Continue, a second
  /// attempt's line, or else the field. A held correction gives the field its focus back, which
  /// raises the keyboard again, and revealing the field then scrolled Continue back under the
  /// keyboard.
  private func revealWhatComesNext(_ proxy: ScrollViewProxy) {
    if quiz.isHeld, quiz.correction != nil, quiz.currentQuestion?.choice == nil {
      withAnimation(reduceMotion ? nil : .snappy) {
        proxy.scrollTo(QuizCorrectionView.continueButtonID, anchor: .bottom)
      }
    } else if quiz.isAwaitingSecondAttempt {
      withAnimation(reduceMotion ? nil : .snappy) {
        proxy.scrollTo(QuizView.secondAttemptLineID, anchor: .bottom)
      }
    } else {
      revealAnswerField(proxy)
    }
  }

  /// How far the letter keys reach into the scroll view's safe area, plus a gap, while they sit
  /// over an iPhone's keyboard. The safe area ends at the keyboard, but not at the top of iOS 26's
  /// floating keyboard toolbar: on a 375-point iPhone it ended 32 points into the keys, so every
  /// reveal (the field's, a second attempt's line, a correction's Continue) landed under them.
  /// Measured rather than a constant, since the overlap is the toolbar's business. Zero on an
  /// iPad, whose keys are in the content, and while the keyboard is down.
  private var letterKeysPadding: CGFloat {
    guard Self.letterKeysPlacement == .keyboardToolbar, isKeyboardShown else {
      return 0
    }
    let overlap = scrollViewBottom - letterKeysTop
    return overlap > 0 ? overlap + Layout.doubleDefaultSpacing : 0
  }

  private func answerField(spokenPrefix: String?) -> some View {
    AnswerFrameView(
      frame: quiz.currentQuestion?.frame ?? AnswerFrame(segments: [.blank]),
      text: $answer,
      selection: $answerSelection,
      isFocused: $fieldFocused,
      identifier: "input_quiz_conjugation",  // screenshot-driver anchor
      spokenPrefix: spokenPrefix,
      placeholder: quiz.currentQuestion?.recognition == nil ? nil : L.Recognition.infinitiveHeading,
      hint: quiz.currentQuestion?.recognition == nil ? nil : L.Recognition.fieldHint,
      onSubmit: {
        if quiz.isHeld {
          continueAfterCorrection()
        } else {
          submit()
        }
      }
    )
  }

  private var letterKeys: some View {
    SpanishLetterKeyRow { letter in
      insertLetter(letter)
    }
    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top in
      if Self.letterKeysPlacement == .keyboardToolbar {
        letterKeysTop = top
      }
    }
  }

  /// Replaces the field's selection, or inserts at its cursor, and leaves the cursor after the
  /// letter. With no selection known, the letter goes at the end.
  private func insertLetter(_ letter: String) {
    var text = answer
    guard
      case .selection(let range) = answerSelection?.indices,
      range.lowerBound >= text.startIndex,
      range.upperBound <= text.endIndex
    else {
      answer.append(letter)
      return
    }
    let offset = text.distance(from: text.startIndex, to: range.lowerBound) + letter.count
    text.replaceSubrange(range, with: letter)
    answer = text
    answerSelection = TextSelection(insertionPoint: text.index(text.startIndex, offsetBy: offset))
  }

  /// The check for a right answer, under the next question, with the current spelling of an
  /// answer typed in a retired one. A wrong answer holds its question instead.
  @ViewBuilder
  private var rightAnswerReveal: some View {
    if showsRightAnswer {
      HStack(alignment: .top, spacing: Layout.defaultSpacing) {
        Image(systemName: "checkmark.circle.fill")
          .foregroundStyle(Color.customGreen)
          .font(.title2)

        if let spelling = quiz.lastCurrentSpelling {
          // "Correct. Spelled: rio", the form read in Spanish.
          ConjugationText(form: spelling, regularColor: .secondary)
            .font(.callout)
            .accessibilityLabel(Text(L.Quiz.correctSpelled + " ") + Text(spanish: spelling.lowercased()))
            .accessibilityIdentifier("quiz_current_spelling")
        }
      }
      .transition(.opacity)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  /// "Almost! Try once more." under the field, or a diagnosis's line with "Try once more.", while
  /// the field keeps the first attempt for the learner to edit.
  private var secondAttemptLine: some View {
    Label(quiz.secondAttemptPrompt, systemImage: "hand.raised.fill")
      .font(.headline)
      .foregroundStyle(Color.customYellow)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .transition(.opacity.combined(with: .scale(scale: 0.9)))
      .accessibilityLabel(Text(quiz.spokenSecondAttemptPrompt))
      .accessibilityIdentifier("quiz_almost")
  }

  /// The verb's model for a correction's link, or nil in a quiz over that model's own verbs.
  private func correctionModel(for question: QuizQuestion) -> ModelInfo? {
    guard let model = ModelInfo.row(for: question.verb),
          VerbCollection.model(model.classNumber) != quiz.scope.collection else {
      return nil
    }
    return model
  }

  /// Gives the answer field the keyboard while the question waits, on a held correction so
  /// that Return continues, or after a slip so that the learner can edit it. Return resigns the
  /// field while the focus state can still read true. Back from a linked page gives the field its
  /// keyboard again without telling the focus state, which reads false, so setting it true then
  /// does nothing and the field's border stays unfocused. Either way, the state is cleared and
  /// set again once the field is back on screen.
  private func refocusAnswer(after delay: Duration) {
    fieldFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: delay)
      guard navigationPath.isEmpty, isWaitingOnQuestion else {
        return
      }
      fieldFocused = false
      try? await Task.sleep(for: .milliseconds(50))
      if navigationPath.isEmpty, isWaitingOnQuestion {
        fieldFocused = true
      }
    }
  }

  private var isWaitingOnQuestion: Bool {
    quiz.quizState == .inProgress && (quiz.isHeld || quiz.isAwaitingSecondAttempt)
  }

  @ViewBuilder
  private var statusStrip: some View {
    if quiz.scope.isSpeedRound {
      speedRoundStrip
    } else {
      scoreStrip
    }
  }

  private var isSpeedRoundWarning: Bool {
    quiz.speedRoundSecondsLeft <= SpeedRound.warningSecondsLeft
  }

  /// The right answers so far and the time left, which shows whatever the clock setting, since
  /// this is the one place the clock counts. The last seconds turn red.
  private var speedRoundStrip: some View {
    let timeLeft = Quiz.formatMinutesSeconds(quiz.speedRoundSecondsLeft)
    return HStack {
      Label {
        Text(verbatim: "\(quiz.correctCount)")
      } icon: {
        Image(systemName: "checkmark.circle.fill")
      }
      .foregroundStyle(Color.customGreen)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(L.SpeedRound.correctSoFar(quiz.correctCount))
      .accessibilityIdentifier("speed_round_correct")
      Spacer()
      Label(timeLeft, systemImage: "timer")
        .foregroundStyle(isSpeedRoundWarning ? Color.customRed : Color.customForeground)
        .contentTransition(.numericText(countsDown: true))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.SpeedRound.timeLeft(timeLeft))
        .accessibilityIdentifier("speed_round_time_left")
    }
    .font(.headline)
    .numeric()
    .labelStyle(.titleAndIcon)
    // Here rather than on the screen, so that only a Speed Round's view follows its seconds.
    .onChange(of: quiz.speedRoundSecondsLeft) { _, secondsLeft in
      if secondsLeft == SpeedRound.warningSecondsLeft, quiz.quizState == .inProgress {
        AccessibilityNotification.Announcement(L.SpeedRound.announceWarning).post()
      }
    }
  }

  /// The score and the clock, each read with its name, as the Speed Round's strip reads its own.
  private var scoreStrip: some View {
    HStack {
      Label {
        Text(verbatim: "\(quiz.score)")
      } icon: {
        Image(systemName: "star.fill")
      }
      .foregroundStyle(.secondary)
      .numeric()
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(L.Quiz.scoreSoFar(quiz.score))
      .accessibilityIdentifier("quiz_score")
      Spacer()
      if Current.settings.quizClock == .show {
        Label(quiz.elapsedTime.timeString, systemImage: "clock")
          .foregroundStyle(.secondary)
          .numeric()
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(L.Quiz.timeElapsed(quiz.elapsedTime.timeString))
          .accessibilityIdentifier("quiz_time_elapsed")
      }
    }
    .font(.footnote)
    .labelStyle(.titleAndIcon)
  }

  /// Returns false, starting nothing, when the scope has nothing to ask.
  @discardableResult
  private func startQuiz(scope: QuizScope) -> Bool {
    TryQuizTip().invalidate(reason: .actionPerformed)
    guard quiz.start(scope: scope) else {
      return false
    }
    Current.soundPlayer.play(.gun, shouldDebounce: false)
    answer = ""
    recognitionTense = nil
    recognitionPerson = nil
    lastFeedback = nil
    showsRightAnswer = false
    navigationPath = NavigationPath()
    fieldFocused = true
    quiz.reportStart(to: Current.analytics)
    return true
  }

  /// The Name the Form answer the screen holds, or nil until the infinitive, the tense, and,
  /// unless the tense has none, the person are all given.
  private func recognitionAnswer(for question: QuizQuestion) -> RecognitionAnswer? {
    guard
      let recognition = question.recognition,
      !answer.allSatisfy(\.isWhitespace),
      let recognitionTense,
      let choice = recognition.choice(for: recognitionTense)
    else {
      return nil
    }
    if choice.personNumbers.isEmpty {
      return RecognitionAnswer(infinitive: answer, tense: recognitionTense, personNumber: .none)
    }
    guard let recognitionPerson, choice.personNumbers.contains(recognitionPerson) else {
      return nil
    }
    return RecognitionAnswer(infinitive: answer, tense: recognitionTense, personNumber: recognitionPerson)
  }

  private func submit() {
    guard let question = quiz.currentQuestion else { return }
    let result: ConjugationResult?
    if question.recognition != nil {
      guard let recognitionAnswer = recognitionAnswer(for: question) else {
        // Return with a part missing: the field keeps the keyboard, and VoiceOver says what to do.
        AccessibilityNotification.Announcement(L.Recognition.incomplete).post()
        keepKeyboardAfterReturn()
        return
      }
      result = quiz.processRecognition(recognitionAnswer)
    } else {
      guard quiz.acceptsTypedAnswer else { return }
      guard !answer.allSatisfy(\.isWhitespace) else {
        // Return on an empty field checks nothing, and the keyboard, with its letter keys, stays.
        keepKeyboardAfterReturn()
        return
      }
      result = quiz.process(proposedAnswer: question.answer(filling: answer))
    }
    switch result {
    case .totalMatch, .secondAttemptMatch:
      Current.soundPlayer.play(.chime, shouldDebounce: false)
      lastFeedback = .success
    case .noMatch:
      Current.soundPlayer.play(.buzz, shouldDebounce: false)
      lastFeedback = .error
    case nil:
      Current.soundPlayer.play(.pop, shouldDebounce: false)
      lastFeedback = .impact(weight: .light)
    }
    answerToken += 1
    guard let result else {
      // A slip or a diagnosed error: the field keeps it to edit, and Return, which resigned the field, must find it
      // focused again.
      withAnimation(reduceMotion ? nil : .snappy) {
        showsRightAnswer = false
      }
      SpokenAnnouncement.post(quiz.spokenSecondAttemptPrompt)
      refocusAnswer(after: .milliseconds(50))
      return
    }
    if quiz.scope.isSpeedRound, result == .noMatch {
      // The round does not stop: the field empties for the next question, under which the
      // missed one's answer shows.
      withAnimation(reduceMotion ? nil : .snappy) {
        showsRightAnswer = false
      }
      answer = ""
      answerSelection = nil
      if let miss = quiz.speedRoundMiss {
        AccessibilityNotification.Announcement(SpeedRoundMissLine.spokenLine(for: miss)).post()
      }
      if quiz.quizState == .finished {
        finish()
      } else {
        fieldFocused = true
      }
      return
    }
    guard result != .noMatch else {
      // The field keeps the answer while its correction holds the question.
      withAnimation(reduceMotion ? nil : .snappy) {
        showsRightAnswer = false
      }
      return
    }
    withAnimation(.snappy) {
      showsRightAnswer = true
    }
    answer = ""
    answerSelection = nil
    if quiz.quizState == .finished {
      finish()
    } else {
      fieldFocused = true
    }
  }

  /// Return resigns the field, so a Return that checks nothing gives it the keyboard back.
  private func keepKeyboardAfterReturn() {
    fieldFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(50))
      if quiz.quizState == .inProgress {
        fieldFocused = true
      }
    }
  }

  /// A sentence chosen in a choice question: the sound and haptic of a typed answer, and the
  /// reason announced, since the card holds with it, right or wrong.
  private func choose(_ index: Int) {
    guard let choice = quiz.currentQuestion?.choice, let result = quiz.submitChoice(index) else {
      return
    }
    let isRight = result != .noMatch
    Current.soundPlayer.play(isRight ? .chime : .buzz, shouldDebounce: false)
    lastFeedback = isRight ? .success : .error
    answerToken += 1
    withAnimation(reduceMotion ? nil : .snappy) {
      showsRightAnswer = false
    }
    SpokenAnnouncement.post(ChoiceQuestionView.announcement(for: choice, isRight: isRight))
  }

  /// Return in the field, Continue, or a Magic Tap: the next question, or the results.
  private func continueAfterCorrection() {
    // Only a continue that left a held question may reach the results, which applaud once.
    guard quiz.continueAfterCorrection() else {
      return
    }
    answer = ""
    answerSelection = nil
    if quiz.quizState == .finished {
      finish()
    } else {
      fieldFocused = true
    }
  }

  private func finish() {
    Current.soundPlayer.play(Sound.randomApplause, shouldDebounce: false)
    if quiz.scope.isSpeedRound {
      var announcement = L.SpeedRound.announceTimeUp(quiz.correctCount)
      if quiz.isNewSpeedRoundBest {
        announcement += " " + L.SpeedRound.newBest
      } else if let best = quiz.speedRoundPreviousBest {
        announcement += " " + L.PersonalBest.announceBest(best)
      }
      AccessibilityNotification.Announcement(announcement).post()
    }
    if quiz.isNewLevelBest {
      AccessibilityNotification.Announcement(L.PersonalBest.newBest).post()
    } else if let best = quiz.levelPreviousBest {
      AccessibilityNotification.Announcement(L.PersonalBest.announceBest(best)).post()
    }
    if let line = quiz.dailyStreakStatus?.resultsLine, !line.isEmpty {
      AccessibilityNotification.Announcement(line).post()
    }
    quiz.reportCompletion(to: Current.analytics)
    // The sheet shows the results in place of the question; the tab pushes them.
    fieldFocused = false
    if sheetScope == nil {
      showingResults = true
    }
  }

  private func quit() {
    guard quiz.quit(reportingTo: Current.analytics) else {
      return
    }
    Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: true)
    fieldFocused = false
    lastFeedback = nil
    showsRightAnswer = false
    if sheetScope != nil {
      dismiss()
    }
  }

  /// Ten More, from the results: the session's next round, typed into at once.
  private func continueSession() {
    guard quiz.continueSession() else {
      return
    }
    answer = ""
    answerSelection = nil
    recognitionTense = nil
    recognitionPerson = nil
    lastFeedback = nil
    showsRightAnswer = false
    showingResults = false
    // The tab pops its results, and a field focused before the pop ends never takes the keyboard.
    fieldFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(450))
      if quiz.quizState == .inProgress {
        fieldFocused = true
      }
    }
  }

  /// Another Round, from a Speed Round's results, a fresh minute, or Another Session, from a daily
  /// session's while a repair waits for its second.
  private func anotherRound() {
    startFromResults(scope: quiz.scope.isDaily ? .daily() : .speedRound())
  }

  /// A new session from the results, typed into at once.
  private func startFromResults(scope: QuizScope) {
    showingResults = false
    startQuiz(scope: scope)
    // The tab pops its results, and a field focused before the pop ends never takes the keyboard.
    fieldFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(450))
      if quiz.quizState == .inProgress {
        fieldFocused = true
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

/// A Speed Round's missed question, under the next, since the round does not stop for a
/// correction: "tener · tú tienes".
private struct SpeedRoundMissLine: View {
  let question: QuizQuestion

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 6) {
      Image(systemName: "xmark.circle.fill")
        .foregroundStyle(Color.customRed)
      Text(verbatim: ReflexivePronoun.citationForm(of: question.verb) + " ·")
        .fontDesign(.serif)
        .foregroundStyle(.secondary)
      if let person = Self.person(of: question) {
        Text(verbatim: person)
          .foregroundStyle(.secondary)
      }
      ConjugationText(form: question.writtenAnswer ?? "")
    }
    .font(.callout)
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(Self.spokenLine(for: question)))
    .accessibilityIdentifier("speed_round_miss")
    .transition(.opacity)
  }

  /// Whom the answer is for: the subject pronoun, or a command's addressee in parentheses.
  private static func person(of question: QuizQuestion) -> String? {
    for segment in question.frame.leading {
      switch segment {
      case .pronoun(let pronoun):
        return pronoun
      case .addressee(let addressee):
        return "(\(addressee))"
      default:
        continue
      }
    }
    return nil
  }

  /// "Incorrect. The answer was", then the person and the answer read in Spanish.
  static func spokenLine(for question: QuizQuestion) -> AttributedString {
    var spanish = AttributedString(
      [person(of: question), question.writtenAnswer?.lowercased()].compactMap { $0 }.joined(separator: " ")
    )
    spanish.languageIdentifier = "es"
    return AttributedString(L.SpeedRound.answerWas + " ") + spanish
  }
}

/// One fact about the quiz about to start: a yellow symbol, a value, and what the value is.
private struct QuizFactTile: View {
  let systemImage: String
  let value: String
  let label: String
  /// What VoiceOver reads in place of the value and label, such as words for "2–3".
  var accessibilityLabel: String?
  /// The level's tile is a menu, and its chevron says so.
  var showsMenuIndicator = false
  var isLarge = false

  var body: some View {
    let tile = VStack(spacing: 6) {
      Image(systemName: systemImage)
        .font(isLarge ? .system(size: 48) : .title)
        .foregroundStyle(Color.customYellow)
        .contentTransition(.symbolEffect(.replace))
        .frame(height: isLarge ? 64 : 36)
        .accessibilityHidden(true)
      HStack(spacing: 3) {
        // No `minimumScaleFactor`: the level's tile is a menu's label, which ignores it, so a name
        // too long for its tile truncated at full size. `factTiles` gives it more width instead.
        Text(verbatim: value)
          .lineLimit(1)
        if showsMenuIndicator {
          Image(systemName: "chevron.up.chevron.down")
            .font(isLarge ? .subheadline.bold() : .caption2.bold())
            .foregroundStyle(Color.customYellow)
            .accessibilityHidden(true)
        }
      }
      .font(isLarge ? .title2.bold() : .headline)
      .foregroundStyle(Color.customForeground)
      Text(label)
        .font(isLarge ? .subheadline : .caption)
        // Fixed, since `.secondary` inside a menu's label would take the app's tint.
        .foregroundStyle(Color.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(.vertical, Layout.doubleDefaultSpacing)
    .padding(.horizontal, Layout.defaultSpacing)
    .background(Color.customYellow.opacity(0.06), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .overlay {
      RoundedRectangle(cornerRadius: Layout.cornerRadius)
        .strokeBorder(Color.customYellow.opacity(0.25), lineWidth: 1)
    }
    .contentShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .accessibilityElement(children: .combine)

    if let accessibilityLabel {
      tile.accessibilityLabel(accessibilityLabel)
    } else {
      tile
    }
  }
}

/// The last round's results, kept on the device: what was quizzed, at which level, when, and how
/// it went.
private struct LastQuizResultRow: View {
  let result: LastQuizResult
  var isLarge = false

  var body: some View {
    HStack(spacing: Layout.doubleDefaultSpacing) {
      Image(systemName: "flag.checkered")
        .font(isLarge ? .system(size: 36) : .title2)
        .foregroundStyle(Color.customYellow)
        .frame(width: isLarge ? 52 : 36)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 4) {
        Text(L.Quiz.lastQuiz)
          .font(isLarge ? .title3.bold() : .headline)
          .foregroundStyle(Color.customForeground)
        subjectLine
          .font(isLarge ? .body : .subheadline)
          .foregroundStyle(Color.customForeground)
          .fixedSize(horizontal: false, vertical: true)
        Text(verbatim: resultLine)
          .font((isLarge ? Font.body : .subheadline).monospacedDigit())
          .foregroundStyle(Color.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(Layout.doubleDefaultSpacing)
    .background(Color.customYellow.opacity(0.06), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .overlay {
      RoundedRectangle(cornerRadius: Layout.cornerRadius)
        .strokeBorder(Color.customYellow.opacity(0.25), lineWidth: 1)
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("quiz_last_result")
  }

  /// "All Verbs · Elementary · today", a verb page's infinitive read in Spanish.
  private var subjectLine: Text {
    var line = AttributedString(result.title)
    if result.kind == .verbPage {
      line.languageIdentifier = "es"
    }
    for part in [result.level?.localizedName, relativeDay].compactMap({ $0 }) {
      line += AttributedString(" · \(part)")
    }
    return Text(line)
  }

  /// "Correct: 8 / 10 · Second Try: 1 · Score: 85", the second part only when there was one.
  private var resultLine: String {
    var parts = ["\(L.Results.correct): \(result.correctCount) / \(result.questionCount)"]
    if result.secondAttemptCount > 0 {
      parts.append("\(L.Results.secondTry): \(result.secondAttemptCount)")
    }
    // A Speed Round counts right answers and scores no points.
    if result.kind != .speedRound {
      parts.append("\(L.Quiz.score): \(result.score)")
    }
    return parts.joined(separator: " · ")
  }

  private var relativeDay: String? {
    guard let days = PracticeRecord.daysBetween(result.date, and: .now) else {
      return nil
    }
    let formatter = RelativeDateTimeFormatter()
    formatter.dateTimeStyle = .named
    formatter.unitsStyle = .full
    // The app's language, which can differ from the region's.
    formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    // A clock set back would otherwise make the last quiz tomorrow's.
    return formatter.localizedString(from: DateComponents(day: -max(days, 0)))
  }
}

/// A way to practice from the record: a symbol, a name, and how many questions wait or why none
/// do. With questions, the row is a button that starts the session; without, it only explains.
private struct QuizPracticeRow: View {
  let title: String
  let detail: String
  let systemImage: String
  let hint: String
  let identifier: String
  var isLarge = false
  /// Whether the row pushes a list rather than starting a session, which its chevron says.
  var opensList = false
  /// A taken challenge's dots, under the detail.
  var outcomes: [DailyChallenge.Outcome]?
  /// What VoiceOver reads in place of the detail and the dots.
  var accessibilityDetail: String?
  /// The symbol at the row's end in place of the play symbol.
  var trailingSystemImage: String?
  let start: (() -> Void)?

  var body: some View {
    if let start {
      Button(action: start) {
        content
      }
      .buttonStyle(.plain)
      .accessibilityHint(hint)
      .accessibilityIdentifier(identifier)
    } else {
      content
        .accessibilityIdentifier(identifier)
    }
  }

  private var content: some View {
    HStack(spacing: Layout.doubleDefaultSpacing) {
      Image(systemName: systemImage)
        .font(isLarge ? .system(size: 36) : .title2)
        .foregroundStyle(Color.customYellow)
        .frame(width: isLarge ? 52 : 36)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(isLarge ? .title3.bold() : .headline)
          .foregroundStyle(Color.customForeground)
        Text(detail)
          .font(isLarge ? .body : .subheadline)
          // Fixed, since `.secondary` inside a button would take the button's tint.
          .foregroundStyle(Color.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityLabel(accessibilityDetail ?? detail)
        if let outcomes {
          ChallengeDots(outcomes: outcomes, size: isLarge ? 16 : 12)
            .padding(.top, 2)
            .accessibilityHidden(true)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      if opensList {
        Image(systemName: "chevron.right")
          .font(isLarge ? .title2 : .body)
          .foregroundStyle(Color.secondary)
          .accessibilityHidden(true)
      } else if start != nil {
        Image(systemName: trailingSystemImage ?? "play.circle.fill")
          .font(isLarge ? .system(size: 36) : .title2)
          .foregroundStyle(Color.customYellow)
          .accessibilityHidden(true)
      }
    }
    .padding(Layout.doubleDefaultSpacing)
    .background(Color.customYellow.opacity(0.06), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .overlay {
      RoundedRectangle(cornerRadius: Layout.cornerRadius)
        .strokeBorder(Color.customYellow.opacity(0.25), lineWidth: 1)
    }
    .contentShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .accessibilityElement(children: .combine)
  }
}

/// What a record session's row on the Quiz tab says and shows.
private extension QuizRecordSession {
  func detail(count: Int, daysUntilNextDue: Int?) -> String {
    switch self {
    case .review:
      if count > 0 {
        return L.PracticeSession.reviewCount(count: count)
      }
      return daysUntilNextDue.map { L.PracticeSession.reviewNextDue(days: $0) } ?? L.PracticeSession.reviewEmpty
    case .mistakes:
      return count > 0 ? L.PracticeSession.mistakesCount(count: count) : L.PracticeSession.mistakesEmpty
    }
  }

  var hint: String {
    switch self {
    case .review:
      return L.PracticeSession.reviewHint
    case .mistakes:
      return L.PracticeSession.mistakesHint
    }
  }

  var systemImage: String {
    switch self {
    case .review:
      return "clock.arrow.circlepath"
    case .mistakes:
      return "arrow.uturn.backward.circle"
    }
  }

  var identifier: String {
    switch self {
    case .review:
      return "quiz_review"
    case .mistakes:
      return "quiz_mistakes"
    }
  }
}

/// What the Quiz tab's picker offers. A quiz over one verb starts from that verb's page instead.
enum TabQuizScope: CaseIterable {
  case allVerbs
  case myVerbs
  case custom

  var displayName: String {
    switch self {
    case .allVerbs:
      return L.Quiz.allVerbs
    case .myVerbs:
      return L.MyVerbs.title
    case .custom:
      return L.CustomQuiz.segment
    }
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
