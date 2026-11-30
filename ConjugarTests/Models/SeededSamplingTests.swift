//
//  SeededSamplingTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What `SplitMix64` and the sampling made from its `next()` return for a seed. Every device draws
//  a day's challenge from these, so each value is pinned: a failure here means a challenge changed
//  between builds. The standard library's sampling, which the quiz's own shuffles use, is pinned
//  too.
//

import Testing
@testable import Conjugar

struct SeededSamplingTests {
  @Test func theGeneratorKeepsItsSequence() {
    var generator = SplitMix64(seed: 42)
    let outputs = (0..<4).map { _ in generator.next() }
    #expect(outputs == [13_679_457_532_755_275_413, 2_949_826_092_126_892_291, 5_139_283_748_462_763_858, 6_349_198_060_258_255_764])
  }

  @Test func aBoundedPickKeepsItsSequence() {
    var generator = SplitMix64(seed: 42)
    #expect((0..<8).map { _ in generator.seededIndex(below: 10) } == [3, 1, 8, 4, 0, 2, 5, 8])
    var ranged = SplitMix64(seed: 42)
    #expect((0..<6).map { _ in ranged.seededInt(in: 1...3) } == [2, 2, 1, 1, 2, 1])
  }

  @Test func aShuffleKeepsItsOrder() {
    var generator = SplitMix64(seed: 42)
    #expect(Array(0..<10).seededShuffled(using: &generator) == [0, 9, 5, 8, 6, 4, 7, 2, 1, 3])
  }

  @Test func anElementPickKeepsItsSequence() {
    let verbs = ["hablar", "comer", "vivir", "ser", "ir"]
    var generator = SplitMix64(seed: 42)
    #expect((0..<5).map { _ in verbs.seededRandomElement(using: &generator) } == ["ser", "comer", "ser", "ir", "hablar"])
    var empty = SplitMix64(seed: 42)
    #expect([String]().seededRandomElement(using: &empty) == nil)
  }

  /// What the standard library's sampling returns for the generator, which `Quiz`'s own shuffles
  /// (a round's order, a rotation's first person) and the choice's draw still use. No challenge
  /// reaches them, so nothing on a device depends on them, but every seeded test's quiz does: a
  /// toolchain that samples differently fails here first, before the tests whose draws it moved.
  @Test func theStandardLibrarysSamplingIsPinnedForTheGenerator() {
    var index = SplitMix64(seed: 42)
    #expect((0..<8).map { _ in Int.random(in: 0..<10, using: &index) } == [7, 1, 2, 3, 0, 8, 2, 8])
    var ranged = SplitMix64(seed: 42)
    #expect((0..<8).map { _ in Int.random(in: 1...3, using: &ranged) } == [3, 1, 1, 2, 1, 3, 1, 3])
    var shuffle = SplitMix64(seed: 42)
    #expect(Array(0..<10).shuffled(using: &shuffle) == [7, 2, 4, 5, 1, 9, 6, 3, 8, 0])
    var element = SplitMix64(seed: 42)
    #expect((0..<5).map { _ in ["hablar", "comer", "vivir", "ser", "ir"].randomElement(using: &element) } == ["ser", "hablar", "comer", "comer", "hablar"])
  }

  /// No number below the bound is favored: over many picks below 3, which does not divide 2^64,
  /// each comes up near a third of the time, and none falls outside.
  @Test func aBoundedPickIsEven() {
    var generator = SplitMix64(seed: 7)
    var counts = [0, 0, 0]
    for _ in 0..<30_000 {
      counts[generator.seededIndex(below: 3)] += 1
    }
    #expect(counts.allSatisfy { (9_500...10_500).contains($0) }, "\(counts)")
    var one = SplitMix64(seed: 7)
    #expect((0..<20).allSatisfy { _ in one.seededIndex(below: 1) == 0 })
  }
}
