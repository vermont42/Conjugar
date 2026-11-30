//
//  IntExtensionTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 4/24/19.
//  Copyright © 2019 Josh Adams. All rights reserved.
//

import Testing
@testable import Conjugar

@MainActor
struct IntExtensionTests {
  @Test(arguments: [(0, "0:00"), (5, "0:05"), (42, "0:42"), (59, "0:59"), (60, "1:00"), (142, "2:22"), (3601, "1:00:01")])
  func timeString(seconds: Int, expected: String) {
    #expect(seconds.timeString == expected)
  }
}
