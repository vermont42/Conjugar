//
//  QuizUnaskedCommands.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// The verbs whose commands the quiz never asks, because nobody gives them: "(tú) ¡he!",
/// "(ustedes) ¡existan!", "(tú) ¡puede!". The engine still conjugates them, and the verb page
/// still shows them, since the forms exist; the list is one of use. sepa and quiera are commands
/// people give ("sepan que…"), so saber and querer are not on it. The list was drawn from the
/// 1,000 most frequent verbs.
nonisolated extension QuizDraw {
  static let uncommandedVerbs: Set<String> = [
    // Auxiliaries and modals, which go with another verb rather than with an order.
    "haber", "poder", "deber", "soler",
    // Said of events and things: nobody is told to happen, to last, or to cost.
    "ocurrir", "suceder", "existir", "resultar", "surgir", "transcurrir", "funcionar", "durar",
    "costar", "valer", "caber", "bastar", "sobrar", "abundar", "predominar", "estallar", "brotar",
    // Relations between things.
    "parecer", "significar", "consistir", "constar", "corresponder", "pertenecer", "equivaler",
    "radicar", "incidir", "conllevar", "oscilar", "carecer", "constituir",
    // gustar's kind, whose person is the one something pleases or hurts, not the one who acts.
    "gustar", "encantar", "interesar", "importar", "doler", "apetecer", "fascinar",
    // States nobody chooses.
    "nacer", "fallecer", "desconocer", "merecer"
  ]

  /// Whether the quiz asks the verb in the cell. Every draw of a quiz question asks this, so that
  /// no round, review, challenge, or widget asks a command nobody gives.
  static func asks(_ verb: String, in cell: ConjugationCell) -> Bool {
    asks(verb, in: cell.tense)
  }

  static func asks(_ verb: String, in tense: DisplayTense) -> Bool {
    !(tense.isCommand && uncommandedVerbs.contains(verb))
  }
}
