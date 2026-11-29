//
//  AnswerSlip.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// A wrong answer near enough to a right one to earn one more attempt: a typing slip, not a
/// grammatical error.
nonisolated enum AnswerSlip {
  /// In a shorter answer, one letter off is too large a share of it to call a slip: sot for soy
  /// may be a typo, and may be a guess.
  static let minimumLetterCount = 4

  /// Whether a normalized answer is one slip from an accepted spelling: only accents (acute or
  /// grave), the diaeresis, and ñ's tilde, however many and in an answer of any length (cantaria
  /// for cantaría, ire for iré, sè for sé), or, in an answer of four letters or more, one
  /// insertion, deletion, substitution, or swap of two adjacent letters. The letters counted are
  /// the blank's: those of `target`, spaces excluded, less the leading words the frame supplies
  /// (`supplied`, lowercased), so that a compound tense's auxiliary counts and a negative
  /// command's "no" does not. ds for no des is a guess at a three-letter word.
  static func isSlip(_ answer: String, of target: String, supplied: [String] = []) -> Bool {
    guard answer != target else {
      return false
    }
    if ConjugationMatch.bareSpelling(answer) == ConjugationMatch.bareSpelling(target) {
      return true
    }
    guard blankLetterCount(of: target, supplied: supplied) >= minimumLetterCount else {
      return false
    }
    return SpellingComparison.editDistance(Array(answer), Array(target)) <= 1
  }

  private static func blankLetterCount(of target: String, supplied: [String]) -> Int {
    var words = target.split(whereSeparator: \.isWhitespace).map(String.init)
    if !supplied.isEmpty, words.starts(with: supplied) {
      words.removeFirst(supplied.count)
    }
    return words.joined().count
  }
}

nonisolated extension QuizQuestion {
  /// Whether a wrong answer is a slip that earns a second attempt. An answer that is itself
  /// another cell of the verb is never one, however near, because the accent is often the tense:
  /// hablo for habló is the presente, and hable for hablé the presente de subjuntivo. Nor is one
  /// that is another cell but for its accents and tildes, such as comio for comí, which is comió
  /// without its accent and so the wrong person.
  ///
  /// `askedTenses` are the tenses the session asks, nil for every tense. An answer that differs
  /// from a right one only in accents and is otherwise a cell in a tense the session does not
  /// ask is a slip after all: hablare for hablaré at a level that never shows the futuro de
  /// subjuntivo is a dropped accent, not a guess at that tense.
  func isSlip(_ answer: String, askedTenses: Set<DisplayTense>? = nil) -> Bool {
    guard grade(answer) != .totalMatch else {
      return false
    }
    let candidates = AnswerSpelling.candidates(for: answer, tense: tense, personNumber: personNumber)
    let accepted = acceptedAnswers
    let supplied = frame.suppliedWords
    let isNear = candidates.contains { candidate in
      accepted.contains { AnswerSlip.isSlip(candidate, of: $0, supplied: supplied) }
    }
    guard isNear else {
      return false
    }
    return !candidates.contains { isAnotherCell($0, askedTenses: askedTenses) }
  }

  /// Whether a text is, but for accents and tildes, a cell of the verb that this question does
  /// not ask. The cells whose forms are right answers here are left out, since esté is both yo's
  /// and él's presente de subjuntivo, and este for esté is a slip of either. So are the cells
  /// outside `askedTenses` when the text is a right answer but for its accents.
  private func isAnotherCell(_ text: String, askedTenses: Set<DisplayTense>?) -> Bool {
    var matches = Set(ConjugationMatch.cells(of: verb, equalTo: text, accents: .bare))
    guard !matches.isEmpty else {
      return false
    }
    let ownCells = Set(acceptedAnswers.flatMap { ConjugationMatch.cells(of: verb, equalTo: $0) })
    matches.subtract(ownCells)
    if let askedTenses, differsOnlyInAccents(text) {
      matches = matches.filter { askedTenses.contains($0.tense) }
    }
    return !matches.isEmpty
  }

  /// Whether a normalized text is an accepted answer but for its accents, the diaeresis, and ñ's
  /// tilde.
  func differsOnlyInAccents(_ text: String) -> Bool {
    let bare = ConjugationMatch.bareSpelling(text)
    return acceptedAnswers.contains { ConjugationMatch.bareSpelling($0) == bare }
  }
}
