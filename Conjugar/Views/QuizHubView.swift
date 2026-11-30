//
//  QuizHubView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import TipKit

/// The Quiz tab's hub: what a session is and how long it takes, the level, Start, what the record
/// has due or missed, the last result, the exercises beside the quiz, and the leaderboard last.
/// For Custom, what the quiz asks and the way to change it take the facts' place; for My Verbs, its
/// verbs follow them. The rows come from `QuizHubModel`, drawn at `date`, which the tab moves on
/// when the day changes.
struct QuizHubView: View {
  let quiz: Quiz
  let date: Date
  /// The tab's stack, which the Mastery and Verb Models rows push onto.
  @Binding var navigationPath: NavigationPath
  /// Whether a quiz, the results, a note, or a link's quiz is about to cover the hub, when its
  /// tip would point at nothing.
  let isCovered: Bool
  /// The challenge row's frame, which the popover of a taken challenge's share anchors to.
  @Binding var challengeRowFrame: CGRect
  let start: (QuizScope) -> Void

  /// What the tab's picker offers. The choice is not stored, so the tab opens on All Verbs.
  @State private var tabScope = TabQuizScope.allVerbs
  /// Whether the hub is on screen, uncovered by a pushed page or another tab. A popover tip
  /// attached to a view that outlives the screen would float over whatever replaced it, pointing
  /// at nothing, when its rule is met there, as `ChangeLevelTip`'s is at a round's results.
  @State private var isOnScreen = false
  private let changeLevelTip = ChangeLevelTip()
  @State private var isShowingQRCode = false
  /// The Share menu's frame in window coordinates, which an iPad's share popover anchors to.
  @State private var shareButtonFrame = CGRect.zero
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.horizontalSizeClass) private var sizeClass

  private var model: QuizHubModel {
    QuizHubModel(quiz: quiz, practice: Current.practice, settings: Current.settings, date: date)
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

  /// An iPad's hub has room for a bigger composition.
  private var isLarge: Bool {
    sizeClass == .regular
  }

  var body: some View {
    let model = model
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
              VerbChips(citationForms: myVerbs.map(\.citationForm), isLarge: isLarge)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                .accessibilityIdentifier("quiz_my_verbs_chips")
            }

            Button(L.Quiz.start) { start(chosenScope) }
              .buttonStyle(PrimaryButtonStyle())
              .accessibilityIdentifier("quiz_start_button")  // screenshot-driver anchor
              .breathing()
              // `PrimaryButtonStyle` fixes its own font, so a scale is the way to enlarge it.
              .scaleEffect(isLarge ? 1.4 : 1)
              .padding(.vertical, isLarge ? Layout.defaultSpacing : 0)
              .disabled(!canStart)
              .opacity(canStart ? 1 : 0.4)

            if tabScope == .allVerbs, let best = model.levelBest {
              Label(L.PersonalBest.hubLine(best), systemImage: "star.fill")
                .font(isLarge ? .body : .subheadline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("quiz_level_best")
            }
          }

          practiceSection(model)

          exercisesSection(model)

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
    .onAppear { isOnScreen = true }
    .onDisappear { isOnScreen = false }
  }

  /// What a row's tap does. A challenge's row reads today's challenge again at the tap, so that a
  /// hub drawn before midnight starts the new day's.
  private func perform(_ action: QuizHubModel.Action) {
    switch action {
    case .start(let scope):
      if case .challenge = scope.kind {
        performTodaysChallenge()
      } else {
        start(scope)
      }
    case .shareChallenge:
      performTodaysChallenge()
    case .openMastery:
      navigationPath.append(MasteryDestination())
    case .openModelPractice:
      navigationPath.append(ModelPracticeDestination())
    }
  }

  private func performTodaysChallenge() {
    let row = QuizHubModel.challengeRow(practice: Current.practice, settings: Current.settings, date: .now)
    switch row.action {
    case .shareChallenge(let result):
      result.share(anchorRect: challengeRowFrame)
    case .start(let scope):
      start(scope)
    case .openMastery, .openModelPractice, nil:
      break
    }
  }

  private func row(_ row: QuizHubModel.Row) -> some View {
    QuizPracticeRow(row: row, isLarge: isLarge, perform: perform)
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
    .popoverTip(isOnScreen && !isCovered ? changeLevelTip : nil)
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
      Image(systemName: heroSymbolName)
        .heroSymbol(size: isLarge ? 180 : 64)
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

  private var heroSymbolName: String {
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

  /// The daily session with its streak, today's challenge, Review and Practice My Mistakes, each
  /// saying why it is empty when it is, the Mastery page, and the last round's results once a quiz
  /// has finished.
  private func practiceSection(_ model: QuizHubModel) -> some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      Text(L.PracticeSession.heading)
        .font(isLarge ? .title3.bold() : .headline)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)

      row(model.dailySession)

      row(model.challenge)
        .onGeometryChange(for: CGRect.self) { proxy in
          proxy.frame(in: .global)
        } action: { frame in
          challengeRowFrame = frame
        }

      ForEach(model.recordSessions) { session in
        row(session)
      }

      row(model.mastery)

      if let lastResult = model.lastResult {
        LastQuizResultRow(result: lastResult, daysAgo: model.daysSinceLastResult(), isLarge: isLarge)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  /// Ways to practice beside the quiz, at the learner's level.
  private func exercisesSection(_ model: QuizHubModel) -> some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      Text(L.Quiz.exercises)
        .font(isLarge ? .title3.bold() : .headline)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)

      row(model.verbEssentials)
      row(model.modelPractice)
      row(model.recognition)
      row(model.sentences)
      row(model.speedRound)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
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
    .hubTile()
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
  /// Whole days since the round, nil when the calendar cannot say.
  let daysAgo: Int?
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
    .hubTile()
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

  /// "Correct: 8 / 10 · Second Try: 1 · Score: 85". A Speed Round counts right answers and scores
  /// no points.
  private var resultLine: String {
    var parts = QuizCountLine.parts(correctCount: result.correctCount, questionCount: result.questionCount, secondAttemptCount: result.secondAttemptCount)
    if result.kind != .speedRound {
      parts.append("\(L.Quiz.score): \(result.score)")
    }
    return parts.joined(separator: " · ")
  }

  private var relativeDay: String? {
    guard let daysAgo else {
      return nil
    }
    let formatter = RelativeDateTimeFormatter()
    formatter.dateTimeStyle = .named
    formatter.unitsStyle = .full
    // The app's language, which can differ from the region's.
    formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    return formatter.localizedString(from: DateComponents(day: -daysAgo))
  }
}

/// A row of the hub: a symbol, a name, and how many questions wait or why none do. With an action,
/// the row is a button; without, it only explains.
private struct QuizPracticeRow: View {
  let row: QuizHubModel.Row
  var isLarge = false
  let perform: (QuizHubModel.Action) -> Void

  var body: some View {
    if let action = row.action {
      Button {
        perform(action)
      } label: {
        content
      }
      .buttonStyle(.plain)
      .accessibilityHint(row.hint)
      .accessibilityIdentifier(row.id)
    } else {
      content
        .accessibilityIdentifier(row.id)
    }
  }

  private var content: some View {
    HStack(spacing: Layout.doubleDefaultSpacing) {
      Image(systemName: row.systemImage)
        .font(isLarge ? .system(size: 36) : .title2)
        .foregroundStyle(Color.customYellow)
        .frame(width: isLarge ? 52 : 36)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 4) {
        Text(row.title)
          .font(isLarge ? .title3.bold() : .headline)
          .foregroundStyle(Color.customForeground)
        Text(row.detail)
          .font(isLarge ? .body : .subheadline)
          // Fixed, since `.secondary` inside a button would take the button's tint.
          .foregroundStyle(Color.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityLabel(row.accessibilityDetail ?? row.detail)
        if let outcomes = row.outcomes {
          ChallengeDots(outcomes: outcomes, size: isLarge ? 16 : 12)
            .padding(.top, 2)
            .accessibilityHidden(true)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      if row.action?.opensList == true {
        Image(systemName: "chevron.right")
          .font(isLarge ? .title2 : .body)
          .foregroundStyle(Color.secondary)
          .accessibilityHidden(true)
      } else if row.action != nil {
        Image(systemName: row.trailingSystemImage ?? "play.circle.fill")
          .font(isLarge ? .system(size: 36) : .title2)
          .foregroundStyle(Color.customYellow)
          .accessibilityHidden(true)
      }
    }
    .padding(Layout.doubleDefaultSpacing)
    .hubTile()
    .contentShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
    .accessibilityElement(children: .combine)
  }
}
