//
//  ConjugatorError.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/12/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

enum ConjugatorError: Error, Equatable {
  case infinitiveTooShort
  /// Infinitive does not end in -ar, -er, or -ir/-ír. Associated value is the ending.
  case invalidInfinitiveEnding(String)
  /// The requested affirmative-imperative person has no form in the regular
  /// paradigm (usted/nosotros/ustedes are derived from the subjunctive).
  case imperativeNotAvailable(EnginePersonNumber)
  /// The requested slot has no form at all for this defective verb (abolir: only the slots
  /// whose post-stem vowel is -i-, -ie-, or -io- exist).
  case noForm(EngineTense)
}
