//
//  DisplayPersonNumberTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 5/13/19.
//  Copyright © 2019 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

struct DisplayPersonNumberTests {
  @Test(arguments: [
    (DisplayPersonNumber.firstSingular, "1S"),
    (.secondSingularTú, "2S"),
    (.secondSingularVos, "2SV"),
    (.thirdSingular, "3S"),
    (.firstPlural, "1P"),
    (.secondPlural, "2P"),
    (.thirdPlural, "3P"),
    (.none, "none")
  ])
  func shortDisplayName(personNumber: DisplayPersonNumber, expected: String) {
    #expect(personNumber.shortDisplayName == expected)
  }

  @Test(arguments: [
    (DisplayPersonNumber.firstSingular, "yo"),
    (.secondSingularTú, "tú"),
    (.secondSingularVos, "vos"),
    (.thirdSingular, "él"),
    (.firstPlural, "nosotros"),
    (.secondPlural, "vosotros"),
    (.thirdPlural, "ellas"),
    (.none, "none")
  ])
  func pronoun(personNumber: DisplayPersonNumber, expected: String) {
    #expect(personNumber.pronoun == expected)
  }
}
