//
//  WhatTheQuizAsksTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What the quiz asks across many rounds: no command nobody gives, commands and the two
//  imperfectos de subjuntivo at the shares their weights give, and Advanced's verbs mostly from
//  the 1,000 most frequent.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct WhatTheQuizAsksTests {
  private static let roundsPerLevel = 1_000

  /// Each level's rounds, drawn once for the suite through `Quiz.start`, as the Quiz tab draws them.
  private static let rounds: [QuizLevel: [[QuizQuestion]]] = Dictionary(uniqueKeysWithValues: QuizLevel.allCases.map { level in
    (level, draw(level, rounds: roundsPerLevel, seed: 11))
  })

  private static func draw(_ level: QuizLevel, rounds: Int, seed: UInt64, region: Region = .latinAmerica) -> [[QuizQuestion]] {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: level.rawValue,
      Settings.regionKey: region.rawValue
    ]))
    let quiz = Quiz(settings: settings, gameCenter: GameCenterFake(), randomSource: SplitMix64(seed: seed), practice: PracticeStore(getterSetter: GetterSetterFake()))
    return (0..<rounds).map { _ in
      quiz.start()
      let questions = quiz.questions
      quiz.quit()
      return questions
    }
  }

  private static func isUnasked(_ question: QuizQuestion) -> Bool {
    !QuizDraw.asks(question.verb, in: question.tense)
  }

  private static func describe(_ question: QuizQuestion) -> String {
    "\(question.verb) \(question.tense) \(question.personNumber)"
  }

  @Test func theListHoldsTheVerbsNobodyCommandsAndNotThoseSomeoneDoes() {
    for verb in ["haber", "poder", "deber", "soler", "existir", "ocurrir", "parecer", "gustar", "doler", "nacer"] {
      #expect(QuizDraw.uncommandedVerbs.contains(verb), "\(verb)")
      #expect(!QuizDraw.asks(verb, in: .imperativoPositivo))
      #expect(!QuizDraw.asks(verb, in: .imperativoNegativo))
      #expect(QuizDraw.asks(verb, in: .presenteDeIndicativo))
    }
    for verb in ["saber", "querer", "ser", "estar", "tener", "ir", "morir", "depender", "suponer", "faltar"] {
      #expect(QuizDraw.asks(verb, in: .imperativoPositivo), "\(verb)")
    }
    // Every verb on the list is one the app conjugates, so that a misspelling hides nothing.
    for verb in QuizDraw.uncommandedVerbs {
      #expect(VerbMap.shared.entry(for: verb) != nil, "\(verb)")
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func noRoundAsksACommandNobodyGives(level: QuizLevel) throws {
    let rounds = try #require(Self.rounds[level])
    #expect(rounds.count == Self.roundsPerLevel)
    for (index, round) in rounds.enumerated() {
      #expect(round.count == QuizScope.roundLength, "\(level) round \(index)")
      for question in round where Self.isUnasked(question) {
        Issue.record("\(level) round \(index) asked \(Self.describe(question))")
      }
    }
  }

  /// haber leaves the core role in a command cell, and the other core verbs fill it.
  @Test func aBeginnerRoundStillAsksTwoCoreQuestions() throws {
    let rounds = try #require(Self.rounds[.beginner])
    for (index, round) in rounds.enumerated() {
      let core = round.filter { QuizDraw.isCore($0.verb) }
      #expect(core.count >= QuizDraw.minimumCoreQuestions, "round \(index): \(round.map(Self.describe))")
    }
  }

  /// A command weighs 1 at every level. Over a thousand rounds a share is within a point or two of
  /// its weight's; the old weights gave Beginner 40% commands and Intermediate 17%.
  @Test(arguments: [
    (QuizLevel.beginner, 1.0 / 4.0),
    (.elementary, 1.0 / 14.0),
    (.intermediate, 2.0 / 20.0),
    (.advanced, 2.0 / 30.0)
  ])
  func commandsTakeTheShareOfAWeightOfOne(level: QuizLevel, share: Double) throws {
    let commandWeight = level.pool.filter(\.tense.isCommand).reduce(0) { $0 + $1.weight }
    let totalWeight = level.pool.reduce(0) { $0 + $1.weight }
    #expect(Double(commandWeight) / Double(totalWeight) == share)
    let drawn = try #require(Self.rounds[level]).joined().filter { $0.choice == nil }
    let commands = drawn.filter(\.tense.isCommand)
    let actual = Double(commands.count) / Double(drawn.count)
    #expect(abs(actual - share) < 0.02, "\(level): \(actual), expected about \(share)")
  }

  /// The two imperfectos de subjuntivo are one tense written two ways: together they weigh what
  /// the presente de subjuntivo weighs, and each half of it.
  @Test func theTwoImperfectSubjunctivesShareOneTensesWeight() throws {
    let pool = QuizLevel.advanced.pool
    #expect(pool.reduce(0) { $0 + $1.weight } == 30)
    let weights = Dictionary(uniqueKeysWithValues: pool.map { ($0.tense, $0.weight) })
    #expect(weights[.imperfectoDeSubjuntivo1] == 1)
    #expect(weights[.imperfectoDeSubjuntivo2] == 1)
    #expect(weights[.presenteDeSubjuntivo] == 2)
    let drawn = try #require(Self.rounds[.advanced]).joined().filter { $0.choice == nil }
    let imperfect = drawn.filter { $0.tense == .imperfectoDeSubjuntivo1 || $0.tense == .imperfectoDeSubjuntivo2 }
    let present = drawn.filter { $0.tense == .presenteDeSubjuntivo }
    let expected = 2.0 / 30.0
    for (name, questions) in [("imperfecto", imperfect), ("presente", present)] {
      let actual = Double(questions.count) / Double(drawn.count)
      #expect(abs(actual - expected) < 0.015, "\(name) de subjuntivo: \(actual), expected about \(expected)")
    }
  }

  /// Advanced asks every verb, but two of a round's ten questions, a fifth, ask a verb beyond the
  /// 1,000 most frequent, against nearly half when it drew uniformly. A round with a choice
  /// question draws nine and asks two of them beyond, since the choice's verb is a frequent one.
  @Test func advancedAsksAFifthOfItsVerbsBeyondTheThousandMostFrequent() throws {
    let rounds = try #require(Self.rounds[.advanced])
    var beyond = 0
    var asked = 0
    var roundsAtTheCount = 0
    for round in rounds {
      let rare = round.filter { !(VerbMap.shared.entry(for: $0.verb)?.isIn(.top1000) ?? false) }
      #expect(rare.allSatisfy { $0.choice == nil })
      beyond += rare.count
      asked += round.count
      if rare.count == QuizDraw.beyondFrequentCount(of: QuizScope.roundLength) {
        roundsAtTheCount += 1
      }
    }
    let share = Double(beyond) / Double(asked)
    #expect(abs(share - QuizDraw.beyondFrequentShare) < 0.02, "\(share)")
    #expect(roundsAtTheCount >= rounds.count * 99 / 100, "\(roundsAtTheCount) of \(rounds.count)")
    #expect(QuizDraw.beyondFrequentCount(of: 10) == 2)
    #expect(QuizDraw.beyondFrequentCount(of: 9) == 2)
    #expect(QuizDraw.beyondFrequentCount(of: 5) == 1)
  }

  /// The bands below Advanced reach no verb beyond the 1,000, so their draws have no reach to give.
  @Test func intermediateStaysWithinItsBand() throws {
    let rounds = try #require(Self.rounds[.intermediate])
    for question in rounds.joined() {
      #expect(VerbMap.shared.entry(for: question.verb)?.isIn(.top1000) == true, "\(Self.describe(question))")
    }
  }

  @Test func theChallengeAsksNoCommandNobodyGives() {
    let calendar = Calendar(identifier: .gregorian)
    let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)) ?? .now
    for day in 0..<60 {
      guard let date = calendar.date(byAdding: .day, value: day, to: start) else {
        continue
      }
      for level in QuizLevel.allCases {
        for region in Region.allCases {
          let key = DailyChallenge.Key(date: date, level: level, region: region)
          for question in DailyChallenge.draw(for: key) where Self.isUnasked(question) {
            Issue.record("day \(day) \(level) \(region) asked \(Self.describe(question))")
          }
        }
      }
    }
  }

  /// A review of haber's he asks a cell built on it, never a command: not "(tú) ¡he!" nor "(usted)
  /// ¡no haya!", whatever the settings allow, and not even when the command was the cell missed.
  @Test func aReviewOfHaberAsksNoCommand() throws {
    let item = PracticeItem.keyConjugation(infinitive: "haber", key: .yoPresente)
    let missed = try #require(PracticeRecord.Cell(ConjugationCell(tense: .imperativoPositivo, personNumber: .secondSingularTú), verb: nil))
    for seed in UInt64(1)...200 {
      var generator = SplitMix64(seed: seed)
      let drawn = QuizDraw.recordQuestions(
        for: [item],
        recordedVerbBand: nil,
        patternBand: nil,
        asks: { _ in true },
        missedCell: { _ in seed.isMultiple(of: 2) ? missed : nil },
        limit: 1,
        using: &generator
      )
      let question = try #require(drawn.first?.question, "seed \(seed)")
      #expect(!question.tense.isCommand, "seed \(seed): \(Self.describe(question))")
    }
    #expect(QuizDraw.canAsk(item, asks: \.tense.isCommand) == false)
  }

  /// A pattern of the tú command of -ir verbs asks a regular verb someone commands, never existir,
  /// ocurrir, or consistir; and over every verb it asks one of the 1,000 most frequent.
  @Test(arguments: [FrequencyBand.top1000, nil])
  func aPatternAsksACommandSomeoneGives(band: FrequencyBand?) throws {
    let cell = ConjugationCell(tense: .imperativoPositivo, personNumber: .secondSingularTú)
    let item = try #require(PracticeItem.pattern(of: cell, ending: .ir))
    for seed in UInt64(1)...300 {
      var generator = SplitMix64(seed: seed)
      let review = QuizDraw.recordQuestions(
        for: [item],
        recordedVerbBand: nil,
        patternBand: band,
        asks: { _ in true },
        missedCell: { _ in nil },
        limit: 1,
        using: &generator
      )
      var speedGenerator = SplitMix64(seed: seed)
      let speed = QuizDraw.speedRoundQuestions(for: [item], levelAsks: { _ in true }, allows: { _ in true }, band: band, count: 1, using: &speedGenerator)
      for question in review.map(\.question) + speed {
        #expect(QuizDraw.asks(question.verb, in: cell), "seed \(seed): \(question.verb)")
        #expect(VerbMap.shared.entry(for: question.verb)?.isIn(.top1000) == true, "seed \(seed): \(question.verb)")
      }
    }
  }

  /// A quiz of chosen verbs, as My Verbs, Test Me, and a model's quiz are, asks haber only where
  /// it is not a command.
  @Test func aQuizOfHaberAsksNoCommand() {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [Settings.quizLevelKey: QuizLevel.beginner.rawValue]))
    let quiz = Quiz(settings: settings, gameCenter: GameCenterFake(), randomSource: SplitMix64(seed: 3), practice: PracticeStore(getterSetter: GetterSetterFake()))
    for count in [3, QuizScope.roundLength] {
      for _ in 0..<20 {
        quiz.start(scope: QuizScope(kind: .allVerbs, verbs: ["haber"], questionCount: count, source: .tab))
        #expect(!quiz.questions.isEmpty)
        for question in quiz.questions {
          #expect(question.tense == .presenteDeIndicativo, "\(Self.describe(question))")
        }
        quiz.quit()
      }
    }
  }

  /// No authored sentence or choice asks a command of a verb on the list.
  @Test func noAuthoredQuestionAsksACommandNobodyGives() {
    for sentence in GapSentences.all {
      guard let tense = sentence.displayTense else {
        continue
      }
      #expect(QuizDraw.asks(sentence.verb, in: tense), "\(sentence.id)")
    }
    for choice in ChoiceQuestions.all {
      for option in [choice.right, choice.other] {
        guard let tense = DisplayTense.allCases.first(where: { String(describing: $0) == option.tense }) else {
          continue
        }
        #expect(QuizDraw.asks(choice.verb, in: tense), "\(choice.id)")
      }
    }
  }
}
