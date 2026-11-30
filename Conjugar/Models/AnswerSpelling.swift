//
//  AnswerSpelling.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// How the quiz reads what a learner typed, before comparing it with the accepted answers. Search
/// folds far more loosely (`SpellingComparison.fold` drops ñ's tilde), which is right for finding a verb
/// and wrong for grading one.
nonisolated enum AnswerSpelling {
  /// Case and runs of whitespace are not part of an answer: "  He   Hablado " is he hablado. The
  /// one such rule in the app: a search's query and a form's match read text the same way.
  static func normalized(_ answer: String) -> String {
    answer.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
  }

  /// The subject pronouns a learner may type before an answer: yo hablo is the presente for yo,
  /// pronoun and all. Every pronoun of the person counts, whichever one the question shows, and so
  /// does tú or él typed without its accent, since the pronoun is not what is being asked. A
  /// command takes none, nor does a form with no person.
  static func leadingPronouns(tense: DisplayTense, personNumber: DisplayPersonNumber) -> [String] {
    switch tense {
    case .imperativoPositivo, .imperativoNegativo, .gerundio, .participio, .infinitivo, .translation, .raízFutura:
      return []
    default:
      break
    }
    switch personNumber {
    case .firstSingular:
      return ["yo"]
    case .secondSingularTú:
      return ["tú", "tu"]
    case .secondSingularVos:
      return ["vos"]
    case .thirdSingular:
      return ["él", "el", "ella", "usted"]
    case .firstPlural:
      return ["nosotros", "nosotras"]
    case .secondPlural:
      return ["vosotros", "vosotras"]
    case .thirdPlural:
      return ["ellos", "ellas", "ustedes"]
    case .none:
      return []
    }
  }

  /// A normalized answer, then the same answer without what may lead it: before a subjunctive
  /// tense, a que (que hable), and then a subject pronoun of the asked person (que yo hable, yo
  /// hable). Many courses drill the subjunctive behind que, which is not what is being asked.
  static func candidates(for answer: String, tense: DisplayTense, personNumber: DisplayPersonNumber) -> [String] {
    let normalized = normalized(answer)
    var heads = [normalized]
    if tense.takesLeadingQue, normalized.hasPrefix(leadingQue) {
      heads.append(String(normalized.dropFirst(leadingQue.count)))
    }
    var candidates = heads
    for head in heads {
      for pronoun in leadingPronouns(tense: tense, personNumber: personNumber) where head.hasPrefix(pronoun + " ") {
        candidates.append(String(head.dropFirst(pronoun.count + 1)))
        break
      }
    }
    return candidates
  }

  /// A normalized answer without its leading que and subject pronoun, where `candidates` allows
  /// them: the most `candidates` takes away.
  static func withoutLeadingWords(_ normalized: String, tense: DisplayTense, personNumber: DisplayPersonNumber) -> String {
    var text = normalized
    if tense.takesLeadingQue, text.hasPrefix(leadingQue) {
      text = String(text.dropFirst(leadingQue.count))
    }
    for pronoun in leadingPronouns(tense: tense, personNumber: personNumber) where text.hasPrefix(pronoun + " ") {
      return String(text.dropFirst(pronoun.count + 1))
    }
    return text
  }

  private static let leadingQue = "que "
}

nonisolated private extension DisplayTense {
  /// Whether a learner may type que before the answer: the subjunctive tenses, simple and
  /// compound. A negative command is no plus the subjunctive, and que no hables is no command.
  var takesLeadingQue: Bool {
    switch self {
    case .presenteDeSubjuntivo, .imperfectoDeSubjuntivo1, .imperfectoDeSubjuntivo2, .futuroDeSubjuntivo,
         .perfectoDeSubjuntivo, .pluscuamperfectoDeSubjuntivo1, .pluscuamperfectoDeSubjuntivo2, .futuroPerfectoDeSubjuntivo:
      return true
    case .presenteDeIndicativo, .pretérito, .imperfectoDeIndicativo, .futuroDeIndicativo, .condicional,
         .perfectoDeIndicativo, .pretéritoAnterior, .pluscuamperfectoDeIndicativo, .futuroPerfecto, .condicionalCompuesto,
         .imperativoPositivo, .imperativoNegativo, .gerundio, .participio, .infinitivo, .translation, .raízFutura:
      return false
    }
  }
}
