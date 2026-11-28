//
//  SearchPromptTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

@testable import Conjugar
import SwiftUI
import Testing

// The ladders are literal strings, so the expectations hold whatever the simulator's language. Each
// case clears its threshold by at least 3 points, so a half-point difference between where the
// widths were measured and where the test runs cannot flip one. Spanish at AX4 on 375 points is
// left out: the full prompt fits there by 1 point.
@Suite("SearchPrompt")
@MainActor
struct SearchPromptTests {
  struct Case: Sendable {
    let ladder: [String]
    let width: CGFloat
    let size: DynamicTypeSize
    var sizeClass = UserInterfaceSizeClass.compact
    let expected: String
  }

  nonisolated private static let english = ["Verb, conjugation, or English meaning", "Verb, conjugation, or meaning", "Verb or meaning"]
  nonisolated private static let spanish = ["Verbo, conjugación o significado en inglés", "Verbo, conjugación o significado", "Verbo o significado"]

  nonisolated private static let cases = [
    // Josh's screenshot: a 375-point iPhone at XXXL.
    Case(ladder: english, width: 375, size: .xxxLarge, expected: english[2]),
    Case(ladder: english, width: 375, size: .xLarge, expected: english[1]),
    Case(ladder: english, width: 375, size: .large, expected: english[0]),
    Case(ladder: english, width: 402, size: .xxxLarge, expected: english[1]),
    Case(ladder: spanish, width: 375, size: .small, expected: spanish[0]),
    // Spanish truncated on a 375-point iPhone at the default size.
    Case(ladder: spanish, width: 375, size: .medium, expected: spanish[1]),
    Case(ladder: spanish, width: 375, size: .large, expected: spanish[1]),
    Case(ladder: spanish, width: 402, size: .large, expected: spanish[0]),
    Case(ladder: spanish, width: 402, size: .xxxLarge, expected: spanish[2]),
    // At accessibility sizes, UIKit shrinks the prompt, but no smaller than 14 points.
    Case(ladder: spanish, width: 375, size: .accessibility1, expected: spanish[0]),
    Case(ladder: spanish, width: 375, size: .accessibility5, expected: spanish[1]),
    Case(ladder: english, width: 834, size: .xxxLarge, sizeClass: .regular, expected: english[0]),
    // Not yet measured.
    Case(ladder: english, width: 0, size: .xxxLarge, expected: english[0]),
    // Nothing fits, so the last rung.
    Case(ladder: english, width: 100, size: .xxxLarge, expected: english[2])
  ]

  @Test("The longest prompt that fits the field", arguments: cases)
  func longestFitting(testCase: Case) {
    let prompt = SearchPrompt.longestFitting(
      testCase.ladder,
      containerWidth: testCase.width,
      dynamicTypeSize: testCase.size,
      sizeClass: testCase.sizeClass
    )
    #expect(prompt == testCase.expected, "\(testCase.width) points at \(testCase.size)")
  }
}
