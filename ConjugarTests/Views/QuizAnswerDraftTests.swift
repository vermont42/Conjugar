//
//  QuizAnswerDraftTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What the learner has entered for a question: where a letter key's letter goes, and when a Name
//  the Form answer is complete.
//

import SwiftUI
import Testing
@testable import Conjugar

@MainActor
struct QuizAnswerDraftTests {
  private static let choices = [
    RecognitionChoice(tense: .pretérito, personNumbers: [.firstSingular, .thirdSingular]),
    RecognitionChoice(tense: .gerundio, personNumbers: [])
  ]

  private func recognitionQuestion() throws -> QuizQuestion {
    try #require(QuizQuestion.recognition("hablar", .pretérito, .thirdSingular, choices: Self.choices))
  }

  @Test func aLetterWithNoSelectionGoesAtTheEnd() {
    var draft = QuizAnswerDraft(text: "habl")
    draft.insert("ó")

    #expect(draft.text == "habló")
  }

  @Test func aLetterGoesAtTheCursorAndTheCursorFollowsIt() {
    var draft = QuizAnswerDraft(text: "hablo")
    let cursor = draft.text.index(draft.text.startIndex, offsetBy: 4)
    draft.selection = TextSelection(insertionPoint: cursor)
    draft.insert("é")
    draft.insert("s")

    #expect(draft.text == "habléso")
    #expect(draft.selection == TextSelection(insertionPoint: draft.text.index(draft.text.startIndex, offsetBy: 6)))
  }

  @Test func aLetterReplacesTheSelection() {
    var draft = QuizAnswerDraft(text: "hablo")
    let lower = draft.text.index(draft.text.startIndex, offsetBy: 4)
    draft.selection = TextSelection(range: lower..<draft.text.endIndex)
    draft.insert("ó")

    #expect(draft.text == "habló")
    #expect(draft.selection == TextSelection(insertionPoint: draft.text.endIndex))
  }

  @Test func clearingTheTextKeepsTheChosenTense() {
    var draft = QuizAnswerDraft(text: "hablar", recognitionTense: .pretérito, recognitionPerson: .thirdSingular)
    draft.clearText()

    #expect(draft.isBlank)
    #expect(draft.selection == nil)
    #expect(draft.recognitionTense == .pretérito)
  }

  @Test func aNameTheFormAnswerNeedsEachPart() throws {
    let question = try recognitionQuestion()
    var draft = QuizAnswerDraft()
    draft.recognitionTense = .pretérito
    draft.recognitionPerson = .thirdSingular
    #expect(draft.recognitionAnswer(for: question) == nil)

    draft.text = "hablar"
    #expect(draft.recognitionAnswer(for: question) == RecognitionAnswer(infinitive: "hablar", tense: .pretérito, personNumber: .thirdSingular))

    draft.recognitionPerson = nil
    #expect(draft.recognitionAnswer(for: question) == nil)
  }

  @Test func aTenseWithNoPersonNeedsNone() throws {
    let question = try recognitionQuestion()
    let draft = QuizAnswerDraft(text: "hablar", recognitionTense: .gerundio, recognitionPerson: .thirdSingular)

    #expect(draft.recognitionAnswer(for: question) == RecognitionAnswer(infinitive: "hablar", tense: .gerundio, personNumber: .none))
  }

  @Test func aPersonTheTenseDoesNotOfferIsNoAnswer() throws {
    let question = try recognitionQuestion()
    let draft = QuizAnswerDraft(text: "hablar", recognitionTense: .pretérito, recognitionPerson: .firstPlural)

    #expect(draft.recognitionAnswer(for: question) == nil)
  }

  @Test func aTypedQuestionHasNoNameTheFormAnswer() {
    let draft = QuizAnswerDraft(text: "hablar", recognitionTense: .pretérito, recognitionPerson: .thirdSingular)

    #expect(draft.recognitionAnswer(for: QuizQuestion("hablar", .pretérito, .thirdSingular)) == nil)
  }
}
