//
//  ConjugationFeature.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/12/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

// **End-anchored constraint.** Every operation must be defined
// relative to the END of the stem (its last consonant / last vowel) or the
// START of the ending — never the start of the stem. That is what makes features
// prefix-invariant: `o-car` on `c` turns `sac` → `saqu`, and so it turns
// `resec` → `reseq` and any other `-car` stem for free, with the prefix riding
// along untouched. `o-yhiatus`/`o-llñ` likewise touch only the ending boundary,
// so `releer` → `releyó` needs no model of its own.
nonisolated protocol ConjugationFeature: Sendable {
  func applies(to tense: EngineTense) -> Bool

  /// Must be end-anchored (see the type doc). Called only when `applies(to: tense)` is true;
  /// returning the pair unchanged is fine when the trigger letter happens to be absent.
  ///
  /// `regularStem` is the verb's **base** stem (infinitive minus its two-letter ending), *before*
  /// any feature ran. It lets the 1s/subjunctive features and the residue stem features
  /// **rebuild** the stem from the regular base, discarding a prior diphthong/raise (the
  /// `subj-from-1s` last-wins reset: tener → `teng-`, not `*tieng-`). The other features ignore
  /// it.
  func apply(stem: String, ending: String, tense: EngineTense, regularStem: String) -> (stem: String, ending: String)

  /// True for a slot that this feature declares has no form at all (a defective verb, abolir),
  /// which the conjugator reports as `.noForm`. Defaults to `false`; `DefectiveFeature` opts in.
  func suppresses(_ tense: EngineTense) -> Bool
}

extension ConjugationFeature {
  nonisolated func suppresses(_ tense: EngineTense) -> Bool { false }
}

/// The named slot sets the feature catalog refers to by name. **STR** and **WK**
/// are the two recurring sets, and they are deliberately **disjoint**: an -ir
/// verb that both diphthongizes and raises splits its present
/// subjunctive cleanly along this line (PS{1s,2s,3s,3p} = STR, PS{1p,2p} = WK).
nonisolated enum Slot {
  /// **STR** ("stressed stem"): the slots where the stress falls on the stem, so a stem-vowel
  /// accent (or a diphthong) surfaces. Deliberately **excludes** voseo present-2s and
  /// imperative-2s: those are built on the regular stem and bypass the stem-vowel change
  /// (`vos enviás`, not *envíás`; `vos pensás`, not *piensás`).
  static func isStressedStem(_ tense: EngineTense) -> Bool {
    switch tense {
    case let .presenteDeIndicativo(pn), let .presenteDeSubjuntivo(pn):
      switch pn {
      case .firstSingular, .secondSingular, .thirdSingular, .thirdPlural:
        return true
      default:
        return false
      }
    case .imperativoAfirmativo(.secondSingular):
      return true
    default:
      return false
    }
  }

  /// **WK** ("weak -ir slots"): the unstressed-stem slots where an -ir verb raises e→i / o→u.
  /// Disjoint from STR, which lets the diphthong and raise features each fire on their own PS
  /// persons without conflict. `PR{1s,2s,1p,2p}` are **not** WK (sentí/sentiste/sentimos/
  /// sentisteis stay regular). Voseo slots are never WK.
  static func isWeakIr(_ tense: EngineTense) -> Bool {
    switch tense {
    case let .presenteDeSubjuntivo(pn):
      switch pn {
      case .firstPlural, .secondPlural:
        return true
      default:
        return false
      }
    case .pretérito(.thirdSingular), .pretérito(.thirdPlural),
         .gerundio,
         .imperfectoDeSubjuntivoRa, .imperfectoDeSubjuntivoSe:
      return true
    default:
      return false
    }
  }

  /// **subj-from-1s** target. The productive features (`g1-g`, `g1-ig`, `zc`) and any explicit
  /// irregular-1s residue rebuild the stem from the regular base here, so the whole present
  /// subjunctive is built on the PI-1s stem and a prior diphthong is reset (tengo/tenga, not
  /// `*tiengo`). Deliberately excludes `PI{2s,3s,3p}`, where a diphthong still surfaces
  /// (tienes/tiene/tienen).
  static func isSubjFrom1s(_ tense: EngineTense) -> Bool {
    switch tense {
    case .presenteDeIndicativo(.firstSingular), .presenteDeSubjuntivo:
      return true
    default:
      return false
    }
  }

  /// `y-add`'s slots (construir → construyo/construyes/construye/construyen, construya,
  /// **construye**). Like subj-from-1s but also the stressed PI persons and the tú imperative. The
  /// tú imperative is included because it equals PI{3s} (construye, oye, arguye) —
  /// without it the glide would be lost there (*construe). It stays out of the
  /// voseo/vosotros imperatives, which are regular (construí / construid).
  static func isYAdd(_ tense: EngineTense) -> Bool {
    switch tense {
    case let .presenteDeIndicativo(pn):
      switch pn {
      case .firstSingular, .secondSingular, .thirdSingular, .thirdPlural:
        return true
      default:
        return false
      }
    case .presenteDeSubjuntivo, .imperativoAfirmativo(.secondSingular):
      return true
    default:
      return false
    }
  }

  /// A strong or suppletive preterite stem drives the imperfect subjunctives too (the "strong
  /// preterite" derivation rule), so the strong-stem and strong-ending features span this whole
  /// set.
  static func isPreteriteSystem(_ tense: EngineTense) -> Bool {
    switch tense {
    case .pretérito, .imperfectoDeSubjuntivoRa, .imperfectoDeSubjuntivoSe:
      return true
    default:
      return false
    }
  }

  /// One future-stem override drives both the future and the conditional (the "future stem"
  /// derivation rule).
  static func isFutureSystem(_ tense: EngineTense) -> Bool {
    switch tense {
    case .futuro, .condicional:
      return true
    default:
      return false
    }
  }

  /// The only verbs with an irregular imperfect are `ser`/`ir`/`ver`; `ver`/`prever` route their
  /// `ve-`/`preve-` imperfect stem through `StemFeature` here (regular `-er` endings on the
  /// rebuilt stem), while `ser`/`ir` use literal residue.
  static func isImperfect(_ tense: EngineTense) -> Bool {
    if case .imperfectoDeIndicativo = tense { return true }
    return false
  }

  /// The suppletive-subjunctive verbs (`ser` sea-, `haber` haya-, `saber` sep-, `caber` quep-,
  /// `ir` vaya-) rebuild a fresh subjunctive stem here without touching the (separately
  /// suppletive) present indicative 1s, so this is `subj-from-1s` minus PI{1s}.
  static func isPresentSubjunctive(_ tense: EngineTense) -> Bool {
    if case .presenteDeSubjuntivo = tense { return true }
    return false
  }
}
