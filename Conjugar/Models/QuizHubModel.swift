//
//  QuizHubModel.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// What the Quiz tab's hub shows below Start: the rows of the practice and exercise sections, the
/// level's best, and the last result, each computed at one date from the practice store, the
/// settings, and the tab's quiz. The rules a row follows (Review off at 0, the Speed Round locked
/// below five mastered items, a taken challenge offering Share) are here rather than in the view,
/// so that they can be tested, and the hub redraws from a new date when the day changes.
struct QuizHubModel {
  /// What a tap on a row does. A row without one only explains why it is empty.
  enum Action: Equatable {
    case start(QuizScope)
    case shareChallenge(DailyChallengeResult)
    case openMastery
    case openModelPractice

    /// Whether the row pushes a list rather than starting a session, which its chevron says.
    var opensList: Bool {
      switch self {
      case .openMastery, .openModelPractice:
        return true
      case .start, .shareChallenge:
        return false
      }
    }
  }

  /// A way to practice: a symbol, a name, and how many questions wait or why none do.
  struct Row: Identifiable, Equatable {
    let title: String
    let detail: String
    let systemImage: String
    let hint: String
    /// The row's accessibility identifier, which the screenshot driver and the tests find it by.
    let id: String
    /// A taken challenge's dots, under the detail.
    var outcomes: [DailyChallenge.Outcome]?
    /// What VoiceOver reads in place of the detail and the dots.
    var accessibilityDetail: String?
    /// The symbol at the row's end in place of the play symbol.
    var trailingSystemImage: String?
    let action: Action?
  }

  let date: Date
  let dailySession: Row
  let challenge: Row
  /// Review, then Practice My Mistakes.
  let recordSessions: [Row]
  let mastery: Row
  let lastResult: LastQuizResult?
  let verbEssentials: Row
  let modelPractice: Row
  let recognition: Row
  let sentences: Row
  let speedRound: Row
  /// The best ranked score at the learner's level, which All Verbs shows under Start.
  let levelBest: Int?

  /// `quiz` must draw from `practice` and `settings`, as the tab's quiz draws from `Current`'s.
  init(quiz: Quiz, practice: PracticeStore, settings: Settings, date: Date) {
    self.date = date
    let level = settings.quizLevel

    let streak = practice.streakStatus(at: date)
    dailySession = Row(
      title: L.DailySession.title,
      detail: streak.hubDetail,
      systemImage: streak.length > 0 ? "flame.fill" : "calendar",
      hint: L.DailySession.startHint,
      id: "quiz_daily",
      action: .start(.daily())
    )

    challenge = Self.challengeRow(practice: practice, settings: settings, date: date)

    recordSessions = QuizRecordSession.allCases.map { session in
      let count = quiz.askableCount(for: session, at: date)
      return Row(
        title: session.title,
        detail: session.detail(count: count, daysUntilNextDue: quiz.daysUntilNextReview(at: date)),
        systemImage: session.systemImage,
        hint: session.hint,
        id: session.identifier,
        action: count > 0 ? .start(.recordSession(session)) : nil
      )
    }

    let masteryTable = Mastery(
      level: level,
      record: practice.record,
      secondSingular: settings.secondSingularQuiz == .tu ? .secondSingularTú : .secondSingularVos,
      region: settings.region
    )
    mastery = Row(
      title: L.Mastery.title,
      detail: L.Mastery.hubSummary(
        masteredPatterns: masteryTable.masteredPatternCount,
        patterns: masteryTable.patternCount,
        masteredVerbs: masteryTable.masteredVerbCount,
        verbs: masteryTable.verbCount
      ),
      systemImage: "circle.grid.3x3.fill",
      hint: L.Mastery.hubHint,
      id: "quiz_mastery",
      action: .openMastery
    )

    lastResult = practice.lastResult

    verbEssentials = Row(
      title: L.VerbEssentials.title,
      detail: L.VerbEssentials.description,
      systemImage: "square.stack.3d.up.fill",
      hint: L.VerbEssentials.startHint,
      id: "quiz_verb_essentials",
      action: .start(.verbEssentials())
    )

    modelPractice = Row(
      title: L.ModelPractice.title,
      detail: L.ModelPractice.hubDescription,
      systemImage: "square.grid.3x3.square",
      hint: L.ModelPractice.hubHint,
      id: "quiz_model_practice",
      action: .openModelPractice
    )

    recognition = Row(
      title: L.Recognition.title,
      detail: L.Recognition.description,
      systemImage: "text.magnifyingglass",
      hint: L.Recognition.startHint,
      id: "quiz_recognition",
      action: .start(.recognition())
    )

    let hasSentences = !GapSentences.askable(at: level).isEmpty
    sentences = Row(
      title: L.Sentences.title,
      detail: hasSentences ? L.Sentences.description : L.Sentences.noneAtLevel,
      systemImage: "character.cursor.ibeam",
      hint: L.Sentences.startHint,
      id: "quiz_sentences",
      action: hasSentences ? .start(.sentences()) : nil
    )

    let masteredCount = quiz.speedRoundItems().count
    let opensSpeedRound = masteredCount >= SpeedRound.minimumMasteredCount
    speedRound = Row(
      title: L.SpeedRound.title,
      detail: opensSpeedRound
        ? practice.speedRoundBest.map { L.SpeedRound.descriptionWithBest($0) } ?? L.SpeedRound.description
        : L.SpeedRound.locked(needed: SpeedRound.minimumMasteredCount, mastered: masteredCount),
      systemImage: "bolt.fill",
      hint: L.SpeedRound.startHint,
      id: "quiz_speed_round",
      action: opensSpeedRound ? .start(.speedRound()) : nil
    )

    levelBest = practice.levelBest(at: level)
  }

  /// Today's challenge at the learner's level and region, which starts it, or, once it is taken,
  /// shows its result and shares it. The tab asks for it again at the tap, so that a hub drawn
  /// before midnight starts the new day's challenge.
  static func challengeRow(practice: PracticeStore, settings: Settings, date: Date) -> Row {
    let key = DailyChallenge.Key(date: date, level: settings.quizLevel, region: settings.region)
    guard let result = practice.challengeResult(for: key) else {
      return Row(
        title: L.DailyChallenge.title,
        detail: L.DailyChallenge.description,
        systemImage: "flag.2.crossed",
        hint: L.DailyChallenge.startHint,
        id: "quiz_challenge",
        action: .start(.challenge(key))
      )
    }
    return Row(
      title: L.DailyChallenge.title,
      detail: L.DailyChallenge.doneToday(result.pointsLine),
      systemImage: "flag.2.crossed.fill",
      hint: L.DailyChallenge.shareHint,
      id: "quiz_challenge_share",
      outcomes: result.outcomes,
      accessibilityDetail: L.DailyChallenge.doneToday(result.spokenSummary),
      trailingSystemImage: "arrowshape.turn.up.right.circle.fill",
      action: .shareChallenge(result)
    )
  }

  /// Whole days from the last result to `date`, which the hub says as "today" or "yesterday". A
  /// clock set back would otherwise make the last quiz tomorrow's.
  func daysSinceLastResult(in calendar: Calendar = .current) -> Int? {
    guard let lastResult else {
      return nil
    }
    return CalendarDay.daysBetween(lastResult.date, and: date, in: calendar).map { max($0, 0) }
  }
}

/// What a record session's row on the Quiz tab says and shows.
extension QuizRecordSession {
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
