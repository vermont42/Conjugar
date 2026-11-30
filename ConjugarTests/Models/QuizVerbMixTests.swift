//
//  QuizVerbMixTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  Which verbs the default quiz asks, judged on the quiz the Quiz tab starts, its ranked round and
//  Ten More: its level's frequency band, half of each round's questions in an irregular cell, the
//  core verbs, and the prefixed compounds.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
@Suite struct QuizVerbMixTests {
  private static let seeds: [UInt64] = Array(1...40)
  /// Three rounds, so that the proportions show at a length one round cannot.
  private static let roundCount = 3

  // Each level's sessions are drawn once for the suite.
  private static let sessions: [QuizLevel: [UInt64: [[QuizQuestion]]]] = Dictionary(uniqueKeysWithValues: QuizLevel.allCases.map { level in
    (level, Dictionary(uniqueKeysWithValues: seeds.map { ($0, session(level, seed: $0)) }))
  })

  /// The quiz the Quiz tab starts, as a learner meets it: a ranked round and two rounds of Ten
  /// More, each answered rightly, so that nothing is re-asked, a round to an array.
  private static func session(_ level: QuizLevel, seed: UInt64, rounds: Int = roundCount, region: Region = .spain) -> [[QuizQuestion]] {
    let quiz = Quiz.test(level: level, region: region, seed: seed)
    quiz.start()
    for _ in 1..<rounds {
      quiz.finishRound()
      quiz.continueSession()
    }
    let questions = quiz.questions
    #expect(!questions.contains { $0.isReask }, "seed \(seed): every answer is right, so nothing is re-asked")
    quiz.quit()
    return stride(from: 0, to: questions.count, by: QuizScope.roundLength).map { Array(questions[$0..<min($0 + QuizScope.roundLength, questions.count)]) }
  }

  private func rounds(_ level: QuizLevel, seed: UInt64) -> [[QuizQuestion]] {
    Self.sessions[level]?[seed] ?? []
  }

  private func defaultQuiz(_ level: QuizLevel, seed: UInt64) -> [QuizQuestion] {
    rounds(level, seed: seed).flatMap(\.self)
  }

  private func isIrregular(_ question: QuizQuestion) -> Bool {
    QuizDraw.isIrregular(question.verb, in: ConjugationCell(tense: question.tense, personNumber: question.personNumber)) == true
  }

  private func entry(_ question: QuizQuestion) -> VerbMapEntry? {
    VerbMap.shared.entry(for: question.verb)
  }

  @Test(arguments: zip(QuizLevel.allCases, [100, 300, 1_000, VerbMap.shared.count]))
  func eachLevelDrawsFromItsBand(level: QuizLevel, bandSize: Int) {
    #expect(QuizDraw.verbs(for: level).count == bandSize)
    for seed in Self.seeds {
      let ranks = defaultQuiz(level, seed: seed).map { entry($0)?.frequencyRank ?? Int.max }
      #expect(ranks.allSatisfy { $0 <= bandSize }, "seed \(seed): \(ranks.max() ?? 0)")
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func aDefaultQuizAsksEveryQuestion(level: QuizLevel) {
    for seed in Self.seeds {
      let questions = defaultQuiz(level, seed: seed)
      #expect(rounds(level, seed: seed).map(\.count) == Array(repeating: QuizScope.roundLength, count: Self.roundCount), "seed \(seed)")
      #expect(questions.allSatisfy { $0.writtenAnswer != nil }, "seed \(seed)")
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func halfTheQuestionsAskAnIrregularCell(level: QuizLevel) {
    for seed in Self.seeds {
      for round in rounds(level, seed: seed) {
        #expect(round.filter(isIrregular).count == QuizScope.roundLength / 2, "seed \(seed)")
      }
    }
  }

  /// tener is irregular in the presente and regular in the imperfecto, so the half is counted by
  /// cell, and a verb can be asked on either side of it.
  @Test func irregularityIsJudgedByCell() {
    let presente = ConjugationCell(tense: .presenteDeIndicativo, personNumber: .firstSingular)
    let imperfecto = ConjugationCell(tense: .imperfectoDeIndicativo, personNumber: .firstSingular)
    #expect(QuizDraw.isIrregular("tener", in: presente) == true)
    #expect(QuizDraw.isIrregular("tener", in: imperfecto) == false)
    #expect(QuizDraw.isIrregular("hablar", in: presente) == false)
    // A spelling change counts, as the verb page shows it in red.
    #expect(QuizDraw.isIrregular("llegar", in: ConjugationCell(tense: .pretérito, personNumber: .firstSingular)) == true)
    // A compound is judged by its participle, not by its haber.
    #expect(QuizDraw.isIrregular("hablar", in: ConjugationCell(tense: .perfectoDeIndicativo, personNumber: .firstSingular)) == false)
    #expect(QuizDraw.isIrregular("hacer", in: ConjugationCell(tense: .perfectoDeIndicativo, personNumber: .firstPlural)) == true)
    // abolir has no yo presente.
    #expect(QuizDraw.isIrregular("abolir", in: presente) == nil)
  }

  /// Only ser, ir, and ver are irregular there, so a round asks at most one irregular imperfecto.
  @Test(arguments: QuizLevel.allCases.filter { $0.entry(for: .imperfectoDeIndicativo) != nil })
  func theImperfectoAsksAtMostOneIrregularVerb(level: QuizLevel) {
    var irregularImperfectos = 0
    for seed in Self.seeds {
      for round in rounds(level, seed: seed) {
        let irregular = round.filter { $0.tense == .imperfectoDeIndicativo }.filter(isIrregular)
        #expect(irregular.count <= QuizDraw.maximumIrregularWhereFew, "seed \(seed): \(irregular.map(\.verb))")
        irregularImperfectos += irregular.count
      }
    }
    #expect(irregularImperfectos > 0)
  }

  /// Every round asks two core verbs, Ten More's too: a core slot asks an earlier round's question
  /// before it gives up its role.
  @Test(arguments: QuizLevel.allCases)
  func atLeastTwoQuestionsAskACoreVerb(level: QuizLevel) {
    for seed in Self.seeds {
      for (index, round) in rounds(level, seed: seed).enumerated() {
        #expect(round.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions, "seed \(seed), round \(index)")
      }
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func everyQuizAsksACompound(level: QuizLevel) {
    for seed in Self.seeds {
      for (index, round) in rounds(level, seed: seed).enumerated() {
        #expect(round.contains { VerbRelations.isCompound($0.verb) }, "seed \(seed), round \(index)")
      }
    }
  }

  @Test(arguments: [QuizLevel.intermediate, .advanced])
  func oneToThreeQuestionsAskARareCompound(level: QuizLevel) {
    var counts: Set<Int> = []
    for seed in Self.seeds {
      for (index, round) in rounds(level, seed: seed).enumerated() {
        let rare = round.filter { entry($0).map(QuizDraw.isRareCompound) ?? false }
        #expect(QuizDraw.rareCompoundRange.contains(rare.count), "seed \(seed), round \(index)")
        counts.insert(rare.count)
      }
    }
    #expect(counts == Set(QuizDraw.rareCompoundRange))
  }

  @Test(arguments: [QuizLevel.beginner, .elementary])
  func aNarrowBandHasNoRareCompound(level: QuizLevel) {
    #expect(!QuizDraw.verbs(for: level).contains(where: QuizDraw.isRareCompound))
  }

  /// A frequent compound is not held to the rare ones' one to three.
  @Test func frequentCompoundsDrawFreely() {
    let compoundCounts = Self.seeds.flatMap { seed in
      rounds(.elementary, seed: seed).map { round in round.filter { VerbRelations.isCompound($0.verb) }.count }
    }
    #expect((compoundCounts.max() ?? 0) > QuizDraw.rareCompoundRange.upperBound)
  }

  /// The regular questions take the three endings in turn, so -er and -ir verbs are not drowned
  /// by the many -ar verbs of a band. A round's five regular questions split two, two, and one,
  /// and the turn starts at an ending of the round's own, so over rounds each takes about a third.
  @Test(arguments: QuizLevel.allCases)
  func regularQuestionsSpreadAcrossTheEndings(level: QuizLevel) {
    var counts: [RegularRoot: Int] = [:]
    for seed in Self.seeds {
      for question in defaultQuiz(level, seed: seed) where !isIrregular(question) {
        if let ending = RegularRoot(infinitive: question.verb) {
          counts[ending, default: 0] += 1
        }
      }
    }
    let total = counts.values.reduce(0, +)
    for ending in [RegularRoot.ar, .er, .ir] {
      #expect(Double(counts[ending] ?? 0) > Double(total) * 0.25, "\(level) \(ending): \(counts)")
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func theMixKeepsTheLevelsCells(level: QuizLevel) {
    for seed in Self.seeds {
      for question in defaultQuiz(level, seed: seed) {
        #expect(level.entry(for: question.tense)?.asks(question.personNumber) == true, "\(question)")
      }
    }
  }

  /// The ranked round alone, the one Game Center scores, keeps the rules.
  @Test func theRankedRoundMixesToo() {
    for level in QuizLevel.allCases {
      for seed in Self.seeds.prefix(20) {
        let questions = rounds(level, seed: seed).first ?? []
        #expect(questions.count == 10)
        // From the second level up, a choice between two sentences takes one of the ten slots,
        // and counts toward the half by its verb and cell, as a typed question does.
        #expect(questions.filter { $0.choice != nil }.count == (level == .beginner ? 0 : 1))
        #expect(questions.filter(isIrregular).count == 5, "\(level) seed \(seed)")
        #expect(questions.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions, "\(level) seed \(seed)")
        #expect(questions.contains { VerbRelations.isCompound($0.verb) }, "\(level) seed \(seed)")
      }
    }
  }

  @Test func theMixHoldsInLatinAmerica() {
    for seed in Self.seeds.prefix(10) {
      for round in Self.session(.advanced, seed: seed, region: .latinAmerica) {
        #expect(round.allSatisfy { $0.personNumber != .secondPlural })
        #expect(round.filter(isIrregular).count == QuizScope.roundLength / 2, "seed \(seed)")
      }
    }
  }

  @Test func noProvisionalCountReachesABand() {
    #expect(VerbMap.shared.entries(in: .top1000).allSatisfy { !$0.hitsAreProvisional })
  }

  /// A scope's verbs are its own: the band and the mix are the default quiz's.
  @Test func aScopedQuizAsksOnlyItsVerbs() {
    let verbs = ["hablar", "comer", "vivir"]
    let quiz = Quiz.test(level: .advanced, seed: 3)
    #expect(quiz.start(scope: .myVerbs(verbs)))
    #expect(quiz.questions.allSatisfy { verbs.contains($0.verb) })
    #expect(quiz.questions.allSatisfy { !isIrregular($0) })
    quiz.quit()
  }
}
