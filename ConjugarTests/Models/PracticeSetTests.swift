//
//  PracticeSetTests.swift
//  ConjugarTests
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//
//  A custom quiz shared as a link or a QR code: the link's form, every set's round trip, links
//  that name nothing, a long list cut to the cap, My Verbs shared as its starred verbs, the level
//  that travels, the scope a set's quiz asks, the share text and the share menu's note, the QR
//  code's thirty verbs and its densest case read back, and the route that opens a set.
//

import CoreImage
import Foundation
import Testing
import UIKit
@testable import Conjugar

@MainActor
@Suite struct PracticeSetTests {
  /// On 2026-11-29 the densest link, thirty of the infinitives longest in a link with every tense,
  /// was 1,020 bytes, a code 123 modules a side with its quiet zone, and most of it the tenses.
  /// Thirty frequent verbs in one tense made 63 modules a side, and the old cap's hundred longest
  /// with every tense made 171 of the 177 a code can have.
  private static let densestLinkBound = 1_100
  private static let densestCodeWidthBound = 125

  private static let lists: [QuizVerbSet] = [
    .list(["tener", "añadir", "reír", "arrepentir"]),
    .list(["ir"])
  ]

  private static let sets: [PracticeSet] = [
    PracticeSet(custom: CustomQuiz(tenses: [.pretérito]), level: .beginner),
    PracticeSet(custom: CustomQuiz(verbSet: .collection(.goVerbs)), level: .advanced),
    PracticeSet(custom: CustomQuiz(tenses: Set(CustomQuiz.choosableTenses), verbSet: .all), level: nil),
    PracticeSet(custom: CustomQuiz(tenses: [.imperativoPositivo, .futuroDeSubjuntivo], verbSet: .band(.top1000)), level: nil),
    PracticeSet(custom: CustomQuiz(tenses: [.gerundio, .perfectoDeIndicativo], verbSet: lists[0]), level: nil),
    PracticeSet(custom: CustomQuiz(verbSet: lists[1]), level: .intermediate),
    PracticeSet(custom: CustomQuiz(verbSet: .collection(.model("31"))), level: .elementary)
  ]

  /// A learner who opened `opened` and then starred `starred`, a second apart, in that order.
  private func learnerVerbs(starring starred: [String] = [], opening opened: [String] = []) -> LearnerVerbStore {
    let store = LearnerVerbStore(getterSetter: GetterSetterFake())
    var second = 0.0
    for infinitive in opened + starred {
      second += 1
      store.recordOpen(infinitive, at: Date(timeIntervalSinceReferenceDate: second))
    }
    for infinitive in starred {
      second += 1
      store.toggleStar(infinitive, at: Date(timeIntervalSinceReferenceDate: second))
    }
    return store
  }

  private func url(_ string: String) -> URL {
    URL(string: string)!
  }

  private func makeQuiz(level: QuizLevel, gameCenter: GameCenter = GameCenterFake()) -> Quiz {
    .test(level: level, region: .latinAmerica, gameCenter: gameCenter, shouldShuffle: false)
  }

  /// Shared links outlive the version that made them, so their form is permanent.
  @Test func theLinkIsPinned() {
    let set = PracticeSet(custom: CustomQuiz(tenses: [.pretérito, .presenteDeIndicativo], verbSet: .collection(.goVerbs)), level: nil)
    #expect(set.deeplink(source: .sharedLink)?.absoluteString == "conjugar://quiz/set?tenses=presente_de_indicativo,preterito&verbs=goVerbs&source=sharedLink")
    let list = PracticeSet(custom: CustomQuiz(verbSet: .list(["tener", "añadir"])), level: .beginner)
    #expect(list.deeplink(source: .qrCode)?.absoluteString == "conjugar://quiz/set?infinitives=tener,a%C3%B1adir&level=beginner&source=qrCode")
  }

  @Test func everySetSurvivesItsLink() throws {
    for set in Self.sets {
      for source in [AnalyticsSource.sharedLink, .qrCode] {
        let link = try #require(set.deeplink(source: source))
        #expect(PracticeSet(url: link) == set)
        #expect(link.analyticsSource == source)
      }
    }
  }

  @Test func everyTenseSurvivesALink() throws {
    for tense in CustomQuiz.choosableTenses {
      let set = PracticeSet(custom: CustomQuiz(tenses: [tense]), level: .advanced)
      #expect(PracticeSet(url: try #require(set.deeplink(source: .sharedLink)))?.custom.tenses == [tense])
    }
  }

  @Test func everyVerbSetSurvivesALink() throws {
    var verbSets: [QuizVerbSet] = FrequencyBand.allCases.map(QuizVerbSet.band) + [.all] + Self.lists
    verbSets += QuizVerbSet.patternCollections.map(QuizVerbSet.collection)
    verbSets += ModelInfo.all.map { QuizVerbSet.collection(.model($0.classNumber)) }
    for verbSet in verbSets {
      let set = PracticeSet(custom: CustomQuiz(verbSet: verbSet), level: .beginner)
      #expect(PracticeSet(url: try #require(set.deeplink(source: .sharedLink)))?.custom.verbSet == verbSet)
    }
  }

  @Test func aListIsStoredApartFromTheSetKeys() {
    let custom = CustomQuiz(tenses: [.presenteDeIndicativo], verbSet: .list(["ir", "tener"]))
    #expect(custom.rawValue == "tenses=presente_de_indicativo&infinitives=ir,tener")
    #expect(CustomQuiz(rawValue: custom.rawValue) == custom)
    #expect(CustomQuiz(rawValue: "verbs=goVerbs")?.verbSet == .collection(.goVerbs))
    #expect(CustomQuiz(rawValue: "infinitives=goVerbs")?.verbSet == nil)
    #expect(CustomQuiz(rawValue: "verbs=list")?.verbSet == nil)
  }

  @Test func aListDropsUnknownAndRepeatedVerbs() {
    #expect(QuizVerbSet(infinitives: ["tener", "xyzzy", "tener", "ir"]) == .list(["tener", "ir"]))
    #expect(QuizVerbSet(infinitives: ["xyzzy"]) == nil)
    #expect(QuizVerbSet(infinitives: []) == nil)
  }

  /// A list keeps its verbs in the order given, which its link carries, though its quiz shuffles
  /// them: a round asks every verb of the list and none other.
  @Test func aListKeepsItsVerbsInOrderAndItsQuizAsksEachOfThem() {
    let verbSet = QuizVerbSet.list(["ir", "tener"])
    #expect(verbSet.infinitives(myVerbs: ["hablar"]) == ["ir", "tener"])
    #expect(!verbSet.mixesVerbs)
    #expect(verbSet.collection == nil)
    #expect(verbSet.title == "\(L.CustomQuiz.verbList) · \(L.BrowseVerbs.verbCount(count: 2))")

    let verbs = ["ir", "tener", "hablar", "poner"]
    let set = PracticeSet(custom: CustomQuiz(verbSet: .list(verbs)), level: .beginner)
    for seed in UInt64(1)...5 {
      let quiz = Quiz.test(seed: seed)
      #expect(quiz.start(scope: set.scope(source: .sharedLink)))
      #expect(Set(quiz.questions.map(\.verb)) == Set(verbs), "seed \(seed)")
    }
  }

  @Test func sharingMyVerbsCarriesTheStarredVerbs() {
    let set = PracticeSet(sharing: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .myVerbs), level: .beginner, learnerVerbs: learnerVerbs(starring: ["hablar", "ir"]))
    #expect(set.custom.verbSet == .list(["ir", "hablar"]))
    #expect(set.level == nil)
  }

  /// My Verbs lists the verbs opened lately below the starred ones, and a teacher who starred this
  /// week's verbs means to hand the class those alone.
  @Test func aSharedMyVerbsHoldsNoVerbThatIsNotStarred() {
    let store = learnerVerbs(starring: ["hablar", "ir"], opening: ["tener", "poner", "decir"])
    #expect(store.myVerbs.count == 5)
    let set = PracticeSet(sharing: CustomQuiz(verbSet: .myVerbs), level: .beginner, learnerVerbs: store)
    #expect(set.custom.verbSet == .list(["ir", "hablar"]))
  }

  @Test func aSharedListIsCappedAtTheLatestStars() {
    let many = VerbMap.shared.entries.keys.sorted().prefix(150)
    let set = PracticeSet(sharing: CustomQuiz(verbSet: .myVerbs), level: .beginner, learnerVerbs: learnerVerbs(starring: Array(many)))
    #expect(set.custom.verbSet == .list(Array(many.reversed().prefix(PracticeSet.maximumListCount))))
  }

  @Test func sharingNoStarredVerbLeavesTheVerbsToTheLevel() {
    let set = PracticeSet(sharing: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .myVerbs), level: .intermediate, learnerVerbs: learnerVerbs(opening: ["tener"]))
    #expect(set.custom.verbSet == nil)
    #expect(set.level == .intermediate)
  }

  /// No sharer's link holds more than the cap, but a link made by hand may, and Keep would store
  /// it and the set's QR code could not be drawn.
  @Test func aLinkOfFiveHundredVerbsYieldsTheCap() throws {
    let many = Array(VerbMap.shared.entries.keys.sorted().prefix(500))
    let link = try #require(PracticeSet(custom: CustomQuiz(verbSet: .list(many)), level: .beginner).deeplink(source: .sharedLink))
    let set = try #require(PracticeSet(url: link))
    #expect(set.custom.verbSet == .list(Array(many.prefix(PracticeSet.maximumListCount))))
  }

  @Test func theLevelTravelsOnlyWhileAPartIsLeftToIt() {
    let both = PracticeSet(sharing: CustomQuiz(tenses: [.condicional], verbSet: .all), level: .beginner, learnerVerbs: learnerVerbs())
    let tenses = PracticeSet(sharing: CustomQuiz(tenses: [.condicional]), level: .beginner, learnerVerbs: learnerVerbs())
    let verbSet = PracticeSet(sharing: CustomQuiz(verbSet: .all), level: .beginner, learnerVerbs: learnerVerbs())
    #expect(both.level == nil)
    #expect(tenses.level == .beginner)
    #expect(verbSet.level == .beginner)
  }

  @Test func aLinkThatNamesNothingIsNoSet() {
    let links = [
      "conjugar://quiz/set",
      "conjugar://quiz/set?source=sharedLink",
      "conjugar://quiz/set?tenses=aoristo&verbs=nada",
      "conjugar://quiz/set?verbs=myVerbs",
      "conjugar://quiz/set?infinitives=xyzzy,plugh",
      "conjugar://quiz/start?tenses=preterito",
      "conjugar://verb/set?tenses=preterito",
      "conjugar://quiz/set/extra?tenses=preterito",
      "https://example.com/quiz/set?tenses=preterito"
    ]
    for link in links {
      #expect(PracticeSet(url: url(link)) == nil, "\(link)")
    }
  }

  @Test func aLinkKeepsWhatItCanRead() {
    let set = PracticeSet(url: url("conjugar://quiz/set?tenses=preterito,aoristo&verbs=model-999&level=expert"))
    #expect(set == PracticeSet(custom: CustomQuiz(tenses: [.pretérito]), level: nil))
  }

  @Test func aLinkNamingMyVerbsDropsThatPart() {
    let set = PracticeSet(url: url("conjugar://quiz/set?tenses=preterito&verbs=myVerbs"))
    #expect(set == PracticeSet(custom: CustomQuiz(tenses: [.pretérito]), level: nil))
  }

  @Test func aSetsScopeIsUnrankedAndCarriesItsLevel() {
    for set in Self.sets {
      let scope = set.scope(source: .qrCode)
      #expect(!scope.isRanked)
      #expect(scope.continues)
      #expect(!scope.startsLiveActivity)
      #expect(scope.isPracticeSet)
      #expect(scope.questionCount == QuizScope.roundLength)
      #expect(scope.source == .qrCode)
      #expect(scope.level == set.level)
      #expect(scope.custom == set.custom)
      #expect(scope.collection == set.custom.verbSet?.collection)
    }
    #expect(PracticeSet(custom: CustomQuiz(verbSet: .list(["ir", "tener"])), level: nil).scope(source: .sharedLink).verbs == ["ir", "tener"])
    #expect(PracticeSet(custom: CustomQuiz(verbSet: .band(.top300)), level: nil).scope(source: .sharedLink).verbs == nil)
  }

  @Test func theShareTextCarriesBothLinks() throws {
    let set = PracticeSet(custom: CustomQuiz(tenses: [.pretérito], verbSet: .collection(.goVerbs)), level: nil)
    let text = set.shareText(levelFallback: .beginner)
    let link = try #require(set.deeplink(source: .sharedLink))
    #expect(text.contains(link.absoluteString))
    #expect(text.contains(URL.appStore.absoluteString))
    #expect(text.contains(VerbCollection.goVerbs.title))
    #expect(text.contains(DisplayTense.pretérito.titleCaseName))
  }

  @Test func theSummaryNamesTheSetsLevelOverTheLearners() {
    let set = PracticeSet(custom: CustomQuiz(verbSet: .collection(.goVerbs)), level: .advanced)
    #expect(set.tensesSummary(levelFallback: .beginner).contains(QuizLevel.advanced.localizedName))
    let unset = PracticeSet(custom: CustomQuiz(tenses: [.condicional]), level: nil)
    #expect(unset.verbsSummary(levelFallback: .elementary) == "\(L.PracticeSet.byLevel): \(CustomQuiz.levelVerbsDescription(.elementary))")
  }

  @Test func theQRCodeReadsBackAsTheLink() throws {
    let set = PracticeSet(custom: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .list(["tener", "añadir", "reír"])), level: nil)
    let link = try #require(set.deeplink(source: .qrCode)).absoluteString
    let image = try #require(QRCode.image(for: link))
    let ciImage = try #require(CIImage(image: image))
    let detector = try #require(CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
    let messages = detector.features(in: ciImage).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    #expect(messages == [link])
  }

  /// A link carries a hundred verbs and a code thirty, the most a classroom can scan from the
  /// back of the room.
  @Test func aListOfFortyMakesALinkOfFortyAndACodeOfThirty() throws {
    let forty = Array(VerbMap.shared.entries.keys.sorted().prefix(40))
    let set = PracticeSet(custom: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .list(forty)), level: nil)
    let link = try #require(set.deeplink(source: .sharedLink))
    let code = try #require(set.deeplink(source: .qrCode))
    #expect(PracticeSet(url: link)?.custom.verbSet == .list(forty))
    #expect(PracticeSet(url: code)?.custom.verbSet == .list(Array(forty.prefix(PracticeSet.maximumQRCodeListCount))))
    #expect(set.listCount == 40)
    #expect(set.forQRCode.listCount == PracticeSet.maximumQRCodeListCount)
    #expect(set.forQRCode.deeplink(source: .qrCode) == code)
  }

  @Test func aListThatFitsACodeIsWhole() {
    let set = PracticeSet(custom: CustomQuiz(verbSet: Self.lists[0]), level: .beginner)
    #expect(set.forQRCode == set)
    #expect(set.deeplink(source: .qrCode).flatMap(PracticeSet.init(url:))?.custom.verbSet == Self.lists[0])
  }

  @Test func theShareMenuSaysWhatAMyVerbsSetCarries() {
    let myVerbs = CustomQuiz(verbSet: .myVerbs)
    #expect(PracticeSet.starredVerbsNote(for: CustomQuiz(verbSet: .all), starredCount: 5) == nil)
    #expect(PracticeSet.starredVerbsNote(for: myVerbs, starredCount: 0) == L.PracticeSet.sharesNoStarredVerbs)
    #expect(PracticeSet.starredVerbsNote(for: myVerbs, starredCount: 12) == L.PracticeSet.sharesStarredVerbs(count: 12))
    #expect(PracticeSet.starredVerbsNote(for: myVerbs, starredCount: 120) == L.PracticeSet.sharesLatestStarredVerbs(sharedCount: 100, starredCount: 120))
  }

  @Test func theSummarySaysTheVerbsAreStarredAndALinkDoesNot() throws {
    let set = PracticeSet(sharing: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .myVerbs), level: .beginner, learnerVerbs: learnerVerbs(starring: ["hablar", "ir"]))
    #expect(set.verbsSummary(levelFallback: .beginner) == "\(L.PracticeSet.starredVerbs) · \(L.BrowseVerbs.verbCount(count: 2))")
    let opened = try #require(set.deeplink(source: .sharedLink).flatMap(PracticeSet.init(url:)))
    #expect(!opened.summary(levelFallback: .beginner).contains(L.PracticeSet.starredVerbs))
  }

  /// An infinitive's length in a link, where each accented letter and ñ takes six bytes.
  private func linkLength(_ infinitive: String) -> Int {
    infinitive.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)?.utf8.count ?? 0
  }

  /// The densest code a set can make: the infinitives longest in a link, as many as a code
  /// carries, with every tense. It must read back as its own link, and its link must stay short
  /// enough for a code a classroom can scan. The bounds leave room for a few longer infinitives,
  /// and no more.
  @Test func theLongestListFitsACode() throws {
    let longest = VerbMap.shared.entries.keys.sorted { (linkLength($1), $0) < (linkLength($0), $1) }.prefix(PracticeSet.maximumListCount)
    let set = PracticeSet(custom: CustomQuiz(tenses: Set(CustomQuiz.choosableTenses), verbSet: .list(Array(longest))), level: nil)
    let link = try #require(set.deeplink(source: .qrCode)).absoluteString
    #expect(link.utf8.count <= Self.densestLinkBound, "\(link.utf8.count) bytes")
    let width = try #require(QRCode.image(for: link, moduleSize: 1)?.size.width)
    #expect(width <= CGFloat(Self.densestCodeWidthBound), "\(width) modules with the quiet zone")
    let image = try #require(QRCode.image(for: link))
    let ciImage = try #require(CIImage(image: image))
    let detector = try #require(CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
    let messages = detector.features(in: ciImage).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    #expect(messages == [link])
  }

  @Test func aKeptListIsKeptBetweenLaunches() {
    let getterSetter = GetterSetterFake()
    let settings = Settings(getterSetter: getterSetter)
    let custom = CustomQuiz(tenses: [.perfectoDeIndicativo], verbSet: .list(["tener", "añadir"]))
    settings.customQuiz = custom
    #expect(Settings(getterSetter: getterSetter).customQuiz == custom)
  }

  @Test func aSessionAsksAtTheSetsLevel() {
    let set = PracticeSet(custom: CustomQuiz(verbSet: .collection(.goVerbs)), level: .beginner)
    let quiz = makeQuiz(level: .advanced)
    #expect(quiz.start(scope: set.scope(source: .sharedLink)))
    #expect(quiz.lastLevel == .beginner)
    let tenses = Set(QuizLevel.beginner.pool.map(\.tense))
    #expect(quiz.questions.allSatisfy { tenses.contains($0.tense) && VerbCollection.goVerbs.infinitives.contains($0.verb) })
  }

  @Test func aSetsSessionPostsNoScoreAndContinues() {
    let spy = GameCenterSpy()
    let set = PracticeSet(custom: CustomQuiz(tenses: [.presenteDeIndicativo]), level: .beginner)
    let quiz = makeQuiz(level: .beginner, gameCenter: spy)
    #expect(quiz.start(scope: set.scope(source: .qrCode)))
    quiz.finishRound()
    #expect(spy.submissions.isEmpty)
    #expect(quiz.continueSession())
    #expect(quiz.questions.allSatisfy { $0.tense == .presenteDeIndicativo })
  }
}

extension AppRouterTests {
  @Test func aPracticeSetLinkShowsTheSetWithoutChangingTab() throws {
    let router = AppRouter()
    router.selectedTab = .settings
    let set = PracticeSet(custom: CustomQuiz(tenses: [.imperativoPositivo], verbSet: .collection(.goVerbs)), level: nil)
    router.handle(url: try #require(set.deeplink(source: .qrCode)))
    #expect(router.pendingPracticeSet?.practiceSet == set)
    #expect(router.pendingPracticeSet?.source == .qrCode)
    #expect(router.selectedTab == .settings)
    #expect(router.pendingQuizStart == nil)
  }

  @Test func aPracticeSetLinkThatNamesNothingShowsTheFailure() {
    let router = AppRouter()
    router.handle(url: URL(string: "conjugar://quiz/set?tenses=aoristo")!)
    #expect(router.pendingPracticeSet != nil)
    #expect(router.pendingPracticeSet?.practiceSet == nil)
    #expect(router.pendingPracticeSet?.source == .sharedLink)
  }

  /// A set reaches the learner as a link or a QR code, whatever its link says, so that a link
  /// edited to say `source=tab` cannot report the Quiz tab.
  @Test func aSetsLinkNamesOnlyALinkOrACode() {
    let cases: [(String, AnalyticsSource)] = [
      ("source=tab", .sharedLink),
      ("source=widget", .sharedLink),
      ("source=deeplink", .sharedLink),
      ("source=sharedLink", .sharedLink),
      ("source=qrCode", .qrCode),
      ("level=beginner", .sharedLink)
    ]
    for (query, source) in cases {
      let router = AppRouter()
      router.handle(url: URL(string: "conjugar://quiz/set?tenses=preterito&\(query)")!)
      #expect(router.pendingPracticeSet?.source == source, "\(query)")
    }
  }

  @Test func aLaterLinkReplacesAPracticeSet() {
    let router = AppRouter()
    router.handle(url: URL(string: "conjugar://quiz/set?tenses=preterito")!)
    router.handle(url: URL(string: "conjugar://verb/tener")!)
    #expect(router.pendingPracticeSet == nil)
    #expect(router.pendingVerb?.infinitive == "tener")
  }

  @Test func aPracticeSetWaitsForACover() {
    let router = AppRouter()
    router.showOnboarding = true
    router.handle(url: URL(string: "conjugar://quiz/set?tenses=preterito")!)
    #expect(router.presentablePracticeSet == nil)
    router.showOnboarding = false
    #expect(router.presentablePracticeSet?.practiceSet?.custom.tenses == [.pretérito])
    router.presentablePracticeSet = nil
    #expect(router.pendingPracticeSet == nil)
  }
}
