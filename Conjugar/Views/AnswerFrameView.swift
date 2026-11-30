//
//  AnswerFrameView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI

/// An `AnswerFrame` drawn on one line: the words the learner does not type, then a rounded field
/// for the blank, then any closing punctuation, as in `(tú) ¡no [ ]!`. At accessibility text sizes
/// the leading words take a line of their own, so that the field keeps a usable width.
///
/// The field keeps its identity from one frame to the next, whether or not words precede it, so
/// that the keyboard keeps its focus as the questions change.
struct AnswerFrameView: View {
  let frame: AnswerFrame
  @Binding var text: String
  @Binding var selection: TextSelection?
  var isFocused: FocusState<Bool>.Binding
  let identifier: String
  /// Spanish that VoiceOver reads before the frame, such as the tense of a Verb Essentials row,
  /// which the screen shows above the field rather than in the frame.
  var spokenPrefix: String?
  /// What the field says while empty, and VoiceOver's name for it in a frame of only a blank.
  /// Nil says "Conjugation".
  var placeholder: String?
  var hint: String?
  let onSubmit: () -> Void
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  /// A sentence's field is one width whatever the answer, so that its width does not hint at the
  /// answer's length, and grows with the text, so that a compound answer fits at accessibility
  /// sizes.
  @ScaledMetric(relativeTo: .title3) private var sentenceFieldWidth: CGFloat = 170
  /// The sentence's width, which a scaled field may not exceed.
  @State private var sentenceWidth = CGFloat.infinity

  var body: some View {
    Group {
      if frame.isSentence {
        sentence
      } else {
        let layout = dynamicTypeSize.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading, spacing: Layout.defaultSpacing))
          : AnyLayout(HStackLayout(spacing: Layout.defaultSpacing))
        layout {
          if !frame.leading.isEmpty {
            frameText(frame.leading)
          }
          HStack(spacing: Layout.defaultSpacing / 2) {
            field
            if !frame.trailing.isEmpty {
              frameText(frame.trailing)
            }
          }
        }
      }
    }
    .font(.title3)
    .fontDesign(.serif)
  }

  /// A sentence laid out word by word, wrapping between words, with a field of one width whatever
  /// the answer, so that its width does not hint at the answer's length.
  private var sentence: some View {
    FlowLayout(spacing: 6, centersItemsVertically: true) {
      // The blank keeps one identity from one sentence to the next, so that the keyboard keeps its
      // focus as the words around it change.
      ForEach(sentenceItems) { item in
        switch item.token {
        case .addressee(let addressee):
          sentenceText(Text(spanish: "(\(addressee))").foregroundStyle(.secondary))
        case .answerWord(let word):
          sentenceText(Text(spanish: word).fontWeight(.semibold).foregroundStyle(Color.customForeground))
        case .word(let word):
          sentenceText(Text(spanish: word).foregroundStyle(Color.customForeground))
        case .blank(let leading, let trailing):
          HStack(spacing: 2) {
            if !leading.isEmpty {
              sentenceText(Text(spanish: leading).foregroundStyle(Color.customForeground))
            }
            field
              .frame(width: fittedSentenceFieldWidth)
            if !trailing.isEmpty {
              sentenceText(Text(spanish: trailing).foregroundStyle(Color.customForeground))
            }
          }
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { sentenceWidth = $0 }
  }

  /// The scaled width, less room for the punctuation that may sit on either side of the field
  /// on its line.
  private var fittedSentenceFieldWidth: CGFloat {
    min(sentenceFieldWidth, max(sentenceWidth * 0.8, 120))
  }

  private struct SentenceItem: Identifiable {
    let id: String
    let token: AnswerFrame.SentenceToken
  }

  private var sentenceItems: [SentenceItem] {
    frame.sentenceTokens.enumerated().map { offset, token in
      if case .blank = token {
        return SentenceItem(id: "blank", token: token)
      }
      return SentenceItem(id: "text\(offset)", token: token)
    }
  }

  // Hidden, because the field's label reads the whole sentence as one prompt.
  private func sentenceText(_ text: Text) -> some View {
    text
      .fixedSize()
      .accessibilityHidden(true)
  }

  private var field: some View {
    TextField(text: $text, selection: $selection, prompt: Text(placeholder ?? L.Quiz.conjugation).foregroundStyle(.secondary)) {
      Text(verbatim: "")
    }
      .accessibilityLabel(spokenPrompt)
      .accessibilityHint(Text(verbatim: hint ?? ""))
      .accessibilityIdentifier(identifier)
      .textInputAutocapitalization(.never)
      .autocorrectionDisabled()
      .submitLabel(.next)
      .focused(isFocused)
      .multilineTextAlignment(frame.leading.isEmpty ? .center : .leading)
      .padding(.horizontal, frame.isSentence ? 10 : 16)
      .padding(.vertical, frame.isSentence ? 8 : 16)
      .background(Color.customForeground.opacity(0.06), in: RoundedRectangle(cornerRadius: Layout.cornerRadius))
      .overlay(
        RoundedRectangle(cornerRadius: Layout.cornerRadius)
          .strokeBorder(isFocused.wrappedValue ? Color.customYellow : Color.customCardBorder, lineWidth: isFocused.wrappedValue ? 2 : 1)
      )
      .onSubmit(onSubmit)
  }

  /// The frame's words, each styled for what it is: whom a command addresses in the secondary
  /// color, and the subject pronoun, the supplied words, and the punctuation in the primary one.
  /// Hidden from VoiceOver, because the field's label reads the whole frame as one prompt.
  private func frameText(_ segments: [AnswerFrame.Segment]) -> some View {
    var pieces: [Text] = []
    var previous: AnswerFrame.Segment?
    for segment in segments {
      // ¡ sits against the word it opens, as in ¡no.
      if let previous, previous != .punctuation("¡") {
        pieces.append(Text(verbatim: " "))
      }
      switch segment {
      case .addressee(let addressee):
        pieces.append(Text(spanish: "(\(addressee))").foregroundStyle(.secondary))
      case .pronoun(let word), .word(let word), .punctuation(let word):
        pieces.append(Text(spanish: word).fontWeight(.semibold).foregroundStyle(Color.customForeground))
      case .context(let text):
        pieces.append(Text(spanish: text).foregroundStyle(Color.customForeground))
      case .blank:
        break
      }
      previous = segment
    }
    return pieces.reduce(Text(verbatim: ""), +)
      .fixedSize()
      .accessibilityHidden(true)
  }

  /// "yo, blank", or "tú, no, blank", with the frame's Spanish read in Spanish, and with a prefix,
  /// "pretérito, yo, blank". A frame of only a blank keeps the field's plain name, after any
  /// prefix.
  private var spokenPrompt: Text {
    let parts = frame.spokenParts
    let prefix = spokenPrefix.map { [Text(spanish: $0)] } ?? []
    let pieces: [Text]
    if parts.contains(where: { $0 != nil }) {
      pieces = prefix + parts.map { part in
        part.map { Text(spanish: $0) } ?? Text(L.Quiz.blank)
      }
    } else {
      pieces = prefix + [Text(placeholder ?? L.Quiz.conjugation)]
    }
    return pieces.dropFirst().reduce(pieces[0]) { $0 + Text(verbatim: ", ") + $1 }
  }
}
