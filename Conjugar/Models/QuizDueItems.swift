//
//  QuizDueItems.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// How the default quiz mixes in items the practice record says are due, so that a learner who
/// never opens a review still relearns. They take slots of the round's mix
/// (`round(cells:band:placing:excluding:using:)`), from Ten More on (`QuizScope.mixesDueItems`).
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
        if let cell = missedCellAsked(missed, of: item, infinitive: infinitive, asks: asks) {
          drawn.append((item, QuizQuestion(infinitive, cell.tense, cell.personNumber)))
          continue
        }
        guard let cell = cellsShowing(key, of: infinitive, asks: asks).randomElement(using: &generator) else {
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
        if let verb = regularVerb(for: cell, ending: ending, in: patternBand, excluding: used, cache: &regularVerbsByEnding, using: &generator) {
          drawn.append((item, QuizQuestion(verb, cell.tense, cell.personNumber)))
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

  /// A regular verb of `ending` from the band, at random, for a pattern's cell: one the quiz asks
  /// in the cell (`asks(_:in:)`), none of `used`, and regular in the cell itself, since a verb of
  /// a regular model may still change a letter there (llegué). A draw that finds an irregular one
  /// tries again, up to `attemptsPerPattern` times. `cache` keeps each ending's verbs for the rest
  /// of a draw.
  static func regularVerb(
    for cell: ConjugationCell,
    ending: RegularRoot,
    in frequencyBand: FrequencyBand?,
    excluding used: Set<String> = [],
    cache: inout [String: [String]],
    using generator: inout some RandomNumberGenerator
  ) -> String? {
    let candidates = cache[ending.practiceKey] ?? regularVerbs(ending: ending, in: frequencyBand)
    cache[ending.practiceKey] = candidates
    let fitting = candidates.filter { !used.contains($0) && asks($0, in: cell) }
    for _ in 0..<attemptsPerPattern {
      guard let verb = fitting.randomElement(using: &generator) else {
        return nil
      }
      if isIrregular(verb, in: cell) == false {
        return verb
      }
    }
    return nil
  }

  private static let attemptsPerPattern = 8

  /// Whether `recordQuestions` would ask the item, given room: a key conjugation of a verb in
  /// `recordedVerbBand`, nil for every verb, whose standing miss can be asked again or that has a
  /// cell showing it; or a pattern whose cell `asks` allows. A line that counts what a session will
  /// ask, or says when it next has something, counts with this, so that it promises nothing the
  /// session leaves out.
  static func recordAsks(
    _ item: PracticeItem,
    asks: (ConjugationCell) -> Bool,
    recordedVerbBand: FrequencyBand?,
    missedCell: PracticeRecord.Cell?
  ) -> Bool {
    switch item {
    case let .keyConjugation(infinitive, key):
      guard let entry = VerbMap.shared.entry(for: infinitive), recordedVerbBand.map(entry.isIn) ?? true else {
        return false
      }
      return missedCellAsked(missedCell, of: item, infinitive: infinitive, asks: asks) != nil
        || !cellsShowing(key, of: infinitive, asks: asks).isEmpty
    case .pattern:
      guard let cell = item.cell, item.ending != nil else {
        return false
      }
      return asks(cell)
    }
  }

  /// The cell of a key conjugation's standing miss, when `asks` allows it, the quiz asks it of the
  /// verb, and it still exercises the item.
  private static func missedCellAsked(
    _ missed: PracticeRecord.Cell?,
    of item: PracticeItem,
    infinitive: String,
    asks: (ConjugationCell) -> Bool
  ) -> ConjugationCell? {
    guard let cell = missed?.conjugationCell, asks(cell), QuizDraw.asks(infinitive, in: cell),
          PracticeItem.exercised(by: infinitive, tense: cell.tense, personNumber: cell.personNumber) == item else {
      return nil
    }
    return cell
  }

  /// The irregular cells built on a key conjugation that `asks` allows, the quiz asks of the verb,
  /// and that show the key (`PracticeItem.mayRaise(_:of:in:)`).
  private static func cellsShowing(_ key: PracticeItem.Key, of infinitive: String, asks: (ConjugationCell) -> Bool) -> [ConjugationCell] {
    PracticeItem.irregularCells(of: infinitive, builtOn: key).filter { cell in
      asks(cell) && QuizDraw.asks(infinitive, in: cell) && PracticeItem.mayRaise(key, of: infinitive, in: cell)
    }
  }
}
