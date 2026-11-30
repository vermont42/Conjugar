//
//  LetterKeysPlacementTests.swift
//  ConjugarTests
//
//  Where the quiz puts the letter keys: under the field on an iPad at any width, since iPadOS's
//  keyboard shows no toolbar items, and in the keyboard's toolbar on an iPhone.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Testing
import UIKit
@testable import Conjugar

@MainActor
struct LetterKeysPlacementTests {
  @Test func anIPadHasTheKeysUnderTheField() {
    #expect(LetterKeysPlacement(idiom: .pad) == .underField)
  }

  @Test func anIPhoneHasTheKeysOverTheKeyboard() {
    #expect(LetterKeysPlacement(idiom: .phone) == .keyboardToolbar)
  }
}
