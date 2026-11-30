//
//  SpanishText.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import UIKit

nonisolated extension AttributedString {
  /// Text that VoiceOver reads in a Spanish voice, whatever the app's language.
  init(spanish text: String) {
    self.init(text)
    self.languageIdentifier = "es"
  }
}

extension Text {
  /// Text that VoiceOver reads in a Spanish voice, whatever the app's language.
  init(spanish text: String) {
    self.init(AttributedString(spanish: text))
  }
}

/// A localized line whose arguments are Spanish, such as a diagnosis that names the infinitive
/// and the tense inside an English sentence. The line is built once with each Spanish argument
/// wrapped in marks that no catalog string contains, and the marks then say which runs to tag, so
/// that a translation may put the arguments in any order.
nonisolated enum SpanishMarks {
  private static let open: Character = "\u{E000}"
  private static let close: Character = "\u{E001}"

  /// The argument wrapped, to pass to a localized string in place of the bare argument.
  static func mark(_ spanish: String) -> String {
    "\(open)\(spanish)\(close)"
  }

  /// The line as the screen shows it, without its marks.
  static func plain(_ marked: String) -> String {
    marked.filter { $0 != open && $0 != close }
  }

  /// The line as VoiceOver reads it, its marked runs tagged Spanish.
  static func spoken(_ marked: String) -> AttributedString {
    var result = AttributedString()
    var run = ""
    var isSpanish = false
    func flush() {
      guard !run.isEmpty else {
        return
      }
      result += isSpanish ? AttributedString(spanish: run) : AttributedString(run)
      run = ""
    }
    for character in marked {
      switch character {
      case open:
        flush()
        isSpanish = true
      case close:
        flush()
        isSpanish = false
      default:
        run.append(character)
      }
    }
    flush()
    return result
  }
}

/// A VoiceOver announcement whose Spanish runs are read in a Spanish voice.
enum SpokenAnnouncement {
  /// The announcement as VoiceOver receives it. On screen VoiceOver reads a Text's
  /// `languageIdentifier`, but an announcement is an attributed string handed to UIKit, which
  /// reads its own speech-language key, so each tagged run carries that key instead.
  static func attributedString(_ text: AttributedString, priority: UIAccessibilityPriority = .default) -> NSAttributedString {
    let result = NSMutableAttributedString()
    for run in text.runs {
      var attributes: [NSAttributedString.Key: Any] = [.accessibilitySpeechAnnouncementPriority: priority.rawValue]
      if let language = run.languageIdentifier {
        attributes[.accessibilitySpeechLanguage] = language
      }
      result.append(NSAttributedString(string: String(text[run.range].characters), attributes: attributes))
    }
    return result
  }

  static func post(_ text: AttributedString, priority: UIAccessibilityPriority = .default) {
    AccessibilityNotification.Announcement(attributedString(text, priority: priority)).post()
  }
}
