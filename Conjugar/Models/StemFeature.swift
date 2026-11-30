//
//  StemFeature.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/12/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

// A feature that **rebuilds the stem from the regular base stem** (the
// `regularStem` seam) in a given slot set. Unlike the features that transform the
// *running* `(stem, ending)`, this one discards the running stem and derives a
// fresh one from the base, so it **resets** any prior diphthong/raise in its
// slots: tener → `tengo`/`tenga` (not `*tiengo`) beside `tienes`/`tiene`/`tienen`,
// because the feature builds `teng-` from the regular `ten-`, not from the
// diphthongized `tien-`.
//
// Every operation is **end-anchored** (append to / swap the end of the regular
// stem, or, for a genuinely suppletive form, replace it whole), so prefixed
// verbs ride free: `reconoc` → `reconozc`, `deten` → `detuv`, `compon` → `compus`.
nonisolated struct StemFeature: ConjugationFeature {
  enum Operation {
    case append(String)
    case swapSuffix(from: String, to: String)
    /// Replace the whole stem (a suppletive form with no shared base, as the present
    /// subjunctive's `se-`, `hay-`, `sep-`, `quep-`, and `vay-`).
    case replaceWhole(String)
  }

  let operation: Operation
  let slots: @Sendable (EngineTense) -> Bool

  func applies(to tense: EngineTense) -> Bool {
    slots(tense)
  }

  func apply(stem: String, ending: String, tense: EngineTense, regularStem: String) -> (stem: String, ending: String) {
    switch operation {
    case let .append(suffix):
      return (regularStem + suffix, ending)
    case let .swapSuffix(from, to):
      guard regularStem.hasSuffix(from) else { return (stem, ending) }
      return (String(regularStem.dropLast(from.count)) + to, ending)
    case let .replaceWhole(whole):
      return (whole, ending)
    }
  }

  static let g1g = StemFeature(operation: .append("g"), slots: Slot.isSubjFrom1s)   // salir→salgo, tener→tengo
  static let g1ig = StemFeature(operation: .append("ig"), slots: Slot.isSubjFrom1s) // caer→caigo, traer→traigo
  static let zc = StemFeature(operation: .swapSuffix(from: "c", to: "zc"), slots: Slot.isSubjFrom1s) // conocer→conozco
  static let yAdd = StemFeature(operation: .append("y"), slots: Slot.isYAdd)         // construir→construyo

  static func strongPreterite(from: String, to: String) -> StemFeature {
    StemFeature(operation: .swapSuffix(from: from, to: to), slots: Slot.isPreteriteSystem)
  }

  static func contractedFuture(from: String, to: String) -> StemFeature {
    StemFeature(operation: .swapSuffix(from: from, to: to), slots: Slot.isFutureSystem)
  }

  /// An explicit irregular **1s/subjunctive** stem (decir's dig-), used where the
  /// `-go` is not a productive append (`subj-from-1s` slots).
  static func irregularFirstSingular(from: String, to: String) -> StemFeature {
    StemFeature(operation: .swapSuffix(from: from, to: to), slots: Slot.isSubjFrom1s)
  }
}
