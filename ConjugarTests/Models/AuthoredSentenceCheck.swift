//
//  AuthoredSentenceCheck.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  The part of the machine check that Complete the Sentence's sentences and a choice's two
//  sentences share: one braced form that the engine writes in tú and in vos, frame words that
//  stand before it, and no word that a vos learner or a learner in Latin America would not use.
//

import Foundation
@testable import Conjugar

enum AuthoredSentenceCheck {
  /// Words a second-person singular sentence may not use, since it is asked in vos too.
  static let forbiddenInSecondSingular: Set<String> = ["tú", "ti", "contigo"]
  /// Words of vosotros, which no sentence uses.
  static let vosotrosWords: Set<String> = ["vosotros", "vosotras", "os", "vuestro", "vuestra", "vuestros", "vuestras"]

  static func words(of text: String) -> [String] {
    text.lowercased().split { !$0.isLetter }.map(String.init)
  }

  /// The sentence with its braces and what they hold taken out.
  static func outsideBraces(_ text: String) -> String {
    var result = ""
    var isInside = false
    for character in text {
      switch character {
      case "{":
        isInside = true
      case "}":
        isInside = false
      default:
        if !isInside {
          result.append(character)
        }
      }
    }
    return result
  }

  /// What is wrong with a sentence written in `written`, labeled `id`, or nothing.
  @MainActor
  static func problems(of sentence: GapSentence, id: String, written: DisplayPersonNumber) -> [String] {
    var problems: [String] = []
    if sentence.es.filter({ $0 == "{" }).count != 1 || sentence.es.filter({ $0 == "}" }).count != 1 || sentence.blankText?.isEmpty != false {
      problems.append("\(id): a sentence has one pair of braces around its form")
    }
    let words = Set(words(of: sentence.es))
    if !words.isDisjoint(with: vosotrosWords) {
      problems.append("\(id): a word of vosotros")
    }
    if written == .secondSingularTú, !words.isDisjoint(with: forbiddenInSecondSingular) {
      problems.append("\(id): a second-person sentence names tú, which vos would not")
    }
    for secondSingular in [DisplayPersonNumber.secondSingularTú, .secondSingularVos] {
      guard let question = QuizQuestion.sentence(sentence, secondSingular: secondSingular) else {
        problems.append("\(id): no question in \(secondSingular)")
        continue
      }
      guard let engine = question.writtenAnswer else {
        problems.append("\(id): the engine gives no form for \(sentence.tense) in \(secondSingular)")
        continue
      }
      guard sentence.frame(personNumber: question.personNumber) != nil, question.completedSentenceParts != nil else {
        problems.append("\(id): the words the frame supplies (\(question.frame.leading)) do not stand before the braces of \(sentence.es)")
        continue
      }
      // The braces are the tú form, so in vos they are checked only for the frame.
      if secondSingular == .secondSingularTú || written != .secondSingularTú {
        if sentence.writtenAnswer?.lowercased() != engine.lowercased() {
          problems.append("\(id): {\(sentence.blankText ?? "")} gives \(sentence.writtenAnswer ?? "nothing"), but the engine writes \(engine.lowercased())")
        }
      }
    }
    // A word of the sentence that is a tú form alone (tienes, puedes) would read wrong to a
    // learner whose setting is vos. Commands are left out, since sal, ten, and ven are words too.
    for word in Self.words(of: sentence.es.replacingOccurrences(of: "{\(sentence.blankText ?? "")}", with: " ")) {
      let cells = ConjugationMap.bundled.entries(for: word).flatMap(\.cells).filter { !$0.tense.isCommand }
      if !cells.isEmpty, cells.allSatisfy({ $0.personNumber == .secondSingularTú }) {
        problems.append("\(id): \(word) is a tú form, which vos would not use")
      }
    }
    return problems
  }
}
