//
//  VoiceOverLabelTests.swift
//  ConjugarTests
//
//  What VoiceOver reads where the screen's text would read badly: the model pill without its ☛,
//  the review card, a quiz's prompt, and a results row as one element each, and the quiz's
//  diagnoses, reasons, and announcements, with their Spanish tagged Spanish.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import Testing
import UIKit
@testable import Conjugar

@MainActor
struct VoiceOverLabelTests {
  /// The text of each run tagged Spanish.
  private func spanishRuns(_ label: AttributedString) -> [String] {
    label.runs.compactMap { run in
      run.languageIdentifier == "es" ? String(label[run.range].characters) : nil
    }
  }

  @Test func aPillThatNamesAnExemplarReadsWithoutTheGlyph() throws {
    let entry = try #require(VerbMap.shared.entry(for: "obtener"))
    let label = try #require(VerbView.spokenTypeOrParent(verb: "obtener", entry: entry))
    let text = String(label.characters)

    #expect(!text.contains("☛"))
    #expect(!text.contains("Irreg."))
    #expect(text.hasSuffix("tener"))
    #expect(spanishRuns(label) == ["tener"])
  }

  @Test(arguments: ["tener", "hablar", "comer", "vivir"])
  func aPillWithNoExemplarReadsAsItIs(verb: String) throws {
    let entry = try #require(VerbMap.shared.entry(for: verb))
    #expect(VerbView.spokenTypeOrParent(verb: verb, entry: entry) == nil)
  }

  @Test func theHiddenCardReadsItsVerbGlossAndCaption() throws {
    let entry = try #require(VerbMap.shared.entry(for: "tener"))
    let label = ReviewCardView.accessibilityLabel(entry: entry, caption: "Looked up 3 days ago", forms: nil)

    #expect(String(label.characters) == "tener, \(entry.gloss). Looked up 3 days ago.")
    #expect(spanishRuns(label) == ["tener"])
  }

  @Test func theRevealedCardReadsItsFormsInSpanishWithoutMiddleDots() throws {
    let entry = try #require(VerbMap.shared.entry(for: "tener"))
    let forms = KeyConjugation.forms(of: "tener").map(\.form)
    let label = ReviewCardView.accessibilityLabel(entry: entry, caption: "Looked up 3 days ago", forms: forms)
    let spokenForms = forms.map(ConjugationText.plain).joined(separator: ", ")

    #expect(String(label.characters).hasSuffix(" \(spokenForms)"))
    #expect(!String(label.characters).contains("·"))
    #expect(spanishRuns(label) == ["tener", spokenForms])
    #expect(spokenForms.hasPrefix("tengo"))
  }

  @Test func theQuestionCardReadsItsVerbAndTenseInSpanish() {
    let label = QuizView.spokenPrompt(citationForm: "hablar", gloss: "to speak", tenseName: "Presente de Indicativo")

    #expect(String(label.characters) == "hablar, to speak, Presente de Indicativo")
    #expect(spanishRuns(label) == ["hablar", "Presente de Indicativo"])
  }

  @Test func aChoiceOrAVerbEssentialsCardReadsItsVerbAlone() {
    let label = QuizView.spokenPrompt(citationForm: "hablar", gloss: "to speak", tenseName: nil)

    #expect(String(label.characters) == "hablar, to speak")
    #expect(spanishRuns(label) == ["hablar"])
  }

  @Test func aRightRowReadsAsOneSentenceWithItsSpanishTagged() {
    let question = QuizQuestion("hablar", .presenteDeIndicativo, .firstSingular)
    let label = ResultsView.spokenRow(question: question, result: .totalMatch, proposed: "hablo", firstAttempt: nil, correct: "hablo")
    let prompt = "hablar, \(DisplayTense.presenteDeIndicativo.displayName), yo."

    #expect(String(label.characters) == "\(prompt) Correct. Your answer: hablo.")
    #expect(spanishRuns(label) == [prompt, "hablo"])
  }

  @Test func aWrongRowReadsTheRightAnswerWithoutItsCapitals() throws {
    let question = QuizQuestion("tener", .presenteDeIndicativo, .firstSingular)
    let correct = try #require(question.writtenAnswer)
    let label = ResultsView.spokenRow(question: question, result: .noMatch, proposed: "teno", firstAttempt: nil, correct: correct)
    let text = String(label.characters)

    #expect(text.hasSuffix("Incorrect. Your answer: teno. Correct answer: tengo."))
    #expect(spanishRuns(label).suffix(2) == ["teno", "tengo"])
  }

  @Test func aRowRightOnItsSecondTryReadsTheSlipToo() {
    let question = QuizQuestion("hablar", .pretérito, .thirdSingular)
    let label = ResultsView.spokenRow(question: question, result: .secondAttemptMatch, proposed: "habló", firstAttempt: "hablo", correct: "habló")

    #expect(String(label.characters).hasSuffix("Right on the second try. Your answer: habló. First try: hablo."))
    #expect(spanishRuns(label).suffix(2) == ["habló", "hablo"])
  }

  @Test func aDiagnosisReadsItsArgumentsInSpanish() {
    let diagnosis = AnswerDiagnosis.stemChangeMissing(infinitive: "pensar", from: "e", to: "ie")

    #expect(String(diagnosis.spokenLine.characters) == diagnosis.line)
    #expect(spanishRuns(diagnosis.spokenLine) == ["pensar", "e", "ie"])
  }

  @Test func aDiagnosisNamesItsTenseInSpanish() {
    let diagnosis = AnswerDiagnosis.regularForm(infinitive: "tener", tense: .pretérito)

    #expect(String(diagnosis.spokenLine.characters) == diagnosis.line)
    #expect(spanishRuns(diagnosis.spokenLine) == ["tener", DisplayTense.pretérito.titleCaseName])
  }

  @Test func aChoicesReasonAndAnnouncementReadTheirSpanishInSpanish() throws {
    let item = try #require(ChoiceQuestions.all.first { $0.id == "jugar.imperfectoDeIndicativo.1" })
    let choice = ChoicePrompt(question: item, rightIndex: 0, secondSingular: .secondSingularTú)
    let rightOption = try #require(choice.options.first { $0.isRight })
    let rightSentence = rightOption.sentence

    #expect(String(item.spokenReasonLine.characters) == item.reasonLine)
    #expect(spanishRuns(item.spokenReasonLine) == ["imperfecto de indicativo"])

    let wrong = ChoiceQuestionView.announcement(for: choice, isRight: false)
    #expect(String(wrong.characters) == L.Choice.announceWrong(right: rightSentence, reason: item.reasonLine))
    #expect(spanishRuns(wrong) == [rightSentence, "imperfecto de indicativo"])

    let right = ChoiceQuestionView.announcement(for: choice, isRight: true)
    #expect(spanishRuns(right) == ["imperfecto de indicativo"])
  }

  @Test func anAnnouncementCarriesUIKitsSpeechLanguageOnItsSpanishRuns() {
    let announcement = SpokenAnnouncement.attributedString(
      AttributedString("Your answer: ") + AttributedString(spanish: "hablo") + AttributedString("."),
      priority: .high
    )
    var languages: [String] = []
    announcement.enumerateAttribute(.accessibilitySpeechLanguage, in: NSRange(location: 0, length: announcement.length)) { value, range, _ in
      if let language = value as? String {
        languages.append("\((announcement.string as NSString).substring(with: range))=\(language)")
      }
    }

    #expect(announcement.string == "Your answer: hablo.")
    #expect(languages == ["hablo=es"])
    #expect(announcement.attribute(.accessibilitySpeechAnnouncementPriority, at: 0, effectiveRange: nil) as? String == UIAccessibilityPriority.high.rawValue)
  }

  @Test func marksLeaveTheShownLineAsItWas() {
    let marked = "In \(SpanishMarks.mark("pensar")), the stem's \(SpanishMarks.mark("e")) becomes \(SpanishMarks.mark("ie")) here."

    #expect(SpanishMarks.plain(marked) == "In pensar, the stem's e becomes ie here.")
    #expect(String(SpanishMarks.spoken(marked).characters) == SpanishMarks.plain(marked))
  }

  /// A Text or a label interpolating only placeholders makes the build extract a key that no
  /// translator can do anything with. Read from the source catalog, since the compiled one leaves
  /// out a key that was never translated.
  @Test func theCatalogHoldsNoKeyMadeOnlyOfPlaceholders() throws {
    let catalog = URL(filePath: #filePath)
      .deletingLastPathComponent()  // Views/
      .deletingLastPathComponent()  // ConjugarTests/
      .deletingLastPathComponent()  // repo root
      .appending(path: "Conjugar/Supporting/Localizable.xcstrings")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any]
    let keys = try #require(json?["strings"] as? [String: Any]).keys
    for key in ["%@ %@", "%@: %lld"] {
      #expect(!keys.contains(key))
    }
  }

  @Test func aMagicTapContinuesOnlyFromTheQuizItself() {
    #expect(QuizView.magicTapContinues(isHeld: true, isOnQuiz: true))
    #expect(!QuizView.magicTapContinues(isHeld: true, isOnQuiz: false))
    #expect(!QuizView.magicTapContinues(isHeld: false, isOnQuiz: true))
  }
}
