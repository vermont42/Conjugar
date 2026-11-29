//
//  QuizSignalsTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  What the quiz's three signals and a collection's share carry, and the allow-list every signal a
//  test sends is checked against: no signal carries an answer, a score, an accuracy, or a verb.
//

import Foundation
import Testing
@testable import Conjugar

@MainActor
struct QuizSignalsTests {
  private func makeQuiz(level: QuizLevel = .beginner, practice: PracticeStore = PracticeStore(getterSetter: GetterSetterFake())) -> Quiz {
    let settings = Settings(getterSetter: GetterSetterFake(dictionary: [
      Settings.quizLevelKey: level.rawValue,
      Settings.regionKey: Region.spain.rawValue
    ]))
    return Quiz(settings: settings, gameCenter: GameCenterFake(), shouldShuffle: true, randomSource: SplitMix64(seed: 7), practice: practice)
  }

  private static let answerLimit = 100

  private func finishRight(_ quiz: Quiz) {
    for _ in 0..<Self.answerLimit where quiz.quizState == .inProgress {
      quiz.process(proposedAnswer: quiz.currentQuestion?.writtenAnswer?.lowercased() ?? "")
    }
  }

  /// The models whose rows hold one verb, whose keys would name that verb.
  private static let oneVerbModels = ModelInfo.all.filter { $0.verbs.count == 1 }

  @Test func twentyNineModelsHoldOneVerb() {
    #expect(Self.oneVerbModels.count == 29)
    #expect(Self.oneVerbModels.contains { $0.exemplar == "ser" })
  }

  /// A model's own quiz, a custom quiz over it, and a practice set over it, started, finished, and
  /// started and quit, send neither the verb nor the model.
  @Test func aQuizOverAOneVerbModelNamesNeitherTheVerbNorTheModel() throws {
    var started = 0
    for model in Self.oneVerbModels {
      let collection = VerbCollection.model(model.classNumber)
      let verb = try #require(model.verbs.first?.infinitive)
      let custom = CustomQuiz(verbSet: .collection(collection))
      let scopes = [
        QuizScope.collection(collection, title: "title"),
        QuizScope.custom(custom, myVerbs: []),
        PracticeSet(custom: custom, level: .beginner).scope(source: .sharedLink)
      ]
      for scope in scopes {
        let analytics = AnalyticsSpy()
        let quiz = makeQuiz()
        guard quiz.start(scope: scope) else {
          continue
        }
        started += 1
        quiz.reportStart(to: analytics)
        finishRight(quiz)
        #expect(quiz.quizState == .finished)
        quiz.reportCompletion(to: analytics)
        #expect(quiz.start(scope: scope))
        quiz.reportStart(to: analytics)
        quiz.quit(reportingTo: analytics)
        #expect(analytics.signalNames == [.startQuiz, .completeQuiz, .startQuiz, .quitQuiz])
        #expect(analytics.violations.isEmpty)
        for parameters in analytics.signalParameters {
          for (key, value) in parameters {
            #expect(value != verb, "\(scope.source) over \(verb) sent \(key) \(value)")
            #expect(!value.contains(collection.key), "\(scope.source) over \(verb) sent \(key) \(value)")
            if key != ParameterKey.questionCount.rawValue, key != ParameterKey.questionNumber.rawValue {
              #expect(value != model.classNumber, "\(scope.source) over \(verb) sent \(key) \(value)")
            }
          }
        }
        let starts = zip(analytics.signalNames, analytics.signalParameters).filter { $0.0 == .startQuiz }
        #expect(starts.allSatisfy { $0.1[ParameterKey.collection.rawValue] == VerbCollection.modelSignalValue })
      }
    }
    // Most one-verb models ask at Beginner. A model whose verb a level cannot ask starts nothing.
    #expect(started >= Self.oneVerbModels.count * 2)
  }

  /// A fixed list is still named by its key, and a model's practice says only that it is a model's.
  @Test func aListsQuizNamesTheListAndAModelsPracticeOnlyAModel() {
    let analytics = AnalyticsSpy()
    let quiz = makeQuiz()
    #expect(quiz.start(scope: .collection(.goVerbs, title: "title")))
    quiz.reportStart(to: analytics)
    quiz.quit()
    #expect(quiz.start(scope: .modelPractice(ModelPracticeSession(classNumber: "31", mode: .alone))))
    quiz.reportStart(to: analytics)
    quiz.quit()
    #expect(analytics.signalParameters.map { $0[ParameterKey.collection.rawValue] } == ["goVerbs", VerbCollection.modelSignalValue])
  }

  @Test func aShareNamesAListAndOnlyAModelAndNothingAfterACorrection() {
    let analytics = AnalyticsSpy()
    VerbCollection.goVerbs.signalShare(source: .list, analytics: analytics)
    VerbCollection.model("1").signalShare(source: .browse, analytics: analytics)
    VerbCollection.model("1").signalShare(source: .quizCorrection, analytics: analytics)
    #expect(analytics.signalNames == [.tapShareCollection, .tapShareCollection, .tapShareCollection])
    #expect(analytics.signalParameters == [
      [ParameterKey.collection.rawValue: "goVerbs"],
      [ParameterKey.collection.rawValue: VerbCollection.modelSignalValue],
      [:]
    ])
    #expect(analytics.violations.isEmpty)
  }

  /// A view keeps the model's key, except after a correction.
  @Test func aViewNamesTheModelExceptAfterACorrection() {
    #expect(VerbCollection.model("1").signalValue(for: .viewCollection, source: .browse) == "model-1")
    #expect(VerbCollection.model("1").signalValue(for: .viewCollection, source: .quizCorrection) == nil)
    #expect(VerbCollection.goVerbs.signalValue(for: .startQuiz, source: .quizCorrection) == nil)
    #expect(VerbCollection.goVerbs.signalValue(for: .tapShareCollection, source: .list) == "goVerbs")
  }

  /// Fourteen mistakes make two rounds, and only the first says it was completed.
  @Test func myMistakesOverTwoRoundsSendsOneCompletionAndNoDuration() {
    let verbs = ["tener", "ser", "ir", "hacer", "poner", "decir", "venir", "salir", "poder", "querer", "saber", "traer", "caer", "conocer"]
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    for (index, verb) in verbs.enumerated() {
      practice.recordAnswer(to: QuizQuestion(verb, .presenteDeIndicativo, .firstSingular), .wrong, at: Date.now.addingTimeInterval(-Double(index) * 86_400))
    }
    #expect(practice.missedItems().count > QuizScope.roundLength)
    let analytics = AnalyticsSpy()
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .recordSession(.mistakes)))
    quiz.reportStart(to: analytics)
    finishRight(quiz)
    quiz.reportCompletion(to: analytics)
    #expect(quiz.continueSession())
    finishRight(quiz)
    #expect(quiz.roundCount == 2)
    quiz.reportCompletion(to: analytics)
    #expect(analytics.signalNames == [.startQuiz, .completeQuiz])
    #expect(analytics.signalParameters.allSatisfy { $0[ParameterKey.duration.rawValue] == nil })
    #expect(analytics.signalParameters.allSatisfy { $0[ParameterKey.questionCount.rawValue] == nil })
  }

  @Test func aQuitReviewSendsNoDurationAndNoQuestionNumber() {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    practice.recordLookup("tener", restarts: true, at: Date.now.addingTimeInterval(-40 * 86_400))
    let analytics = AnalyticsSpy()
    let quiz = makeQuiz(practice: practice)
    #expect(quiz.start(scope: .recordSession(.review)))
    #expect(quiz.quit(reportingTo: analytics))
    #expect(analytics.signalParameters == [[
      ParameterKey.level.rawValue: QuizLevel.beginner.rawValue,
      ParameterKey.source.rawValue: AnalyticsSource.review.rawValue
    ]])
  }

  /// The default quiz's completion: its duration, level, source, and questions asked, and no score
  /// or streak. A daily session's adds its streak.
  @Test func aCompletionCarriesNoScoreAndAStreakOnlyForADailySession() throws {
    let quiz = makeQuiz()
    #expect(quiz.start())
    finishRight(quiz)
    let parameters = try #require(quiz.completionParameters)
    #expect(Set(parameters.keys) == ["duration", "level", "source", "questionCount"])
    #expect(parameters[ParameterKey.questionCount.rawValue] == "10")
    #expect(!parameters.values.contains("\(quiz.score)"))

    let daily = makeQuiz()
    #expect(daily.start(scope: .daily()))
    finishRight(daily)
    let dailyParameters = try #require(daily.completionParameters)
    #expect(Set(dailyParameters.keys) == ["duration", "level", "source", "questionCount", "streak"])
    #expect(dailyParameters[ParameterKey.streak.rawValue] == "1")
  }

  /// The kinds whose rounds depend on the learner's answers send no counts.
  @Test func countsAreLeftOutWhereARoundsLengthComesFromTheAnswers() {
    #expect(!QuizScope.speedRound().sendsQuestionCounts)
    #expect(!QuizScope.recordSession(.review).sendsQuestionCounts)
    #expect(!QuizScope.recordSession(.mistakes).sendsQuestionCounts)
    #expect(!QuizScope.modelPractice(ModelPracticeSession(classNumber: "31", mode: .mixed)).sendsQuestionCounts)
    #expect(QuizScope.modelPractice(ModelPracticeSession(classNumber: "31", mode: .alone)).sendsQuestionCounts)
    #expect(QuizScope.allVerbs.sendsQuestionCounts)
    #expect(!QuizScope.recordSession(.review).sendsDuration)
    #expect(!QuizScope.recordSession(.mistakes).reportsEveryRound)
    #expect(QuizScope.allVerbs.sendsDuration && QuizScope.allVerbs.reportsEveryRound)
  }

  @Test func theAllowListAdmitsWhatItLists() {
    #expect(AnalyticsAllowList.violations(name: .startQuiz, parameters: [
      ParameterKey.collection.rawValue: "goVerbs",
      ParameterKey.customChoice.rawValue: "both",
      ParameterKey.level.rawValue: "beginner",
      ParameterKey.source.rawValue: "custom"
    ]).isEmpty)
    #expect(AnalyticsAllowList.violations(name: .startQuiz, parameters: [ParameterKey.collection.rawValue: "model"]).isEmpty)
    #expect(AnalyticsAllowList.violations(name: .completeQuiz, parameters: [ParameterKey.questionCount.rawValue: "20"]).isEmpty)
    #expect(AnalyticsAllowList.violations(name: .viewCollection, parameters: [ParameterKey.collection.rawValue: "model-31"]).isEmpty)
    #expect(AnalyticsAllowList.violations(name: .completeStage, parameters: [ParameterKey.stage.rawValue: "3"]).isEmpty)
  }

  @Test func theAllowListRefusesAKeyAValueAndAVerb() {
    #expect(AnalyticsAllowList.violations(name: .tapShareVerb, parameters: ["verb": "tener"]) == ["tapShareVerb may not carry verb"])
    #expect(AnalyticsAllowList.violations(name: .viewMastery, parameters: [ParameterKey.source.rawValue: "tab"]) == ["viewMastery may not carry source"])
    #expect(AnalyticsAllowList.violations(name: .startQuiz, parameters: [ParameterKey.collection.rawValue: "model-1"]) == ["startQuiz's collection may not be model-1"])
    #expect(AnalyticsAllowList.violations(name: .tapShareCollection, parameters: [ParameterKey.collection.rawValue: "model-31"]).count == 1)
    #expect(AnalyticsAllowList.violations(name: .viewCollection, parameters: [ParameterKey.collection.rawValue: "model-31-1"]).count == 1)
    #expect(AnalyticsAllowList.violations(name: .completeQuiz, parameters: ["score": "40"]) == ["completeQuiz may not carry score"])
    #expect(AnalyticsAllowList.violations(name: .startQuiz, parameters: [ParameterKey.level.rawValue: "expert"]).count == 1)
    #expect(AnalyticsAllowList.violations(name: .completeQuiz, parameters: [ParameterKey.questionCount.rawValue: "-1"]).count == 1)
    #expect(AnalyticsAllowList.violations(name: .completeQuiz, parameters: [ParameterKey.questionCount.rawValue: "²"]).count == 1)
    #expect(AnalyticsAllowList.violations(name: .quitQuiz, parameters: [ParameterKey.duration.rawValue: "17s"]).count == 1)
  }

  /// Without the recorder, the spy would note a violation and no test would fail.
  @Test func theSpyFailsTheTestThatSendsAViolation() {
    #expect(NSClassFromString(AnalyticsSpy.violationRecorderName) is AnalyticsViolationRecording.Type)
    let spy = AnalyticsSpy()
    withKnownIssue {
      spy.signal(name: .tapShareVerb, parameters: ["verb": "tener"])
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("tapShareVerb may not carry verb") }
    }
    #expect(spy.violations == ["tapShareVerb may not carry verb"])
  }
}
