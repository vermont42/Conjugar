//
//  AnswerDiagnosis.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// Why a wrong quiz answer is wrong, in the cases where the engine can say so for certain. Every
/// case is an exact construction from the verb's own model, compared with the answer as typed,
/// never a guess at what the learner meant, because a wrong diagnosis is worse than none. An
/// answer that fits no case gets none.
nonisolated enum AnswerDiagnosis: Equatable, Sendable {
  /// no habla or no hablas for no hables: a negative command written as the affirmative command or
  /// the indicative.
  case negativeCommand
  /// buscé for busqué, escogo for escojo: a stem-final consonant left unchanged before an ending
  /// that needs another spelling of it.
  case consonantSpelling(infinitive: String, from: String, to: String, beforeE: Bool)
  /// leió for leyó: the ending's i left unchanged between vowels.
  case endingIBecomesY(infinitive: String)
  /// bullió for bulló: the ending's i kept after a palatal.
  case endingLosesI(infinitive: String, after: String)
  /// envio for envío: the stem's i or u without its written accent.
  case stemAccent(infinitive: String, vowel: String)
  /// penso for pienso, sentió for sintió.
  case stemChangeMissing(infinitive: String, from: String, to: String)
  /// piensamos for pensamos: a stem change where the verb makes none.
  case stemChangeMisplaced(infinitive: String)
  /// dijieron for dijeron, trajiera for trajera: the regular ending's i kept after the j of a
  /// pretérito stem.
  case iAfterPreteriteJ(infinitive: String)
  /// hablastes for hablaste: the s of the other second-person forms added to the pretérito's.
  case preteriteFinalS(person: DisplayPersonNumber)
  /// oies for oyes, huio for huyo: an i written between vowels where the verb writes y.
  case iBetweenVowels(infinitive: String)
  /// tení for tuve, hacido for hecho: the form a regular verb would have. `tense` is where the
  /// irregularity lies, which in a compound tense is the participle.
  case regularForm(infinitive: String, tense: DisplayTense)
  /// hablara for hablase, or the reverse, which the quiz keeps apart.
  case otherImperfectSubjunctive(givenIsRa: Bool)
  /// hablas for hablo, ha hablado for he hablado: another person of the asked tense.
  case otherPerson(tense: DisplayTense, persons: [DisplayPersonNumber])
  /// hablo for habló: another tense. Its persons are named only when the asked person is not
  /// among them.
  case otherTense(DisplayTense, persons: [DisplayPersonNumber])
}

extension AnswerDiagnosis {
  /// The one line the quiz shows, in the app's language, both in the prompt for a second attempt
  /// and in the correction.
  var line: String {
    line(spanish: { $0 })
  }

  /// The line as VoiceOver reads it, the infinitive, the letters, the tense, and the persons in a
  /// Spanish voice.
  var spokenLine: AttributedString {
    SpanishMarks.spoken(line(spanish: SpanishMarks.mark))
  }

  /// The line with each Spanish argument passed through `spanish`.
  private func line(spanish: (String) -> String) -> String {
    switch self {
    case .negativeCommand:
      return L.Diagnosis.negativeCommand
    case let .consonantSpelling(infinitive, from, to, beforeE):
      return beforeE
        ? L.Diagnosis.consonantBeforeE(spanish(infinitive), spanish(from), spanish(to))
        : L.Diagnosis.consonantBeforeAO(spanish(infinitive), spanish(from), spanish(to))
    case let .endingIBecomesY(infinitive):
      return L.Diagnosis.endingIBecomesY(spanish(infinitive))
    case let .endingLosesI(infinitive, after):
      return L.Diagnosis.endingLosesI(spanish(infinitive), spanish(after))
    case let .stemAccent(infinitive, vowel):
      return L.Diagnosis.stemAccent(spanish(infinitive), spanish(vowel))
    case let .stemChangeMissing(infinitive, from, to):
      return L.Diagnosis.stemChangeMissing(spanish(infinitive), spanish(from), spanish(to))
    case let .stemChangeMisplaced(infinitive):
      return L.Diagnosis.stemChangeMisplaced(spanish(infinitive))
    case let .iAfterPreteriteJ(infinitive):
      return L.Diagnosis.iAfterPreteriteJ(spanish(infinitive))
    case let .preteriteFinalS(person):
      return L.Diagnosis.preteriteFinalS(spanish(person.pronoun))
    case let .iBetweenVowels(infinitive):
      return L.Diagnosis.iBetweenVowels(spanish(infinitive))
    case let .regularForm(infinitive, tense):
      return L.Diagnosis.regularForm(spanish(infinitive), spanish(tense.titleCaseName))
    case let .otherImperfectSubjunctive(givenIsRa):
      return givenIsRa ? L.Diagnosis.raForSe : L.Diagnosis.seForRa
    case let .otherPerson(tense, persons):
      return L.Diagnosis.otherPerson(ListFormatter.localizedString(byJoining: Self.names(of: persons, in: tense).map(spanish)))
    case let .otherTense(tense, persons):
      guard tense.hasPersons else {
        return L.Diagnosis.nonFinite(spanish(tense.titleCaseName))
      }
      let names = Self.names(of: persons, in: tense)
      let name = names.isEmpty ? tense.titleCaseName : "\(tense.titleCaseName) (\(names.joined(separator: ", ")))"
      return L.Diagnosis.otherTense(spanish(name))
    }
  }

  /// The persons as the verb page names them, with a command's usted and ustedes.
  private static func names(of persons: [DisplayPersonNumber], in tense: DisplayTense) -> [String] {
    persons.compactMap { MatchedForm.personName(of: ConjugationCell(tense: tense, personNumber: $0)) }
  }
}

nonisolated private extension DisplayTense {
  var hasPersons: Bool {
    switch self {
    case .infinitivo, .gerundio, .participio, .translation, .raízFutura:
      return false
    default:
      return true
    }
  }
}

nonisolated extension QuizQuestion {
  /// The diagnosis of a wrong answer, or nil when it is right or nothing certain can be said.
  /// The checks run from the most specific explanation to the least and stop at the first that
  /// fits, since one answer can fit several: dice for decir's di is both the form a regular verb
  /// would have, but for its stem vowel, and the presente (él), and the first says more about the
  /// learner's error, which is the textbook rule that the tú command is the él presente.
  ///
  /// `askedTenses` are the tenses the session asks, nil for every tense. An answer right but for
  /// its accents is not said to be a cell in a tense the session does not ask, since hablare for
  /// hablaré at a level without the futuro de subjuntivo is a dropped accent, and
  /// `isSlip(_:askedTenses:)` then calls it a slip.
  func diagnosis(of answer: String, askedTenses: Set<DisplayTense>? = nil) -> AnswerDiagnosis? {
    guard grade(answer) != .totalMatch, writtenAnswer != nil, let model = Conjugator.model(for: verb) else {
      return nil
    }
    let typed = AnswerSpelling.candidates(for: answer, tense: tense, personNumber: personNumber).filter { !$0.isEmpty }
    guard !typed.isEmpty else {
      return nil
    }
    // The engine writes a construction such as leió as the 2010 Ortografía would, leio.
    let candidates = Set(typed + typed.map(Orthography.currentSpelling(of:)))
    let diagnoser = AnswerDiagnoser(question: self, candidates: candidates, model: model, askedTenses: askedTenses)
    return diagnoser.negativeCommand()
      ?? diagnoser.spelling()
      ?? diagnoser.stemChange()
      ?? diagnoser.analogy()
      ?? diagnoser.regularForm()
      ?? diagnoser.otherCell()
  }
}

/// The checks behind `QuizQuestion.diagnosis(of:)`. Each builds the asked cell some wrong way and
/// asks whether the answer is that construction.
nonisolated private struct AnswerDiagnoser {
  let question: QuizQuestion
  let candidates: Set<String>
  let model: VerbModel
  let askedTenses: Set<DisplayTense>?

  private var verb: String {
    question.verb
  }

  private var citationForm: String {
    ReflexivePronoun.citationForm(of: verb)
  }

  /// The asked cell as the engine writes it, bare and lowercased.
  private var rightForm: String? {
    guard case let .success(form) = TenseBridge.conjugate(infinitive: verb, tense: question.tense, personNumber: question.personNumber) else {
      return nil
    }
    return form.lowercased()
  }

  /// The asked cell as `model` would write it, bare and, for a reflexive-only verb, with its
  /// pronoun too, or with it alone in an affirmative command, whose bare form is no answer
  /// (arrepiente is neither arrepiéntete nor any error of it).
  private func forms(of model: VerbModel) -> Set<String> {
    guard case let .success(form) = TenseBridge.conjugate(infinitive: verb, tense: question.tense, personNumber: question.personNumber, model: model) else {
      return []
    }
    return withPronoun(form.lowercased(), tense: question.tense)
  }

  private func withPronoun(_ form: String, tense: DisplayTense) -> Set<String> {
    guard ReflexivePronoun.isReflexiveOnly(verb) else {
      return [form]
    }
    let written = ReflexivePronoun.attach(to: form, tense: tense, personNumber: question.personNumber).lowercased()
    return tense == .imperativoPositivo ? [written] : [form, written]
  }

  private func isAnswer(_ model: VerbModel) -> Bool {
    !forms(of: model).isDisjoint(with: candidates)
  }

  private func model(without index: Int) -> VerbModel {
    var features = model.features
    features.remove(at: index)
    return VerbModel(base: model.base, features: features)
  }

  private func model(replacing index: Int, with feature: any ConjugationFeature) -> VerbModel {
    var features = model.features
    features[index] = feature
    return VerbModel(base: model.base, features: features)
  }

  /// A negative command is no plus the presente de subjuntivo, so the affirmative command and the
  /// indicative of the same person are both the same error. usted's affirmative command is
  /// already the subjunctive, and so is a right answer.
  func negativeCommand() -> AnswerDiagnosis? {
    guard question.tense == .imperativoNegativo else {
      return nil
    }
    var wrongForms = Set<String>()
    for tense in [DisplayTense.imperativoPositivo, .presenteDeIndicativo] {
      guard case let .success(form) = TenseBridge.conjugate(infinitive: verb, tense: tense, personNumber: question.personNumber) else {
        continue
      }
      for written in withPronoun(form.lowercased(), tense: tense) {
        wrongForms.insert("no " + written)
      }
    }
    return wrongForms.isDisjoint(with: candidates) ? nil : .negativeCommand
  }

  /// A spelling feature left out: a stem-final consonant, the ending's i between vowels or after
  /// a palatal, or a written accent on the stem.
  func spelling() -> AnswerDiagnosis? {
    for (index, feature) in model.features.enumerated() {
      let without = model(without: index)
      switch feature {
      case let consonant as StemFinalConsonant:
        if isAnswer(without) {
          return .consonantSpelling(infinitive: citationForm, from: consonant.from, to: consonant.to, beforeE: consonant.trigger == .beforeFrontE)
        }
      case is IYHiatus:
        // The feature also writes the accent of leíste, which is not a y.
        if let rightForm, let construction = forms(of: without).first, isAnswer(without), Self.yCount(rightForm) > Self.yCount(construction) {
          return .endingIBecomesY(infinitive: citationForm)
        }
      case is AbsorbIAfterPalatal:
        if isAnswer(without), let palatal = Self.palatal(endingStemOf: verb) {
          return .endingLosesI(infinitive: citationForm, after: palatal)
        }
      case let accent as AccentStem:
        if isAnswer(without) {
          return .stemAccent(infinitive: citationForm, vowel: String(accent.vowel.plain))
        }
      default:
        continue
      }
    }
    return nil
  }

  private static func yCount(_ form: String) -> Int {
    form.filter { $0 == "y" }.count
  }

  private static func palatal(endingStemOf infinitive: String) -> String? {
    let stem = infinitive.dropLast(2)
    return ["ll", "ñ", "ch"].first { stem.hasSuffix($0) }
  }

  /// A stem change left out, or made where the verb makes none. The second is said only of a
  /// cell whose right form has no stem change at all, since sintamos changes its stem, though not
  /// as sienta does.
  func stemChange() -> AnswerDiagnosis? {
    let stemVowels = model.features.enumerated().compactMap { index, feature in
      (feature as? StemVowel).map { (index, $0) }
    }
    guard !stemVowels.isEmpty else {
      return nil
    }
    for (index, stemVowel) in stemVowels where isAnswer(model(without: index)) {
      return .stemChangeMissing(infinitive: citationForm, from: String(stemVowel.from), to: stemVowel.to)
    }
    let withoutStemVowels = VerbModel(base: model.base, features: model.features.filter { !($0 is StemVowel) })
    guard let rightForm, forms(of: withoutStemVowels).contains(rightForm) else {
      return nil
    }
    for (index, stemVowel) in stemVowels where isAnswer(model(replacing: index, with: EverywhereStemVowel(stemVowel: stemVowel))) {
      return .stemChangeMisplaced(infinitive: citationForm)
    }
    return nil
  }

  /// An ending made by analogy with another: the -ieron of a regular pretérito after a j
  /// (dijieron), the s of the other second-person forms (hablastes), or an i between vowels where
  /// the verb writes y (oies). Each is the right form with exactly that change.
  func analogy() -> AnswerDiagnosis? {
    guard let rightForm else {
      return nil
    }
    if let construction = Self.iAfterJ(in: rightForm, of: verb, tense: question.tense, personNumber: question.personNumber), isAnswer(construction) {
      return .iAfterPreteriteJ(infinitive: citationForm)
    }
    if question.tense == .pretérito, question.personNumber == .secondSingularTú || question.personNumber == .secondSingularVos,
       isAnswer(rightForm + "s") {
      return .preteriteFinalS(person: question.personNumber)
    }
    if let construction = Self.iForY(in: rightForm, of: verb), isAnswer(construction) {
      return .iBetweenVowels(infinitive: citationForm)
    }
    return nil
  }

  private func isAnswer(_ construction: String) -> Bool {
    !withPronoun(construction, tense: question.tense).isDisjoint(with: candidates)
  }

  /// dijeron with the i of a regular ending put back after its j: dijieron. Only in the cells
  /// built on the pretérito's third person plural, where a regular -er or -ir verb's ending
  /// begins with ie (comieron, comiera, comiese, comiere), and only for a verb whose infinitive
  /// has no j, so that the j is the strong pretérito's (decir, traer, conducir) and not a stem's
  /// own (tejer, whose tejieron is right).
  private static func iAfterJ(in form: String, of verb: String, tense: DisplayTense, personNumber: DisplayPersonNumber) -> String? {
    switch tense {
    case .pretérito where personNumber == .thirdPlural:
      break
    case .imperfectoDeSubjuntivo1, .imperfectoDeSubjuntivo2, .futuroDeSubjuntivo:
      break
    default:
      return nil
    }
    guard !verb.contains("j"), verb.hasSuffix("er") || verb.hasSuffix("ir") || verb.hasSuffix("ír") else {
      return nil
    }
    var letters = Array(form)
    guard let j = letters.lastIndex(of: "j"), j + 1 < letters.count, "eé".contains(letters[j + 1]) else {
      return nil
    }
    letters.insert("i", at: j + 1)
    return String(letters)
  }

  /// oyes with each y between vowels written i: oies. Only for a verb whose infinitive has no y,
  /// so that the y is the conjugation's (oír, huir, construir) and not the stem's (ayudar).
  private static func iForY(in form: String, of verb: String) -> String? {
    guard !verb.contains("y") else {
      return nil
    }
    var letters = Array(form)
    let vowels: Set<Character> = ["a", "e", "i", "o", "u", "á", "é", "í", "ó", "ú"]
    var changed = false
    for index in letters.indices.dropFirst().dropLast() where letters[index] == "y" && vowels.contains(letters[index - 1]) && vowels.contains(letters[index + 1]) {
      letters[index] = "i"
      changed = true
    }
    return changed ? String(letters) : nil
  }

  /// The cell as a regular verb would have it, or as one would with only the verb's spelling and
  /// stem-vowel changes: tení for tuve, and dice for di, tiene for ten, which make the one error
  /// that hace for haz makes. Said only where the verb is irregular in more than its spelling and
  /// stem vowel, which the checks before this one name, so that leer's leiste is not called the
  /// form of a regular verb, and never of an answer right but for its accents, since esta for
  /// está is a dropped accent.
  func regularForm() -> AnswerDiagnosis? {
    let regularButForSpelling = VerbModel(base: model.base, features: model.features.filter(Self.isSpellingOrStemVowel))
    guard isAnswer(VerbModel(base: model.base)) || isAnswer(regularButForSpelling), let rightForm else {
      return nil
    }
    guard !forms(of: regularButForSpelling).contains(rightForm), !candidates.contains(where: question.differsOnlyInAccents) else {
      return nil
    }
    let tense = question.tense.isCompound ? DisplayTense.participio : question.tense
    return .regularForm(infinitive: citationForm, tense: tense)
  }

  private static func isSpellingOrStemVowel(_ feature: any ConjugationFeature) -> Bool {
    feature is StemVowel || feature is StemFinalConsonant || feature is IYHiatus || feature is AbsorbIAfterPalatal
      || feature is AccentStem || feature is DiaeresisDropBeforeY || feature is DefectiveFeature
  }

  /// Another cell of the verb, in the page's order: the other imperfect subjunctive first, then
  /// another person of the asked tense, then another tense. A reflexive-only verb's cell is
  /// matched only with its pronoun, since its bare form is no Spanish: atreve for atrévete is not
  /// the presente (él), which is se atreve. An answer right but for its accents names no cell in a
  /// tense the session does not ask.
  func otherCell() -> AnswerDiagnosis? {
    let asked = ConjugationCell(tense: question.tense, personNumber: question.personNumber)
    var matched = Set(candidates.flatMap { ConjugationMatch.cells(of: verb, equalTo: $0) })
    if ReflexivePronoun.isReflexiveOnly(verb) {
      matched = matched.filter { cell in
        guard case let .success(written) = TenseBridge.conjugate(infinitive: verb, tense: cell.tense, personNumber: cell.personNumber, pronoun: .written) else {
          return false
        }
        return candidates.contains(written.lowercased())
      }
    }
    if let askedTenses, candidates.contains(where: question.differsOnlyInAccents) {
      matched = matched.filter { askedTenses.contains($0.tense) }
    }
    let cells = ConjugationMatch.allCells.filter { matched.contains($0) && $0 != asked }
    guard let first = cells.first else {
      return nil
    }
    if let counterpart = Self.otherImperfectSubjunctive[question.tense],
       cells.contains(ConjugationCell(tense: counterpart, personNumber: question.personNumber)) {
      return .otherImperfectSubjunctive(givenIsRa: counterpart == .imperfectoDeSubjuntivo1 || counterpart == .pluscuamperfectoDeSubjuntivo1)
    }
    let sameTense = cells.filter { $0.tense == question.tense }
    if !sameTense.isEmpty {
      return .otherPerson(tense: question.tense, persons: sameTense.map(\.personNumber))
    }
    var persons = cells.filter { $0.tense == first.tense && $0.personNumber != .none }.map(\.personNumber)
    if persons.contains(question.personNumber) {
      persons = []
    }
    return .otherTense(first.tense, persons: persons)
  }

  private static let otherImperfectSubjunctive: [DisplayTense: DisplayTense] = [
    .imperfectoDeSubjuntivo1: .imperfectoDeSubjuntivo2,
    .imperfectoDeSubjuntivo2: .imperfectoDeSubjuntivo1,
    .pluscuamperfectoDeSubjuntivo1: .pluscuamperfectoDeSubjuntivo2,
    .pluscuamperfectoDeSubjuntivo2: .pluscuamperfectoDeSubjuntivo1
  ]
}

/// A stem-vowel change made in every slot, for building piensamos.
nonisolated private struct EverywhereStemVowel: ConjugationFeature {
  let stemVowel: StemVowel

  func applies(to tense: EngineTense) -> Bool {
    true
  }

  func apply(stem: String, ending: String, tense: EngineTense, regularStem: String) -> (stem: String, ending: String) {
    stemVowel.apply(stem: stem, ending: ending, tense: tense, regularStem: regularStem)
  }
}
