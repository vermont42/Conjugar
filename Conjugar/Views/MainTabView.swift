//
//  MainTabView.swift
//  Conjugar
//
//  The app shell. Every tab is a native SwiftUI screen.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import CoreSpotlight
import SwiftUI

struct MainTabView: View {
  @Bindable var router: AppRouter
  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    TabView(selection: $router.selectedTab) {
      // Tab bars auto-substitute the .fill variant of an SF Symbol, which would clash with the
      // outline dancer and bull. The three SF Symbol tabs therefore use the explicit-label
      // Tab(value:content:label:) form and pin `.symbolVariants(.none)` on the Label, because the
      // TabView-level environment does not reach the tab-bar chrome. The custom symbols take
      // `image:`, not `systemImage:`, and are not auto-filled, so they need no override.
      Tab(L.BrowseVerbs.localizedTitle, image: "dancer", value: AppTab.browseVerbs) {
        VerbBrowseView()
      }

      Tab(value: AppTab.models) {
        ModelBrowseView()
      } label: {
        Label(L.BrowseModels.localizedTitle, systemImage: "key")
          .environment(\.symbolVariants, .none)
      }

      Tab(L.Quiz.localizedTitle, image: "bull", value: AppTab.quiz) {
        QuizTab()
      }

      Tab(value: AppTab.info) {
        InfoBrowseView()
      } label: {
        Label(L.BrowseInfo.localizedTitle, systemImage: "info.circle")
          .environment(\.symbolVariants, .none)
      }

      Tab(value: AppTab.settings) {
        SettingsView(router: router)
      } label: {
        Label(L.Settings.localizedTitle, systemImage: "gearshape")
          .environment(\.symbolVariants, .none)
      }
    }
    .environment(router)
    .task {
      Current.liveActivities.endAll()
      // Off-main: refresh() parses verbModelMap.xml, and everything it touches is
      // nonisolated/Sendable, so it belongs off the launch path.
      refreshWidgetSnapshot()
      // Warm the ~4 MB content caches off-main so the first verb push isn't a main-thread
      // decode. refresh() is date-gated and often no-ops, so it can't be relied on to warm.
      Task.detached { ContentCaches.warm() }
      Task(priority: .background) { await VerbSpotlight.indexVerbs() }
      presentOnboardingIfNeeded()
    }
    // A control or a shortcut stashed a link while the app was already in front.
    .task {
      for await _ in PendingDeeplink.announcements() {
        drainPendingDeeplink()
      }
    }
    .onOpenURL { router.handle(url: $0) }
    .onContinueUserActivity(CSSearchableItemActionType) { activity in
      guard
        let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
        let infinitive = VerbSpotlight.infinitive(fromActivityIdentifier: identifier),
        let url = URL.verbDeeplink(infinitive, source: .spotlight)
      else {
        return
      }
      router.handle(url: url)
    }
    .onChange(of: scenePhase) { _, phase in
      // The day may have turned, and the record changed, since the reminders were scheduled.
      if phase == .active || phase == .background {
        Current.rescheduleReminders()
      }
      // The widgets' week plans six days ahead from My Verbs, so a session that changed My Verbs
      // rewrites it on the way out, in case the app is not opened again for days.
      if phase == .background {
        refreshWidgetSnapshot()
      }
      guard phase == .active else { return }
      refreshWidgetSnapshot()
      drainPendingDeeplink()
    }
    .onChange(of: widgetChallengeContext) {
      refreshWidgetSnapshot()
    }
    // The router is passed explicitly (cover content doesn't inherit the custom
    // environment object) so GameView can consume a `conjugar://game/boss` entry.
    .fullScreenCover(isPresented: $router.showGame) { GameView(router: router) }
    // The tour's game-preview CTA defers the game launch to this cover's onDismiss so the two
    // covers never overlap.
    .fullScreenCover(isPresented: $router.showOnboarding, onDismiss: router.onboardingDismissed) {
      OnboardingView(router: router, isReshow: router.isOnboardingReshow, requestGame: router.requestGameAfterOnboarding)
    }
    // Over whatever tab is open, since a practice set's link can arrive at any time.
    .sheet(item: $router.presentablePracticeSet) { request in
      PracticeSetView(request: request)
        .presentationSizing(.page)
        // Sheet content does not inherit the custom environment object, and the set's quiz needs it.
        .environment(router)
    }
  }

  private var widgetChallengeContext: WidgetSnapshotWriter.ChallengeContext {
    WidgetSnapshotWriter.ChallengeContext(
      level: Current.settings.quizLevel,
      region: Current.settings.region,
      secondSingular: Current.settings.secondSingularQuiz == .tu ? .secondSingularTú : .secondSingularVos
    )
  }

  /// My Verbs and the settings are read here, on the main actor, and the snapshot is written off
  /// it.
  private func refreshWidgetSnapshot() {
    let myVerbs = Current.learnerVerbs.record.myVerbs
    let challenge = widgetChallengeContext
    Task.detached { WidgetSnapshotWriter.refresh(myVerbs: myVerbs, challenge: challenge) }
  }

  private func presentOnboardingIfNeeded() {
    guard OnboardingDisplay.onboardingEnabled, !Current.settings.hasSeenOnboarding else {
      return
    }
    router.showOnboarding = true
  }

  /// The controls and the shortcuts in Shared cannot navigate, so they stash a link in the App
  /// Group's defaults (`LinkStashingIntent`). Route it, unless it is more than a minute old.
  private func drainPendingDeeplink() {
    if let url = PendingDeeplink.drain(from: WidgetConstants.sharedDefaults) {
      router.handle(url: url)
    }
  }
}
