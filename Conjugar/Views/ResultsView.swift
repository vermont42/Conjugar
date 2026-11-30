//
//  ResultsView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

struct ResultsView: View {
  /// The tab's quiz, or Test Me's own in a verb page's sheet.
  let quiz: Quiz
  /// Continues the session with another round, offered while `Quiz.canContinue`.
  var onTenMore: (() -> Void)?
  /// Starts a fresh Speed Round, which the results of one offer in place of Ten More, or another
  /// daily session, which a daily session's offer while a repair waits for its second.
  var onAnotherRound: (() -> Void)?
  /// The rows whose example sentence is open.
  @State private var openExamples: Set<Int> = []
  /// Share Result's frame in window coordinates, which an iPad's share popover anchors to.
  @State private var shareButtonFrame = CGRect.zero

  private var accuracy: Double {
    guard quiz.maximumScore > 0 else { return 0 }
    return Double(quiz.score) / Double(quiz.maximumScore)
  }

  private var scoreColor: Color {
    if quiz.scope.isSpeedRound {
      return quiz.isNewSpeedRoundBest ? .customGreen : .customYellow
    }
    switch accuracy {
    case 0.8...: return .customGreen
    case 0.5..<0.8: return .customYellow
    default: return .customRed
    }
  }

  var body: some View {
    ScrollView {
      VStack(spacing: Layout.doubleDefaultSpacing) {
        summaryCard

        if let onAnotherRound, quiz.scope.isSpeedRound {
          Button(action: onAnotherRound) {
            Label(L.SpeedRound.again, systemImage: "bolt.fill")
          }
          .buttonStyle(PrimaryButtonStyle())
          .accessibilityHint(L.SpeedRound.againHint)
          .accessibilityIdentifier("results_speed_round_again")
        } else if let onAnotherRound, quiz.dailyStreakStatus?.awaitsRepairSession == true {
          Button(action: onAnotherRound) {
            Label(L.DailySession.another, systemImage: "flame.fill")
          }
          .buttonStyle(PrimaryButtonStyle())
          .accessibilityHint(L.DailySession.anotherHint)
          .accessibilityIdentifier("results_daily_another")
        } else if let result = quiz.challengeResult {
          Button {
            result.share(anchorRect: shareButtonFrame)
          } label: {
            Label(L.DailyChallenge.share, systemImage: "square.and.arrow.up")
          }
          .buttonStyle(PrimaryButtonStyle())
          .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
          } action: { frame in
            shareButtonFrame = frame
          }
          .accessibilityHint(L.DailyChallenge.shareHint)
          .accessibilityIdentifier("results_challenge_share")
        } else if let onTenMore, quiz.canContinue {
          Button(continueLabel, action: onTenMore)
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityHint(continueHint)
            .accessibilityIdentifier("results_ten_more")
        }

        LazyVStack(spacing: 0) {
          let exampleRows = Self.exampleRows(in: quiz)
          ForEach(Array(quiz.questions.enumerated()), id: \.offset) { index, question in
            resultRow(index: index, question: question, offersExample: exampleRows.contains(index))
            Divider().padding(.leading)
          }
        }
      }
      .padding()
      .frame(maxWidth: Layout.readingWidth)
      .frame(maxWidth: .infinity)
    }
    .background(Color.customBackground.ignoresSafeArea())
    .navigationTitle(L.Results.title)
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { Current.analytics.signal(name: .viewResultsView) }
  }

  // A model's round is as many verbs as the model and the known models can give, which may be
  // fewer than five, so its button promises a round rather than a number.
  private var continueLabel: String {
    switch quiz.scope.kind {
    case .modelPractice:
      return L.ModelPractice.anotherRound
    case .verbEssentials:
      return L.VerbEssentials.fiveMore
    case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet, .recordSession, .recognition, .sentences, .speedRound, .daily, .challenge:
      return L.Results.tenMore
    }
  }

  private var continueHint: String {
    switch quiz.scope.kind {
    case .modelPractice:
      return L.ModelPractice.anotherRoundHint
    case .verbEssentials:
      return L.VerbEssentials.fiveMoreHint
    case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet, .recordSession, .recognition, .sentences, .speedRound, .daily, .challenge:
      return L.Results.tenMoreHint
    }
  }

  private var summaryCard: some View {
    VStack(spacing: Layout.defaultSpacing) {
      if quiz.scope.isSpeedRound {
        Text(L.SpeedRound.resultsHeading)
          .font(.headline)
          .foregroundStyle(Color.customForeground)
          .multilineTextAlignment(.center)
          .accessibilityHidden(true)
      }

      Text(verbatim: "\(quiz.scope.isSpeedRound ? quiz.correctCount : quiz.score)")
        .font(.heroNumeral)
        .foregroundStyle(scoreColor)
        .contentTransition(.numericText())
        .accessibilityLabel(quiz.scope.isSpeedRound ? L.SpeedRound.resultsHeading + ": \(quiz.correctCount)" : L.Quiz.scoreSoFar(quiz.score))
        .accessibilityIdentifier("results_score")  // screenshot-driver anchor

      if quiz.scope.isSpeedRound {
        speedRoundBest
      }

      levelBest

      if let result = quiz.challengeResult {
        ChallengeDots(outcomes: result.outcomes, size: 18)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(result.spokenSummary)
          .accessibilityIdentifier("results_challenge_dots")
      }

      if let line = quiz.dailyStreakStatus?.resultsLine, !line.isEmpty {
        Label(line, systemImage: "flame.fill")
          .font(.headline)
          .foregroundStyle(Color.customYellow)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier("results_daily_streak")
      }

      countLine

      // Wraps once a long level and region name meet the time on an iPhone.
      FlowLayout(spacing: Layout.defaultSpacing, centersRows: true) {
        // A model's practice asks the same at every level.
        if quiz.scope.modelPractice == nil {
          Text(quiz.lastLevel.localizedName).metadataPill(tint: .customYellow)
        }
        Text(quiz.lastRegion.localizedRegion).metadataPill(tint: .customBlue)
        // A Speed Round always lasts its minute.
        if Current.settings.quizClock == .show, !quiz.scope.isSpeedRound {
          Text(quiz.elapsedTime.timeString).metadataPill(tint: .customForeground)
        }
      }
    }
    .frame(maxWidth: .infinity)
    .card()
  }

  /// "New personal best!", or the best this round did not beat.
  @ViewBuilder
  private var speedRoundBest: some View {
    if quiz.isNewSpeedRoundBest {
      Label(L.SpeedRound.newBest, systemImage: "star.fill")
        .font(.headline)
        .foregroundStyle(Color.customYellow)
        .accessibilityIdentifier("results_speed_round_new_best")
    } else if let best = quiz.speedRoundPreviousBest {
      Text(L.SpeedRound.best(best))
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .accessibilityIdentifier("results_speed_round_best")
    }
  }

  /// A ranked session's first round against its level's best. The best measures the first ten
  /// questions without their re-asks, the leaderboard's score, so it may be below the score above.
  @ViewBuilder
  private var levelBest: some View {
    if quiz.isNewLevelBest {
      Label(L.PersonalBest.newBest, systemImage: "star.fill")
        .font(.headline)
        .foregroundStyle(Color.customYellow)
        .accessibilityIdentifier("results_level_new_best")
    } else if let best = quiz.levelPreviousBest {
      Text(L.PersonalBest.best(best))
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .accessibilityIdentifier("results_level_best")
    }
  }

  /// "Correct: 8 / 10 · Second Try: 1 · Asked Again: 1 / 2", the second part only when an answer
  /// was right on its second attempt and the third only when a question was asked again. The
  /// parts wrap whole.
  private var countLine: some View {
    var parts = ["\(L.Results.correct): \(quiz.correctCount) / \(quiz.questionCount)"]
    if quiz.secondAttemptCount > 0 {
      parts.append("\(L.Results.secondTry): \(quiz.secondAttemptCount)")
    }
    if quiz.reaskCount > 0 {
      parts.append("\(L.Results.askedAgain): \(quiz.reaskCorrectCount) / \(quiz.reaskCount)")
    }
    return FlowLayout(spacing: 6, centersRows: true) {
      ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
        Text(verbatim: index < parts.count - 1 ? part + " ·" : part)
      }
    }
    .font(.subheadline.monospacedDigit())
    .foregroundStyle(.secondary)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(parts.joined(separator: ", "))
    .accessibilityIdentifier("results_counts")
  }

  /// The rows that offer their verb's example sentence: each verb's first right row, so that a
  /// right answer is rewarded and the quiz itself never pauses after one.
  private static func exampleRows(in quiz: Quiz) -> Set<Int> {
    var rows: Set<Int> = []
    var verbs: Set<String> = []
    for (index, answered) in quiz.answers.enumerated() where answered.result != .noMatch && quiz.questions.indices.contains(index) {
      let verb = quiz.questions[index].verb
      if !verbs.contains(verb), ExampleData.example(for: verb) != nil {
        verbs.insert(verb)
        rows.insert(index)
      }
    }
    return rows
  }

  @ViewBuilder
  private func exampleReveal(index: Int, verb: String) -> some View {
    if let example = ExampleData.example(for: verb) {
      let isOpen = openExamples.contains(index)
      Button {
        withAnimation(.snappy) {
          if isOpen {
            openExamples.remove(index)
          } else {
            openExamples.insert(index)
          }
        }
      } label: {
        // An HStack, not a Label, whose icon would sit apart from its title in a row.
        HStack(spacing: 4) {
          Image(systemName: isOpen ? "book.fill" : "book")
          Text(L.Verb.exampleUse)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color.customYellow)
        // A caption's height is no target, so the toggle reaches the 44-point minimum.
        .frame(minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityHint(L.Results.exampleHint)
      .accessibilityAddTraits(isOpen ? .isSelected : [])
      .accessibilityIdentifier("results_example_\(index)")

      if isOpen {
        VStack(alignment: .leading, spacing: 4) {
          Text(spanish: example.es)
            .font(.callout)
            .fontDesign(.serif)
            .foregroundStyle(Color.customForeground)
          Text(example.en)
            .font(.caption)
            .foregroundStyle(.secondary)
          Text(example.provenance.attribution)
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .transition(.opacity)
      }
    }
  }

  private func resultRow(index: Int, question: QuizQuestion, offersExample: Bool) -> some View {
    let (verb, tense, person) = (question.verb, question.tense, question.personNumber)
    let answered = quiz.answers.indices.contains(index) ? quiz.answers[index] : nil
    let proposed = answered?.given ?? ""
    let correct = answered?.correct ?? ""
    let result = answered?.result ?? .noMatch
    let isRight = result != .noMatch
    let firstAttempt = result == .secondAttemptMatch ? answered?.firstAttempt : nil

    return HStack(alignment: .top, spacing: Layout.defaultSpacing) {
      Group {
        switch result {
        case .totalMatch:
          Image(systemName: "checkmark.circle.fill")
            .foregroundStyle(Color.customGreen)
        case .secondAttemptMatch:
          Image(systemName: "circle.lefthalf.filled")
            .foregroundStyle(Color.customYellow)
        case .noMatch:
          Image(systemName: "xmark.circle.fill")
            .foregroundStyle(Color.customRed)
        }
      }
      // Spoken in the row's label.
      .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 2) {
        VStack(alignment: .leading, spacing: 2) {
          // Name the Form's row shows its prompt, since the verb and cell are what it asked for.
          if let recognition = question.recognition {
            ConjugationText(form: recognition.prompt)
              .font(.headline)
          } else {
            Text(ReflexivePronoun.citationForm(of: verb).lowercased())
              .font(.headline)
              .fontDesign(.serif)
              .foregroundStyle(Color.customYellow)
            Text(verbatim: person == .none ? Self.tenseName(of: question) : "\(Self.tenseName(of: question)), \(person.shortDisplayName)")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          if question.isReask {
            // An HStack, not a Label, whose icon would sit apart from its title in a row.
            HStack(spacing: 4) {
              Image(systemName: "arrow.counterclockwise")
              Text(L.Quiz.askedAgain)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.customYellow)
          }

          HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(L.Results.yourAnswerLabel).font(.caption).foregroundStyle(.secondary)
            Text(spanish: Self.shownAnswer(proposed, of: question))
              .fixedSize(horizontal: false, vertical: true)
              .font(.callout)
              .foregroundStyle(isRight ? Color.customForeground : Color.customBlue)
          }
          if let firstAttempt {
            HStack(spacing: 4) {
              Text(L.Results.firstTryLabel).font(.caption).foregroundStyle(Color.customYellow)
              Text(spanish: Self.shownAnswer(firstAttempt, of: question))
                .font(.callout)
                .foregroundStyle(Color.customYellow)
            }
          }
          if !isRight, let recognition = question.recognition {
            VStack(alignment: .leading, spacing: 2) {
              Text(L.Results.correctAnswerLabel).font(.caption).foregroundStyle(.secondary)
              ForEach(recognition.answerLines, id: \.self) { line in
                Text(spanish: line)
                  .font(.callout)
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
          } else if !isRight, question.choice != nil {
            // The right sentence, as the chosen one is shown: a choice was of sentences, not forms.
            HStack(alignment: .firstTextBaseline, spacing: 4) {
              Text(L.Results.correctAnswerLabel).font(.caption).foregroundStyle(.secondary)
              Text(spanish: correct)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            }
          } else if !isRight {
            HStack(spacing: 4) {
              Text(L.Results.correctAnswerLabel).font(.caption).foregroundStyle(.secondary)
              ConjugationText(form: correct).font(.callout)
            }
          }
        }
        // One element, read as a sentence, rather than six that read the symbol's name.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.spokenRow(question: question, result: result, proposed: proposed, firstAttempt: firstAttempt, correct: correct)))
        .accessibilityIdentifier("results_row_\(index)")

        if offersExample {
          exampleReveal(index: index, verb: verb)
        }
      }

      Spacer()
    }
    .padding(.vertical, Layout.defaultSpacing)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  /// A sentence's row names the tense as its card did, either imperfect subjunctive taken.
  private static func tenseName(of question: QuizQuestion) -> String {
    switch question.kind {
    case .sentence, .choice:
      return question.tense.sentenceDisplayName
    case .typed, .recognition:
      return question.tense.displayName
    }
  }

  /// A recognition answer keeps its tense's capitals, "ser · Pretérito (yo)", and a choice its
  /// sentence's. The same for a first attempt, which a choice never has.
  private static func shownAnswer(_ answer: String, of question: QuizQuestion) -> String {
    switch question.kind {
    case .typed, .sentence:
      return answer.lowercased()
    case .recognition, .choice:
      return answer
    }
  }

  /// "hablar, presente de indicativo, yo. Correct. Your answer: hablo.", the prompt and the
  /// answers read in Spanish and the rest in the device's language.
  static func spokenRow(question: QuizQuestion, result: ConjugationResult, proposed: String, firstAttempt: String?, correct: String) -> AttributedString {
    let prompt: String
    if let recognition = question.recognition {
      prompt = ConjugationText.plain(recognition.prompt)
    } else {
      let cell = ConjugationCell(tense: question.tense, personNumber: question.personNumber)
      let parts = [ReflexivePronoun.citationForm(of: question.verb).lowercased(), tenseName(of: question), MatchedForm.personName(of: cell)]
      prompt = parts.compactMap { $0 }.joined(separator: ", ")
    }
    var sentences = [SpanishMarks.mark(prompt + ".")]
    switch result {
    case .totalMatch:
      sentences.append(L.Results.spokenCorrect)
    case .secondAttemptMatch:
      sentences.append(L.Results.spokenSecondTry)
    case .noMatch:
      sentences.append(L.Quiz.incorrect)
    }
    if question.isReask {
      sentences.append(L.Results.spokenAskedAgain)
    }
    sentences.append(L.Results.spokenYourAnswer(SpanishMarks.mark(spokenAnswer(shownAnswer(proposed, of: question), of: question))))
    if let firstAttempt {
      sentences.append(L.Results.spokenFirstTry(SpanishMarks.mark(spokenAnswer(shownAnswer(firstAttempt, of: question), of: question))))
    }
    if result == .noMatch {
      let right: String
      if let recognition = question.recognition {
        right = recognition.answerLines.map(QuizCorrectionView.spokenRecognitionLine).joined(separator: "; ")
      } else if question.choice != nil {
        right = correct
      } else {
        right = ConjugationText.plain(correct)
      }
      sentences.append(L.Results.spokenCorrectAnswer(SpanishMarks.mark(right)))
    }
    return SpanishMarks.spoken(sentences.joined(separator: " "))
  }

  /// A recognition answer read as a list, "ser, Pretérito, yo", rather than with its middle dot.
  private static func spokenAnswer(_ answer: String, of question: QuizQuestion) -> String {
    question.recognition == nil ? answer : QuizCorrectionView.spokenRecognitionLine(answer)
  }
}

/// A challenge's outcomes as circles in the results' colors, rather than the shared text's emoji,
/// which the iOS 26 simulator draws as empty boxes.
struct ChallengeDots: View {
  let outcomes: [DailyChallenge.Outcome]
  var size: CGFloat = 12

  var body: some View {
    HStack(spacing: size / 2) {
      ForEach(Array(outcomes.enumerated()), id: \.offset) { _, outcome in
        Circle()
          .fill(outcome.color)
          .frame(width: size, height: size)
      }
    }
  }
}

private extension DailyChallenge.Outcome {
  var color: Color {
    switch self {
    case .right:
      return .customGreen
    case .secondTry:
      return .customYellow
    case .wrong:
      return .customRed
    }
  }
}
