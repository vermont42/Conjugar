//
//  DailyChallengeTests.swift
//  ConjugarTests
//
//  The daily challenge: its seed and day, the draw every device makes from them, the result and
//  the text it shares, the quiz widget's question, the challenge in a quiz, its store, and its
//  link and version.
//

import Foundation
import Testing
@testable import Conjugar

/// What a question asks, in a form two draws can be compared by.
private func signature(_ question: QuizQuestion) -> String {
  "\(question.verb) \(question.tense.rawValue) \(question.personNumber.rawValue)"
}

/// The `offset`th day after 24 November 2026.
private func key(_ offset: Int, level: QuizLevel, region: Region = .latinAmerica) -> DailyChallenge.Key {
  let start = CalendarDay.noon(of: "2026-11-24") ?? .now
  let date = CalendarDay.calendar.date(byAdding: .day, value: offset, to: start) ?? start
  return DailyChallenge.Key(date: date, level: level, region: region)
}

private func wordCount(_ form: String) -> Int {
  form.split(separator: " ").count
}

@MainActor
struct DailyChallengeTests {
  /// Every device must make the same seed from the same day, level, and region, in every process
  /// and for all time, so the text and its FNV-1a fold are pinned. A failure here means every
  /// challenge changed for everyone.
  @Test func theSeedIsPinned() {
    let key = DailyChallenge.Key(day: "2026-11-24", level: .intermediate, region: .spain)
    #expect(key.seedText == "challenge-2026-11-24-intermediate-spain")
    #expect(key.seed == 3_446_392_299_761_896_553)
  }

  @Test func aDayRoundTrips() throws {
    let date = try #require(CalendarDay.noon(of: "2026-11-24"))
    #expect(CalendarDay.string(for: date) == "2026-11-24")
    let key = DailyChallenge.Key(date: date, level: .beginner, region: .latinAmerica)
    #expect(key.day == "2026-11-24")
    #expect(key.level == .beginner)
    #expect(key.region == .latinAmerica)
  }

  @Test(arguments: ["2026-02-30", "2026-1-5", "tomorrow", "", "2026-11-24-x"])
  func aDayThatIsNotADateNamesNoChallenge(day: String) {
    #expect(DailyChallenge.Key(dayString: day, level: .beginner, region: .spain) == nil)
  }

  /// Two devices on the same date: the same draw, whatever was drawn in between, and the cached
  /// questions are the drawn ones.
  @Test(arguments: QuizLevel.allCases)
  func theSameKeyDrawsTheSameChallenge(level: QuizLevel) {
    for region in Region.allCases {
      let key = key(0, level: level, region: region)
      let first = DailyChallenge.draw(for: key).map(signature)
      _ = DailyChallenge.draw(for: DailyChallenge.Key(day: "2026-11-25", level: level, region: region))
      #expect(DailyChallenge.draw(for: key).map(signature) == first)
      #expect(DailyChallenge.questions(for: key).map(signature) == first)
    }
  }

  @Test func daysLevelsAndRegionsHaveChallengesOfTheirOwn() {
    let days = Set((0..<7).map { DailyChallenge.questions(for: key($0, level: .beginner)).map(signature) })
    #expect(days.count == 7)
    #expect(DailyChallenge.questions(for: key(0, level: .beginner)).map(signature) != DailyChallenge.questions(for: key(0, level: .advanced)).map(signature))
    #expect(DailyChallenge.questions(for: key(0, level: .intermediate, region: .spain)).map(signature)
      != DailyChallenge.questions(for: key(0, level: .intermediate, region: .latinAmerica)).map(signature))
  }

  /// The default quiz's mix in five questions: the level's cells in the region's persons, drawn in
  /// tú, from the level's band, two irregular, two core verbs, a prefixed compound, and no verb
  /// twice.
  @Test(arguments: QuizLevel.allCases)
  func aChallengeIsFiveBalancedQuestionsAtItsLevel(level: QuizLevel) {
    let band = Set(QuizDraw.verbs(for: level).map(\.infinitive))
    for region in Region.allCases {
      for offset in 0..<10 {
        let questions = DailyChallenge.questions(for: key(offset, level: level, region: region))
        let described = "\(questions.map(signature))"
        #expect(questions.count == DailyChallenge.questionCount, "\(described)")
        #expect(Set(questions.map(\.verb)).count == questions.count, "\(described)")
        for question in questions {
          let entry = level.entry(for: question.tense)
          #expect(entry?.asks(question.personNumber) == true, "\(described)")
          #expect(Quiz.personNumbers(in: question.tense, secondSingular: .secondSingularTú, region: region).contains(question.personNumber), "\(described)")
          #expect(band.contains(question.verb), "\(described)")
          #expect(question.writtenAnswer != nil, "\(described)")
        }
        let irregular = questions.filter { QuizDraw.isIrregular($0.verb, in: ConjugationCell(tense: $0.tense, personNumber: $0.personNumber)) == true }
        #expect(irregular.count >= 2, "\(described)")
        #expect(questions.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions, "\(described)")
        #expect(questions.contains { VerbRelations.isCompound($0.verb) }, "\(described)")
      }
    }
  }

  @Test func latinAmericasChallengesNeverAskVosotros() {
    for offset in 0..<20 {
      let questions = DailyChallenge.questions(for: key(offset, level: .advanced, region: .latinAmerica))
      #expect(!questions.contains { $0.personNumber == .secondPlural })
    }
  }

  /// A vos learner is asked the same verbs and tenses, a tú question in vos.
  @Test func aVosLearnerIsAskedTheSameQuestionsInVos() {
    var sawTú = false
    for offset in 0..<20 {
      let key = key(offset, level: .intermediate)
      let asTú = DailyChallenge.questions(for: key)
      let asVos = DailyChallenge.questions(for: key, secondSingular: .secondSingularVos)
      #expect(asTú.map(\.verb) == asVos.map(\.verb))
      #expect(asTú.map(\.tense) == asVos.map(\.tense))
      for (tú, vos) in zip(asTú, asVos) {
        if tú.personNumber == .secondSingularTú {
          sawTú = true
          #expect(vos.personNumber == .secondSingularVos)
        } else {
          #expect(vos.personNumber == tú.personNumber)
        }
      }
      #expect(DailyChallenge.questions(for: key, secondSingular: .secondSingularTú).map(signature) == asTú.map(signature))
    }
    #expect(sawTú)
  }

  /// A tú learner and a vos learner answer questions of the same kind: over sixty days at every
  /// level and in both regions, the same count of irregular questions, question by question.
  @Test(arguments: QuizLevel.allCases)
  func aTúLearnerAndAVosLearnerMeetTheSameIrregularity(level: QuizLevel) {
    func isIrregular(_ question: QuizQuestion) -> Bool {
      QuizDraw.isIrregular(question.verb, in: question.cell) == true
    }
    for region in Region.allCases {
      for offset in 0..<60 {
        let key = key(offset, level: level, region: region)
        let asTú = DailyChallenge.questions(for: key)
        let asVos = DailyChallenge.questions(for: key, secondSingular: .secondSingularVos)
        #expect(asTú.map(isIrregular) == asVos.map(isIrregular), "\(key.day) \(region): \(asTú.map(signature)) / \(asVos.map(signature))")
      }
    }
  }

  /// A small made-up verb list in frequency order, so that the pinned draw below depends on the
  /// draw's code and the engine, never on a verb import.
  private static let pinnedVerbs: [VerbMapEntry] = [
    ("ser", "19"), ("estar", "20"), ("tener", "31"), ("hacer", "29"), ("ir", "24"), ("haber", "21"),
    ("decir", "28"), ("poner", "30"), ("hablar", "1"), ("pensar", "4A"), ("volver", "5B-4"), ("salir", "11"),
    ("venir", "32"), ("vivir", "3"), ("trabajar", "1"), ("mantener", "31-1"), ("pedir", "6B"),
    ("escribir", "3-11"), ("comer", "2"), ("dormir", "6C"), ("beber", "2"), ("componer", "30-1")
  ].enumerated().map { index, verb in
    VerbMapEntry(
      infinitive: verb.0,
      classNumbers: [verb.1],
      glosses: [""],
      isReflexive: false,
      hits: 1_000 - index,
      bookHits: nil,
      hitsAreProvisional: false,
      frequencyRank: index + 1
    )
  }

  /// One challenge's draw, pinned. A failure means a change to the draw, its sampling, the level's
  /// tenses, or the engine moved every device's challenge, and `DailyChallenge.contentVersion` now
  /// differs from the last build's, so that links between the two say so.
  @Test func oneChallengesDrawIsPinned() {
    let beginner = DailyChallenge.draw(for: DailyChallenge.Key(day: "2026-11-24", level: .beginner, region: .latinAmerica), verbs: Self.pinnedVerbs)
    #expect(beginner.map(signature) == ["componer pr fp", "tener pr fs", "hablar pr ss", "ser pr ts", "beber io ss"])
    let elementary = DailyChallenge.draw(for: DailyChallenge.Key(day: "2026-11-24", level: .elementary, region: .spain), verbs: Self.pinnedVerbs)
    #expect(elementary.map(signature) == ["tener pi ts", "poner ii sp", "mantener pr sp", "haber pr fs", "ir pt fp"])
  }

  @Test func aResultCountsItsQuestionsAsFirstAsked() {
    let key = key(0, level: .intermediate)
    let questions = DailyChallenge.questions(for: key)
    let result = DailyChallengeResult(key: key, questions: questions, results: [.totalMatch, .totalMatch, .secondAttemptMatch, .noMatch, .totalMatch])

    #expect(result.outcomes == [.right, .right, .secondTry, .wrong, .right])
    #expect(result.score == 35)
    #expect(result.dots == "🟢🟢🟡🔴🟢")
    #expect(result.pointsLine == "35 / 50")
    #expect(result.spokenSummary == L.DailyChallenge.spokenResult(right: 3, secondTry: 1, count: 5, score: 35, maximum: 50))
  }

  /// The shared text word for word, in English, the language the suite runs in, since a friend
  /// reads it outside the app.
  @Test func theSharedTextIsTheAgreedText() {
    let key = DailyChallenge.Key(day: "2026-11-24", level: .elementary, region: .spain)
    let result = DailyChallengeResult(key: key, outcomes: [.right, .right, .secondTry, .wrong, .right])
    let expected = """
      Conjugar · Daily Challenge
      November 24, 2026 · \(L.QuizLevel.elementary)
      🟢🟢🟡🔴🟢  35 / 50

      Take this challenge in Conjugar:
      conjugar://quiz/challenge?date=2026-11-24&level=elementary&region=spain&version=\(DailyChallenge.contentVersion)&source=challengeLink

      Get Conjugar on the App Store:
      https://apps.apple.com/app/conjugar/id1236500467
      """
    #expect(result.shareText(locale: Locale(identifier: "en_US")) == expected)
  }

  @Test func theSharedDateFollowsTheAppsLanguage() {
    let result = DailyChallengeResult(key: DailyChallenge.Key(day: "2026-11-24", level: .beginner, region: .spain), outcomes: [.right])
    #expect(result.shareText(locale: Locale(identifier: "es_ES")).contains("24 de noviembre de 2026"))
  }

  /// The quiz widget's question is the first question of the challenge a learner of that level,
  /// region, and tú or vos is asked when the quiz starts it, with three wrong answers of the same
  /// shape, none of them right. The quiz, not the challenge's own function, is the measure, and a
  /// vos learner's widget names vos where the challenge asks the second person.
  @Test(arguments: QuizLevel.allCases)
  func theWidgetsQuestionAgreesWithTheChallenge(level: QuizLevel) throws {
    for (region, secondSingular, setting) in [(Region.spain, DisplayPersonNumber.secondSingularTú, SecondSingularQuiz.tu), (.latinAmerica, .secondSingularVos, .vos)] {
      let context = WidgetSnapshotWriter.ChallengeContext(level: level, region: region, secondSingular: secondSingular)
      for offset in 0..<10 {
        let key = key(offset, level: level, region: region)
        let quiz = makeQuiz(settings: Self.settings(level: level, region: region, secondSingular: setting), practice: .test())
        #expect(quiz.start(scope: .challenge(key)))
        let first = try #require(quiz.questions.first)
        quiz.quit()
        let question = try #require(WidgetSnapshotWriter.challengeQuizQuestion(on: key.date, challenge: context))
        let correct = try #require(first.writtenAnswer)

        #expect(question.infinitive == ReflexivePronoun.citationForm(of: first.verb))
        #expect(question.tenseDisplay == first.tense.titleCaseName)
        #expect(question.pronoun == (first.personNumber == .none ? nil : first.personNumber.pronoun))
        if secondSingular == .secondSingularVos {
          #expect(question.pronoun != DisplayPersonNumber.secondSingularTú.pronoun)
        }
        #expect(question.correctAnswer == correct)
        #expect(question.questionID.hasSuffix("-" + first.verb))
        #expect(question.wrongAnswers.count == 3)
        #expect(Set(question.wrongAnswers.map { $0.lowercased() }).count == 3)
        #expect(!question.wrongAnswers.map { $0.lowercased() }.contains(correct.lowercased()))
        #expect(question.wrongAnswers.allSatisfy { wordCount($0) == wordCount(correct) }, "\(correct): \(question.wrongAnswers)")
        // A gerundio or participio is offered other endings, never the right answer padded out.
        if first.personNumber == .none {
          #expect(!question.wrongAnswers.contains { $0.lowercased().hasPrefix(correct.lowercased()) }, "\(correct): \(question.wrongAnswers)")
        }
      }
    }
  }

  /// A challenge's day is the learner's calendar day: the last second before midnight and the
  /// first after it name consecutive days, in the time zone the device is in.
  @Test func theKeyTurnsOverAtTheLearnersMidnight() throws {
    let calendar = CalendarDay.calendar
    let before = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 24, hour: 23, minute: 59, second: 59)))
    let after = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 25)))
    #expect(DailyChallenge.Key(date: before, level: .beginner, region: .spain).day == "2026-11-24")
    #expect(DailyChallenge.Key(date: after, level: .beginner, region: .spain).day == "2026-11-25")
  }

  /// Two verbs cannot fill five questions without a repeat, so all twenty attempts repeat one. The
  /// draw ends, keeping the last attempt rather than nothing.
  @Test func aDrawWhoseEveryAttemptRepeatsAVerbEndsWithTheLast() {
    let key = DailyChallenge.Key(day: "2026-11-24", level: .beginner, region: .spain)
    let drawn = DailyChallenge.draw(for: key, verbs: Array(Self.pinnedVerbs.prefix(2)))
    #expect(!drawn.isEmpty)
    #expect(Set(drawn.map(\.verb)).isSubset(of: ["ser", "estar"]))
    #expect(Set(drawn.map(\.verb)).count < drawn.count)
  }

  @Test func aChangeOfLevelRegionOrPersonChangesTheQuestionsID() throws {
    let date = try #require(CalendarDay.noon(of: "2026-11-24"))
    let contexts = [
      WidgetSnapshotWriter.ChallengeContext(level: .beginner, region: .spain, secondSingular: .secondSingularTú),
      WidgetSnapshotWriter.ChallengeContext(level: .elementary, region: .spain, secondSingular: .secondSingularTú),
      WidgetSnapshotWriter.ChallengeContext(level: .beginner, region: .latinAmerica, secondSingular: .secondSingularTú),
      WidgetSnapshotWriter.ChallengeContext(level: .beginner, region: .spain, secondSingular: .secondSingularVos)
    ]
    #expect(Set(contexts.map { WidgetSnapshotWriter.questionIDPrefix(on: date, challenge: $0) }).count == contexts.count)
  }

  @Test func theWidgetsSnapshotAsksTheChallengesQuestion() throws {
    let date = try #require(CalendarDay.noon(of: "2026-11-24"))
    let context = WidgetSnapshotWriter.ChallengeContext(level: .elementary, region: .latinAmerica, secondSingular: .secondSingularTú)
    let snapshot = try #require(WidgetSnapshotWriter.makeWeek(for: date, myVerbs: [], challenge: context)).firstDay
    let first = try #require(DailyChallenge.questions(for: DailyChallenge.Key(date: date, level: .elementary, region: .latinAmerica)).first)
    #expect(snapshot.quizQuestion.infinitive == ReflexivePronoun.citationForm(of: first.verb))
    #expect(snapshot.quizQuestion.questionID.hasPrefix("2026-11-24-elementary-latinAmerica-"))
  }

  // The challenge in a quiz.

  private static func settings(level: QuizLevel = .beginner, region: Region = .latinAmerica, secondSingular: SecondSingularQuiz = .tu) -> Settings {
    .test(level: level, region: region, secondSingular: secondSingular)
  }

  private func makeQuiz(
    settings: Settings = DailyChallengeTests.settings(),
    practice: PracticeStore,
    gameCenter: GameCenter = GameCenterSpy(),
    seed: UInt64 = 8
  ) -> Quiz {
    .test(settings: settings, practice: practice, gameCenter: gameCenter, seed: seed)
  }

  /// Answers right throughout but for the questions at `wrong`.
  private func finish(_ quiz: Quiz, wrong: Set<Int> = []) {
    while quiz.quizState == .inProgress {
      if quiz.isHeld {
        quiz.continueAfterCorrection()
        continue
      }
      let answer = wrong.contains(quiz.currentQuestionIndex) ? "zzzzzzzz" : quiz.currentQuestion?.writtenAnswer?.lowercased() ?? ""
      quiz.process(proposedAnswer: answer)
    }
  }

  /// Two devices: different random sources, levels, regions, and practice records ask the same
  /// five, at the key's level and in its region.
  @Test func aChallengeAsksItsKeysQuestionsWhateverTheDevice() throws {
    let key = DailyChallenge.Key(day: "2026-11-24", level: .intermediate, region: .spain)
    let expected = DailyChallenge.draw(for: key).map(signature)

    let first = makeQuiz(settings: Self.settings(level: .beginner, region: .latinAmerica), practice: PracticeStore(getterSetter: GetterSetterFake()), seed: 1)
    #expect(first.start(scope: .challenge(key)))
    #expect(first.questions.map(signature) == expected)
    first.quit()

    let practice = PracticeStore(getterSetter: GetterSetterFake())
    for verb in ["tener", "hacer", "poder", "decir"] {
      practice.recordLookup(verb, restarts: true, at: TestDate.daysAgo(40))
    }
    let second = makeQuiz(settings: Self.settings(level: .advanced, region: .spain), practice: practice, seed: 99)
    #expect(second.start(scope: .challenge(key)))
    #expect(second.questions.map(signature) == expected)
    #expect(second.lastLevel == .intermediate)
    #expect(second.lastRegion == .spain)
    #expect(second.questions.allSatisfy { $0.choice == nil })
    second.quit()
  }

  @Test func theScopeIsNeitherRankedNorContinuedNorShuffled() {
    let scope = QuizScope.challenge(key(0, level: .beginner))
    #expect(scope.isChallenge)
    #expect(!scope.isRanked)
    #expect(!scope.continues)
    #expect(!scope.shufflesQuestions)
    #expect(!scope.startsLiveActivity)
    #expect(!scope.mixesChoiceQuestions)
    #expect(scope.sendsQuestionCounts)
    #expect(scope.source == .challenge)
    #expect(scope.level == .beginner)
    #expect(LastQuizResult.Kind(scope: scope) == .challenge)
  }

  @Test func finishingKeepsTheResultOnceAndPostsNoScore() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let gameCenter = GameCenterSpy()
    let key = DailyChallenge.Key(day: "2026-11-24", level: .elementary, region: .latinAmerica)
    let quiz = makeQuiz(practice: practice, gameCenter: gameCenter)
    #expect(quiz.start(scope: .challenge(key)))
    finish(quiz, wrong: [1])

    #expect(quiz.quizState == .finished)
    #expect(quiz.questions.count == DailyChallenge.questionCount)
    #expect(quiz.reaskCount == 0)
    #expect(!quiz.canContinue)
    #expect(quiz.challengeResult?.outcomes == [.right, .wrong, .right, .right, .right])
    #expect(practice.challengeResult(for: key) == quiz.challengeResult)
    #expect(practice.lastResult?.kind == .challenge)
    #expect(practice.lastResult?.title == L.DailyChallenge.title)
    #expect(gameCenter.submissions.isEmpty)
    #expect(practice.levelBest(at: .elementary) == nil)

    let again = makeQuiz(practice: practice, gameCenter: gameCenter)
    #expect(!again.start(scope: .challenge(key)))
    #expect(again.quizState == .notStarted)
    #expect(practice.challengeResults.count == 1)
  }

  @Test func aWrongAnswerIsHeldButNotAskedAgain() {
    let quiz = makeQuiz(practice: PracticeStore(getterSetter: GetterSetterFake()))
    #expect(quiz.start(scope: .challenge(key(0, level: .beginner))))
    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == .noMatch)

    #expect(quiz.correction?.willBeReasked == false)
    #expect(quiz.questions.count == DailyChallenge.questionCount)
    quiz.quit()
  }

  /// A quit after one answer, its correction seen or not, leaves the challenge taken with the four
  /// unanswered questions wrong, so that it cannot be taken again with its answers known.
  @Test func aChallengeQuitAfterOneAnswerIsTakenWithTheRestWrong() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let key = key(0, level: .beginner)
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .challenge(key)))
    quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
    quiz.quit()

    let expected: [DailyChallenge.Outcome] = [.right, .wrong, .wrong, .wrong, .wrong]
    #expect(practice.challengeResult(for: key)?.outcomes == expected)
    #expect(practice.challengeResult(for: key)?.pointsLine == "10 / 50")
    #expect(quiz.challengeResult?.outcomes == expected)
    let again = makeQuiz(practice: practice)
    #expect(!again.start(scope: .challenge(key)))
  }

  /// A wrong first answer counts as wrong too: the challenge left on its correction is taken.
  @Test func aChallengeLeftOnACorrectionIsTaken() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let key = key(1, level: .intermediate)
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .challenge(key)))
    #expect(quiz.process(proposedAnswer: "zzzzzzzz") == .noMatch)
    quiz.quit()
    #expect(practice.challengeResult(for: key)?.outcomes == Array(repeating: .wrong, count: DailyChallenge.questionCount))
  }

  /// The app left during a challenge, its quiz never quit or finished: the next launch reads the
  /// result its answers so far kept.
  @Test func aChallengeLeftWithTheAppIsTakenAtTheNextLaunch() {
    let getterSetter = GetterSetterFake()
    let key = key(2, level: .elementary)
    let quiz = makeQuiz(practice: PracticeStore(getterSetter: getterSetter))
    #expect(quiz.start(scope: .challenge(key)))
    quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
    quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")

    let relaunched = PracticeStore(getterSetter: getterSetter)
    #expect(relaunched.challengeResult(for: key)?.outcomes == [.right, .right, .wrong, .wrong, .wrong])
    #expect(!makeQuiz(practice: relaunched).start(scope: .challenge(key)))
    quiz.quit()
  }

  /// Started and quit before any answer, nothing was taken, and the challenge starts again.
  @Test func aChallengeQuitBeforeAnyAnswerIsNotTaken() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let key = key(0, level: .advanced)
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .challenge(key)))
    quiz.quit()

    #expect(practice.challengeResult(for: key) == nil)
    #expect(quiz.challengeResult == nil)
    let again = makeQuiz(practice: practice)
    #expect(again.start(scope: .challenge(key)))
    again.quit()
  }

  /// Twelve challenges opened from links, earlier days and other levels, once pushed today's out of
  /// a store of twelve, which let it be taken again.
  @Test func twelveChallengesFromLinksDoNotReopenTodays() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let today = key(30, level: .beginner)
    practice.recordChallenge(DailyChallengeResult(key: today, outcomes: [.right]))
    for offset in 0..<12 {
      practice.recordChallenge(DailyChallengeResult(key: key(offset, level: offset.isMultiple(of: 2) ? .advanced : .elementary, region: .spain), outcomes: [.wrong]))
    }
    #expect(practice.challengeResult(for: today) != nil)
    #expect(!makeQuiz(practice: practice).start(scope: .challenge(today)))
  }

  /// Beyond the cap, the earliest days go, whatever order they were taken in, so the latest day,
  /// which is today's, stays.
  @Test func theStoreDropsTheEarliestDaysBeyondItsCap() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let latest = key(DailyChallengeResult.keptCount + 2, level: .beginner)
    practice.recordChallenge(DailyChallengeResult(key: latest, outcomes: [.right]))
    for offset in 0..<(DailyChallengeResult.keptCount + 2) {
      practice.recordChallenge(DailyChallengeResult(key: key(offset, level: .beginner), outcomes: [.right]))
    }
    #expect(practice.challengeResults.count == DailyChallengeResult.keptCount)
    #expect(practice.challengeResult(for: latest) != nil)
    #expect(practice.challengeResult(for: key(2, level: .beginner)) == nil)
    #expect(practice.challengeResult(for: key(3, level: .beginner)) != nil)
    #expect(practice.challengeResults.map(\.key.day) == practice.challengeResults.map(\.key.day).sorted())
  }

  /// A quiz's later answers replace the result its first kept, and only one result is kept a key.
  @Test func aChallengesResultIsReplacedAsItGoes() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    let key = key(3, level: .beginner)
    practice.recordChallenge(DailyChallengeResult(key: key, outcomes: [.right, .wrong]))
    practice.recordChallenge(DailyChallengeResult(key: key, outcomes: [.right, .right]))
    #expect(practice.challengeResults.count == 1)
    #expect(practice.challengeResult(for: key)?.outcomes == [.right, .right])
  }

  /// A launch reads the results back, and Reset Practice keeps them, since forgetting one would
  /// let its challenge be taken again.
  @Test func theResultsSurviveALaunchAndAReset() {
    let getterSetter = GetterSetterFake()
    let result = DailyChallengeResult(key: key(0, level: .advanced, region: .spain), outcomes: [.right, .secondTry])
    let store = PracticeStore(getterSetter: getterSetter)
    store.recordChallenge(result)
    #expect(PracticeStore(getterSetter: getterSetter).challengeResult(for: result.key) == result)

    store.reset()
    #expect(store.challengeResult(for: result.key) == result)
    #expect(PracticeStore(getterSetter: getterSetter).challengeResult(for: result.key) == result)
  }

  /// Sharing says which level's challenge was shared, and never how it went.
  @Test func sharingSendsTheLevelAlone() throws {
    let spy = try #require(Current.analytics as? AnalyticsSpy)
    DailyChallengeResult(key: key(0, level: .advanced), outcomes: [.right, .wrong]).signalShare()
    let parameters = try #require(Array(zip(spy.signalNames, spy.signalParameters)).last { $0.0 == .tapShareChallenge }?.1)
    #expect(parameters == [ParameterKey.level.rawValue: "advanced"])
  }

  // The link.

  @Test func aLinkNamesItsChallengeAndOpensIt() throws {
    let key = DailyChallenge.Key(day: "2026-11-24", level: .intermediate, region: .spain)
    let link = try #require(URL.challengeDeeplink(key, source: .challengeLink))
    #expect(link.absoluteString == "conjugar://quiz/challenge?date=2026-11-24&level=intermediate&region=spain&version=\(DailyChallenge.contentVersion)&source=challengeLink")

    let router = AppRouter()
    router.handle(url: link)
    #expect(router.selectedTab == .quiz)
    #expect(router.pendingQuizStart == nil)
    #expect(router.pendingDailySession == nil)
    let request = try #require(router.pendingChallenge)
    #expect(request.source == .challengeLink)
    #expect(request.key(now: TestDate.today, level: .beginner, region: .latinAmerica) == key)
    #expect(request.version == DailyChallenge.contentVersion)
    #expect(!request.isFromAnotherVersion())
  }

  /// A link carries the content version of the app that shared it, and one from another version
  /// is recognized. A link with no version, as the quiz widget's, is this version's.
  @Test func aLinkWithAnotherContentVersionIsRecognized() throws {
    let version = DailyChallenge.contentVersion
    #expect(version.count == 8)
    #expect(version.allSatisfy { $0.isHexDigit })
    let key = DailyChallenge.Key(day: "2026-11-24", level: .beginner, region: .spain)
    let other = version == "00000000" ? "00000001" : "00000000"
    let link = try #require(URL.challengeDeeplink(key, source: .challengeLink, version: other))
    let router = AppRouter()
    router.handle(url: link)
    let request = try #require(router.pendingChallenge)
    #expect(request.version == other)
    #expect(request.isFromAnotherVersion())
    #expect(request.key(now: TestDate.today, level: .advanced, region: .latinAmerica) == key)

    let widget = AppRouter()
    widget.handle(url: try #require(URL.challengeDeeplink(nil, source: .challengeWidget)))
    let unversioned = try #require(widget.pendingChallenge)
    #expect(unversioned.version == nil)
    #expect(!unversioned.isFromAnotherVersion())
  }

  /// A part the link leaves out or names wrongly is the learner's own: today, their level, their
  /// region.
  @Test func aLinkWithoutAKeyAsksForTodaysAtTheLearnersLevel() throws {
    let now = try #require(CalendarDay.noon(of: "2026-11-30"))
    let widget = AppRouter()
    widget.handle(url: try #require(URL(string: "conjugar://quiz/challenge?source=challengeWidget")))
    let request = try #require(widget.pendingChallenge)
    #expect(request.source == .challengeWidget)
    #expect(request.key(now: now, level: .advanced, region: .spain) == DailyChallenge.Key(day: "2026-11-30", level: .advanced, region: .spain))

    let wrong = AppRouter()
    wrong.handle(url: try #require(URL(string: "conjugar://quiz/challenge?date=2026-13-01&level=expert&region=mars")))
    let fallback = try #require(wrong.pendingChallenge)
    #expect(fallback.source == .deeplink)
    #expect(fallback.key(now: now, level: .beginner, region: .latinAmerica) == DailyChallenge.Key(day: "2026-11-30", level: .beginner, region: .latinAmerica))
  }
}
