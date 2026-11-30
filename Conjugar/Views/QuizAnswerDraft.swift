//
//  QuizAnswerDraft.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// What the learner has entered for the question on screen: the text in the answer field, its
/// selection, which the letter keys replace, and a Name the Form question's chosen tense and
/// person. The question's view starts with an empty one for each quiz, so nothing typed into one
/// round reaches the next.
struct QuizAnswerDraft {
  var text = ""
  var selection: TextSelection?
  var recognitionTense: DisplayTense?
  var recognitionPerson: DisplayPersonNumber?

  /// Whether the field holds nothing but whitespace, which Return does not check.
  var isBlank: Bool {
    text.allSatisfy(\.isWhitespace)
  }

  /// Empties the field for the next question, leaving the Name the Form choices, which the next
  /// question clears as it appears.
  mutating func clearText() {
    text = ""
    selection = nil
  }

  /// Replaces the field's selection, or inserts at its cursor, and leaves the cursor after the
  /// letter. With no selection known, the letter goes at the end.
  mutating func insert(_ letter: String) {
    guard
      case .selection(let range) = selection?.indices,
      range.lowerBound >= text.startIndex,
      range.upperBound <= text.endIndex
    else {
      text.append(letter)
      return
    }
    let offset = text.distance(from: text.startIndex, to: range.lowerBound) + letter.count
    text.replaceSubrange(range, with: letter)
    selection = TextSelection(insertionPoint: text.index(text.startIndex, offsetBy: offset))
  }

  /// The Name the Form answer the draft holds, or nil until the infinitive, the tense, and, unless
  /// the tense has none, the person are all given.
  func recognitionAnswer(for question: QuizQuestion) -> RecognitionAnswer? {
    guard
      let recognition = question.recognition,
      !isBlank,
      let recognitionTense,
      let choice = recognition.choice(for: recognitionTense)
    else {
      return nil
    }
    if choice.personNumbers.isEmpty {
      return RecognitionAnswer(infinitive: text, tense: recognitionTense, personNumber: .none)
    }
    guard let recognitionPerson, choice.personNumbers.contains(recognitionPerson) else {
      return nil
    }
    return RecognitionAnswer(infinitive: text, tense: recognitionTense, personNumber: recognitionPerson)
  }
}
