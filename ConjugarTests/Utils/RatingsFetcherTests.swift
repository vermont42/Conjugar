//
//  RatingsFetcherTests.swift
//  ConjugarTests
//
//  Created by Joshua Adams on 4/26/19.
//  Copyright © 2019 Josh Adams. All rights reserved.
//
//  Each test hands the fetcher a stub session of its own rather than setting `Current.session`,
//  so the suite runs in parallel with the many that read `Current`.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct RatingsFetcherTests {
  @Test(arguments: [
    (0, "No one has rated this version of Conjugar. ¡Sé la primera o el primero!"),
    (1, "There is one rating for this version of Conjugar. Add yours!"),
    (42, "There are 42 ratings for this version of Conjugar. Add yours!")
  ])
  func ratingsDescription(count: Int, expected: String) async {
    let description = await RatingsFetcher.ratingsDescription(session: URLSession.stubSession(ratingsCount: count))
    #expect(description == expected)
  }
}
