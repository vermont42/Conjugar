//
//  ResetPracticeTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  Settings' Reset Practice, through `World.resetPractice(now:)`: the record, the first opens the
//  review card's schedules start from, and the reminders that counted on them.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct ResetPracticeTests {
  private static let now = Date(timeIntervalSince1970: 1_795_521_600)

  private func makeWorld(scheduler: ReminderSchedulerSpy) -> World {
    let getterSetter = GetterSetterFake()
    let sharedGetterSetter = GetterSetterFake()
    let settings = Settings(getterSetter: getterSetter)
    let gameCenter = GameCenterFake()
    let practice = PracticeStore(getterSetter: sharedGetterSetter)
    return World(
      analytics: AnalyticsSpy(),
      reviewPrompter: ReviewPrompterStub(),
      gameCenter: gameCenter,
      settings: settings,
      quiz: Quiz(settings: settings, gameCenter: gameCenter, shouldShuffle: false, practice: practice),
      session: URLSession.stubSession(ratingsCount: 0),
      languageModelService: LanguageModelServiceDummy(),
      getterSetter: getterSetter,
      soundPlayer: SoundPlayerDummy(),
      hapticPlayer: HapticPlayerDummy(),
      learnerVerbs: LearnerVerbStore(getterSetter: sharedGetterSetter),
      practice: practice,
      liveActivities: LiveActivitiesSpy(),
      reminderScheduler: scheduler
    )
  }

  @Test func resetForgetsTheRecordAndTheOpensAndReschedulesTheReminders() {
    let scheduler = ReminderSchedulerSpy()
    let world = makeWorld(scheduler: scheduler)
    world.settings.dailyReminder = .on
    world.practice.recordLookup("tener", restarts: true, at: Self.now)
    world.practice.recordSpeedRound(correctCount: 4)
    world.learnerVerbs.recordOpen("tener", at: Self.now)
    #expect(!world.practice.isEmpty)
    #expect(world.learnerVerbs.hasOpenHistory)

    world.resetPractice(now: Self.now)

    #expect(world.practice.isEmpty)
    #expect(!world.learnerVerbs.hasOpenHistory)
    #expect(scheduler.schedules.count == 1)
  }
}
