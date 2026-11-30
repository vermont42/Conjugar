//
//  DisplayTense.swift
//  Conjugar
//
//  Created by Joshua Adams on 3/31/17.
//  Copyright © 2017 Josh Adams. All rights reserved.
//

nonisolated enum DisplayTense: String, CaseIterable {
  static let auxiliary = "haber"

  case infinitivo = "in"
  case translation = "tn"
  case gerundio = "ge"
  case participio = "po"
  case raízFutura = "rf"

  case imperativoPositivo = "io"
  case imperativoNegativo = "ni"

  case presenteDeIndicativo = "pr"
  case pretérito = "pt"
  case imperfectoDeIndicativo = "ii"
  case futuroDeIndicativo = "fu"
  case condicional = "co"
  case presenteDeSubjuntivo = "pb"
  case imperfectoDeSubjuntivo1 = "i1"
  case imperfectoDeSubjuntivo2 = "i2"
  case futuroDeSubjuntivo = "fv"

  case perfectoDeIndicativo = "pi"
  case pretéritoAnterior = "pa"
  case pluscuamperfectoDeIndicativo = "fi"
  case futuroPerfecto = "fp"
  case condicionalCompuesto = "cc"
  case perfectoDeSubjuntivo = "cp"
  case pluscuamperfectoDeSubjuntivo1 = "p1"
  case pluscuamperfectoDeSubjuntivo2 = "p2"
  case futuroPerfectoDeSubjuntivo = "fo"

  var hasYoForm: Bool {
    switch self {
    case .imperativoPositivo, .imperativoNegativo,
         .infinitivo, .translation, .gerundio, .participio, .raízFutura:
      return false
    case .presenteDeIndicativo, .pretérito, .imperfectoDeIndicativo, .futuroDeIndicativo, .condicional,
         .presenteDeSubjuntivo, .imperfectoDeSubjuntivo1, .imperfectoDeSubjuntivo2, .futuroDeSubjuntivo,
         .perfectoDeIndicativo, .pretéritoAnterior, .pluscuamperfectoDeIndicativo, .futuroPerfecto,
         .condicionalCompuesto, .perfectoDeSubjuntivo, .pluscuamperfectoDeSubjuntivo1,
         .pluscuamperfectoDeSubjuntivo2, .futuroPerfectoDeSubjuntivo:
      return true
    }
  }

  var displayName: String {
    switch self {
    case .infinitivo:
      return "infinitivo"
    case .translation:
      return "translation"
    case .gerundio:
      return "gerundio"
    case .participio:
      return "participio"
    case .raízFutura:
      return "raíz futura"
    case .imperativoPositivo:
      return "imperativo positivo"
    case .imperativoNegativo:
      return "imperativo negativo"
    case .presenteDeIndicativo:
      return "presente de indicativo"
    case .pretérito:
      return "pretérito"
    case .imperfectoDeIndicativo:
      return "imperfecto de indicativo"
    case .futuroDeIndicativo:
      return "futuro de indicativo"
    case .condicional:
      return "condicional"
    case .presenteDeSubjuntivo:
      return "presente de subjuntivo"
    case .imperfectoDeSubjuntivo1:
      return "imperfecto de subjuntivo 1"
    case .imperfectoDeSubjuntivo2:
      return "imperfecto de subjuntivo 2"
    case .futuroDeSubjuntivo:
      return "futuro de subjuntivo"
    case .perfectoDeIndicativo:
      return "perfecto de indicativo"
    case .pretéritoAnterior:
      return "pretérito anterior"
    case .pluscuamperfectoDeIndicativo:
      return "pluscuamperfecto de indicativo"
    case .futuroPerfecto:
      return "futuro perfecto"
    case .condicionalCompuesto:
      return "condicional compuesto"
    case .perfectoDeSubjuntivo:
      return "perfecto de subjuntivo"
    case .pluscuamperfectoDeSubjuntivo1:
      return "pluscuamperfecto de subjuntivo 1"
    case .pluscuamperfectoDeSubjuntivo2:
      return "pluscuamperfecto de subjuntivo 2"
    case .futuroPerfectoDeSubjuntivo:
      return "futuro perfecto de subjuntivo"
    }
  }

  var titleCaseName: String {
    switch self {
    case .infinitivo:
      return "Infinitivo"
    case .translation:
      return "Translation"
    case .gerundio:
      return "Gerundio"
    case .participio:
      return "Participio"
    case .raízFutura:
      return "Raíz Futura"
    case .imperativoPositivo:
      return "Imperativo Positivo"
    case .imperativoNegativo:
      return "Imperativo Negativo"
    case .presenteDeIndicativo:
      return "Presente de Indicativo"
    case .pretérito:
      return "Pretérito"
    case .imperfectoDeIndicativo:
      return "Imperfecto de Indicativo"
    case .futuroDeIndicativo:
      return "Futuro de Indicativo"
    case .condicional:
      return "Condicional"
    case .presenteDeSubjuntivo:
      return "Presente de Subjuntivo"
    case .imperfectoDeSubjuntivo1:
      return "Imperfecto de Subjuntivo 1"
    case .imperfectoDeSubjuntivo2:
      return "Imperfecto de Subjuntivo 2"
    case .futuroDeSubjuntivo:
      return "Futuro de Subjuntivo"
    case .perfectoDeIndicativo:
      return "Perfecto de Indicativo"
    case .pretéritoAnterior:
      return "Pretérito Anterior"
    case .pluscuamperfectoDeIndicativo:
      return "Pluscuamperfecto de Indicativo"
    case .futuroPerfecto:
      return "Futuro Perfecto"
    case .condicionalCompuesto:
      return "Condicional Compuesto"
    case .perfectoDeSubjuntivo:
      return "Perfecto de Subjuntivo"
    case .pluscuamperfectoDeSubjuntivo1:
      return "Pluscuamperfecto de Subjuntivo 1"
    case .pluscuamperfectoDeSubjuntivo2:
      return "Pluscuamperfecto de Subjuntivo 2"
    case .futuroPerfectoDeSubjuntivo:
      return "Futuro Perfecto de Subjuntivo"
    }
  }

  /// A perfect tense, which the page composes as haber + participle.
  var isCompound: Bool {
    if case .success = haberTenseForCompoundTense() {
      return true
    }
    return false
  }

  /// The imperativo, positive or negative.
  var isCommand: Bool {
    self == .imperativoPositivo || self == .imperativoNegativo
  }

  /// The other imperfect subjunctive, simple or compound: the -se form's for the -ra form, and
  /// the -ra form's for the -se form. A sentence takes either as right, since in a sentence
  /// tuviese is as good as tuviera, and outside one a diagnosis names the swap.
  var otherImperfectSubjunctive: DisplayTense? {
    switch self {
    case .imperfectoDeSubjuntivo1:
      return .imperfectoDeSubjuntivo2
    case .imperfectoDeSubjuntivo2:
      return .imperfectoDeSubjuntivo1
    case .pluscuamperfectoDeSubjuntivo1:
      return .pluscuamperfectoDeSubjuntivo2
    case .pluscuamperfectoDeSubjuntivo2:
      return .pluscuamperfectoDeSubjuntivo1
    default:
      return nil
    }
  }

  func haberTenseForCompoundTense() -> Result<DisplayTense, AuxiliaryError> {
    switch self {
    case .perfectoDeIndicativo:
      return .success(.presenteDeIndicativo)
    case .pretéritoAnterior:
      return .success(.pretérito)
    case .pluscuamperfectoDeIndicativo:
      return .success(.imperfectoDeIndicativo)
    case .futuroPerfecto:
      return .success(.futuroDeIndicativo)
    case .condicionalCompuesto:
      return .success(.condicional)
    case .perfectoDeSubjuntivo:
      return .success(.presenteDeSubjuntivo)
    case .pluscuamperfectoDeSubjuntivo1:
      return .success(.imperfectoDeSubjuntivo1)
    case .pluscuamperfectoDeSubjuntivo2:
      return .success(.imperfectoDeSubjuntivo2)
    case .futuroPerfectoDeSubjuntivo:
      return .success(.futuroDeSubjuntivo)
    default:
      return .failure(.noHaberForm(self))
    }
  }

  static let conjugatedTenses: [DisplayTense] = [.presenteDeIndicativo, .pretérito, .imperfectoDeIndicativo, .futuroDeIndicativo, .condicional, .presenteDeSubjuntivo, .imperfectoDeSubjuntivo1, .imperfectoDeSubjuntivo2, .futuroDeSubjuntivo, .imperativoPositivo, .imperativoNegativo, .perfectoDeIndicativo, .pretéritoAnterior, .pluscuamperfectoDeIndicativo, .futuroPerfecto, .condicionalCompuesto, .perfectoDeSubjuntivo, .pluscuamperfectoDeSubjuntivo1, .pluscuamperfectoDeSubjuntivo2, .futuroPerfectoDeSubjuntivo]
}
