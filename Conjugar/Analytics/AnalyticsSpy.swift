//
//  AnalyticsSpy.swift
//  Conjugar
//
//  Created by Joshua Adams on 11/25/18.
//  Copyright © 2018 Josh Adams. All rights reserved.
//

import Foundation

/// The test target's recorder, which reports a violation as an issue in the running test. The app
/// target cannot import Testing, so the spy finds the recorder by name at run time, and in the
/// app, which has none, only notes the violation.
@objc nonisolated protocol AnalyticsViolationRecording {
  static func record(_ violation: String)
}

nonisolated class AnalyticsSpy: Analytics {
  static let violationRecorderName = "ConjugarAnalyticsViolationRecorder"

  private(set) var signalNames: [AnalyticsName] = []
  private(set) var signalParameters: [[String: String]] = []
  /// Every key or value sent outside `AnalyticsAllowList`.
  private(set) var violations: [String] = []

  func initialize(appID: String) {}

  func signal(name: AnalyticsName, parameters: [String: String]) {
    signalNames.append(name)
    signalParameters.append(parameters)
    let newViolations = AnalyticsAllowList.violations(name: name, parameters: parameters)
    guard !newViolations.isEmpty else {
      return
    }
    violations += newViolations
    let recorder = NSClassFromString(Self.violationRecorderName) as? AnalyticsViolationRecording.Type
    for violation in newViolations {
      recorder?.record(violation)
    }
  }
}
