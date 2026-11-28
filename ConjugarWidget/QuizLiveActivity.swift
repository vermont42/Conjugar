//
//  QuizLiveActivity.swift
//  ConjugarWidget
//
//  The quiz Live Activity: a Lock Screen presentation and a full Dynamic Island. The
//  activity is driven by the app (LiveActivitiesReal, from Quiz.swift); this file only
//  renders QuizActivityAttributes / ContentState.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct QuizLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: QuizActivityAttributes.self) { context in
      // Lock Screen / banner presentation.
      QuizLiveActivityLockScreenView(context: context)
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.5))
        .activitySystemActionForegroundColor(.white)
        // The Quiz tab alone, never a new quiz: the quiz under way, or the results of a finished one.
        .widgetURL(WidgetDeeplink.quizTab)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label {
            Text(verbatim: "\(context.state.currentQuestion)/\(context.state.totalQuestions)")
          } icon: {
            Image(systemName: "list.number")
          }
          .font(.caption)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Label {
            Text(verbatim: "\(context.state.score)")
          } icon: {
            Image(systemName: "star.fill")
          }
          .font(.caption)
        }
        DynamicIslandExpandedRegion(.center) {
          Text(context.state.isFinished ? WidgetL.LiveActivity.finished : WidgetL.LiveActivity.title)
            .font(.headline)
        }
        DynamicIslandExpandedRegion(.bottom) {
          QuizProgressBar(context: context)
        }
      } compactLeading: {
        Image(systemName: QuizLiveActivity.symbol(isFinished: context.state.isFinished))
      } compactTrailing: {
        Text(verbatim: "\(context.state.currentQuestion)/\(context.state.totalQuestions)")
          .font(.caption2)
      } minimal: {
        Image(systemName: QuizLiveActivity.symbol(isFinished: context.state.isFinished))
      }
      .widgetURL(WidgetDeeplink.quizTab)
    }
  }

  /// A pencil while the quiz runs, and a check once it is finished.
  static func symbol(isFinished: Bool) -> String {
    isFinished ? "checkmark.circle.fill" : "pencil.circle.fill"
  }
}

struct QuizLiveActivityLockScreenView: View {
  let context: ActivityViewContext<QuizActivityAttributes>

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Label(
          context.state.isFinished ? WidgetL.LiveActivity.finished : WidgetL.LiveActivity.title,
          systemImage: QuizLiveActivity.symbol(isFinished: context.state.isFinished)
        )
        .font(.headline)
        Spacer()
        if let elapsedTime = context.state.elapsedTime {
          Text(elapsedTime)
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(.secondary)
        }
      }
      QuizProgressBar(context: context)
      HStack {
        Text(verbatim: "\(context.state.currentQuestion)/\(context.state.totalQuestions)")
        Spacer()
        Label {
          Text(verbatim: "\(context.state.score)")
        } icon: {
          Image(systemName: "star.fill")
        }
      }
      .font(.caption)
      .foregroundStyle(.secondary)
    }
  }
}

struct QuizProgressBar: View {
  let context: ActivityViewContext<QuizActivityAttributes>

  private var fraction: Double {
    let total = max(context.state.totalQuestions, 1)
    return min(Double(context.state.currentQuestion) / Double(total), 1)
  }

  var body: some View {
    ProgressView(value: fraction)
      .tint(.white)
  }
}
