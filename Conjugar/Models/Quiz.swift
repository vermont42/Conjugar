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
  /// Each answered question, in the order of `questions`.
  private(set) var answers: [AnsweredQuestion] = []
  /// Where the question on screen stands: answering, awaiting a second attempt, or held with its
  /// correction or its chosen sentence until `continueAfterCorrection()`. A question gets one more
  /// attempt at most, so a second slip goes to the correction.
  private(set) var phase = QuestionPhase.answering
  /// The current spelling of the last answer when it was right in a retired one. See
  /// `QuizQuestion.currentSpelling(of:)`.
  private(set) var lastCurrentSpelling: String?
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
  /// Where a quiz under way is noted for the next launch to report. Nil reads
  /// `Current.getterSetter`, the app's defaults, as `practiceStore` reads `Current.practice`.
  @ObservationIgnored private let abandonmentOverride: GetterSetter?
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
  /// Whether the session asks a fixture's questions in place of a draw (`Quiz.Fixture`).
  @ObservationIgnored private var asksFixture = false
  /// Names this quiz's entry in `QuizAbandonment`, since a quiz in a sheet can run beside the
  /// Quiz tab's.
  @ObservationIgnored let abandonmentID = UUID().uuidString

  typealias Question = QuizQuestion

  /// Each answered question's grade.
  var results: [ConjugationResult] {
    answers.map(\.result)
  }

  /// The correction that holds the question on screen, the clock stopped. A right answer advances
  /// at once.
  var correction: QuizCorrection? {
    if case let .corrected(correction) = phase {
      return correction
    }
    return nil
  }

  /// The sentence chosen in the choice on screen, which holds the card with its reason.
  var chosenOption: Int? {
    if case let .chosen(index) = phase {
      return index
    }
    return nil
  }

  /// The first attempt that the question on screen waits on for its second.
  var firstAttempt: String? {
    phase.firstAttempt?.text
  }

  /// What was wrong with `firstAttempt`, when the engine can say. Nil for a slip.
  var firstAttemptDiagnosis: AnswerDiagnosis? {
    if case let .diagnosis(diagnosis)? = phase.firstAttempt?.reason {
      return diagnosis
    }
    return nil
  }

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
    guard answers.indices.contains(index) else {
      return 0
    }
    let points = answers[index].result.rawValue
    return questions[index].isReask ? min(points, ConjugationResult.secondAttemptMatch.rawValue) : points
  }

  var score: Int {
    answers.indices.reduce(0) { $0 + points(at: $1) }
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
  /// whose score is posted or sent. A fixture's questions are no draw at the level, so a round of
  /// them ranks nowhere.
  var isRankedRound: Bool {
    scope.isRanked && roundCount == 1 && !asksFixture
  }

  /// Right on the first attempt, re-asks not counted. A right second attempt is counted apart,
  /// in `secondAttemptCount`.
  var correctCount: Int {
    answers.indices.filter { !questions[$0].isReask && answers[$0].result == .totalMatch }.count
  }

  /// The re-asks the session has asked.
  var reaskCount: Int {
    questions.filter(\.isReask).count
  }

  /// The re-asks answered right, on either attempt.
  var reaskCorrectCount: Int {
    answers.indices.filter { questions[$0].isReask && answers[$0].result != .noMatch }.count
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
    switch scope.kind {
    case let .recordSession(session):
      let asked = askedItemKeys(in: questions)
      return session.items(from: practice, at: now()).contains { !asked.contains($0.key) && sessionAsks($0, allows: sessionAllows) }
    case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet:
      guard let verbs = scope.verbs else {
        return true
      }
      return hasUnaskedQuestion(verbs: verbs, pool: scope.pool(level: lastLevel), asked: Set(questions.map(\.key)))
    case .verbEssentials, .modelPractice, .recognition, .sentences, .speedRound, .daily, .challenge:
      return true
    }
  }

  /// How many of a Review's or My Mistakes' items the settings let a session ask at `date`, which
  /// the Quiz tab shows before it starts.
  func askableCount(for session: QuizRecordSession, at date: Date? = nil) -> Int {
    session.items(from: practice, at: date ?? now()).filter { sessionAsks($0, allows: settingsAllow) }.count
  }

  /// Whole days from `date` until an item a Review could ask falls due, 1 for tomorrow, which the
  /// Review row says while nothing is due. Nil when nothing it could ask waits, such as a vosotros
  /// pattern missed in Spain by a learner now in Latin America.
  func daysUntilNextReview(at date: Date? = nil) -> Int? {
    practice.daysUntilNextDue(at: date ?? now()) { [self] item in sessionAsks(item, allows: settingsAllow) }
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

  /// The question on screen, or nil before a quiz has questions.
  var currentQuestion: Question? {
    questions.indices.contains(currentQuestionIndex) ? questions[currentQuestionIndex] : nil
  }

  var verb: String {
    currentQuestion?.verb ?? ""
  }

  var tense: DisplayTense {
    currentQuestion?.tense ?? .infinitivo
  }

  var currentPersonNumber: DisplayPersonNumber {
    currentQuestion?.personNumber ?? .none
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
    abandonment: GetterSetter? = nil,
    now: @escaping () -> Date = Date.init
  ) {
    self.settings = settings
    self.gameCenter = gameCenter
    practiceStore = practice
    reminderSchedulerOverride = reminderScheduler
    abandonmentOverride = abandonment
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
    if let fixture = Quiz.fixtureRun, fixture.standsIn(for: scope) {
      self.scope = scope
      lastRegion = region
      lastLevel = level
      clearAnswers()
      questions = fixtureQuestions(fixture)
      asksFixture = true
      beginQuiz()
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
    asksFixture = false
    beginQuiz()
    return true
  }

  private func clearAnswers() {
    questions.removeAll()
    answers.removeAll()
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

  var abandonmentGetterSetter: GetterSetter {
    abandonmentOverride ?? Current.getterSetter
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
    switch scope.kind {
    case let .challenge(key):
      return DailyChallenge.questions(for: key, secondSingular: secondSingular)
    case .speedRound:
      return QuizDraw.speedRoundQuestions(
        for: speedRoundItems(),
        levelAsks: { [self] cell in lastLevel.asks(cell, secondSingular: secondSingular, region: lastRegion) },
        allows: sessionAllows,
        band: lastLevel.band,
        count: scope.questionCount,
        after: prior.last.flatMap(PracticeItem.exercised(by:)),
        using: &generator
      )
    case .sentences:
      return sentenceQuestions(count: scope.questionCount, after: prior)
    case .recognition:
      return recognitionQuestions(count: scope.questionCount, pool: scope.pool(level: lastLevel), band: scope.band(level: lastLevel), after: prior)
    case let .modelPractice(session):
      let verbs = ModelPractice.verbs(for: session, record: practice.record, asked: Set(prior.map(\.verb)), using: &generator)
      return VerbEssentials.steps(for: verbs, after: prior, allows: sessionAllows)
    case .verbEssentials:
      let verbs = VerbEssentials.verbs(
        from: scope.verbs ?? VerbEssentials.pool(band: scope.band(level: lastLevel)),
        count: QuizScope.verbEssentialsVerbCount,
        asked: Set(prior.map(\.verb)),
        limitsCompounds: scope.verbs == nil,
        using: &generator
      )
      return VerbEssentials.steps(for: verbs, after: prior, allows: sessionAllows)
    case let .recordSession(session):
      return QuizDraw.sessionQuestions(
        for: session.items(from: practice, at: now()),
        band: lastLevel.band,
        asks: sessionAllows,
        missedCell: practice.missedCell(of:),
        excluded: askedItemKeys(in: prior),
        limit: scope.questionCount,
        using: &generator
      )
    case .daily:
      let band = scope.band(level: lastLevel)
      let due = dueQuestions(band: band, limit: scope.questionCount, excluding: Set(prior.map(\.key)))
      return mixedQuestions(count: scope.questionCount, pool: scope.pool(level: lastLevel), band: band, placing: due, after: prior)
    case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet:
      let pool = scope.pool(level: lastLevel)
      if let verbs = scope.verbs {
        return scopedQuestions(verbs: verbs, count: scope.questionCount, pool: pool, after: prior)
      }
      let band = scope.band(level: lastLevel)
      let choice = scope.mixesChoiceQuestions ? choiceQuestion(after: prior) : nil
      let due = scope.mixesDueItems && !prior.isEmpty ? dueQuestions(band: band, excluding: Set(prior.map(\.key))) : []
      return mixedQuestions(count: scope.questionCount, pool: pool, band: band, placing: [choice].compactMap(\.self) + due, after: prior)
    }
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
  var secondSingular: DisplayPersonNumber {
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
    allows(cell, in: lastRegion)
  }

  /// As `sessionAllows(_:)`, before a session, in the region a quiz would start in.
  private func settingsAllow(_ cell: ConjugationCell) -> Bool {
    allows(cell, in: settings.region)
  }

  private func allows(_ cell: ConjugationCell, in region: Region) -> Bool {
    personNumbers(in: cell.tense, region: region).contains(cell.personNumber)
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
    phase.isHeld
  }

  /// Whether the question on screen takes a typed answer now: the quiz is under way, nothing
  /// holds the question, and the question is neither a choice, which is chosen, nor a Name the
  /// Form question, which `processRecognition(_:)` grades.
  var acceptsTypedAnswer: Bool {
    guard quizState == .inProgress, !isHeld, let question = currentQuestion else {
      return false
    }
    return question.takesTypedForm
  }

  /// Whether the question on screen waits for a second attempt after a slip. The clock runs on,
  /// since the learner is still answering.
  var isAwaitingSecondAttempt: Bool {
    phase.firstAttempt != nil
  }

  /// The line under the field while the question waits for its second attempt: the
  /// diagnosis's line, or "Almost!" after a slip.
  var secondAttemptPrompt: String {
    switch phase.firstAttempt?.reason {
    case let .recognition(grade)?:
      return grade.line + " " + L.Quiz.tryOnceMore
    case let .diagnosis(diagnosis)?:
      return diagnosis.line + " " + L.Quiz.tryOnceMore
    case .slip?, nil:
      return L.Quiz.almost
    }
  }

  /// `secondAttemptPrompt` as VoiceOver reads it, a diagnosis's Spanish in a Spanish voice.
  var spokenSecondAttemptPrompt: AttributedString {
    guard case let .diagnosis(diagnosis)? = phase.firstAttempt?.reason else {
      return AttributedString(secondAttemptPrompt)
    }
    return diagnosis.spokenLine + AttributedString(" " + L.Quiz.tryOnceMore)
  }

  /// The answers right on the second attempt, re-asks not counted, counted apart from
  /// `correctCount`.
  var secondAttemptCount: Int {
    answers.indices.filter { !questions[$0].isReask && answers[$0].result == .secondAttemptMatch }.count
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
    phase = .answering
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
  /// running. The diagnosis comes first, since it says more than "Almost!". Any other answer is
  /// recorded: a right one advances at once, earning half its points on a second attempt, and a
  /// wrong one holds the question with its correction and stops the clock. An answer the question
  /// does not take now (`acceptsTypedAnswer`), or a second attempt the same as the first, as a
  /// double tap on Check sends, changes nothing and returns nil, so the question still waits on
  /// its second attempt.
  @discardableResult
  func process(proposedAnswer: String) -> ConjugationResult? {
    guard acceptsTypedAnswer, let question = currentQuestion else {
      return nil
    }
    if scope.isSpeedRound {
      return processSpeedRoundAnswer(proposedAnswer)
    }
    let first = phase.firstAttempt
    if let first, AnswerSpelling.normalized(first.text) == AnswerSpelling.normalized(proposedAnswer) {
      return nil
    }
    guard let correctAnswer = question.writtenAnswer else {
      // A quiz slot should always conjugate, since every draw asks the engine first, but
      // degrade gracefully rather than crash a learner mid-quiz: log and score the question
      // as a miss.
      quizLogger.error("Could not conjugate quiz slot \(self.verb) / \(self.tense.displayName)")
      lastCurrentSpelling = nil
      record(AnsweredQuestion(given: proposedAnswer, correct: "", result: .noMatch, firstAttempt: first?.text)) { willBeReasked in
        QuizCorrection(difference: question.difference(from: proposedAnswer), diagnosis: nil, willBeReasked: willBeReasked)
      }
      return .noMatch
    }
    let isRight = question.grade(proposedAnswer) == .totalMatch
    // The answer held is the one diagnosed, the second attempt's when there was one, so that a
    // repair wrong in a way nothing names gets no line.
    let diagnosis = isRight ? nil : question.diagnosis(of: proposedAnswer, askedTenses: askedTenses)
    if !isRight, first == nil {
      if let diagnosis {
        phase = .awaitingSecondAttempt(.init(text: proposedAnswer, reason: .diagnosis(diagnosis)))
        return nil
      }
      if question.isSlip(proposedAnswer, askedTenses: askedTenses) {
        phase = .awaitingSecondAttempt(.init(text: proposedAnswer, reason: .slip))
        return nil
      }
    }
    let result: ConjugationResult = isRight ? (first == nil ? .totalMatch : .secondAttemptMatch) : .noMatch
    lastCurrentSpelling = isRight ? question.currentSpelling(of: proposedAnswer) : nil
    let wasDiagnosed: Bool
    if case .diagnosis? = first?.reason {
      wasDiagnosed = true
    } else {
      wasDiagnosed = false
    }
    // Recorded as it is given, so that a quiz quit after six questions has still practiced six.
    practice.recordAnswer(to: question, Self.practiceAnswer(result, isReask: question.isReask, wasDiagnosed: wasDiagnosed), at: now())
    record(AnsweredQuestion(given: proposedAnswer, correct: correctAnswer, result: result, firstAttempt: first?.text)) { willBeReasked in
      QuizCorrection(difference: question.difference(from: proposedAnswer), diagnosis: diagnosis, willBeReasked: willBeReasked)
    }
    return result
  }

  /// Records an answer to the question on screen, for every kind of question, and moves on from
  /// it: a right answer advances, and a wrong one stops the clock, schedules its re-ask where the
  /// scope asks one, and holds the question with the correction `correcting` builds, which is told
  /// whether the question comes back. A choice is held whichever it was (`submitChoice(_:)`), and
  /// a Speed Round advances whatever the answer.
  private func record(_ answered: AnsweredQuestion, holding chosen: Int? = nil, correcting: ((Bool) -> QuizCorrection)? = nil) {
    answers.append(answered)
    phase = .answering
    keepChallengeResult()
    if let chosen {
      stopClock()
      phase = .chosen(chosen)
      return
    }
    guard answered.result == .noMatch, let correcting else {
      advance()
      return
    }
    stopClock()
    let question = questions[currentQuestionIndex]
    let willBeReasked = !question.isReask && scope.reasksMisses
    if willBeReasked {
      let placement = Quiz.reaskPlacement(of: currentQuestionIndex, in: questions)
      questions.insert(question.reasked(inStep: placement.step), at: placement.position)
    }
    phase = .corrected(correcting(willBeReasked))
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
    record(AnsweredQuestion(given: proposedAnswer, correct: question.writtenAnswer ?? "", result: result, firstAttempt: nil))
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
    let first = phase.firstAttempt
    if first?.text == answer.summary {
      return nil
    }
    let grade = recognition.grade(answer)
    if grade.earnsSecondAttempt, first == nil {
      phase = .awaitingSecondAttempt(.init(text: answer.summary, reason: .recognition(grade)))
      return nil
    }
    let result: ConjugationResult = grade.isCorrect ? (first == nil ? .totalMatch : .secondAttemptMatch) : .noMatch
    lastCurrentSpelling = nil
    record(AnsweredQuestion(given: answer.summary, correct: recognition.prompt, result: result, firstAttempt: first?.text)) { willBeReasked in
      let typed = Array(answer.typedInfinitive)
      let nearest = recognition.cells.map(\.verb).min {
        SpellingComparison.editDistance(typed, Array($0)) < SpellingComparison.editDistance(typed, Array($1))
      } ?? question.verb
      return QuizCorrection(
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
    lastCurrentSpelling = nil
    record(AnsweredQuestion(given: chosen, correct: right, result: result, firstAttempt: nil), holding: index)
    return result
  }

  /// Leaves a held correction for the next question, or for the results after the last. Returns
  /// false, changing nothing, when nothing held the question.
  @discardableResult
  func continueAfterCorrection() -> Bool {
    guard quizState == .inProgress, isHeld else {
      return false
    }
    phase = .answering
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
    questions = Array(questions.prefix(answers.count))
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
    if roundCount == 1, scope.countsTowardLevelTip {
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
    phase = .answering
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
      getterSetter: abandonmentGetterSetter
    )
  }

  private func clearProgress() {
    QuizAbandonment.clear(id: abandonmentID, getterSetter: abandonmentGetterSetter)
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
      elapsedTime: settings.quizClock == .show ? elapsedTime.timeString : nil,
      isFinished: isFinished
    )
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
