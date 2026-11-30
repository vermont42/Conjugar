//
//  Quiz.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/17/17.
//  Copyright © 2017 Josh Adams. All rights reserved.
//

import Foundation
import Observation
import os
import TipKit

nonisolated private let quizLogger = Logger(subsystem: "com.racecondition.Conjugar", category: "Quiz")

/// Lets `Quiz` hold whichever generator it was given.
private struct AnyRandomNumberGenerator: RandomNumberGenerator {
  private var base: any RandomNumberGenerator

  init(_ base: any RandomNumberGenerator) {
    self.base = base
  }

  mutating func next() -> UInt64 {
    base.next()
  }
}

@MainActor
@Observable
class Quiz {
  private(set) var quizState: QuizState = .notStarted
  /// The seconds spent answering, across the session's rounds, measured by `now` and refreshed
  /// by `refreshClock()`. It counts whether or not the quiz clock shows it, time away from the app
  /// included, and stops while a correction holds the question.
  private(set) var elapsedTime: Int = 0
  /// Whether a Speed Round ended because its minute was up, which the view, not having answered
  /// anything, learns only from the change.
  private(set) var isSpeedRoundTimeUp = false
  private(set) var currentQuestionIndex = 0
  /// The rounds the session has begun: 1, then 2 after Ten More.
  private(set) var roundCount = 0
  private(set) var lastRegion: Region = .spain
  private(set) var lastLevel: QuizLevel = .initial
  /// What each answer gave and what was right, as the results show them: a typed form, Name the
  /// Form's summary and prompt, or a choice's chosen and right sentences.
  private(set) var proposedAnswers: [String] = []
  private(set) var correctAnswers: [String] = []
  /// Each answered question's grade, as `process(proposedAnswer:)` gave it. The results screen
  /// reads these rather than regrading, because a reflexive-only verb accepts two answers and
  /// `correctAnswers` holds only the one shown.
  private(set) var results: [ConjugationResult] = []
  /// Each answered question's first attempt when it earned a second, a slip or an error the quiz
  /// named, else nil.
  private(set) var firstAttempts: [String?] = []
  /// The first attempt that the question on screen waits on for its second: a slip, or an
  /// error that `firstAttemptDiagnosis` names. A question gets one more attempt at most, so a
  /// second slip goes to the correction.
  private(set) var firstAttempt: String?
  /// What was wrong with `firstAttempt`, when the engine can say. Nil for a slip.
  private(set) var firstAttemptDiagnosis: AnswerDiagnosis?
  /// Which parts of a Name the Form question's first attempt were wrong, while it waits for its
  /// second.
  private(set) var firstAttemptRecognition: RecognitionGrade?
  /// The current spelling of the last answer when it was right in a retired one. See
  /// `QuizQuestion.currentSpelling(of:)`.
  private(set) var lastCurrentSpelling: String?
  /// The correction of a wrong answer, which holds the quiz on its question, with the clock
  /// stopped, until `continueAfterCorrection()`. A right answer advances at once.
  private(set) var correction: QuizCorrection?
  /// The sentence chosen in a choice question, which holds the card, right or wrong, with its
  /// reason and the clock stopped, until `continueAfterCorrection()`: a choice of two can be a
  /// lucky guess, and the reason is the lesson.
  private(set) var chosenOption: Int?
  /// A Speed Round's last question when it was missed, whose right answer shows under the next,
  /// since the round does not stop for a correction.
  private(set) var speedRoundMiss: Question?
  /// The best a finished Speed Round had to beat. Nil when there was none.
  private(set) var speedRoundPreviousBest: Int?
  /// Whether the finished Speed Round set a new personal best.
  private(set) var isNewSpeedRoundBest = false
  /// The streak a finished daily session left, which its results show. Nil for any other quiz.
  private(set) var dailyStreakStatus: DailyStreak.Status?
  /// A challenge's result as it stands, kept from its first answer, which its results show and
  /// share. Nil before that answer and for any other quiz.
  private(set) var challengeResult: DailyChallengeResult?
  /// The best at its level that a ranked session's first round had to beat, read as the round
  /// finished. Nil when there was none, or the round was not ranked.
  private(set) var levelPreviousBest: Int?
  /// Whether a ranked session's first round set a new best at its level.
  private(set) var isNewLevelBest = false
  private(set) var questions: [Question] = []
  /// What the quiz under way, or last finished, asks about. See `QuizScope`.
  private(set) var scope = QuizScope.allVerbs
  /// Refreshes `elapsedTime` while the clock runs. It measures nothing: a timer does not fire in a
  /// suspended app, so the time is read from `now`.
  @ObservationIgnored private var timer: Timer?
  /// When the clock last started, nil while it is stopped.
  @ObservationIgnored private var clockStart: Date?
  /// The time counted in the session's earlier stretches of the clock, before `clockStart`.
  @ObservationIgnored private var countedTime: TimeInterval = 0
  /// When a Speed Round's minute is up. Nil for any other quiz.
  @ObservationIgnored private var speedRoundDeadline: Date?
  private let settings: Settings
  private let gameCenter: GameCenter
  /// Nil reads `Current.practice`, which a world's quiz cannot be handed as the world is built.
  @ObservationIgnored private let practiceStore: PracticeStore?
  /// Nil reads `Current.reminderScheduler`, as `practiceStore` reads `Current.practice`.
  @ObservationIgnored private let reminderSchedulerOverride: ReminderScheduler?
  /// The clock that every read and write of the practice record goes by, with the session's
  /// duration and the results' date, which tests set to other days.
  @ObservationIgnored private let now: () -> Date
  @ObservationIgnored private var personRotation: [DisplayTense: Int] = [:]
  /// Every random choice a quiz makes, so that a seed draws the same quiz in every process.
  @ObservationIgnored private var generator: AnyRandomNumberGenerator
  /// False leaves the order of a quiz's questions unshuffled and draws from a fixed seed, for
  /// tests and UI tests. A quiz made for a verb page's sheet copies it from `Current.quiz`.
  let shouldShuffle: Bool
  /// Whether this quiz started the Live Activity, which is one for the whole app. A quiz that did
  /// not, such as Test Me's in a sheet, must not update or end the tab's.
  @ObservationIgnored private var hasLiveActivity = false
  /// When the session began, for the duration that `quitQuiz` and `completeQuiz` send.
  @ObservationIgnored private var startDate = Date.distantPast
  /// Names this quiz's entry in `QuizAbandonment`, since a quiz in a sheet can run beside the
  /// Quiz tab's.
  @ObservationIgnored let abandonmentID = UUID().uuidString

  typealias Question = QuizQuestion

  /// How many questions after a wrong answer its re-ask comes, or sooner at the round's end.
  static let reaskGap = 3

  /// The questions the session's rounds have asked, re-asks not counted: 10, then 20 after Ten
  /// More, or 3 on a verb's page.
  var questionCount: Int {
    questions.filter { !$0.isReask }.count
  }

  /// The points the answer to the question at `index` earned: a re-ask's right answer earns half,
  /// on either attempt.
  func points(at index: Int) -> Int {
    guard results.indices.contains(index) else {
      return 0
    }
    let points = results[index].rawValue
    return questions[index].isReask ? min(points, ConjugationResult.secondAttemptMatch.rawValue) : points
  }

  var score: Int {
    results.indices.reduce(0) { $0 + points(at: $1) }
  }

  /// The seconds a Speed Round has left.
  var speedRoundSecondsLeft: Int {
    max(SpeedRound.duration - elapsedTime, 0)
  }

  /// The mastered items a Speed Round can ask now, which the Quiz tab counts before it opens.
  func speedRoundItems() -> [PracticeItem] {
    #if DEBUG
    if Quiz.fixtureRun == .speedRound {
      return Quiz.speedRoundFixtureItems.filter { QuizDraw.canAsk($0, asks: settingsAllow) }
    }
    #endif
    return SpeedRound.masteredItems(in: practice.record, asks: settingsAllow)
  }

  /// The most `score` could be once every question asked so far is answered.
  var maximumScore: Int {
    questions.reduce(0) { $0 + ($1.isReask ? ConjugationResult.secondAttemptMatch.rawValue : ConjugationResult.totalMatch.rawValue) }
  }

  /// The score of the first round's questions, re-asks not counted, which is all that a ranked
  /// session posts.
  var firstRoundScore: Int {
    questions.indices
      .filter { !questions[$0].isReask }
      .prefix(scope.questionCount)
      .reduce(0) { $0 + points(at: $1) }
  }

  /// Whether the round under way, or just finished, is a ranked session's first, the only round
  /// whose score is posted or sent.
  var isRankedRound: Bool {
    scope.isRanked && roundCount == 1
  }

  /// Right on the first attempt, re-asks not counted. A right second attempt is counted apart,
  /// in `secondAttemptCount`.
  var correctCount: Int {
    results.indices.filter { !questions[$0].isReask && results[$0] == .totalMatch }.count
  }

  /// The re-asks the session has asked.
  var reaskCount: Int {
    questions.filter(\.isReask).count
  }

  /// The re-asks answered right, on either attempt.
  var reaskCorrectCount: Int {
    results.indices.filter { questions[$0].isReask && results[$0] != .noMatch }.count
  }

  /// The question reached, re-asks not counted, which `quitQuiz` and `abandonQuiz` send. A re-ask
  /// is inserted only after a wrong answer, so a position that counted re-asks would tell how many
  /// answers were wrong, and no signal says how well a learner did.
  var questionReached: Int {
    questions.prefix(currentQuestionIndex + 1).filter { !$0.isReask }.count
  }

  /// The band of time since the session began, wall-clock, so a stay in the background counts.
  var durationBand: String {
    AnalyticsBand.quizDuration(now().timeIntervalSince(startDate))
  }

  /// Whether the results offer Ten More: a finished round of a scope that continues. A quiz over
  /// chosen verbs continues only while they hold a question the session has not asked, so a
  /// collection over one verb's model, whose first round asked all it has, offers none. A Review or
  /// My Mistakes session continues only while the record holds an item it can ask that the
  /// session has not asked.
  var canContinue: Bool {
    guard quizState == .finished, scope.continues, !questions.isEmpty else {
      return false
    }
    if let verbs = scope.verbs, !scope.isVerbEssentials {
      return hasUnaskedQuestion(verbs: verbs, pool: scope.pool(level: lastLevel), asked: Set(questions.map(\.key)))
    }
    guard let session = scope.recordSession else {
      return true
    }
    let asked = askedItemKeys(in: questions)
    return session.items(from: practice, at: now()).contains { !asked.contains($0.key) && sessionAsks($0, allows: sessionAllows) }
  }

  /// How many of a Review's or My Mistakes' items the settings let a session ask, which the Quiz
  /// tab shows before it starts.
  func askableCount(for session: QuizRecordSession) -> Int {
    session.items(from: practice, at: now()).filter { sessionAsks($0, allows: settingsAllow) }.count
  }

  /// Whole days until an item a Review could ask falls due, 1 for tomorrow, which the Review row
  /// says while nothing is due. Nil when nothing it could ask waits, such as a vosotros pattern
  /// missed in Spain by a learner now in Latin America.
  func daysUntilNextReview() -> Int? {
    practice.daysUntilNextDue(at: now()) { [self] item in sessionAsks(item, allows: settingsAllow) }
  }

  /// Whether a Review or My Mistakes session would ask the item, as `QuizDraw.sessionQuestions`
  /// draws it: beyond the level's tenses and band, in the cells the settings allow.
  private func sessionAsks(_ item: PracticeItem, allows: (ConjugationCell) -> Bool) -> Bool {
    QuizDraw.recordAsks(item, asks: allows, recordedVerbBand: nil, missedCell: practice.missedCell(of: item))
  }

  /// The record's items the questions exercise, which a record session's Ten More skips.
  private func askedItemKeys(in questions: [Question]) -> Set<String> {
    Set(questions.compactMap { PracticeItem.exercised(by: $0)?.key })
  }

  var verb: String {
    if questions.count > 0 {
      return questions[currentQuestionIndex].verb
    } else {
      return ""
    }
  }

  var tense: DisplayTense {
    if questions.count > 0 {
      return questions[currentQuestionIndex].tense
    } else {
      return .infinitivo
    }
  }

  /// The question on screen, or nil before a quiz has questions.
  var currentQuestion: Question? {
    questions.indices.contains(currentQuestionIndex) ? questions[currentQuestionIndex] : nil
  }

  var currentPersonNumber: DisplayPersonNumber {
    if questions.count > 0 {
      return questions[currentQuestionIndex].personNumber
    } else {
      return .none
    }
  }

  /// A `randomSource` makes every draw follow it. Without one, a shuffling quiz draws from the
  /// system's generator and any other from a fixed seed.
  init(
    settings: Settings,
    gameCenter: GameCenter,
    shouldShuffle: Bool = true,
    randomSource: (any RandomNumberGenerator)? = nil,
    practice: PracticeStore? = nil,
    reminderScheduler: ReminderScheduler? = nil,
    now: @escaping () -> Date = Date.init
  ) {
    self.settings = settings
    self.gameCenter = gameCenter
    practiceStore = practice
    reminderSchedulerOverride = reminderScheduler
    self.now = now
    self.shouldShuffle = shouldShuffle
    if let randomSource {
      generator = AnyRandomNumberGenerator(randomSource)
    } else if shouldShuffle {
      generator = AnyRandomNumberGenerator(SystemRandomNumberGenerator())
    } else {
      generator = AnyRandomNumberGenerator(SplitMix64(seed: 0))
    }
  }

  /// Build the scope's questions at the learner's level, or at a practice set's, and start the
  /// clock. The default scope, every verb, is the Quiz tab's quiz. A scope whose verbs give no
  /// question (an empty My Verbs, or chosen tenses that none of its verbs has) starts nothing,
  /// leaves the quiz as it was, and returns false. So does a challenge already taken, since a
  /// challenge is taken once.
  @discardableResult
  func start(scope: QuizScope = .allVerbs) -> Bool {
    if let challenge = scope.challenge, practice.challengeResult(for: challenge) != nil {
      return false
    }
    // The hub opens a Speed Round only from this many mastered items, and so does a start from
    // anywhere else.
    if scope.isSpeedRound, speedRoundItems().count < SpeedRound.minimumMasteredCount {
      return false
    }
    let region = scope.challenge?.region ?? settings.region
    let level = scope.level ?? settings.quizLevel
    #if DEBUG
    if let fixture = Quiz.fixtureRun, scope.verbs == nil, scope.custom == nil, fixture.standsIn(for: scope) {
      self.scope = scope
      lastRegion = region
      lastLevel = level
      clearAnswers()
      switch fixture {
      case .screenshot:
        startScreenshotFixture()
      case .grading:
        questions = Quiz.gradingFixture
        beginQuiz()
      case .frames:
        questions = Quiz.framesFixture
        beginQuiz()
      case .corrections:
        questions = Quiz.correctionsFixture
        beginQuiz()
      case .slips:
        questions = Quiz.slipsFixture
        beginQuiz()
      case .diagnoses:
        questions = Quiz.diagnosesFixture
        beginQuiz()
      case .essentials:
        questions = Quiz.essentialsFixture
        beginQuiz()
      case .recognition:
        questions = recognitionFixture()
        beginQuiz()
      case .sentences:
        questions = sentencesFixture()
        beginQuiz()
      case .choices:
        questions = choicesFixture()
        beginQuiz()
      case .speedRound:
        // Not reached: the Speed Round's fixture stands in for no scope (`standsIn(for:)`).
        break
      }
      return true
    }
    #endif
    let previousRegion = lastRegion
    let previousLevel = lastLevel
    // `personNumber(for:)` reads the region and the level, so they are set before the draw.
    lastRegion = region
    lastLevel = level
    let drawn = drawRound(scope)
    guard !drawn.isEmpty else {
      lastRegion = previousRegion
      lastLevel = previousLevel
      return false
    }
    self.scope = scope
    clearAnswers()
    questions = drawn
    beginQuiz()
    return true
  }

  private func clearAnswers() {
    questions.removeAll()
    proposedAnswers.removeAll()
    correctAnswers.removeAll()
    results.removeAll()
    firstAttempts.removeAll()
    speedRoundMiss = nil
    speedRoundPreviousBest = nil
    isNewSpeedRoundBest = false
    isSpeedRoundTimeUp = false
    dailyStreakStatus = nil
    challengeResult = nil
    levelPreviousBest = nil
    isNewLevelBest = false
  }

  /// Where each answer is recorded and the due items come from.
  private var practice: PracticeStore {
    practiceStore ?? Current.practice
  }

  private var reminderScheduler: ReminderScheduler {
    reminderSchedulerOverride ?? Current.reminderScheduler
  }

  /// A round as asked: `draw(_:after:)`'s questions, shuffled where the scope shuffles, with the
  /// default quiz's choice between two sentences anywhere but first.
  private func drawRound(_ scope: QuizScope, after prior: [Question] = []) -> [Question] {
    var drawn = draw(scope, after: prior)
    if shouldShuffle, scope.shufflesQuestions {
      drawn.shuffle(using: &generator)
    }
    if let index = drawn.firstIndex(where: { $0.choice != nil }) {
      let choice = drawn.remove(at: index)
      drawn.insert(choice, at: QuizDraw.choicePosition(in: drawn.count, using: &generator))
    }
    return drawn
  }

  /// A choice the level asks in the session's region, the session's unasked ones first.
  private func choiceQuestion(after prior: [Question]) -> Question? {
    let region: ChoiceRegion = lastRegion == .spain ? .spain : .latinAmerica
    return QuizDraw.choice(
      from: ChoiceQuestions.askable(at: lastLevel, in: region),
      excluded: Set(prior.compactMap { $0.choice?.question.id }),
      secondSingular: secondSingular,
      using: &generator
    )?.quizQuestion
  }

  /// A round of the scope's questions at `lastLevel`, after the session's questions so far, none
  /// asked twice in the round. The default quiz's round is `QuizDraw.round`'s mix of ten, with one
  /// choice between two sentences from the second level up and, from Ten More on, up to three
  /// items the practice record says are due (`QuizDraw.dueQuestions`), so that every ranked round
  /// is the level's own mix; a quiz whose verbs or tenses were chosen asks only what was chosen; a
  /// Review or My Mistakes asks the record's items, beyond the level's tenses; Verb Essentials
  /// asks five verbs' key conjugations, of the band or of a model and the known models; a daily
  /// session is filled first from the due items the level asks and the band holds, then with the
  /// default quiz's draw; a challenge asks its key's five, the same on every device.
  private func draw(_ scope: QuizScope, after prior: [Question] = []) -> [Question] {
    if let challenge = scope.challenge {
      return DailyChallenge.questions(for: challenge, secondSingular: secondSingular)
    }
    if scope.isSpeedRound {
      return QuizDraw.speedRoundQuestions(
        for: speedRoundItems(),
        levelAsks: { [self] cell in lastLevel.asks(cell, secondSingular: secondSingular, region: lastRegion) },
        allows: sessionAllows,
        band: lastLevel.band,
        count: scope.questionCount,
        after: prior.last.flatMap(PracticeItem.exercised(by:)),
        using: &generator
      )
    }
    if scope.isSentences {
      return sentenceQuestions(count: scope.questionCount, after: prior)
    }
    if scope.isRecognition {
      return recognitionQuestions(count: scope.questionCount, pool: scope.pool(level: lastLevel), band: scope.band(level: lastLevel), after: prior)
    }
    if let session = scope.modelPractice {
      let verbs = ModelPractice.verbs(for: session, record: practice.record, asked: Set(prior.map(\.verb)), using: &generator)
      return VerbEssentials.steps(for: verbs, after: prior, allows: sessionAllows)
    }
    if scope.isVerbEssentials {
      let verbs = VerbEssentials.verbs(
        from: scope.verbs ?? VerbEssentials.pool(band: scope.band(level: lastLevel)),
        count: QuizScope.verbEssentialsVerbCount,
        asked: Set(prior.map(\.verb)),
        limitsCompounds: scope.verbs == nil,
        using: &generator
      )
      return VerbEssentials.steps(for: verbs, after: prior, allows: sessionAllows)
    }
    if let session = scope.recordSession {
      return QuizDraw.sessionQuestions(
        for: session.items(from: practice, at: now()),
        band: lastLevel.band,
        asks: sessionAllows,
        missedCell: practice.missedCell(of:),
        excluded: askedItemKeys(in: prior),
        limit: scope.questionCount,
        using: &generator
      )
    }
    let pool = scope.pool(level: lastLevel)
    if let verbs = scope.verbs {
      return scopedQuestions(verbs: verbs, count: scope.questionCount, pool: pool, after: prior)
    }
    let band = scope.band(level: lastLevel)
    let priorKeys = Set(prior.map(\.key))
    if scope.isDaily {
      let due = dueQuestions(band: band, limit: scope.questionCount, excluding: priorKeys)
      return mixedQuestions(count: scope.questionCount, pool: pool, band: band, placing: due, after: prior)
    }
    let choice = scope.mixesChoiceQuestions ? choiceQuestion(after: prior) : nil
    let due = scope.mixesDueItems && !prior.isEmpty ? dueQuestions(band: band, excluding: priorKeys) : []
    return mixedQuestions(count: scope.questionCount, pool: pool, band: band, placing: [choice].compactMap(\.self) + due, after: prior)
  }

  /// The due items the level asks, at most `limit`, none asked already in the session.
  private func dueQuestions(band: FrequencyBand?, limit: Int = QuizDraw.dueItemLimit, excluding asked: Set<QuizQuestion.Key>) -> [Question] {
    QuizDraw.dueQuestions(
      for: practice.dueItems(at: now()),
      band: band,
      asks: { [self] cell in lastLevel.asks(cell, secondSingular: secondSingular, region: lastRegion) },
      missedCell: practice.missedCell(of:),
      limit: limit,
      using: &generator
    )
    .filter { !asked.contains($0.key) }
  }

  /// The quiz over a band's verbs, the default quiz's over the level's: each question's tense
  /// drawn from the pool by weight and its person the next of the tense's rotation, then the
  /// verbs from the band, balanced, with `placed` among them (`QuizDraw.round`), and none that the
  /// session asked before while another fits.
  private func mixedQuestions(
    count: Int,
    pool: [QuizPoolEntry],
    band: FrequencyBand?,
    placing placed: [Question] = [],
    after prior: [Question] = []
  ) -> [Question] {
    var cells: [ConjugationCell] = []
    while cells.count < count, let entry = pool.weightedRandomElement(using: &generator) {
      cells.append(ConjugationCell(tense: entry.tense, personNumber: personNumber(for: entry)))
    }
    return QuizDraw.round(cells: cells, band: band, placing: placed, excluding: Set(prior.map(\.key)), using: &generator)
  }

  /// Name the Form's round: the default quiz's draw over the level's tenses and band, each cell's
  /// form the prompt. A form the session has shown already, by this cell or another (hablamos is
  /// the presente and the pretérito), is drawn again, so that no prompt repeats while others remain.
  private func recognitionQuestions(count: Int, pool: [QuizPoolEntry], band: FrequencyBand?, after prior: [Question]) -> [Question] {
    let choices = recognitionChoices(pool: pool)
    var shown = Set(prior.compactMap { $0.recognition?.prompt.lowercased() })
    var questions: [Question] = []
    var attempts = 0
    while questions.count < count, attempts < Self.recognitionDrawAttempts {
      attempts += 1
      for drawn in mixedQuestions(count: count - questions.count, pool: pool, band: band, after: prior + questions) {
        guard
          let question = QuizQuestion.recognition(drawn.verb, drawn.tense, drawn.personNumber, choices: choices),
          let prompt = question.recognition?.prompt.lowercased(),
          !shown.contains(prompt)
        else {
          continue
        }
        shown.insert(prompt)
        questions.append(question)
      }
    }
    return questions
  }

  /// Complete the Sentence's round: the sentences of the level's band and tenses, the session's
  /// unasked ones first (`QuizDraw.sentences`), each asked in the learner's tú or vos.
  private func sentenceQuestions(count: Int, after prior: [Question]) -> [Question] {
    let asked = Set(prior.compactMap { $0.sentence?.id })
    return QuizDraw.sentences(from: GapSentences.askable(at: lastLevel), count: count, excluded: asked, using: &generator)
      .compactMap { QuizQuestion.sentence($0, secondSingular: secondSingular) }
      .filter { sessionAllows(ConjugationCell(tense: $0.tense, personNumber: $0.personNumber)) }
  }

  /// The second person singular the settings ask.
  private var secondSingular: DisplayPersonNumber {
    settings.secondSingularQuiz == .tu ? .secondSingularTú : .secondSingularVos
  }

  /// How many draws a round of Name the Form makes before it settles for fewer questions, which
  /// only a pool too small to give ten distinct forms would need.
  private static let recognitionDrawAttempts = 5

  /// The tenses a level asks, mood by mood, each with the persons a quiz may ask in it, for Name
  /// the Form's chips.
  func recognitionChoices(pool: [QuizPoolEntry]) -> [RecognitionChoice] {
    RecognitionMood.tenseOrder.compactMap { tense in
      pool.first { $0.tense == tense }.map { entry in
        RecognitionChoice(tense: tense, personNumbers: personNumbers(for: entry).filter { $0 != .none })
      }
    }
  }

  /// Questions about the given verbs only, in the pool's tenses and never in a cell a verb lacks
  /// (a defective verb's) or vosotros in the Latin America region.
  ///
  /// A full-length quiz draws its tenses by weight as the tab's quiz does and puts the scope's
  /// verbs in them in turn. A tense that none of the verbs has is left out. A shorter quiz, such
  /// as Test Me's three questions, asks distinct cells in different tenses instead, one tense at a
  /// time, the heavier tenses likelier to come first.
  ///
  /// No round asks a question twice, so a scope of fewer distinct questions than the round's
  /// length, such as ser's model at Beginner, asks a shorter round of what it has. A later round
  /// passes the session's questions so far as `prior`, so that its verbs take turns with the
  /// earlier rounds' and it asks none of their questions until the scope has no other left.
  private func scopedQuestions(verbs: [String], count: Int, pool tensePool: [QuizPoolEntry], after prior: [Question]) -> [Question] {
    var pool = verbs.filter { VerbMap.shared.entry(for: $0) != nil }
    guard !pool.isEmpty, count > 0 else {
      return []
    }
    if shouldShuffle {
      pool.shuffle(using: &generator)
    }
    let priorKeys = Set(prior.map(\.key))
    var askedCounts: [String: Int] = [:]
    for question in prior where !question.isReask {
      askedCounts[question.verb, default: 0] += 1
    }
    var round: [Question] = []
    var roundKeys: Set<QuizQuestion.Key> = []
    var nextVerb = 0

    /// A verb that can be asked in a cell, not already asked there in this round nor, while
    /// `excludingPrior`, in the session; of those, the one asked least, then the next in turn. The
    /// turn passes to the verb after the one chosen, so a defective verb, which fits few cells,
    /// still gets its share of the cells it fits.
    func verb(for tense: DisplayTense, _ personNumber: DisplayPersonNumber, excludingPrior: Bool) -> String? {
      var best: (offset: Int, count: Int)?
      for offset in 0..<pool.count {
        let candidate = pool[(nextVerb + offset) % pool.count]
        let key = QuizQuestion.Key(verb: candidate, cell: ConjugationCell(tense: tense, personNumber: personNumber))
        guard !roundKeys.contains(key), !excludingPrior || !priorKeys.contains(key), Quiz.canAsk(candidate, tense, personNumber) else {
          continue
        }
        let count = askedCounts[candidate, default: 0]
        if let current = best, current.count <= count {
          continue
        }
        best = (offset, count)
      }
      guard let best else {
        return nil
      }
      let chosen = pool[(nextVerb + best.offset) % pool.count]
      nextVerb = (nextVerb + best.offset + 1) % pool.count
      return chosen
    }

    func ask(_ question: Question) {
      round.append(question)
      roundKeys.insert(question.key)
      askedCounts[question.verb, default: 0] += 1
    }

    if count >= QuizScope.roundLength {
      var entries = tensePool
      var excludingPrior = true
      while round.count < count {
        guard let entry = entries.weightedRandomElement(using: &generator) else {
          // Every tense has run out of questions the session has not asked: the rest of the round
          // asks earlier rounds' questions, or, should those run out too, the round is shorter.
          guard excludingPrior, !prior.isEmpty else {
            break
          }
          excludingPrior = false
          entries = tensePool
          continue
        }
        // The rotation's person first, then the tense's others, for a verb that lacks it.
        let first = personNumber(for: entry)
        let personNumbers = personNumbers(for: entry)
        let start = personNumbers.firstIndex(of: first) ?? 0
        var placed: Question?
        for personNumber in personNumbers[start...] + personNumbers[..<start] {
          if let chosen = verb(for: entry.tense, personNumber, excludingPrior: excludingPrior) {
            placed = QuizQuestion(chosen, entry.tense, personNumber)
            break
          }
        }
        if let placed {
          ask(placed)
        } else {
          entries.removeAll { $0 == entry }
        }
      }
      return round
    }

    let entries = shouldShuffle ? tensePool.weightedShuffled(using: &generator) : tensePool
    var cellsByTense: [[DisplayPersonNumber]] = entries.map { entry in
      let personNumbers = personNumbers(for: entry)
      return shouldShuffle ? personNumbers.shuffled(using: &generator) : personNumbers
    }
    var askedInRound = true
    while round.count < count, askedInRound {
      askedInRound = false
      for index in entries.indices where round.count < count {
        while !cellsByTense[index].isEmpty {
          let personNumber = cellsByTense[index].removeFirst()
          if let chosen = verb(for: entries[index].tense, personNumber, excludingPrior: true) {
            ask(QuizQuestion(chosen, entries[index].tense, personNumber))
            askedInRound = true
            break
          }
        }
      }
    }
    return round
  }

  /// Whether a custom quiz or a practice set would ask anything, at the level and in the region
  /// it would start in, so that Start is disabled with a line that says why rather than doing
  /// nothing: the presente de subjuntivo over abolir's model asks nothing, since none of its four
  /// verbs has a form there. A choice that leaves the verbs to a band always has a question. Stops
  /// at the first question it finds.
  func hasQuestion(in scope: QuizScope) -> Bool {
    guard scope.custom != nil, let verbs = scope.verbs else {
      return true
    }
    let level = scope.level ?? settings.quizLevel
    return scope.pool(level: level).contains { entry in
      Self.personNumbers(in: entry.tense, secondSingular: secondSingular, region: settings.region)
        .filter(entry.asks)
        .contains { personNumber in verbs.contains { Quiz.canAsk($0, entry.tense, personNumber) } }
    }
  }

  /// Whether a scope of chosen verbs has a question in its tenses that the session has not asked,
  /// which Ten More needs.
  private func hasUnaskedQuestion(verbs: [String], pool: [QuizPoolEntry], asked: Set<QuizQuestion.Key>) -> Bool {
    pool.contains { entry in
      personNumbers(for: entry).contains { personNumber in
        let cell = ConjugationCell(tense: entry.tense, personNumber: personNumber)
        return verbs.contains { !asked.contains(QuizQuestion.Key(verb: $0, cell: cell)) && Quiz.canAsk($0, entry.tense, personNumber) }
      }
    }
  }

  /// The persons a quiz may ask in a pool's tense: those of `personNumbers(in:region:)` that the
  /// entry asks. A custom quiz's pool is its own, so this reads the entry, not the level.
  private func personNumbers(for entry: QuizPoolEntry) -> [DisplayPersonNumber] {
    personNumbers(in: entry.tense, region: lastRegion).filter(entry.asks)
  }

  /// Whether the settings let a quiz ask the cell, whatever the level: a record session asks what
  /// the learner practiced, but in the learner's tú or vos and the session's region.
  func sessionAllows(_ cell: ConjugationCell) -> Bool {
    personNumbers(in: cell.tense, region: lastRegion).contains(cell.personNumber)
  }

  /// As `sessionAllows(_:)`, before a session, in the region a quiz would start in.
  private func settingsAllow(_ cell: ConjugationCell) -> Bool {
    personNumbers(in: cell.tense, region: settings.region).contains(cell.personNumber)
  }

  private func personNumbers(in tense: DisplayTense, region: Region) -> [DisplayPersonNumber] {
    Self.personNumbers(in: tense, secondSingular: secondSingular, region: region)
  }

  /// The persons a quiz may ask in a tense: tú or vos by the setting, no vosotros in the Latin
  /// America region, and no yo in a command.
  nonisolated static func personNumbers(in tense: DisplayTense, secondSingular: DisplayPersonNumber, region: Region) -> [DisplayPersonNumber] {
    if tense == .gerundio || tense == .participio {
      return [.none]
    }
    var personNumbers: [DisplayPersonNumber]
    switch tense {
    case .imperativoPositivo, .imperativoNegativo:
      personNumbers = [secondSingular, .thirdSingular, .firstPlural, .secondPlural, .thirdPlural]
    default:
      personNumbers = [.firstSingular, secondSingular, .thirdSingular, .firstPlural, .secondPlural, .thirdPlural]
    }
    if region == .latinAmerica {
      personNumbers.removeAll { $0 == .secondPlural }
    }
    return personNumbers
  }

  /// Whether the quiz asks the verb in the cell (`QuizDraw.asks(_:in:)`) and the engine gives it,
  /// which a defective verb's missing cells it does not.
  private static func canAsk(_ verb: String, _ tense: DisplayTense, _ personNumber: DisplayPersonNumber) -> Bool {
    guard QuizDraw.asks(verb, in: tense) else {
      return false
    }
    if case .success = TenseBridge.conjugate(infinitive: verb, tense: tense, personNumber: personNumber) {
      return true
    }
    return false
  }

  /// Whether the quiz waits on its question for the learner to continue.
  var isHeld: Bool {
    correction != nil || chosenOption != nil
  }

  /// Whether the question on screen takes a typed answer now: the quiz is under way, nothing
  /// holds the question, and the question is neither a choice, which is chosen, nor a Name the
  /// Form question, which `processRecognition(_:)` grades.
  var acceptsTypedAnswer: Bool {
    guard quizState == .inProgress, !isHeld, let question = currentQuestion else {
      return false
    }
    return question.choice == nil && question.recognition == nil
  }

  /// Whether the question on screen waits for a second attempt after a slip. The clock runs on,
  /// since the learner is still answering.
  var isAwaitingSecondAttempt: Bool {
    firstAttempt != nil
  }

  /// The line under the field while the question waits for its second attempt: the
  /// diagnosis's line, or "Almost!" after a slip.
  var secondAttemptPrompt: String {
    if let firstAttemptRecognition {
      return firstAttemptRecognition.line + " " + L.Quiz.tryOnceMore
    }
    guard let firstAttemptDiagnosis else {
      return L.Quiz.almost
    }
    return firstAttemptDiagnosis.line + " " + L.Quiz.tryOnceMore
  }

  /// `secondAttemptPrompt` as VoiceOver reads it, a diagnosis's Spanish in a Spanish voice.
  var spokenSecondAttemptPrompt: AttributedString {
    guard firstAttemptRecognition == nil, let firstAttemptDiagnosis else {
      return AttributedString(secondAttemptPrompt)
    }
    return firstAttemptDiagnosis.spokenLine + AttributedString(" " + L.Quiz.tryOnceMore)
  }

  /// The answers right on the second attempt, re-asks not counted, counted apart from
  /// `correctCount`.
  var secondAttemptCount: Int {
    results.indices.filter { !questions[$0].isReask && results[$0] == .secondAttemptMatch }.count
  }

  /// Whether the clock is counting, which it does only while a question waits for its answer.
  var isClockRunning: Bool {
    clockStart != nil
  }

  /// Reset the per-run counters and start the clock. Split out of `start()` so the
  /// screenshot fixture can build its own question list and then enter the quiz
  /// through exactly the same door.
  private func beginQuiz() {
    currentQuestionIndex = 0
    stopClock()
    elapsedTime = 0
    countedTime = 0
    roundCount = 1
    startDate = now()
    speedRoundDeadline = scope.isSpeedRound ? startDate.addingTimeInterval(TimeInterval(SpeedRound.duration)) : nil
    beginRound()
  }

  /// Ten More: another round in the same session, offered by the results. The score, the clock,
  /// and the questions so far carry on, and the new questions are a fresh draw at the session's
  /// level, so that every round has the mix of a quiz's first. Returns false, changing nothing,
  /// when the results offer no Ten More or the draw gives no question.
  @discardableResult
  func continueSession() -> Bool {
    guard canContinue else {
      return false
    }
    let drawn = drawRound(scope, after: questions)
    guard !drawn.isEmpty else {
      return false
    }
    currentQuestionIndex = questions.count
    questions += drawn
    roundCount += 1
    // Ten More's results count more than the ten questions the best measures.
    levelPreviousBest = nil
    isNewLevelBest = false
    beginRound()
    return true
  }

  /// Starts the clock, the Live Activity, and the record of progress for the round from
  /// `currentQuestionIndex`.
  private func beginRound() {
    correction = nil
    chosenOption = nil
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    lastCurrentSpelling = nil
    quizState = .inProgress
    startClock()
    // The Live Activity belongs to the tab's quiz. See `QuizScope.startsLiveActivity`.
    hasLiveActivity = scope.startsLiveActivity
    if hasLiveActivity {
      Current.liveActivities.start(level: lastLevel.rawValue, state: liveActivityState(isFinished: false))
    }
    recordProgress()
  }

  /// Grades the answer to the question on screen. A wrong first attempt whose error the engine
  /// can name (`QuizQuestion.diagnosis(of:)`), or that is a slip (`QuizQuestion.isSlip(_:)`),
  /// records nothing and returns nil, and the question waits for one more attempt with the clock
  /// running. The diagnosis comes first, since it says more than "Almost!". Any other answer is recorded: a right one advances at
  /// once, earning half its points on a second attempt, and a wrong one holds the question with
  /// its correction and stops the clock. An answer the question does not take now
  /// (`acceptsTypedAnswer`), or a second attempt the same as the first, as a double tap on Check
  /// sends, changes nothing and returns nil, so the question still waits on its second attempt.
  @discardableResult
  func process(proposedAnswer: String) -> ConjugationResult? {
    guard acceptsTypedAnswer else {
      return nil
    }
    if scope.isSpeedRound {
      return processSpeedRoundAnswer(proposedAnswer)
    }
    if let firstAttempt, AnswerSpelling.normalized(firstAttempt) == AnswerSpelling.normalized(proposedAnswer) {
      return nil
    }
    let question = questions[currentQuestionIndex]
    let correctAnswer: String
    let result: ConjugationResult
    if let answer = question.writtenAnswer {
      let isRight = question.grade(proposedAnswer) == .totalMatch
      if !isRight, firstAttempt == nil {
        if let diagnosis = question.diagnosis(of: proposedAnswer, askedTenses: askedTenses) {
          firstAttempt = proposedAnswer
          firstAttemptDiagnosis = diagnosis
          return nil
        }
        if question.isSlip(proposedAnswer, askedTenses: askedTenses) {
          firstAttempt = proposedAnswer
          return nil
        }
      }
      correctAnswer = answer
      if isRight {
        result = firstAttempt == nil ? .totalMatch : .secondAttemptMatch
      } else {
        result = .noMatch
      }
      lastCurrentSpelling = isRight ? question.currentSpelling(of: proposedAnswer) : nil
    } else {
      // A quiz slot should always conjugate, since every draw asks the engine first, but
      // degrade gracefully rather than crash a learner mid-quiz: log and score the question
      // as a miss.
      quizLogger.error("Could not conjugate quiz slot \(self.verb) / \(self.tense.displayName)")
      correctAnswer = ""
      result = .noMatch
      lastCurrentSpelling = nil
    }
    let answer = Self.practiceAnswer(result, isReask: question.isReask, wasDiagnosed: firstAttemptDiagnosis != nil)
    proposedAnswers.append(proposedAnswer)
    correctAnswers.append(correctAnswer)
    results.append(result)
    firstAttempts.append(firstAttempt)
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    // Recorded as it is given, so that a quiz quit after six questions has still practiced six.
    if !correctAnswer.isEmpty {
      practice.recordAnswer(to: question, answer, at: now())
    }
    keepChallengeResult()
    switch result {
    case .totalMatch, .secondAttemptMatch:
      advance()
    case .noMatch:
      stopClock()
      // A challenge asks nothing again, so that its results are the five questions it shares.
      let willBeReasked = !question.isReask && !scope.isChallenge
      if willBeReasked {
        let placement = Quiz.reaskPlacement(of: currentQuestionIndex, in: questions)
        questions.insert(question.reasked(inStep: placement.step), at: placement.position)
      }
      correction = QuizCorrection(
        difference: question.difference(from: proposedAnswer),
        diagnosis: question.diagnosis(of: proposedAnswer, askedTenses: askedTenses),
        willBeReasked: willBeReasked
      )
    }
    return result
  }

  /// The tenses the session asks: its pool at its level, and every tense its questions ask, a
  /// review's beyond the level included. An answer right but for its accents is not said to be a
  /// cell outside them (`QuizQuestion.diagnosis(of:askedTenses:)`).
  var askedTenses: Set<DisplayTense> {
    Set(scope.pool(level: lastLevel).map(\.tense)).union(questions.map(\.tense))
  }

  /// How a typed answer reached its result, for the practice record. A diagnosis's repair counts as
  /// wrong, even on a re-ask, since the quiz named the error. A re-ask's other right answers follow
  /// its answer shown three questions before, so they move nothing and leave the miss standing.
  static func practiceAnswer(_ result: ConjugationResult, isReask: Bool, wasDiagnosed: Bool) -> PracticeRecord.Answer {
    switch result {
    case .noMatch:
      return .wrong
    case .secondAttemptMatch where wasDiagnosed:
      return .repairedDiagnosis
    case _ where isReask:
      return .rightReask
    case .secondAttemptMatch:
      return .repairedSlip
    case .totalMatch:
      return .right
    }
  }

  /// A Speed Round's answer, which never holds the round: no second attempt, a slip counting as a
  /// miss; no correction or re-ask; and nothing recorded in the practice record. A miss's right
  /// answer shows under the next question.
  private func processSpeedRoundAnswer(_ proposedAnswer: String) -> ConjugationResult {
    let question = questions[currentQuestionIndex]
    let result = question.grade(proposedAnswer)
    lastCurrentSpelling = result == .totalMatch ? question.currentSpelling(of: proposedAnswer) : nil
    speedRoundMiss = result == .totalMatch ? nil : question
    proposedAnswers.append(proposedAnswer)
    correctAnswers.append(question.writtenAnswer ?? "")
    results.append(result)
    firstAttempts.append(nil)
    advance()
    return result
  }

  /// Grades the answer to a Name the Form question. A wrong first attempt with any part right
  /// records nothing and returns nil, and the question waits for one more attempt, whose line
  /// names what to check. Any other answer is recorded in the session but not in the practice
  /// record, since recognizing a form is no evidence of producing it: a right one advances, earning
  /// half its points on a second attempt, and a wrong one holds the question with its correction.
  /// An answer while the quiz is not under way, or while a correction holds the question, or a
  /// second attempt the same as the first, changes nothing and returns nil.
  @discardableResult
  func processRecognition(_ answer: RecognitionAnswer) -> ConjugationResult? {
    guard quizState == .inProgress, !isHeld, let question = currentQuestion, let recognition = question.recognition else {
      return nil
    }
    if firstAttempt == answer.summary {
      return nil
    }
    let grade = recognition.grade(answer)
    if grade.earnsSecondAttempt, firstAttempt == nil {
      firstAttempt = answer.summary
      firstAttemptRecognition = grade
      return nil
    }
    let result: ConjugationResult
    if grade.isCorrect {
      result = firstAttempt == nil ? .totalMatch : .secondAttemptMatch
    } else {
      result = .noMatch
    }
    lastCurrentSpelling = nil
    proposedAnswers.append(answer.summary)
    correctAnswers.append(recognition.prompt)
    results.append(result)
    firstAttempts.append(firstAttempt)
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    keepChallengeResult()
    switch result {
    case .totalMatch, .secondAttemptMatch:
      advance()
    case .noMatch:
      stopClock()
      // A challenge asks nothing again, so that its results are the five questions it shares.
      let willBeReasked = !question.isReask && !scope.isChallenge
      if willBeReasked {
        let placement = Quiz.reaskPlacement(of: currentQuestionIndex, in: questions)
        questions.insert(question.reasked(inStep: placement.step), at: placement.position)
      }
      let nearest = recognition.cells.map(\.verb).min {
        SpellingComparison.editDistance(Array(answer.typedInfinitive), Array($0)) < SpellingComparison.editDistance(Array(answer.typedInfinitive), Array($1))
      } ?? question.verb
      correction = QuizCorrection(
        difference: AnswerDifference.between(given: answer.typedInfinitive, expected: nearest),
        diagnosis: nil,
        willBeReasked: willBeReasked,
        recognitionAnswer: answer,
        recognitionGrade: grade
      )
    }
    return result
  }

  /// Records the choice of the sentence at `index` and holds the card with its reason, right or
  /// wrong. A right choice earns full points and a wrong one none, with no second attempt and no
  /// re-ask, since either would ask a choice of two whose answer is now known. Choosing is not
  /// producing a form, so the practice record is untouched.
  @discardableResult
  func submitChoice(_ index: Int) -> ConjugationResult? {
    guard
      quizState == .inProgress,
      !isHeld,
      let question = currentQuestion,
      let choice = question.choice,
      let chosen = choice.sentence(at: index),
      let right = choice.sentence(at: choice.rightIndex)
    else {
      return nil
    }
    let result: ConjugationResult = index == choice.rightIndex ? .totalMatch : .noMatch
    stopClock()
    lastCurrentSpelling = nil
    proposedAnswers.append(chosen)
    correctAnswers.append(right)
    results.append(result)
    firstAttempts.append(nil)
    chosenOption = index
    keepChallengeResult()
    return result
  }

  /// Leaves a held correction for the next question, or for the results after the last. Returns
  /// false, changing nothing, when nothing held the question.
  @discardableResult
  func continueAfterCorrection() -> Bool {
    guard quizState == .inProgress, isHeld else {
      return false
    }
    correction = nil
    chosenOption = nil
    advance()
    if quizState == .inProgress {
      startClock()
    }
    return true
  }

  private func advance() {
    // A Speed Round draws its next batch as it reaches the last question of this one.
    if scope.isSpeedRound, currentQuestionIndex + 1 >= questions.count - 1 {
      questions += draw(scope, after: questions)
    }
    if currentQuestionIndex < questions.count - 1 {
      currentQuestionIndex += 1
      if hasLiveActivity {
        Current.liveActivities.update(liveActivityState(isFinished: false))
      }
      recordProgress()
    } else if scope.isSpeedRound {
      finishSpeedRound()
    } else {
      finish()
    }
  }

  /// Time is up, or, should no mastered item remain askable, the questions are. The question on
  /// screen, unanswered, and the rest of the batch are dropped, so that the results list what was
  /// answered, and the right answers are measured against the best.
  private func finishSpeedRound() {
    questions = Array(questions.prefix(results.count))
    currentQuestionIndex = max(questions.count - 1, 0)
    speedRoundMiss = nil
    speedRoundPreviousBest = practice.speedRoundBest
    isNewSpeedRoundBest = practice.recordSpeedRound(correctCount: correctCount)
    finish()
  }

  private func finish() {
    stopClock()
    quizState = .finished
    clearProgress()
    // Unlocks the "Choose Your Level" tip, which is rule-gated on having
    // finished at least one quiz. Three questions on a verb's page are not one, and neither a
    // record session nor Verb Essentials asks by the level's tenses.
    if roundCount == 1, scope.continues || scope.isDaily, scope.recordSession == nil, !scope.isVerbEssentials {
      ChangeLevelTip.quizCompleted.sendDonation()
    }
    // A session counts for the day it began, so that one begun at 23:58 and finished at 00:02
    // keeps the day it was begun to keep.
    if scope.isDaily {
      dailyStreakStatus = practice.recordDailySession(at: startDate)
      // The day's reminder, once shown, has nothing more to remind of.
      reminderScheduler.removeDelivered([DailyReminderPlan.identifier(for: startDate, calendar: practice.calendar)])
      DailyReminderPlan.reschedule(with: reminderScheduler, settings: settings, practice: practice, now: now())
    }
    endLiveActivity()
    if isRankedRound {
      levelPreviousBest = practice.levelBest(at: lastLevel)
      isNewLevelBest = practice.recordRankedScore(firstRoundScore, level: lastLevel)
      gameCenter.submitScore(firstRoundScore, level: lastLevel)
    }
    practice.recordResult(LastQuizResult(quiz: self, date: now()))
    gameCenter.reportAchievements(record: practice.record, settings: settings)
  }

  /// A challenge is taken from its first answer: each answer keeps its result as it stands, the
  /// questions not yet answered counted wrong, so that a quit, or the app left during the
  /// challenge, leaves it taken with the rest missed. A challenge quit before any answer is not
  /// taken.
  private func keepChallengeResult() {
    guard let challenge = scope.challenge else {
      return
    }
    let result = DailyChallengeResult(key: challenge, questions: questions, results: results)
    practice.recordChallenge(result)
    challengeResult = result
  }

  /// Ends a quiz under way before its results: the clock stops, its `QuizAbandonment` entry goes,
  /// and the Live Activity is dismissed. Sends nothing; see `quit(reportingTo:)`.
  func quit() {
    guard quizState == .inProgress else {
      return
    }
    stopClock()
    correction = nil
    chosenOption = nil
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    speedRoundMiss = nil
    quizState = .quit
    clearProgress()
    endLiveActivity()
    // The answers given before quitting are in the record already.
    gameCenter.reportAchievements(record: practice.record, settings: settings)
  }

  /// Quits a quiz under way and sends `quitQuiz`, for Quit and for a sheet that goes away while
  /// its quiz runs. Returns false, sending nothing, when no quiz was under way.
  @discardableResult
  func quit(reportingTo analytics: Analytics) -> Bool {
    guard quizState == .inProgress else {
      return false
    }
    quit()
    analytics.signal(name: .quitQuiz, parameters: quitParameters)
    return true
  }

  /// `startQuiz`, for the quiz `start(scope:)` has just begun.
  func reportStart(to analytics: Analytics) {
    analytics.signal(name: .startQuiz, parameters: startParameters)
  }

  /// `completeQuiz`, for the round just finished, unless the round sends none
  /// (`completionParameters`).
  func reportCompletion(to analytics: Analytics) {
    guard let completionParameters else {
      return
    }
    analytics.signal(name: .completeQuiz, parameters: completionParameters)
  }

  /// The level and the surface the quiz was begun from, a collection's quiz by what
  /// `VerbCollection.signalValue` says of it, and a custom quiz by what kind of choice it is.
  var startParameters: [String: String] {
    var parameters = [
      ParameterKey.level.rawValue: lastLevel.rawValue,
      ParameterKey.source.rawValue: scope.source.rawValue
    ]
    parameters[ParameterKey.collection.rawValue] = scope.collection?.signalValue(for: .startQuiz, source: scope.source)
    if let custom = scope.custom {
      parameters[ParameterKey.customChoice.rawValue] = custom.choiceParameter
    }
    return parameters
  }

  /// `completeQuiz`'s parameters for the round just finished: no score, the duration and the
  /// questions asked only where the scope sends them, and a streak only for a daily session. Nil
  /// for a round after the first of a scope that reports only its first (`QuizScope.reportsEveryRound`).
  var completionParameters: [String: String]? {
    guard roundCount == 1 || scope.reportsEveryRound else {
      return nil
    }
    var parameters = [
      ParameterKey.level.rawValue: lastLevel.rawValue,
      ParameterKey.source.rawValue: scope.source.rawValue
    ]
    if scope.sendsDuration {
      parameters[ParameterKey.duration.rawValue] = durationBand
    }
    if scope.sendsQuestionCounts {
      parameters[ParameterKey.questionCount.rawValue] = "\(questionCount)"
    }
    if let dailyStreakStatus {
      parameters[ParameterKey.streak.rawValue] = AnalyticsBand.streak(dailyStreakStatus.length)
    }
    return parameters
  }

  /// `quitQuiz`'s parameters for the quiz just quit.
  var quitParameters: [String: String] {
    var parameters = [
      ParameterKey.level.rawValue: lastLevel.rawValue,
      ParameterKey.source.rawValue: scope.source.rawValue
    ]
    if scope.sendsDuration {
      parameters[ParameterKey.duration.rawValue] = durationBand
    }
    if scope.sendsQuestionCounts {
      parameters[ParameterKey.questionNumber.rawValue] = "\(questionReached)"
    }
    return parameters
  }

  /// A quiz dropped without a quit, as a test's is, must not leave its clock ticking.
  isolated deinit {
    timer?.invalidate()
  }

  /// Where the quiz has reached, for the next launch to report should the app be left during it.
  private func recordProgress() {
    QuizAbandonment.record(
      QuizAbandonment.Entry(
        level: lastLevel.rawValue,
        source: scope.source.rawValue,
        questionNumber: scope.sendsQuestionCounts ? questionReached : nil
      ),
      id: abandonmentID,
      getterSetter: Current.getterSetter
    )
  }

  private func clearProgress() {
    QuizAbandonment.clear(id: abandonmentID, getterSetter: Current.getterSetter)
  }

  private func endLiveActivity() {
    guard hasLiveActivity else {
      return
    }
    hasLiveActivity = false
    // A finished round's activity shows its result for a while. A quit one has nothing to show.
    Current.liveActivities.end(liveActivityState(isFinished: quizState == .finished), immediately: quizState == .quit)
  }

  /// The Live Activity content state for the current quiz progress. Re-asks are not counted, so
  /// that a round reads "of 10" however many answers were wrong.
  private func liveActivityState(isFinished: Bool) -> QuizActivityAttributes.ContentState {
    QuizActivityAttributes.ContentState(
      currentQuestion: questions.isEmpty ? 0 : questionReached,
      totalQuestions: questionCount,
      score: score,
      correctCount: correctCount,
      elapsedTime: settings.quizClock == .show ? Quiz.formatMinutesSeconds(elapsedTime) : nil,
      isFinished: isFinished
    )
  }

  /// Seconds → "m:ss", minutes kept below one, so that a countdown reads 1:00, then 0:59.
  static func formatMinutesSeconds(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
  }

  /// How often the timer refreshes the clock: often enough that a second shown is never much late.
  private static let clockRefreshInterval: TimeInterval = 0.25

  private func startClock() {
    stopClock()
    clockStart = now()
    let timer = Timer(timeInterval: Self.clockRefreshInterval, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated {
        self?.refreshClock()
      }
    }
    // The common modes, so that the clock runs on while a finger holds the question's scroll view.
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
  }

  /// Stops the clock, keeping the time it counted.
  private func stopClock() {
    timer?.invalidate()
    timer = nil
    if let clockStart {
      countedTime += max(now().timeIntervalSince(clockStart), 0)
      self.clockStart = nil
    }
    setElapsedTime()
  }

  /// Brings `elapsedTime` up to `now`, and ends a Speed Round whose deadline has passed, with the
  /// question on screen dropped, however long ago it passed: a Speed Round's minute runs on while
  /// the app is away, and one that ran out there ends as the app returns. Called by the timer, by
  /// the view as the app becomes active, and by tests, which set `now` rather than wait.
  func refreshClock() {
    guard quizState == .inProgress else {
      return
    }
    setElapsedTime()
    if let speedRoundDeadline, now() >= speedRoundDeadline {
      isSpeedRoundTimeUp = true
      finishSpeedRound()
    }
  }

  private func setElapsedTime() {
    let running = clockStart.map { max(now().timeIntervalSince($0), 0) } ?? 0
    var seconds = Int(countedTime + running)
    if speedRoundDeadline != nil {
      seconds = min(seconds, SpeedRound.duration)
    }
    // Set only on a change, since the timer refreshes four times a second.
    if seconds != elapsedTime {
      elapsedTime = seconds
    }
  }

  /// The next person a tense asks, in a rotation of its own over the persons it may ask
  /// (`personNumbers(for:)`), which carries over from one quiz to the next. One rotation for
  /// every tense would fall into step with a quiz's length, and a tense asked once a quiz, such
  /// as a command, would meet the same person every time.
  private func personNumber(for entry: QuizPoolEntry) -> DisplayPersonNumber {
    let personNumbers = personNumbers(for: entry)
    let index: Int
    if let last = personRotation[entry.tense] {
      index = last + 1
    } else {
      index = shouldShuffle ? Int.random(in: 0..<personNumbers.count, using: &generator) : 0
    }
    personRotation[entry.tense] = index
    return personNumbers[index % personNumbers.count]
  }
}

#if DEBUG
extension Quiz {
  /// A fixed question plan the tab's quiz asks instead of drawing one, named by the launch
  /// argument `-CONJUGAR_QUIZ_FIXTURE <name>`. DEBUG-gated, so it cannot be triggered in a
  /// release build no matter what arguments the process is launched with.
  enum Fixture: String {
    /// Deterministic screenshot mode, used by `scripts/take_screenshots.sh` for screens 5 (quiz
    /// mid-question) and 8 (results); see `docs/screenshot_playbook.md`.
    case screenshot
    /// Questions whose right answers can be typed more than one way, for trying the grading by
    /// hand. Each comment names an answer beside the shown one; the second-person questions
    /// assume the tú setting.
    case grading
    /// One question per kind of answer frame, whatever the settings: each person of a finite
    /// form, a compound tense, every command, the gerundio and participio, and a reflexive-only
    /// verb's frames.
    case frames
    /// Questions whose comments give a wrong answer that shows a kind of marking on the held
    /// correction: an accent, a red letter, a missing or extra letter, a swap, a frame's supplied
    /// word, and the nearest of two right answers. Most of these answers are slips or errors that
    /// a diagnosis names, so each is typed twice to reach its correction.
    case corrections
    /// Questions whose comments give a near miss: a slip, which earns one more attempt, or an
    /// answer as near that is another cell of the verb, which a diagnosis names.
    case slips
    /// One question per kind of diagnosis, each comment giving the wrong answer and the line it
    /// earns. Each is typed twice to reach its correction, where the line shows again.
    case diagnoses
    /// Five verbs for Verb Essentials, used only when it is started from the Quiz tab, each with a
    /// wrong answer worth typing in its comment.
    case essentials
    /// Ten forms for Name the Form, used only when it is started from the Quiz tab, at Advanced's
    /// tenses whatever the level, most of them more than one cell or verb. Each comment gives the
    /// right answers and a wrong one worth trying.
    case recognition
    /// Sentences for Complete the Sentence, used only when it is started from the Quiz tab, one per
    /// kind of sentence frame whatever the level, each with its answer and a wrong one worth
    /// trying in its comment.
    case sentences
    /// Choices between two sentences, used only for the Quiz tab's default quiz, one per kind of
    /// reason whatever the level, the right sentence first and second by turns. Of the two items on
    /// today's events, the learner's region's is asked.
    case choices
    /// Seven items the Speed Round treats as mastered whatever the record, so that the Quiz tab's
    /// row opens and a round can be tried without days of practice. The round's questions are
    /// drawn as usual.
    case speedRound

    /// Whether the fixture replaces the questions of a quiz over this scope, which `start(scope:)`
    /// asks only of a scope over every verb with no custom choice. The essentials, recognition, and
    /// sentences fixtures stand in for their own exercises, the choices fixture for the default
    /// quiz, and the others for the default quiz, a record session, and the daily session. The
    /// Speed Round's stands in for none, since it changes only what counts as mastered.
    func standsIn(for scope: QuizScope) -> Bool {
      switch self {
      case .essentials:
        return scope.isVerbEssentials
      case .recognition:
        return scope.isRecognition
      case .sentences:
        return scope.isSentences
      case .choices:
        return scope.mixesChoiceQuestions
      case .speedRound:
        return false
      default:
        switch scope.kind {
        case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet, .recordSession, .daily:
          return true
        case .verbEssentials, .modelPractice, .recognition, .sentences, .speedRound, .challenge:
          return false
        }
      }
    }
  }

  static var fixtureRun: Fixture? {
    UserDefaults.standard.string(forKey: "CONJUGAR_QUIZ_FIXTURE").flatMap(Fixture.init(rawValue:))
  }

  /// The speed round fixture's mastered items: three irregular verbs' key conjugations and four
  /// patterns, all asked at Beginner.
  static let speedRoundFixtureItems: [PracticeItem] = [
    .keyConjugation(infinitive: "tener", key: .yoPresente),        // tengo, tienes, tiene, tienen
    .keyConjugation(infinitive: "ser", key: .yoPresente),          // soy, eres, es, somos, son
    .keyConjugation(infinitive: "decir", key: .yoPresente),        // digo, dices, dice, dicen
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstSingular), ending: .ar),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .thirdPlural), ending: .er),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstPlural), ending: .ir),
    PracticeItem.pattern(of: ConjugationCell(tense: .presenteDeIndicativo, personNumber: .secondSingularTú), ending: .ar)
  ].compactMap { $0 }

  static let gradingFixture: [Question] = [
    QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular),      // yo hablo
    QuizQuestion("reír", .pretérito, .thirdSingular),                   // rió
    QuizQuestion("freír", .perfectoDeIndicativo, .firstSingular),       // he frito, yo he frito
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // no hables
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),  // arrepiento
    QuizQuestion("satisfacer", .imperativoPositivo, .secondSingularTú), // satisface
    QuizQuestion("predecir", .futuroDeIndicativo, .firstSingular),      // predeciré
    QuizQuestion("huir", .pretérito, .firstSingular),                   // huí
    QuizQuestion("adecuar", .presenteDeIndicativo, .firstSingular),     // adecúo
    QuizQuestion("tener", .presenteDeIndicativo, .thirdPlural),         // ellos tienen, ustedes tienen
    QuizQuestion("ir", .imperativoPositivo, .firstPlural),              // vamos, vayamos
    QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular),      // hable, que hable, que yo hable
    QuizQuestion("arrepentir", .imperativoNegativo, .secondSingularTú)  // arrepientas, no arrepientas, te arrepientas
  ]

  static let framesFixture: [Question] = [
    QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular),           // yo [hablo]
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularTú),        // tú [hablas]
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularVos),       // vos [hablás]
    QuizQuestion("tener", .pretérito, .thirdSingular),                       // él [tuvo]
    QuizQuestion("ir", .futuroDeIndicativo, .firstPlural),                   // nosotros [iremos]
    QuizQuestion("comer", .imperfectoDeIndicativo, .secondPlural),           // vosotros [comíais]
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural),              // ellas [han dicho]
    QuizQuestion("hablar", .imperativoPositivo, .secondSingularTú),          // (tú) ¡[habla]!
    QuizQuestion("tener", .imperativoPositivo, .secondSingularVos),          // (vos) ¡[tené]!
    QuizQuestion("hacer", .imperativoPositivo, .thirdSingular),              // (usted) ¡[haga]!
    QuizQuestion("venir", .imperativoPositivo, .firstPlural),                // (nosotros) ¡[vengamos]!
    QuizQuestion("salir", .imperativoPositivo, .secondPlural),               // (vosotros) ¡[salid]!
    QuizQuestion("poner", .imperativoPositivo, .thirdPlural),                // (ustedes) ¡[pongan]!
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),          // (tú) ¡no [hables]!
    QuizQuestion("ser", .imperativoNegativo, .thirdPlural),                  // (ustedes) ¡no [sean]!
    QuizQuestion("estar", .gerundio, .none),                                 // [estando]
    QuizQuestion("escribir", .participio, .none),                            // [escrito]
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),       // yo me [arrepiento]
    QuizQuestion("arrepentir", .perfectoDeIndicativo, .firstPlural),         // nosotros nos [hemos arrepentido]
    QuizQuestion("arrepentir", .imperativoPositivo, .secondSingularTú),      // (tú) ¡[arrepiéntete]!
    QuizQuestion("arrepentir", .imperativoNegativo, .thirdSingular)          // (usted) ¡no se [arrepienta]!
  ]

  static let slipsFixture: [Question] = [
    QuizQuestion("cantar", .condicional, .firstSingular),               // cantaria: accents only, another try
    QuizQuestion("tener", .presenteDeIndicativo, .firstSingular),       // tengp: one letter, another try
    QuizQuestion("ir", .futuroDeIndicativo, .firstSingular),            // ire: accents only, short as it is
    QuizQuestion("enseñar", .condicional, .thirdSingular),              // ensenaria: ñ and an accent
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // hablez: one letter, beside the frame's "no"
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural),         // han dicjo: one letter in a compound
    QuizQuestion("saber", .presenteDeIndicativo, .firstSingular),       // sè: a grave accent, another try
    QuizQuestion("estar", .presenteDeIndicativo, .thirdSingular),       // esta: a dropped accent, not the regular form
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: the presente, so a diagnosis
    QuizQuestion("comer", .pretérito, .firstSingular),                  // comio: comió, the wrong person, so a correction
    QuizQuestion("hablar", .presenteDeSubjuntivo, .firstSingular),      // hablé: the pretérito, so a diagnosis
    QuizQuestion("ser", .presenteDeIndicativo, .firstSingular),         // sot: too short for a one-letter slip; soy. is right
    QuizQuestion("dar", .imperativoNegativo, .secondSingularTú),        // ds: two letters typed, too short beside the frame's "no"
    QuizQuestion("atrever", .imperativoPositivo, .secondSingularTú),    // atreve: no answer without its pronoun, corrected to atrévete
    QuizQuestion("hablar", .futuroDeIndicativo, .firstSingular)         // hablare: below Advanced a dropped accent, another try; at it the futuro de subjuntivo
  ]

  static let diagnosesFixture: [Question] = [
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // habla: negative commands use the subjunctive
    QuizQuestion("buscar", .pretérito, .firstSingular),                 // buscé: c becomes qu before e
    QuizQuestion("escoger", .presenteDeIndicativo, .firstSingular),     // escogo: g becomes j before a or o
    QuizQuestion("leer", .pretérito, .thirdSingular),                   // leió: the ending's i becomes y
    QuizQuestion("bullir", .pretérito, .thirdSingular),                 // bullió: the ending loses its i after ll
    QuizQuestion("enviar", .presenteDeIndicativo, .firstSingular),      // envio: the stem's i takes an accent
    QuizQuestion("pensar", .presenteDeIndicativo, .firstSingular),      // penso: e becomes ie
    QuizQuestion("pensar", .presenteDeIndicativo, .firstPlural),        // piensamos: the stem does not change
    QuizQuestion("tener", .pretérito, .firstSingular),                  // tení: the regular form
    QuizQuestion("hacer", .perfectoDeIndicativo, .firstSingular),       // he hacido: irregular in the participio
    QuizQuestion("hablar", .imperfectoDeSubjuntivo2, .firstSingular),   // hablara: the -ra form
    QuizQuestion("hablar", .presenteDeIndicativo, .secondSingularTú),   // hablás: the form for vos
    QuizQuestion("hablar", .perfectoDeIndicativo, .firstSingular),      // ha hablado: the form for él
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: the presente de indicativo (yo)
    QuizQuestion("comer", .presenteDeIndicativo, .firstSingular),       // comer: the infinitivo
    QuizQuestion("decir", .pretérito, .thirdPlural),                    // dijieron: the ending loses its i after the j
    QuizQuestion("hablar", .pretérito, .secondSingularTú),              // hablastes: the tú pretérito has no final s
    QuizQuestion("oír", .presenteDeIndicativo, .secondSingularTú),      // oies: an i between vowels is written y
    QuizQuestion("decir", .imperativoPositivo, .secondSingularTú)       // dice: the regular form, as hace for haz
  ]

  static let essentialsFixture: [Question] = VerbEssentials.steps(for: [
    "salir",      // a -go presente and an irregular futuro: salo, saliré
    "poder",      // a strong pretérito: podí
    "escribir",   // an irregular participio only: escribido
    "detener",    // a prefixed compound: detení
    "arrepentir"  // a reflexive-only verb, yo me [ ]: arrepento
  ])

  /// The recognition fixture's cells, each written as its prompt.
  static let recognitionFixtureCells: [(verb: String, tense: DisplayTense, personNumber: DisplayPersonNumber)] = [
    ("ser", .imperfectoDeSubjuntivo1, .firstSingular),    // fuera: ser and ir, yo and él; try ser · Pretérito (yo)
    ("hablar", .presenteDeIndicativo, .firstPlural),      // hablamos: presente and pretérito; try hablar · Presente (yo)
    ("hablar", .presenteDeSubjuntivo, .thirdSingular),    // hable: presente de subjuntivo (yo, él), imperativo (usted)
    ("hablar", .pretérito, .thirdSingular),               // habló, not hablo; try hablar · Presente (yo)
    ("ir", .pretérito, .firstSingular),                   // fui: ser and ir; try ir · Imperfecto (yo)
    ("saber", .presenteDeIndicativo, .firstSingular),     // sé: saber (yo), ser's command (tú); try ver
    ("hacer", .perfectoDeIndicativo, .thirdSingular),     // ha hecho; try hacer · Pluscuamperfecto (él)
    ("hacer", .imperativoNegativo, .secondSingularTú),    // no hagas; try hacer · Presente de Subjuntivo (tú)
    ("arrepentir", .presenteDeIndicativo, .firstSingular), // me arrepiento: arrepentir or arrepentirse
    ("decir", .gerundio, .none)                           // diciendo; try decir · Presente (yo)
  ]

  /// Name the Form's fixture, over Advanced's tenses in the learner's tú or vos and region.
  func recognitionFixture() -> [Question] {
    let choices = recognitionChoices(pool: QuizLevel.advanced.pool)
    return Self.recognitionFixtureCells.compactMap { cell in
      QuizQuestion.recognition(cell.verb, cell.tense, cell.personNumber, choices: choices)
    }
  }

  /// The sentences fixture's sentences, by id.
  static let sentencesFixtureIDs = [
    "tener.presenteDeIndicativo.1",      // (tú) ¿Cuántos años [tienes]?, or tenés in vos; try tenes
    "ir.imperativoNegativo.1",           // (tú) ¡No [vayas] solo de noche!; try vas
    "hacer.perfectoDeIndicativo.1",      // Yo todavía no [he hecho] la tarea.; try he hacido
    "tener.imperfectoDeSubjuntivo1.1",   // Si yo [tuviera] más tiempo…; tuviese is right too
    "seguir.imperativoPositivo.1",       // (usted) [Siga] por esta calle…; try sigue
    "seguir.gerundio.1",                 // Estoy [siguiendo] una dieta…; try seguiendo
    "poder.presenteDeIndicativo.2",      // (tú) ¿[Puedes] cerrar la ventana…?, the ¿ against the field; try podes
    "ser.pretérito.1",                   // El concierto [fue] un éxito.; try era
    "decir.presenteDeSubjuntivo.1",      // Quiero que me [digas] la verdad.; try dices
    "pasar.imperativoPositivo.1"         // (usted) [Pase], por favor…, the comma against the field; try pasa
  ]

  /// Complete the Sentence's fixture, in the learner's tú or vos.
  func sentencesFixture() -> [Question] {
    Self.sentencesFixtureIDs.compactMap { id in
      GapSentences.all.first { $0.id == id }.flatMap { QuizQuestion.sentence($0, secondSingular: secondSingular) }
    }
  }

  /// The choices fixture's items, by id.
  static let choicesFixtureIDs = [
    "jugar.imperfectoDeIndicativo.1",          // a habit: jugaba over jugó
    "sonar.pretérito.1",                       // the interrupting event: sonó over sonaba
    "comer.perfectoDeIndicativo.1",            // in Spain only: hoy he comido
    "comer.pretérito.1",                       // in Latin America only: hoy comí
    "estar.futuroDeIndicativo.1",              // a guess: estará over está
    "tener.presenteDeSubjuntivo.1",            // doubt: no creo que tenga
    "venir.presenteDeSubjuntivo.1",            // (tú or vos) quiero que vengas, in the learner's setting
    "hablar.imperativoNegativo.1",             // a negative command, naming both tenses: no hables
    "llover.presenteDeIndicativo.1",           // a likely si, naming both tenses: si llueve
    "tener.imperfectoDeSubjuntivo1.1",         // an unlikely si: si tuviera, never tendría
    "saber.pluscuamperfectoDeSubjuntivo1.1"    // a compound in each sentence: hubiera sabido
  ]

  /// The choices fixture, in the learner's tú or vos and region.
  func choicesFixture() -> [Question] {
    let region: ChoiceRegion = lastRegion == .spain ? .spain : .latinAmerica
    let items = Self.choicesFixtureIDs.compactMap { id in
      ChoiceQuestions.all.first { $0.id == id && ($0.choiceRegion == nil || $0.choiceRegion == region) }
    }
    return items.enumerated().compactMap { index, item in
      ChoicePrompt(question: item, rightIndex: index % 2, secondSingular: secondSingular).quizQuestion
    }
  }

  static let correctionsFixture: [Question] = [
    QuizQuestion("hablar", .pretérito, .thirdSingular),                 // hablo: an accent, and the presente
    QuizQuestion("tener", .presenteDeIndicativo, .firstSingular),       // teno: a missing red letter
    QuizQuestion("arrepentir", .presenteDeIndicativo, .firstSingular),  // arepiento: a missing letter
    QuizQuestion("comer", .imperfectoDeIndicativo, .firstPlural),       // comíamoss: an extra letter
    QuizQuestion("vivir", .presenteDeIndicativo, .thirdPlural),         // vivne: a swap
    QuizQuestion("hablar", .imperativoNegativo, .secondSingularTú),     // hablas: the "no" is not marked
    QuizQuestion("freír", .participio, .none),                          // freido: freído, not frito
    QuizQuestion("decir", .perfectoDeIndicativo, .thirdPlural)          // han decido: a compound
  ]

  /// Where `exportFixtureAnswers()` writes the answer key the driver types back in.
  static var fixtureAnswersURL: URL? {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
      .appendingPathComponent("screenshot_fixture_answers.json")
  }

  /// A fixed, curated question plan for App Store screenshots.
  ///
  /// Deliberately *not* derived from `start()`'s level-driven draw: that draws at
  /// random, so the verbs — and therefore the per-question
  /// review rows on the results screen — would differ every run and between the
  /// `en` and `es` passes of the same sweep. A hand-picked list keeps the listing
  /// screenshots identical across all four device × language cells, and lets the
  /// rows show off a spread of tenses with verbs a browsing shopper recognizes.
  /// It holds one round, so that the results show what a learner's first ten do.
  ///
  /// Two constraints on anything added here:
  /// - **No second-person slots.** `tú` vs. `vos` is a user setting
  ///   (`Settings.secondSingularQuiz`), and `vosotros` is suppressed in the Latin
  ///   America region — a second-person question would render differently depending
  ///   on settings the driver does not control.
  /// - **Every slot must conjugate.** `exportFixtureAnswers()` fails loudly rather
  ///   than exporting a blank answer, because a blank would be typed as an empty
  ///   string and scored as a miss, quietly ruining the results screenshot.
  static let screenshotFixture: [Question] = [
    QuizQuestion("ser", .presenteDeIndicativo, .firstSingular),
    QuizQuestion("tener", .pretérito, .firstSingular),
    QuizQuestion("comer", .imperfectoDeIndicativo, .thirdPlural),
    QuizQuestion("hacer", .futuroDeIndicativo, .firstSingular),
    QuizQuestion("vivir", .condicional, .thirdSingular),
    QuizQuestion("ir", .presenteDeSubjuntivo, .firstPlural),
    QuizQuestion("poder", .pretérito, .thirdPlural),
    QuizQuestion("decir", .participio, .none),
    QuizQuestion("estar", .gerundio, .none),
    QuizQuestion("querer", .perfectoDeIndicativo, .firstSingular)
  ]

  /// Build the fixed question plan, export its answer key, and start the quiz.
  func startScreenshotFixture() {
    questions = Quiz.screenshotFixture
    exportFixtureAnswers()
    beginQuiz()
  }

  /// Write `[{ "verb", "tense", "personNumber", "answer" }]` to
  /// `Documents/screenshot_fixture_answers.json`, which the driver reads via
  /// `simctl get_app_container … data` and types back one question at a time.
  ///
  /// Answers are lowercased to strip the engine's UPPERCASE irregularity encoding
  /// (`TenseBridge` returns `soY`, `habRá` — uppercase flags the irregular part).
  /// `QuizQuestion.grade(_:)` lowercases both sides before comparing, so this is
  /// not required for the answer to score as a `totalMatch`; it is here so the
  /// exported JSON is legible when a human debugs a bad cell, and so the typed text
  /// matches what a real learner would enter.
  func exportFixtureAnswers() {
    guard let url = Quiz.fixtureAnswersURL else {
      quizLogger.error("Screenshot fixture: no Documents directory")
      return
    }
    var payload: [[String: String]] = []
    for question in questions {
      let (verb, tense, personNumber) = (question.verb, question.tense, question.personNumber)
      switch TenseBridge.conjugate(infinitive: verb, tense: tense, personNumber: personNumber, pronoun: .written) {
      case let .success(answer):
        payload.append([
          "verb": verb,
          "tense": tense.rawValue,
          "personNumber": personNumber.rawValue,
          "answer": answer.lowercased()
        ])
      case let .failure(error):
        // Loud on purpose: a silently-skipped slot would desynchronize the driver's
        // paste loop from the on-screen questions and every later answer would miss.
        quizLogger.error("Screenshot fixture: \(verb) / \(tense.displayName) failed to conjugate: \(String(describing: error))")
      }
    }
    do {
      try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]).write(to: url)
      quizLogger.info("Screenshot fixture: exported \(payload.count) answers to \(url.path)")
    } catch {
      quizLogger.error("Screenshot fixture: could not write \(url.path): \(String(describing: error))")
    }
  }
}
#endif
