//
//  AnalyticsViolationRecorder.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation
import Testing
@testable import Conjugar

/// Found by `AnalyticsSpy` through its Objective-C name, so that a signal outside
/// `AnalyticsAllowList` fails whichever test sent it, though no test asked about analytics. The
/// name is fixed with `@objc(…)` because a Swift class's runtime name includes its module.
@objc(ConjugarAnalyticsViolationRecorder)
nonisolated final class AnalyticsViolationRecorder: NSObject, AnalyticsViolationRecording {
  static func record(_ violation: String) {
    Issue.record("No signal may carry an answer, a score, an accuracy, or a verb: \(violation)")
  }
}
