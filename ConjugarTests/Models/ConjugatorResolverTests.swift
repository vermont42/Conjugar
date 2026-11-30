//
//  ConjugatorResolverTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 6/13/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

// The resolver. `VerbMapTests` drives the data path with an explicit catalog model; these tests
// drive the no-`model:` entry points (`conjugate(infinitive:tense:)` and `conjugateAll(...)`),
// which resolve the model from the map themselves. They replay `VerbMapTests`'s samples through
// those entry points, plus the homonym default, the fallback policy, and the all-forms wiring.
@Suite("Conjugator resolver (conjugate by name)")
struct ConjugatorResolverTests {
  /// Nil on failure, so that a failure surfaces as a clear mismatch.
  static func form(_ infinitive: String, _ tense: EngineTense) -> String? {
    if case .success(let conjugated) = Conjugator.conjugate(infinitive: infinitive, tense: tense) {
      return conjugated
    }
    return nil
  }

  @Test("per-class sample conjugates correctly by name", arguments: VerbMapTests.perClassSample)
  func perClassByName(infinitive: String, tense: EngineTense, expected: String) {
    #expect(Self.form(infinitive, tense) == expected, "\(infinitive) \(tense)")
  }

  // A compound maps to its base verb's class, and the conjugator conjugates the compound's own
  // stem, with the end-anchored features riding along, the reír and oír families included.
  @Test("prefix payoff: compounds conjugate on their own stem by name", arguments: VerbMapTests.prefixSample)
  func prefixPayoffByName(infinitive: String, tense: EngineTense, expected: String) {
    #expect(Self.form(infinitive, tense) == expected, "\(infinitive) \(tense)")
  }

  // The resolver conjugates the default (first, everyday) sense; `VerbMapTests` covers the other.
  @Test("homonyms conjugate their default sense by name", arguments: [
    ("apostar", "apuesto"),  // default 4B (bet) — mostrar diphthong, not regular 1 (station)
    ("asolar", "asuelo"),   // default 4B (raze)
    ("aterrar", "aterro"),   // default 1 (terrify) — regular, not 4A (demolish → atierro)
    ("atestar", "atiesto")  // default 4A (stuff) — diphthong, not regular 1 (attest)
  ])
  func homonymDefaultByName(infinitive: String, expected: String) {
    #expect(Self.form(infinitive, .presenteDeIndicativo(.firstSingular)) == expected)
  }

  // A verb not in the 4,811-verb map falls back to a regular base inferred from the ending
  // (the policy documented in `Conjugator.resolvedModel`).
  @Test("off-list verbs fall back to regular-by-ending", arguments: [
    ("plopar", EngineTense.presenteDeIndicativo(.firstSingular), "plopo"),
    ("plopar", .pretérito(.thirdSingular), "plopó"),
    ("zumber", .presenteDeIndicativo(.firstSingular), "zumbo"),
    ("frobir", .gerundio, "frobiendo")
  ])
  func offListFallback(infinitive: String, tense: EngineTense, expected: String) {
    #expect(VerbMap.shared.entry(for: infinitive) == nil, "\(infinitive) unexpectedly in the map")
    #expect(Self.form(infinitive, tense) == expected, "\(infinitive) \(tense)")
  }

  @Test("invalid infinitives still fail the same way through the resolver")
  func invalidStillFails() {
    if case .success = Conjugator.conjugate(infinitive: "hello", tense: .gerundio) {
      Issue.record("Infinitive not ending in -ar/-er/-ir should fail, even via the resolver.")
    }
    if case .success = Conjugator.conjugate(infinitive: "a", tense: .gerundio) {
      Issue.record("Too-short infinitive should fail.")
    }
  }

  // This pins the no-`model:` path to the independently tested explicit path, so that the two
  // cannot silently diverge.
  @Test("by-name == explicit model for mapped verbs", arguments: [
    "tener", "oír", "reír", "conducir", "hacer", "construir", "ir", "haber", "abrir", "cantar"
  ])
  func byNameMatchesExplicit(infinitive: String) {
    guard
      let entry = VerbMap.shared.entry(for: infinitive),
      let model = ModelCatalog.model(forClass: entry.classNumber)
    else { Issue.record("\(infinitive) did not resolve in the map/catalog"); return }
    let slots: [EngineTense] = [
      .presenteDeIndicativo(.firstSingular), .pretérito(.thirdSingular),
      .futuro(.firstSingular), .participioPasado, .gerundio,
      .imperativoAfirmativo(.secondSingular)
    ]
    for tense in slots {
      let byName = Conjugator.conjugate(infinitive: infinitive, tense: tense)
      let byModel = Conjugator.conjugate(infinitive: infinitive, tense: tense, model: model)
      #expect(byName == byModel, "\(infinitive) \(tense): by-name \(byName) != by-model \(byModel)")
    }
  }

  @Test("conjugateAll by name surfaces alternates")
  func conjugateAllByName() {
    if case .success(let forms) = Conjugator.conjugateAll(infinitive: "erguir", tense: .presenteDeIndicativo(.firstSingular)) {
      #expect(forms == ["yergo", "irgo"], "erguir present-1s all forms: \(forms)")
    } else {
      Issue.record("erguir conjugateAll by name failed")
    }
    if case .success(let forms) = Conjugator.conjugateAll(infinitive: "roer", tense: .presenteDeIndicativo(.firstSingular)) {
      #expect(forms == ["roo", "roigo", "royo"], "roer present-1s all forms: \(forms)")
    } else {
      Issue.record("roer conjugateAll by name failed")
    }
    if case .success(let forms) = Conjugator.conjugateAll(infinitive: "hablar", tense: .presenteDeIndicativo(.firstSingular)) {
      #expect(forms == ["hablo"])
    } else {
      Issue.record("hablar conjugateAll by name failed")
    }
  }
}
