//
//  PreteriteFeature.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/12/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

// Strong / suppletive preterites. A strong preterite **replaces
// the endings** of `PR{all}`, and because the imperfect subjunctives derive from
// the preterite (the "strong preterite" derivation rule), it replaces the
// `IS{all}` endings too. The *stem* a strong preterite runs on is per-verb
// residue (`StemFeature.strongPreterite`); this feature owns only the **endings**.
//
// A strong preterite forces its own IS endings (the `-ie-` family, or the j-preterite's `-e-`)
// **regardless of base**, `-ar` verbs included.
// So `andar` (cantar base) → anduve…anduvieron / **anduviera** (not `*anduvara`).
// On an `-er`/`-ir` base the IS override is a no-op (`-iera` is already regular).
nonisolated struct PreteriteEndings: ConjugationFeature {
  /// Endings keyed by person for the preterite and the two imperfect subjunctives.
  let pr: [EnginePersonNumber: String]
  let isRa: [EnginePersonNumber: String]
  let isSe: [EnginePersonNumber: String]

  func applies(to tense: EngineTense) -> Bool {
    Slot.isPreteriteSystem(tense)
  }

  /// `vos` falls back to the `tú` (secondSingular) form, as in the regular paradigm.
  func apply(stem: String, ending: String, tense: EngineTense, regularStem: String) -> (stem: String, ending: String) {
    guard let person = tense.personNumber else { return (stem, ending) }
    let key: EnginePersonNumber = (person == .secondSingularVos) ? .secondSingular : person
    let table: [EnginePersonNumber: String]
    switch tense {
    case .pretérito:
      table = pr
    case .imperfectoDeSubjuntivoRa:
      table = isRa
    case .imperfectoDeSubjuntivoSe:
      table = isSe
    default:
      return (stem, ending)
    }
    guard let replacement = table[key] else { return (stem, ending) }
    return (stem, replacement)
  }

  private static let regularIsRa: [EnginePersonNumber: String] = [
    .firstSingular: "iera", .secondSingular: "ieras", .thirdSingular: "iera",
    .firstPlural: "iéramos", .secondPlural: "ierais", .thirdPlural: "ieran"
  ]
  private static let regularIsSe: [EnginePersonNumber: String] = [
    .firstSingular: "iese", .secondSingular: "ieses", .thirdSingular: "iese",
    .firstPlural: "iésemos", .secondPlural: "ieseis", .thirdPlural: "iesen"
  ]
  // The j-preterite imperfect subjunctive: no -i- after the j (dijera, condujese).
  private static let jIsRa: [EnginePersonNumber: String] = [
    .firstSingular: "era", .secondSingular: "eras", .thirdSingular: "era",
    .firstPlural: "éramos", .secondPlural: "erais", .thirdPlural: "eran"
  ]
  private static let jIsSe: [EnginePersonNumber: String] = [
    .firstSingular: "ese", .secondSingular: "eses", .thirdSingular: "ese",
    .firstPlural: "ésemos", .secondPlural: "eseis", .thirdPlural: "esen"
  ]

  /// The "grave" strong preterite (unstressed 1s/3s), whose IS endings are the regular
  /// `-iera…/-iese…`.
  static let spEnd = PreteriteEndings(
    pr: [
      .firstSingular: "e", .secondSingular: "iste", .thirdSingular: "o",
      .firstPlural: "imos", .secondPlural: "isteis", .thirdPlural: "ieron"
    ],
    isRa: regularIsRa,
    isSe: regularIsSe
  )

  /// The j-preterite: 3p is **eron**, with no -i- after the j.
  static let spJend = PreteriteEndings(
    pr: [
      .firstSingular: "e", .secondSingular: "iste", .thirdSingular: "o",
      .firstPlural: "imos", .secondPlural: "isteis", .thirdPlural: "eron"
    ],
    isRa: jIsRa,
    isSe: jIsSe
  )

  /// The weak monosyllabic -i preterite, whose monosyllables are unaccented (di/dio, vi/vio). IS
  /// is forced to the regular `-iera…`, so dar → diera, not `*dara`.
  static let wpI = PreteriteEndings(
    pr: [
      .firstSingular: "i", .secondSingular: "iste", .thirdSingular: "io",
      .firstPlural: "imos", .secondPlural: "isteis", .thirdPlural: "ieron"
    ],
    isRa: regularIsRa,
    isSe: regularIsSe
  )
}

// The suppletive **fu-** preterite shared by ser and ir. A single feature, since it owns stem and
// endings together (the stem is not derived from any base).
nonisolated struct SuppletivePreterite: ConjugationFeature {
  func applies(to tense: EngineTense) -> Bool {
    Slot.isPreteriteSystem(tense)
  }

  func apply(stem: String, ending: String, tense: EngineTense, regularStem: String) -> (stem: String, ending: String) {
    guard let person = tense.personNumber else { return ("fu", ending) }
    let key: EnginePersonNumber = (person == .secondSingularVos) ? .secondSingular : person
    let table: [EnginePersonNumber: String]
    switch tense {
    case .pretérito:
      table = pr
    case .imperfectoDeSubjuntivoRa:
      table = isRa
    case .imperfectoDeSubjuntivoSe:
      table = isSe
    default:
      return ("fu", ending)
    }
    return ("fu", table[key] ?? ending)
  }

  private let pr: [EnginePersonNumber: String] = [
    .firstSingular: "i", .secondSingular: "iste", .thirdSingular: "e",
    .firstPlural: "imos", .secondPlural: "isteis", .thirdPlural: "eron"
  ]
  private let isRa: [EnginePersonNumber: String] = [
    .firstSingular: "era", .secondSingular: "eras", .thirdSingular: "era",
    .firstPlural: "éramos", .secondPlural: "erais", .thirdPlural: "eran"
  ]
  private let isSe: [EnginePersonNumber: String] = [
    .firstSingular: "ese", .secondSingular: "eses", .thirdSingular: "ese",
    .firstPlural: "ésemos", .secondPlural: "eseis", .thirdPlural: "esen"
  ]

  static let fue = SuppletivePreterite()
}
