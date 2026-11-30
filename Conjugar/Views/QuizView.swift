//
//  QuizView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import TipKit

/// A quiz's questions while it runs, one at a time: the card, the answer field or the choices, a
/// held correction, and the score and clock. Its host, the Quiz tab (`QuizTab`) or a sheet
/// (`QuizSheet`), shows it only while the quiz is in progress, so each start, Ten More, and
/// Another Round begins with a fresh view and an empty draft. The host owns the stack that a
/// correction's links push onto, and decides what a finish shows.
struct QuizView: View {
  let quiz: Quiz
  /// The host's stack, which a held correction's links push onto, the quiz waiting beneath them.
  @Binding var navigationPath: NavigationPath
  /// How long the field waits for the keyboard as the view appears: after a page pops, long
  /// enough for the pop to end.
  var firstFocusDelay: Duration?
  /// The round ended, its applause and announcements made. The tab pushes the results; the sheet
  /// shows them in place.
  let onFinish: () -> Void
  /// The quiz was quit. The sheet closes.
  var onQuit: () -> Void = {}

  @State private var draft = QuizAnswerDraft()
  /// The haptic for the last answer: a light tap for a slip, which waits for one more attempt.
  @State private var lastFeedback: SensoryFeedback?
  /// Whether the check for the last answer, which was right, shows under the next question.
  @State private var showsRightAnswer = false
  @State private var answerToken = 0
  @State private var focus = AnswerFocus()
  @FocusState private var fieldFocused: Bool
  /// The top of the letter keys over the keyboard, and the bottom of the scroll view, in global
  /// coordinates. See `letterKeysPadding`.
  @State private var letterKeysTop = CGFloat.infinity
  @State private var scrollViewBottom: CGFloat = 0
  /// Between the keyboard's did-show and will-hide, when the letter keys sit over it. Before that,
  /// the keyboard toolbar lays them out at the top of the screen, which no padding should follow.
  @State private var isKeyboardShown = false
  @AccessibilityFocusState private var correctionHasAccessibilityFocus: Bool
  @AccessibilityFocusState private var choiceReasonHasAccessibilityFocus: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var scenePhase

  /// A Review's, My Mistakes', or Verb Essentials' name, since its questions look like any quiz's.
  /// It heads the content rather than the bar, whose inline title beside Quit has no room for
  /// "Complete the Sentence" at large text sizes, and in Spanish, beside "Abandonar", little room
  /// for anything. No kind that runs in a sheet heads its questions, since the sheet's bar names it.
  private var sessionTitle: String? {
    quiz.scope.headsQuestionsWithName ? quiz.scope.name : nil
  }

  private static let letterKeysPlacement = LetterKeysPlacement(idiom: UIDevice.current.userInterfaceIdiom)

  /// Scrolls rather than compresses: with the keyboard up at a large Dynamic Type size,
  /// a plain VStack squeezed the question card until the tense name truncated (e.g.
  /// "presente de ind…"), hiding exactly the words that distinguish subjuntivo 1 from 2.
  /// SwiftUI's own keyboard avoidance can leave the field half-covered at accessibility
  /// sizes, so the field is scrolled into view whenever the keyboard or question changes, and
  /// `letterKeysPadding` makes "into view" mean above the letter keys on an iPhone.
  var body: some View {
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
              tense: $draft.recognitionTense,
              personNumber: $draft.recognitionPerson,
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
            let isComplete = draft.recognitionAnswer(for: question) != nil
            Button {
              submit()
            } label: {
              Label(L.Recognition.check, systemImage: "checkmark")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!isComplete)
            .opacity(isComplete ? 1 : 0.4)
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
        .readingWidth()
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
        draft.recognitionTense = nil
        draft.recognitionPerson = nil
        revealAnswerField(proxy)
        // A re-ask's later blanks in Verb Essentials are not announced again.
        if quiz.currentQuestion?.isReask == true, !quiz.isMidStep {
          AccessibilityNotification.Announcement(L.Quiz.askedAgain).post()
        }
      }
      // Name the Form's chips push its field low: a choice brings the field and Check back into
      // sight, as a second attempt's line does its line.
      .onChange(of: draft.recognitionTense) {
        revealCheckButton(proxy)
      }
      // The field returns after a choice, and takes the keyboard once it is on screen.
      .onChange(of: quiz.currentQuestion?.choice != nil) { _, isChoice in
        guard !isChoice, quiz.quizState == .inProgress else {
          return
        }
        focus.request($fieldFocused, after: AnswerFocus.settleDelay) { quiz.quizState == .inProgress }
      }
      .onChange(of: draft.recognitionPerson) {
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
          proxy.scrollTo(QuizContinueButton.id, anchor: .bottom)
        }
      }
    }
    // Measured out here, around the scroll view, because the padding changes the scroll view's
    // own frame, and measuring that fed the padding back into itself.
    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { scrollViewBottom = $0 }
    // A link's quiz starts as the tab appears, before the field exists, so the field takes the
    // keyboard once it is on screen, or the letter keys never join the keyboard.
    .onAppear {
      focus.request($fieldFocused, after: firstFocusDelay) { quiz.quizState == .inProgress }
    }
    .sensoryFeedback(trigger: answerToken) { _, _ in
      lastFeedback
    }
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button(L.Quiz.quit, role: .destructive) { quit() }
          .tint(.customRed)
      }
      if Self.letterKeysPlacement == .keyboardToolbar {
        ToolbarItem(placement: .keyboard) {
          letterKeys
        }
      }
    }
    // Only on the quiz itself: on a page pushed from a held correction, a Magic Tap would
    // continue the quiz beneath it, restart its clock, and focus a field off screen.
    .accessibilityAction(.magicTap) {
      if Self.magicTapContinues(isHeld: quiz.isHeld, isOnQuiz: navigationPath.isEmpty) {
        continueAfterCorrection()
      }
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
        refocusAnswer(after: AnswerFocus.popDelay)
      }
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

  /// The tense the card names under the verb. The person asked is in the answer's frame, a Verb
  /// Essentials row names its own tense, and a choice's sentences name theirs. A sentence takes
  /// either imperfect subjunctive, so it names neither's number.
  private var cardTenseName: String? {
    guard let question = quiz.currentQuestion, !quiz.showsEssentialsRows else {
      return nil
    }
    switch question.kind {
    case .typed, .recognition:
      return question.tense.displayName
    case .sentence:
      return question.tense.sentenceDisplayName
    case .choice:
      return nil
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
        let tenseName = cardTenseName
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
    guard draft.recognitionTense != nil else {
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
        proxy.scrollTo(QuizContinueButton.id, anchor: .bottom)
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
      text: $draft.text,
      selection: $draft.selection,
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
      draft.insert(letter)
    }
    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top in
      if Self.letterKeysPlacement == .keyboardToolbar {
        letterKeysTop = top
      }
    }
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
  /// that Return continues, or after a slip so that the learner can edit it, and only while the
  /// quiz rather than a page pushed over it is on screen.
  private func refocusAnswer(after delay: Duration) {
    focus.request($fieldFocused, after: delay, settles: true) { [quiz, path = $navigationPath] in
      path.wrappedValue.isEmpty && quiz.quizState == .inProgress && (quiz.isHeld || quiz.isAwaitingSecondAttempt)
    }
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
    let timeLeft = quiz.speedRoundSecondsLeft.timeString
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

  private func submit() {
    guard let question = quiz.currentQuestion else { return }
    let result: ConjugationResult?
    if question.recognition != nil {
      guard let recognitionAnswer = draft.recognitionAnswer(for: question) else {
        // Return with a part missing: the field keeps the keyboard, and VoiceOver says what to do.
        AccessibilityNotification.Announcement(L.Recognition.incomplete).post()
        keepKeyboardAfterReturn()
        return
      }
      result = quiz.processRecognition(recognitionAnswer)
    } else {
      guard quiz.acceptsTypedAnswer else { return }
      guard !draft.isBlank else {
        // Return on an empty field checks nothing, and the keyboard, with its letter keys, stays.
        keepKeyboardAfterReturn()
        return
      }
      result = quiz.process(proposedAnswer: question.answer(filling: draft.text))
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
      // A slip or a diagnosed error: the field keeps it to edit, and Return, which resigned the
      // field, must find it focused again.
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
      draft.clearText()
      if let miss = quiz.speedRoundMiss {
        AccessibilityNotification.Announcement(SpeedRoundMissLine.spokenLine(for: miss)).post()
      }
      advance()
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
    draft.clearText()
    advance()
  }

  /// After an answer that moves the quiz on: the results once the round is over, or else the
  /// field, for the next question.
  private func advance() {
    if quiz.quizState == .finished {
      focus.release($fieldFocused)
      onFinish()
    } else {
      focus.focus($fieldFocused)
    }
  }

  /// Return resigns the field, so a Return that checks nothing gives it the keyboard back.
  private func keepKeyboardAfterReturn() {
    focus.request($fieldFocused, after: AnswerFocus.settleDelay) { [quiz] in quiz.quizState == .inProgress }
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
    draft.clearText()
    advance()
  }

  private func quit() {
    guard quiz.quit(reportingTo: Current.analytics) else {
      return
    }
    Current.soundPlayer.play(Sound.randomSadTrombone, shouldDebounce: true)
    focus.release($fieldFocused)
    onQuit()
  }
}

/// What both hosts do as a quiz starts and finishes, apart from what each shows.
enum QuizRun {
  /// Starts `scope`, with the starting gun and `startQuiz`. Returns false, starting nothing, when
  /// the scope has nothing to ask.
  @discardableResult
  static func start(_ quiz: Quiz, scope: QuizScope) -> Bool {
    TryQuizTip().invalidate(reason: .actionPerformed)
    guard quiz.start(scope: scope) else {
      return false
    }
    Current.soundPlayer.play(.gun, shouldDebounce: false)
    quiz.reportStart(to: Current.analytics)
    return true
  }

  /// A finished round's applause, its announcements, and `completeQuiz`.
  static func finish(_ quiz: Quiz) {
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
