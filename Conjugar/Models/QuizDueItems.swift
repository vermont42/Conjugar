//
//  QuizDueItems.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// How the default quiz mixes in items the practice record says are due, so that a learner who
/// never opens a review still relearns.
nonisolated extension QuizDraw {
  /// At most this many of a round's questions come from the record.
  static let dueItemLimit = 3

  /// A question for each due item that the level asks and the band holds, in the record's order,
  /// most overdue first, and at most `limit`, each asked as `recordQuestions` asks it. An item the
  /// level does not ask, such as a yo pretérito looked up by a Beginner, or a looked-up verb
  /// beyond the band, waits for a review session, so that the default quiz stays within its level.
  static func dueQuestions(
    for items: [PracticeItem],
    band frequencyBand: FrequencyBand?,
    asks: (ConjugationCell) -> Bool,
    missedCell: (PracticeItem) -> PracticeRecord.Cell? = { _ in nil },
    limit: Int = dueItemLimit,
    using generator: inout some RandomNumberGenerator
  ) -> [QuizQuestion] {
    recordQuestions(
      for: items,
      recordedVerbBand: frequencyBand,
      patternBand: frequencyBand,
      asks: asks,
      missedCell: missedCell,
      limit: limit,
      using: &generator
    )
    .map(\.question)
  }

  /// A question for each of the first `limit` items that can be asked, with the item it asks.
  ///
  /// An item whose miss stands (`missedCell`) asks the cell missed, where `asks` allows it, so that
  /// a miss on tengas is reviewed as tengas, not tengo, and a miss on pensamos, a pattern, as
  /// pensamos, not another verb's nosotros. Otherwise a key conjugation asks a cell drawn from
  /// those built on it that are irregular, allowed, and show what the key shows
  /// (`PracticeItem.mayRaise(_:of:in:)`), so that a right answer moves it; and a pattern asks its
  /// cell of a regular verb of its ending drawn from `patternBand` (`regularVerbs(ending:in:)`). A
  /// verb the record names, a key conjugation's or a missed pattern's, must be in
  /// `recordedVerbBand`, nil for every verb. No cell is asked of a verb the quiz does not ask it
  /// of (`asks(_:in:)`), so a missed command of haber, from before the rule, is reviewed in a cell
  /// that shows its key.
  static func recordQuestions(
    for items: [PracticeItem],
    recordedVerbBand: FrequencyBand?,
    patternBand: FrequencyBand?,
    asks: (ConjugationCell) -> Bool,
    missedCell: (PracticeItem) -> PracticeRecord.Cell?,
    limit: Int,
    using generator: inout some RandomNumberGenerator
  ) -> [(item: PracticeItem, question: QuizQuestion)] {
    var drawn: [(item: PracticeItem, question: QuizQuestion)] = []
    var regularVerbsByEnding: [String: [String]] = [:]
    func isInBand(_ verb: String) -> Bool {
      guard let entry = VerbMap.shared.entry(for: verb) else {
        return false
      }
      return recordedVerbBand.map(entry.isIn) ?? true
    }

    for item in items where drawn.count < limit {
      let missed = missedCell(item)
      switch item {
      case let .keyConjugation(infinitive, key):
        guard isInBand(infinitive) else {
          continue
        }
        if let cell = missed?.conjugationCell, asks(cell), QuizDraw.asks(infinitive, in: cell),
           PracticeItem.exercised(by: infinitive, tense: cell.tense, personNumber: cell.personNumber) == item {
          drawn.append((item, QuizQuestion(infinitive, cell.tense, cell.personNumber)))
          continue
        }
        let showing = PracticeItem.irregularCells(of: infinitive, builtOn: key).filter { cell in
          asks(cell) && QuizDraw.asks(infinitive, in: cell) && PracticeItem.mayRaise(key, of: infinitive, in: cell)
        }
        guard let cell = showing.randomElement(using: &generator) else {
          continue
        }
        drawn.append((item, QuizQuestion(infinitive, cell.tense, cell.personNumber)))
      case .pattern:
        guard let cell = item.cell, let ending = item.ending, asks(cell) else {
          continue
        }
        let used = Set(drawn.map(\.question.verb))
        if let verb = missed?.verb, !used.contains(verb), isInBand(verb), QuizDraw.asks(verb, in: cell),
           PracticeItem.exercised(by: verb, tense: cell.tense, personNumber: cell.personNumber) == item {
          drawn.append((item, QuizQuestion(verb, cell.tense, cell.personNumber)))
          continue
        }
        let candidates = regularVerbsByEnding[ending.practiceKey] ?? regularVerbs(ending: ending, in: patternBand)
        regularVerbsByEnding[ending.practiceKey] = candidates
        let fitting = candidates.filter { !used.contains($0) && QuizDraw.asks($0, in: cell) }
        for _ in 0..<attemptsPerPattern {
          guard let verb = fitting.randomElement(using: &generator) else {
            break
          }
          if isIrregular(verb, in: cell) == false {
            drawn.append((item, QuizQuestion(verb, cell.tense, cell.personNumber)))
            break
          }
        }
      }
    }
    return drawn
  }

  /// The regular verbs of an ending that a pattern can ask, from the band. A pattern is its
  /// ending, so a draw over every verb takes its verb from `frequentBand`, not from the rare
  /// verbs that are most of every verb.
  static func regularVerbs(ending: RegularRoot, in frequencyBand: FrequencyBand?) -> [String] {
    verbs(in: frequencyBand ?? frequentBand)
      .filter { !$0.isIrregular && RegularRoot(infinitive: $0.infinitive) == ending }
      .map(\.infinitive)
  }

  /// The drawn questions with the due ones placed among them at random.
  static func mixing(_ due: [QuizQuestion], into drawn: [QuizQuestion], using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
    var questions = drawn
    for question in due {
      questions.insert(question, at: Int.random(in: 0...questions.count, using: &generator))
    }
    return questions
  }

  private static let attemptsPerPattern = 8
}
