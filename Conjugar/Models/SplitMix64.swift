//
//  SplitMix64.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

/// A tiny seedable generator (SplitMix64). The daily challenge seeds one with its key, the verb of
/// the day with a day number, and tests with a number, so that a draw can be repeated. Its sequence
/// must never change: a change would change every device's challenge and the verb each day names.
/// The game uses `SystemRandomNumberGenerator`, and its tests inject this one to script exact dance
/// phrases.
nonisolated struct SplitMix64: RandomNumberGenerator {
  private var state: UInt64

  init(seed: UInt64) {
    state = seed
  }

  mutating func next() -> UInt64 {
    state &+= 0x9E3779B97F4A7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
    z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
    return z ^ (z >> 31)
  }
}
