//
//  AnalyticsTests.swift
//  ConjugarTests
//
//  The spy records structured signals, so these assert on names and parameters
//  directly. The suite is nonisolated, as Analytics and its spy are.
//

import Testing
@testable import Conjugar

@Suite("Analytics")
struct AnalyticsTests {
  @Test func spyRecordsSignalNameWithEmptyParametersByDefault() {
    let spy = AnalyticsSpy()
    spy.signal(name: .startQuiz)
    #expect(spy.signalNames == [.startQuiz])
    #expect(spy.signalParameters == [[:]])
  }

  @Test func spyRecordsParameters() {
    let spy = AnalyticsSpy()
    let parameters = [
      ParameterKey.level.rawValue: "intermediate",
      ParameterKey.questionCount.rawValue: "10"
    ]
    spy.signal(name: .completeQuiz, parameters: parameters)
    #expect(spy.signalNames == [.completeQuiz])
    #expect(spy.signalParameters == [parameters])
  }

  @Test func spyPreservesSignalOrder() {
    let spy = AnalyticsSpy()
    spy.signal(name: .startGame)
    spy.signal(name: .enterBossFight)
    spy.signal(name: .winBossFight)
    #expect(spy.signalNames == [.startGame, .enterBossFight, .winBossFight])
  }

  // The dashboard groups by raw value, so a renamed case would silently orphan its
  // history. These pin the wire names of the signals carrying parameters, and of three without
  // any that no other test names.
  @Test(arguments: [
    (AnalyticsName.abandonQuiz, "abandonQuiz"),
    (AnalyticsName.completeQuiz, "completeQuiz"),
    (AnalyticsName.quitQuiz, "quitQuiz"),
    (AnalyticsName.completeStage, "completeStage"),
    (AnalyticsName.startQuiz, "startQuiz"),
    (AnalyticsName.tapDailyReminder, "tapDailyReminder"),
    (AnalyticsName.tapViewAchievements, "tapViewAchievements"),
    (AnalyticsName.tapViewLeaderboard, "tapViewLeaderboard"),
    (AnalyticsName.tapShareChallenge, "tapShareChallenge"),
    (AnalyticsName.tapSharePracticeSet, "tapSharePracticeSet"),
    (AnalyticsName.viewPracticeSet, "viewPracticeSet"),
    (AnalyticsName.tapResetPractice, "tapResetPractice"),
    (AnalyticsName.tapKeepPracticeSet, "tapKeepPracticeSet"),
    (AnalyticsName.viewMastery, "viewMastery")
  ])
  func analyticsNameRawValuesAreStable(name: AnalyticsName, expected: String) {
    #expect(name.rawValue == expected)
  }

  /// The values the code names by a constant, which no other test writes out: the reminder's
  /// refusal, a set's outcome, and a share's method. The dashboard groups by them too.
  @Test @MainActor func theValuesNamedByConstantsAreStable() {
    #expect(SettingsView.deniedValue == "denied")
    #expect(PracticeSetRequest.openedOutcome == "opened")
    #expect(PracticeSetRequest.invalidOutcome == "invalid")
    #expect(PracticeSet.linkMethod == "link")
    #expect(PracticeSet.qrCodeMethod == "qrCode")
  }

  @Test(arguments: [
    (ParameterKey.customChoice, "customChoice"),
    (ParameterKey.duration, "duration"),
    (ParameterKey.enabled, "enabled"),
    (ParameterKey.level, "level"),
    (ParameterKey.method, "method"),
    (ParameterKey.outcome, "outcome"),
    (ParameterKey.questionCount, "questionCount"),
    (ParameterKey.questionNumber, "questionNumber"),
    (ParameterKey.stage, "stage"),
    (ParameterKey.streak, "streak")
  ])
  func parameterKeyRawValuesAreStable(key: ParameterKey, expected: String) {
    #expect(key.rawValue == expected)
  }

  @Test(arguments: [
    (0.0, "0-3s"), (2.9, "0-3s"), (3.0, "3-15s"), (14.9, "3-15s"), (15.0, "15-40s"),
    (39.9, "15-40s"), (40.0, "40s-2m"), (119.9, "40s-2m"), (120.0, "2m+"), (3600.0, "2m+")
  ])
  func quizDurationBands(seconds: Double, band: String) {
    #expect(AnalyticsBand.quizDuration(seconds) == band)
  }

  // AnalyticsReal drops every signal when handed an empty app ID rather than
  // crashing, so a clone without Secrets.xcconfig still runs.
  @Test func realIgnoresEmptyAppID() {
    let real = AnalyticsReal()
    real.initialize(appID: "")
    real.signal(name: .startQuiz)
  }
}
