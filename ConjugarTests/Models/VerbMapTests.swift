//
//  VerbMapTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 6/13/26.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

@Suite("VerbMap")
struct VerbMapTests {
  static let map = VerbMap.shared

  static func form(_ infinitive: String, _ tense: EngineTense) -> String? {
    guard
      let entry = map.entry(for: infinitive),
      let model = ModelCatalog.model(forClass: entry.classNumber)
    else { return nil }
    if case .success(let conjugated) = Conjugator.conjugate(infinitive: infinitive, tense: tense, model: model) {
      return conjugated
    }
    return nil
  }

  // 4,815 <verb> elements collapse to 4,811 distinct infinitives, because four homonyms
  // contribute two elements each. A nonzero count proves the resource shipped in the
  // (test-hosted) bundle.
  @Test("map loads from the bundle: 4,811 distinct infinitives")
  func mapLoads() {
    #expect(Self.map.count == 4811, "loaded \(Self.map.count) entries (resource bundled?)")
  }

  @Test("verb-cell markers are stripped from the key", arguments: [
    "aborregar",
    "acaecer",
    "apostar"
  ])
  func bareKeys(infinitive: String) {
    #expect(Self.map.entry(for: infinitive) != nil, "missing bare key \(infinitive)")
  }

  @Test("the marker forms are NOT keys", arguments: ["aborregar(se)", "acaecer (DEF)", "apostar (1)"])
  func noMarkerKeys(raw: String) {
    #expect(Self.map.entry(for: raw) == nil, "marker leaked into key: \(raw)")
  }

  // Four neologisms absent from the class index, which `_build_verbmap.py` appends.
  @Test("neologisms outside the class index are present and glossed", arguments: [
    ("aguachicolear", "1", "steal water"),
    ("googlear", "1", "google"),
    ("ustedear", "1", "use usted"),
    ("viralizar", "1-4", "go viral")
  ])
  func legacyVerbs(infinitive: String, classNumber: String, gloss: String) {
    let entry = Self.map.entry(for: infinitive)
    #expect(entry?.classNumber == classNumber, "\(infinitive) class")
    #expect(entry?.gloss == gloss, "\(infinitive) gloss")
  }

  @Test("legacy neologisms conjugate via the map")
  func legacyConjugation() {
    #expect(Self.form("googlear", .presenteDeIndicativo(.firstSingular)) == "googleo")
    #expect(Self.form("viralizar", .pretérito(.firstSingular)) == "viralicé")
    #expect(Self.form("ustedear", .presenteDeIndicativo(.thirdSingular)) == "ustedea")
  }

  @Test("no verb is glossless")
  func noGlossless() {
    let glossless = Self.map.entries.values.filter { entry in
      entry.glosses.contains { $0.isEmpty }
    }
    #expect(glossless.isEmpty, "glossless: \(glossless.prefix(8).map(\.infinitive))")
  }

  // The map is generated from a literal transcription of a printed verb index, which has two
  // cells that are not verbs: "sobre(e)ntender" (its notation for the pair sobrentender /
  // sobreentender) and the misspelled "reeligir". A malformed key matches no corpus and gives
  // conjugar://verb/ an unopenable deeplink.
  @Test("every infinitive is spelled with Spanish letters only")
  func infinitivesAreWellFormed() {
    let wellFormed = /^[a-záéíóúüñ]+$/
    let malformed = Self.map.entries.keys.filter { $0.wholeMatch(of: wellFormed) == nil }.sorted()
    #expect(malformed.isEmpty, "malformed infinitives: \(malformed)")
  }

  // The two corrections of the malformed keys above. The class is unchanged in both
  // cases: reelegir conjugates exactly like elegir (6B-1), sobrentender like perder (5A).
  @Test("the corrected spellings are the keys", arguments: [
    ("reelegir", "6B-1", "reelect"), ("sobrentender", "5A", "infer")
  ])
  func correctedSpellings(infinitive: String, classNumber: String, gloss: String) {
    let entry = Self.map.entry(for: infinitive)
    #expect(entry?.classNumber == classNumber)
    #expect(entry?.gloss == gloss)
  }

  @Test("the misspellings are NOT keys", arguments: ["reeligir", "sobre(e)ntender"])
  func misspellingsAreGone(raw: String) {
    #expect(Self.map.entry(for: raw) == nil, "misspelled key still present: \(raw)")
  }

  @Test("glosses are reused verbatim from the oracle / old verbs.xml", arguments: [
    ("abrir", "open"), ("decir", "say"), ("tener", "have"),
    ("caber", "fit"), ("salir", "exit"), ("hacer", "do")
  ])
  func reusedGlosses(infinitive: String, gloss: String) {
    #expect(Self.map.entry(for: infinitive)?.gloss == gloss)
  }

  @Test("the map uses exactly 106 distinct class numbers")
  func distinctClassCount() {
    let used = Set(Self.map.entries.values.flatMap(\.classNumbers))
    #expect(used.count == 106, "distinct class numbers in map = \(used.count)")
  }

  @Test("every class number used by the map resolves in the catalog")
  func everyMapClassResolves() {
    let used = Set(Self.map.entries.values.flatMap(\.classNumbers))
    let unresolved = used.filter { ModelCatalog.model(forClass: $0) == nil }.sorted()
    #expect(unresolved.isEmpty, "unresolved class numbers: \(unresolved)")
  }

  @Test("reflexive-only verbs carry rx (and gloss the reflexive sense)", arguments: [
    // aborregar: the gloss is "become fleecy" (RAE: cielo cubrirse de nubes a modo
    // de vellones).
    ("aborregar", "become fleecy"), ("arrepentir", "repent"), ("atrever", "dare"), ("jactar", "boast")
  ])
  func reflexiveFlag(infinitive: String, gloss: String) {
    let entry = Self.map.entry(for: infinitive)
    #expect(entry?.isReflexive == true, "\(infinitive) should be reflexive")
    #expect(entry?.gloss == gloss)
  }

  @Test("non-reflexive verbs do not carry rx", arguments: ["abrir", "comer", "hablar", "abrazar"])
  func nonReflexive(infinitive: String) {
    #expect(Self.map.entry(for: infinitive)?.isReflexive == false)
  }

  // `haber` is #8, not #2: CORPES appears to annotate a compound tense as one verbal
  // element under the participle's lemma, so it counts only haber's independent uses
  // (hay, haber de). The spot checks further down the list are read off
  // docs/frequencies.txt, which VerbMapRankingTests pins to the app's own ordering.
  @Test("verbs carry the rank their counts imply", arguments: [
    ("ser", 1), ("estar", 2), ("tener", 3), ("ir", 4), ("haber", 8),
    ("recubrir", 1500), ("propugnar", 2000), ("zonificar", 4000)
  ])
  func frequencyRank(infinitive: String, rank: Int) {
    #expect(Self.map.entry(for: infinitive)?.frequencyRank == rank)
  }

  // quejar is reflexive-only; respectar and adir are DEFECTIVE, so the engine still
  // over-generates their forms here. CORPES puts adir and hacendar in the tail (they were tagger
  // artifacts, nouns read as verbs).
  @Test("frequency-gap verbs are present with expected class/gloss/rx", arguments: [
    ("circular", "1", "circulate", false),
    ("quejar", "1", "complain", true),
    ("egresar", "1", "graduate", false),
    ("respectar", "1", "concern", false),
    ("adir", "3", "accept inheritance", false),
    ("hacendar", "4A", "give property", false)
  ])
  func freqGapVerbs(infinitive: String, classNumber: String, gloss: String, reflexive: Bool) {
    let entry = Self.map.entry(for: infinitive)
    #expect(entry?.classNumber == classNumber, "\(infinitive) class")
    #expect(entry?.gloss == gloss, "\(infinitive) gloss")
    #expect(entry?.isReflexive == reflexive, "\(infinitive) rx")
  }

  @Test("frequency-gap verbs conjugate via the map")
  func freqGapConjugation() {
    #expect(Self.form("circular", .presenteDeIndicativo(.firstSingular)) == "circulo")
    #expect(Self.form("egresar", .presenteDeIndicativo(.firstSingular)) == "egreso")
    #expect(Self.form("quejar", .presenteDeIndicativo(.firstSingular)) == "quejo")
  }

  @Test("homonyms keep both senses in default order with distinct glosses", arguments: [
    ("apostar", ["4B", "1"], ["bet", "station"]),
    ("asolar", ["4B", "1"], ["raze", "scorch"]),
    ("aterrar", ["1", "4A"], ["terrify", "demolish"]),
    ("atestar", ["4A", "1"], ["stuff", "attest"])
  ])
  func homonyms(infinitive: String, classes: [String], glosses: [String]) {
    let entry = Self.map.entry(for: infinitive)
    #expect(entry?.isHomonym == true)
    #expect(entry?.classNumbers == classes)
    #expect(entry?.glosses == glosses)
  }

  // aterrar's default is the regular "terrify" sense (1 → aterro); its alternate is the
  // diphthong "demolish" sense (4A → atierro).
  @Test("homonym default vs. alternate sense conjugate on their own models")
  func homonymConjugation() {
    #expect(Self.form("aterrar", .presenteDeIndicativo(.firstSingular)) == "aterro")
    guard
      let entry = Self.map.entry(for: "aterrar"),
      let alternate = ModelCatalog.model(forClass: entry.classNumbers[1]),
      case .success(let form) = Conjugator.conjugate(infinitive: "aterrar", tense: .presenteDeIndicativo(.firstSingular), model: alternate)
    else { Issue.record("aterrar alternate sense failed to resolve/conjugate"); return }
    #expect(form == "atierro")
  }

  static let perClassSample: [(String, EngineTense, String)] = [
    ("abajar", .presenteDeIndicativo(.firstSingular), "abajo"),
    ("abanicar", .pretérito(.firstSingular), "abaniqué"),
    ("abogar", .pretérito(.firstSingular), "abogué"),
    ("averiguar", .pretérito(.firstSingular), "averigüé"),
    ("abrazar", .pretérito(.firstSingular), "abracé"),
    ("vencer", .presenteDeIndicativo(.firstSingular), "venzo"),
    ("coger", .presenteDeIndicativo(.firstSingular), "cojo"),
    ("leer", .pretérito(.thirdSingular), "leyó"),
    ("zurcir", .presenteDeIndicativo(.firstSingular), "zurzo"),
    ("dirigir", .presenteDeIndicativo(.firstSingular), "dirijo"),
    ("distinguir", .presenteDeIndicativo(.firstSingular), "distingo"),
    ("acertar", .presenteDeIndicativo(.firstSingular), "acierto"),     // 4A
    ("acordar", .presenteDeIndicativo(.firstSingular), "acuerdo"),     // 4B
    ("trocar", .presenteDeIndicativo(.firstSingular), "trueco"),       // 4B-1
    ("desosar", .presenteDeIndicativo(.firstSingular), "deshueso"),    // 4B-5
    ("avergonzar", .presenteDeIndicativo(.firstSingular), "avergüenzo"), // 4B-6
    ("atender", .presenteDeIndicativo(.firstSingular), "atiendo"),     // 5A
    ("morder", .presenteDeIndicativo(.firstSingular), "muerdo"),       // 5B
    ("mentir", .presenteDeIndicativo(.firstSingular), "miento"),       // 6A
    ("erguir", .presenteDeIndicativo(.firstSingular), "yergo"),        // 6A-1
    ("medir", .presenteDeIndicativo(.firstSingular), "mido"),          // 6B
    ("elegir", .presenteDeIndicativo(.firstSingular), "elijo"),        // 6B-1
    ("seguir", .presenteDeIndicativo(.firstSingular), "sigo"),         // 6B-2
    ("ceñir", .pretérito(.thirdSingular), "ciñó"),                     // 6B-3
    ("reír", .presenteDeIndicativo(.firstSingular), "río"),            // 6B-4
    ("dormir", .presenteDeIndicativo(.firstSingular), "duermo"),       // 6C
    ("discernir", .presenteDeIndicativo(.firstSingular), "discierno"), // 15
    ("jugar", .presenteDeIndicativo(.firstSingular), "juego"),         // 16
    ("adquirir", .presenteDeIndicativo(.firstSingular), "adquiero"),   // 17
    ("conocer", .presenteDeIndicativo(.firstSingular), "conozco"),     // 7A
    ("lucir", .presenteDeIndicativo(.firstSingular), "luzco"),         // 7B
    ("construir", .presenteDeIndicativo(.firstSingular), "construyo"), // 8
    ("caer", .presenteDeIndicativo(.firstSingular), "caigo"),          // 9
    ("oír", .presenteDeIndicativo(.firstSingular), "oigo"),            // 10
    ("oír", .pretérito(.thirdSingular), "oyó"),
    ("oír", .participioPasado, "oído"),
    ("salir", .presenteDeIndicativo(.firstSingular), "salgo"),         // 11
    ("valer", .presenteDeIndicativo(.firstSingular), "valgo"),         // 12
    ("asir", .presenteDeIndicativo(.firstSingular), "asgo"),           // 13
    ("ver", .presenteDeIndicativo(.firstSingular), "veo"),             // 14
    ("ver", .participioPasado, "visto"),
    ("argüir", .presenteDeIndicativo(.firstSingular), "arguyo"),       // 18
    ("ser", .presenteDeIndicativo(.firstSingular), "soy"),             // 19
    ("estar", .presenteDeIndicativo(.firstSingular), "estoy"),         // 20
    ("haber", .presenteDeIndicativo(.firstSingular), "he"),            // 21
    ("saber", .presenteDeIndicativo(.firstSingular), "sé"),            // 22
    ("caber", .presenteDeIndicativo(.firstSingular), "quepo"),         // 23
    ("ir", .presenteDeIndicativo(.firstSingular), "voy"),              // 24
    ("dar", .presenteDeIndicativo(.firstSingular), "doy"),             // 25
    ("poder", .presenteDeIndicativo(.firstSingular), "puedo"),         // 26
    ("querer", .presenteDeIndicativo(.firstSingular), "quiero"),       // 27
    ("decir", .presenteDeIndicativo(.firstSingular), "digo"),          // 28
    ("decir", .participioPasado, "dicho"),
    ("hacer", .presenteDeIndicativo(.firstSingular), "hago"),          // 29
    ("hacer", .pretérito(.thirdSingular), "hizo"),
    ("poner", .presenteDeIndicativo(.firstSingular), "pongo"),         // 30
    ("poner", .participioPasado, "puesto"),
    ("tener", .presenteDeIndicativo(.firstSingular), "tengo"),         // 31
    ("tener", .pretérito(.firstSingular), "tuve"),
    ("tener", .futuro(.firstSingular), "tendré"),
    ("venir", .presenteDeIndicativo(.firstSingular), "vengo"),         // 32
    ("traer", .presenteDeIndicativo(.firstSingular), "traigo"),        // 33
    ("traer", .pretérito(.firstSingular), "traje"),
    ("conducir", .presenteDeIndicativo(.firstSingular), "conduzco"),   // 34
    ("conducir", .pretérito(.firstSingular), "conduje"),
    ("andar", .pretérito(.firstSingular), "anduve")                   // 35
  ]

  @Test("per-class sample conjugates correctly via the map", arguments: perClassSample)
  func perClass(infinitive: String, tense: EngineTense, expected: String) {
    #expect(Self.form(infinitive, tense) == expected, "\(infinitive) \(tense)")
  }

  // Each compound maps to its base verb's class; the engine conjugates the compound's own stem
  // and the end-anchored features ride along, including the reír (6B-4) and oír (10) families.
  static let prefixSample: [(String, EngineTense, String)] = [
    ("detener", .presenteDeIndicativo(.firstSingular), "detengo"),
    ("detener", .pretérito(.firstSingular), "detuve"),
    ("detener", .imperativoAfirmativo(.secondSingular), "detén"),
    ("contener", .presenteDeIndicativo(.firstSingular), "contengo"),
    ("obtener", .presenteDeIndicativo(.firstSingular), "obtengo"),
    ("reconocer", .presenteDeIndicativo(.firstSingular), "reconozco"),
    ("descomponer", .presenteDeIndicativo(.firstSingular), "descompongo"),
    ("descomponer", .participioPasado, "descompuesto"),
    ("desdecir", .presenteDeIndicativo(.firstSingular), "desdigo"),
    ("prever", .presenteDeIndicativo(.firstSingular), "preveo"),
    ("prever", .participioPasado, "previsto"),
    ("convenir", .presenteDeIndicativo(.firstSingular), "convengo"),
    ("rehacer", .pretérito(.thirdSingular), "rehízo"),
    ("freír", .presenteDeIndicativo(.firstSingular), "frío"),
    ("freír", .pretérito(.thirdSingular), "frio"),
    ("sonreír", .gerundio, "sonriendo"),
    ("desleír", .presenteDeIndicativo(.firstSingular), "deslío"),
    ("desoír", .presenteDeIndicativo(.firstPlural), "desoímos"),
    ("desoír", .imperativoAfirmativo(.secondPlural), "desoíd"),
    ("desoír", .presenteDeIndicativo(.firstSingular), "desoigo")
  ]

  @Test("prefix payoff: compounds conjugate on their own stem", arguments: prefixSample)
  func prefixPayoff(infinitive: String, tense: EngineTense, expected: String) {
    #expect(Self.form(infinitive, tense) == expected, "\(infinitive) \(tense)")
  }

  // Class 3-14 (abolir) is defective: it intentionally suppresses present-1s and returns
  // `.failure` there, so it is exempt from the no-error check.
  static let defectiveClasses: Set<String> = ["3-14"]

  @Test("every class has a representative verb that conjugates without error")
  func everyClassReachable() {
    var representative: [String: String] = [:]
    for entry in Self.map.entries.values {
      representative[entry.classNumber] = entry.infinitive
    }
    var broken: [String] = []
    for (classNumber, infinitive) in representative {
      guard let model = ModelCatalog.model(forClass: classNumber) else { broken.append(classNumber); continue }
      if Self.defectiveClasses.contains(classNumber) { continue }
      if case .failure = Conjugator.conjugate(infinitive: infinitive, tense: .presenteDeIndicativo(.firstSingular), model: model) {
        broken.append("\(classNumber):\(infinitive)")
      }
    }
    #expect(broken.isEmpty, "classes with no working representative: \(broken.sorted())")
    #expect(representative.count == 106, "representatives cover \(representative.count) classes")
  }

  @Test("the frequency list is every entry in rank order")
  func frequencyListIsEveryEntryInRankOrder() {
    let map = VerbMap.shared
    #expect(map.entriesByFrequency.map(\.frequencyRank) == Array(1...map.rankCount))
    #expect(map.entriesByFrequency.allSatisfy { map.entry(for: $0.infinitive) == $0 })
    for band in FrequencyBand.allCases {
      let filtered = map.entries.values.filter { $0.isIn(band) }.sorted { $0.frequencyRank < $1.frequencyRank }
      #expect(map.entries(in: band) == filtered, "\(band)")
    }
  }

  @Test("isIrregular agrees with verbType for every verb")
  func isIrregularAgreesWithVerbType() {
    for entry in VerbMap.shared.entriesByFrequency {
      #expect((Conjugator.verbType(infinitive: entry.infinitive) == .irregular) == entry.isIrregular, "\(entry.infinitive)")
    }
    let regular = Set(VerbMap.shared.entriesByFrequency.filter { !$0.isIrregular }.map(\.classNumber))
    #expect(regular == ["1", "2", "3"])
  }
}
