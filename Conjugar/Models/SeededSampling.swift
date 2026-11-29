//
//  SeededSampling.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// A bounded pick, an element pick, and a shuffle made from the generator's `next()` alone. The
/// standard library's `Int.random(in:using:)`, `randomElement(using:)`, and `shuffled(using:)` would
/// serve, but how they use the generator is not documented, so a new toolchain could change what a
/// seed gives them, and two builds would then draw different challenges for the same day. The tests
/// pin what these return for a seed.
nonisolated extension RandomNumberGenerator {
  /// A number in `0..<upperBound`, each equally likely. A value from the top of the generator's
  /// range that a whole number of bounds does not fill is drawn again, so that the smaller numbers
  /// are not likelier.
  mutating func seededIndex(below upperBound: Int) -> Int {
    precondition(upperBound > 0, "No number is below \(upperBound).")
    let bound = UInt64(upperBound)
    let threshold = (0 &- bound) % bound
    while true {
      let value = next()
      if value >= threshold {
        return Int(value % bound)
      }
    }
  }

  /// A number in `range`, each equally likely.
  mutating func seededInt(in range: ClosedRange<Int>) -> Int {
    range.lowerBound + seededIndex(below: range.count)
  }
}

nonisolated extension Collection {
  /// One element, each equally likely, or nil when there is none.
  func seededRandomElement(using generator: inout some RandomNumberGenerator) -> Element? {
    guard !isEmpty else {
      return nil
    }
    return self[index(startIndex, offsetBy: generator.seededIndex(below: count))]
  }

  /// The elements in an order drawn by Fisher and Yates's shuffle, from the last place to the
  /// first.
  func seededShuffled(using generator: inout some RandomNumberGenerator) -> [Element] {
    var shuffled = Array(self)
    var place = shuffled.count - 1
    while place > 0 {
      shuffled.swapAt(place, generator.seededIndex(below: place + 1))
      place -= 1
    }
    return shuffled
  }
}
