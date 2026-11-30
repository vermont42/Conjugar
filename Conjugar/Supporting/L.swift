//
//  L.swift
//  Conjugar
//
//  Created by Joshua Adams on 5/1/20.
//  Copyright © 2020 Josh Adams. All rights reserved.
//

import Foundation

nonisolated enum L {
  enum Accessibility {
    // The VoiceOver action name for a tappable conjugation form: the tap
    // gesture that speaks a form is skipped under VoiceOver, so an accessibility
    // action exposes the same "hear it pronounced" affordance.
    static var speak: String {
      String(localized: "Accessibility.speak")
    }
  }

  enum Alert {
    static var okay: String {
      String(localized: "Alert.okay")
    }

    static var gotIt: String {
      String(localized: "Alert.gotIt")
    }
  }

  enum Both {
    static var masculine: String {
      String(localized: "Both.masculine")
    }

    static var feminine: String {
      String(localized: "Both.feminine")
    }
  }

  enum BrowseInfo {
    static var localizedTitle: String {
      String(localized: "BrowseInfo.localizedTitle")
    }

    static var essentialTenses: String {
      String(localized: "BrowseInfo.essentialTenses")
    }

    static var commonTenses: String {
      String(localized: "BrowseInfo.commonTenses")
    }

    static var allTenses: String {
      String(localized: "BrowseInfo.allTenses")
    }

    static var filter: String {
      String(localized: "BrowseInfo.filter")
    }

    static var aboutSection: String {
      String(localized: "BrowseInfo.aboutSection")
    }

    static var tensesSection: String {
      String(localized: "BrowseInfo.tensesSection")
    }
  }

  enum BrowseModels {
    static var localizedTitle: String {
      String(localized: "BrowseModels.localizedTitle")
    }

    static func modelCount(count: Int) -> String {
      String(localized: "BrowseModels.modelCount \(count)")
    }

    static var searchPrompt: String {
      String(localized: "BrowseModels.searchPrompt")
    }

    static var searchNoResults: String {
      String(localized: "BrowseModels.searchNoResults")
    }
  }

  enum BrowseVerbs {
    static var localizedTitle: String {
      String(localized: "BrowseVerbs.localizedTitle")
    }

    static var sort: String {
      String(localized: "BrowseVerbs.sort")
    }

    static func verbCount(count: Int) -> String {
      String(localized: "BrowseVerbs.verbCount \(count)")
    }

    /// What the field searches: a conjugation is to find its verb.
    static var searchPromptVerbConjugationOrMeaning: String {
      String(localized: "BrowseVerbs.searchPromptVerbConjugationOrMeaning")
    }

    /// The prompt's shorter rungs, shown only where a longer one would truncate. See `SearchPrompt`.
    static var searchPromptShort: String {
      String(localized: "BrowseVerbs.searchPromptShort")
    }

    static var searchPromptShortest: String {
      String(localized: "BrowseVerbs.searchPromptShortest")
    }

    static var searchNoResults: String {
      String(localized: "BrowseVerbs.searchNoResults")
    }

    /// Introduces the closest verb to a query that found nothing, and says it is a guess.
    static var guessIntro: String {
      String(localized: "BrowseVerbs.guessIntro")
    }

    /// The line under a failed search that asks for a missing verb. The address becomes a link.
    static func verbRequest(query: String, address: String) -> String {
      String(localized: "BrowseVerbs.verbRequest \(query) \(address)")
    }

    static func verbRequestSubject(query: String) -> String {
      String(localized: "BrowseVerbs.verbRequestSubject \(query)")
    }

    static func verbRequestBody(query: String) -> String {
      String(localized: "BrowseVerbs.verbRequestBody \(query)")
    }

    /// Shown for four seconds when no email app could open the request's link.
    static var addressCopied: String {
      String(localized: "BrowseVerbs.addressCopied")
    }

    /// Command-F's menu item, under Verbs in iPadOS's menu bar.
    static var findVerb: String {
      String(localized: "BrowseVerbs.findVerb")
    }
  }

  /// The one line that names a wrong quiz answer's error. See `AnswerDiagnosis`.
  enum Diagnosis {
    static var negativeCommand: String {
      String(localized: "Diagnosis.negativeCommand")
    }

    static func consonantBeforeE(_ infinitive: String, _ from: String, _ to: String) -> String {
      String(localized: "Diagnosis.consonantBeforeE \(infinitive) \(from) \(to)")
    }

    static func consonantBeforeAO(_ infinitive: String, _ from: String, _ to: String) -> String {
      String(localized: "Diagnosis.consonantBeforeAO \(infinitive) \(from) \(to)")
    }

    static func endingIBecomesY(_ infinitive: String) -> String {
      String(localized: "Diagnosis.endingIBecomesY \(infinitive)")
    }

    static func endingLosesI(_ infinitive: String, _ palatal: String) -> String {
      String(localized: "Diagnosis.endingLosesI \(infinitive) \(palatal)")
    }

    static func stemAccent(_ infinitive: String, _ vowel: String) -> String {
      String(localized: "Diagnosis.stemAccent \(infinitive) \(vowel)")
    }

    static func stemChangeMissing(_ infinitive: String, _ from: String, _ to: String) -> String {
      String(localized: "Diagnosis.stemChangeMissing \(infinitive) \(from) \(to)")
    }

    static func stemChangeMisplaced(_ infinitive: String) -> String {
      String(localized: "Diagnosis.stemChangeMisplaced \(infinitive)")
    }

    static func iAfterPreteriteJ(_ infinitive: String) -> String {
      String(localized: "Diagnosis.iAfterPreteriteJ \(infinitive)")
    }

    static func preteriteFinalS(_ pronoun: String) -> String {
      String(localized: "Diagnosis.preteriteFinalS \(pronoun)")
    }

    static func iBetweenVowels(_ infinitive: String) -> String {
      String(localized: "Diagnosis.iBetweenVowels \(infinitive)")
    }

    static func regularForm(_ infinitive: String, _ tense: String) -> String {
      String(localized: "Diagnosis.regularForm \(infinitive) \(tense)")
    }

    static var raForSe: String {
      String(localized: "Diagnosis.raForSe")
    }

    static var seForRa: String {
      String(localized: "Diagnosis.seForRa")
    }

    /// "That is the form for yo and él."
    static func otherPerson(_ persons: String) -> String {
      String(localized: "Diagnosis.otherPerson \(persons)")
    }

    /// "That is the form of the Pretérito (él)."
    static func otherTense(_ cell: String) -> String {
      String(localized: "Diagnosis.otherTense \(cell)")
    }

    /// "That is the Infinitivo."
    static func nonFinite(_ tense: String) -> String {
      String(localized: "Diagnosis.nonFinite \(tense)")
    }
  }

  enum Game {
    static var title: String {
      String(localized: "Game.title")
    }

    static var play: String {
      String(localized: "Game.play")
    }

    static var settingsDescription: String {
      String(localized: "Game.settingsDescription")
    }

    static var quit: String {
      String(localized: "Game.quit")
    }

    static var health: String {
      String(localized: "Game.health")
    }

    static var jump: String {
      String(localized: "Game.jump")
    }

    static var moveUp: String {
      String(localized: "Game.moveUp")
    }

    static var moveDown: String {
      String(localized: "Game.moveDown")
    }

    static var moveLeft: String {
      String(localized: "Game.moveLeft")
    }

    static var moveRight: String {
      String(localized: "Game.moveRight")
    }

    // Boss fight — La Llamada. The jaleo shouts and title cards stay Spanish in BOTH
    // localizations; the narrative line and accessibility labels localize normally en/es.
    static var duelTitle: String {
      String(localized: "Game.duelTitle")
    }

    static var tuTurno: String {
      String(localized: "Game.tuTurno")
    }

    static var freezeHint: String {
      String(localized: "Game.freezeHint")
    }

    static var jaleoOle: String {
      String(localized: "Game.jaleoOle")
    }

    static var jaleoUy: String {
      String(localized: "Game.jaleoUy")
    }

    static var jaleoEso: String {
      String(localized: "Game.jaleoEso")
    }

    static var jaleoBien: String {
      String(localized: "Game.jaleoBien")
    }

    static var jaleoVamos: String {
      String(localized: "Game.jaleoVamos")
    }

    static var victoria: String {
      String(localized: "Game.victoria")
    }

    static var bullImpressed: String {
      String(localized: "Game.bullImpressed")
    }

    /// The end-scene captions name each portrait's subjects left to right, one string
    /// per name so the caption can bold whoever the camera is showing.
    static var dancerName: String {
      String(localized: "Game.dancerName")
    }

    static var bullName: String {
      String(localized: "Game.bullName")
    }

    static var matadorName: String {
      String(localized: "Game.matadorName")
    }

    static var amandaName: String {
      String(localized: "Game.amandaName")
    }

    static var vegasName: String {
      String(localized: "Game.vegasName")
    }

    static var joshName: String {
      String(localized: "Game.joshName")
    }

    static var torerosImageLabel: String {
      String(localized: "Game.torerosImageLabel")
    }

    static var familyImageLabel: String {
      String(localized: "Game.familyImageLabel")
    }

    static var pasoLeftMove: String {
      String(localized: "Game.pasoLeftMove")
    }

    static var pasoRightMove: String {
      String(localized: "Game.pasoRightMove")
    }

    static var oleMove: String {
      String(localized: "Game.oleMove")
    }

    static var stompMove: String {
      String(localized: "Game.stompMove")
    }

    static var capeMove: String {
      String(localized: "Game.capeMove")
    }

    static var duendeMeter: String {
      String(localized: "Game.duendeMeter")
    }

    // La Subida — the between-stage banner. Stays Spanish in BOTH localizations, as the
    // title cards do.
    static func nivel(_ n: Int) -> String {
      String(localized: "Game.nivel \(n)")
    }

    // La Subida — challenge-mechanic announcements (the bull "speaks" them). The zombie
    // line is a narrative sentence and localizes en/es; "¡El encierro!" / "¡Apagón!"
    // stay Spanish in BOTH localizations, as the title cards do.
    static var zombieAnnouncement: String {
      String(localized: "Game.zombieAnnouncement")
    }

    static var encierroAnnouncement: String {
      String(localized: "Game.encierroAnnouncement")
    }

    static var apagonAnnouncement: String {
      String(localized: "Game.apagonAnnouncement")
    }

    // La Subida — the two newer mechanic announcements (the bull "speaks" them). Both are
    // narrative sentences and localize en/es, following the `zombieAnnouncement` precedent.
    static var earthquakeAnnouncement: String {
      String(localized: "Game.earthquakeAnnouncement")
    }

    static var multiplyAnnouncement: String {
      String(localized: "Game.multiplyAnnouncement")
    }
  }

  enum GameCenter {
    static var failure: String {
      String(localized: "GameCenter.failure")
    }

    /// The Quiz tab's button, which opens the board of the learner's level.
    static var viewLeaderboard: String {
      String(localized: "GameCenter.viewLeaderboard")
    }

    static var viewLeaderboardHint: String {
      String(localized: "GameCenter.viewLeaderboardHint")
    }

    /// Settings' button, which opens Game Center's list of every level's board.
    static var viewLeaderboards: String {
      String(localized: "GameCenter.viewLeaderboards")
    }

    static var viewLeaderboardsDescription: String {
      String(localized: "GameCenter.viewLeaderboardsDescription")
    }

    static var viewLeaderboardsHint: String {
      String(localized: "GameCenter.viewLeaderboardsHint")
    }

    static var achievementsHeading: String {
      String(localized: "GameCenter.achievementsHeading")
    }

    static var viewAchievements: String {
      String(localized: "GameCenter.viewAchievements")
    }

    static var viewAchievementsDescription: String {
      String(localized: "GameCenter.viewAchievementsDescription")
    }

    static var viewAchievementsHint: String {
      String(localized: "GameCenter.viewAchievementsHint")
    }
  }

  enum Info {
    static var purposeAndUseHeading: String {
      String(localized: "Info.purposeAndUseHeading")
    }

    static var terminologyHeading: String {
      String(localized: "Info.terminologyHeading")
    }

    static var questionsAndAnswersHeading: String {
      String(localized: "Info.questionsAndAnswersHeading")
    }

    static var creditsHeading: String {
      String(localized: "Info.creditsHeading")
    }

    /// Before a tense's English name, under its article's heading: "English: preterite".
    static var englishNameLabel: String {
      String(localized: "Info.englishNameLabel")
    }

    /// Before a tense's Spanish names, under its article's heading: "Other names: copretérito".
    static var otherNamesLabel: String {
      String(localized: "Info.otherNamesLabel")
    }

    static var verbHistoryHeading: String {
      String(localized: "Info.verbHistoryHeading")
    }

    static var purposeAndUseText: String {
      String(localized: "Info.purposeAndUseText")
    }

    static var terminologyText: String {
      String(localized: "Info.terminologyText")
    }

    static var presenteDeIndicativoText: String {
      String(localized: "Info.presenteDeIndicativoText")
    }

    static var futuroDeIndicativoText: String {
      String(localized: "Info.futuroDeIndicativoText")
    }

    static var preteritoText: String {
      String(localized: "Info.preteritoText")
    }

    static var condicionalText: String {
      String(localized: "Info.condicionalText")
    }

    static var imperfectoDeIndicativoText: String {
      String(localized: "Info.imperfectoDeIndicativoText")
    }

    static var presenteDeSubjuntivoText: String {
      String(localized: "Info.presenteDeSubjuntivoText")
    }

    static var imperfectoDeSubjuntivo1Text: String {
      String(localized: "Info.imperfectoDeSubjuntivo1Text")
    }

    static var imperfectoDeSubjuntivo2Text: String {
      String(localized: "Info.imperfectoDeSubjuntivo2Text")
    }

    static var futuroDeSubjuntivoText: String {
      String(localized: "Info.futuroDeSubjuntivoText")
    }

    static var imperativoPositivoText: String {
      String(localized: "Info.imperativoPositivoText")
    }

    static var imperativoNegativoText: String {
      String(localized: "Info.imperativoNegativoText")
    }

    static var participioText: String {
      String(localized: "Info.participioText")
    }

    static var gerundioText: String {
      String(localized: "Info.gerundioText")
    }

    static var raizFuturaText: String {
      String(localized: "Info.raizFuturaText")
    }

    static var perifrasisVerbalesText: String {
      String(localized: "Info.perifrasisVerbalesText")
    }

    static var perfectoDeIndicativoText: String {
      String(localized: "Info.perfectoDeIndicativoText")
    }

    static var preteritoAnteriorText: String {
      String(localized: "Info.preteritoAnteriorText")
    }

    static var pluscuamperfectoDeIndicativoText: String {
      String(localized: "Info.pluscuamperfectoDeIndicativoText")
    }

    static var futuroPerfectoText: String {
      String(localized: "Info.futuroPerfectoText")
    }

    static var condicionalCompuestoText: String {
      String(localized: "Info.condicionalCompuestoText")
    }

    static var perfectoDeSubjuntivoText: String {
      String(localized: "Info.perfectoDeSubjuntivoText")
    }

    static var pluscuamperfectoDeSubjuntivo1Text: String {
      String(localized: "Info.pluscuamperfectoDeSubjuntivo1Text")
    }

    static var pluscuamperfectoDeSubjuntivo2Text: String {
      String(localized: "Info.pluscuamperfectoDeSubjuntivo2Text")
    }

    static var futuroPerfectoDeSubjuntivoText: String {
      String(localized: "Info.futuroPerfectoDeSubjuntivoText")
    }

    static var questionsAndAnswersText: String {
      String(localized: "Info.questionsAndAnswersText")
    }

    static var voseoText: String {
      String(localized: "Info.voseoText")
    }

    static var verbHistoryText: String {
      String(localized: "Info.verbHistoryText")
    }

    static var creditsText: String {
      String(localized: "Info.creditsText")
    }
  }

  // What the Look Up a Verb shortcut says. Nonisolated, as the Tips accessors are, because
  // `VerbLookup` builds its answer off the main actor.
  enum Lookup {
    /// "tener, “have”", or in Spanish "tener, «have»".
    nonisolated static func verbWithGloss(infinitive: String, gloss: String) -> String {
      String(localized: "Lookup.verbWithGloss \(infinitive) \(gloss)")
    }

    /// "fue: Pretérito (él) of ir".
    nonisolated static func form(_ form: String, cells: String, infinitive: String) -> String {
      String(localized: "Lookup.form \(form) \(cells) \(infinitive)")
    }

    nonisolated static func otherMatchesOne(_ word: String, verb: String) -> String {
      String(localized: "Lookup.otherMatchesOne \(word) \(verb)")
    }

    nonisolated static func otherMatchesMany(_ word: String, count: Int, verb: String) -> String {
      String(localized: "Lookup.otherMatchesMany \(word) \(count) \(verb)")
    }

    nonisolated static func guessVerb(_ word: String, infinitive: String) -> String {
      String(localized: "Lookup.guessVerb \(word) \(infinitive)")
    }

    nonisolated static func guessForm(_ word: String, form: String, infinitive: String) -> String {
      String(localized: "Lookup.guessForm \(word) \(form) \(infinitive)")
    }

    nonisolated static func nothing(_ word: String) -> String {
      String(localized: "Lookup.nothing \(word)")
    }
  }

  enum Model {
    static func numberAndPercent(model: String, percent: Int) -> String {
      String(localized: "Model.numberAndPercent \(model) \(percent)")
    }

    static func verbsUsing(count: Int) -> String {
      String(localized: "Model.verbsUsing \(count)")
    }

    static func modelLabel(number: String) -> String {
      String(localized: "Model.modelLabel \(number)")
    }
  }

  enum ModelSort {
    static var irregularity: String {
      String(localized: "ModelSort.irregularity")
    }

    static var classNumber: String {
      String(localized: "ModelSort.classNumber")
    }
  }

  enum Onboarding {
    static var onboarding: String {
      String(localized: "Onboarding.onboarding")
    }

    static var skip: String {
      String(localized: "Onboarding.skip")
    }

    static var dismiss: String {
      String(localized: "Onboarding.dismiss")
    }

    static var getStarted: String {
      String(localized: "Onboarding.getStarted")
    }

    static var showOnboarding: String {
      String(localized: "Onboarding.showOnboarding")
    }

    static var showOnboardingDescription: String {
      String(localized: "Onboarding.showOnboardingDescription")
    }

    static var welcomeTitle: String {
      String(localized: "Onboarding.welcomeTitle")
    }

    static var welcomeBody: String {
      String(localized: "Onboarding.welcomeBody")
    }

    static var browseTitle: String {
      String(localized: "Onboarding.browseTitle")
    }

    static var browseBody: String {
      String(localized: "Onboarding.browseBody")
    }

    static var browseVerbsButton: String {
      String(localized: "Onboarding.browseVerbsButton")
    }

    static var modelsTitle: String {
      String(localized: "Onboarding.modelsTitle")
    }

    static var modelsBody: String {
      String(localized: "Onboarding.modelsBody")
    }

    static var exploreModelsButton: String {
      String(localized: "Onboarding.exploreModelsButton")
    }

    static var quizTitle: String {
      String(localized: "Onboarding.quizTitle")
    }

    static var quizBody: String {
      String(localized: "Onboarding.quizBody")
    }

    static var startQuizButton: String {
      String(localized: "Onboarding.startQuizButton")
    }

    static var aiTitle: String {
      String(localized: "Onboarding.aiTitle")
    }

    static var aiBody: String {
      String(localized: "Onboarding.aiBody")
    }

    static var meetTutorButton: String {
      String(localized: "Onboarding.meetTutorButton")
    }

    static var learnTitle: String {
      String(localized: "Onboarding.learnTitle")
    }

    static var learnBody: String {
      String(localized: "Onboarding.learnBody")
    }

    static var readArticlesButton: String {
      String(localized: "Onboarding.readArticlesButton")
    }

    static var gameTitle: String {
      String(localized: "Onboarding.gameTitle")
    }

    static var gameBody: String {
      String(localized: "Onboarding.gameBody")
    }

    static var playGameButton: String {
      String(localized: "Onboarding.playGameButton")
    }
  }

  enum CustomQuiz {
    static var segment: String {
      String(localized: "CustomQuiz.segment")
    }

    static var title: String {
      String(localized: "CustomQuiz.title")
    }

    static var description: String {
      String(localized: "CustomQuiz.description")
    }

    static var emptyDescription: String {
      String(localized: "CustomQuiz.emptyDescription")
    }

    static var nothingToAsk: String {
      String(localized: "CustomQuiz.nothingToAsk")
    }

    static var choose: String {
      String(localized: "CustomQuiz.choose")
    }

    static var change: String {
      String(localized: "CustomQuiz.change")
    }

    static var chooseHint: String {
      String(localized: "CustomQuiz.chooseHint")
    }

    static var tenses: String {
      String(localized: "CustomQuiz.tenses")
    }

    static var tensesFooter: String {
      String(localized: "CustomQuiz.tensesFooter")
    }

    static var verbs: String {
      String(localized: "CustomQuiz.verbs")
    }

    static var byLevel: String {
      String(localized: "CustomQuiz.byLevel")
    }

    static func band(count: Int) -> String {
      String(localized: "CustomQuiz.band \(count)")
    }

    static func fromLevel(_ level: String) -> String {
      String(localized: "CustomQuiz.fromLevel \(level)")
    }

    static var models: String {
      String(localized: "CustomQuiz.models")
    }

    /// A practice set's list of verbs, which a shared My Verbs becomes.
    static var verbList: String {
      String(localized: "CustomQuiz.verbList")
    }
  }

  enum PracticeSet {
    static var title: String {
      String(localized: "PracticeSet.title")
    }

    static var description: String {
      String(localized: "PracticeSet.description")
    }

    static var byLevel: String {
      String(localized: "PracticeSet.byLevel")
    }

    static var invalidTitle: String {
      String(localized: "PracticeSet.invalidTitle")
    }

    static var invalidDescription: String {
      String(localized: "PracticeSet.invalidDescription")
    }

    static var keep: String {
      String(localized: "PracticeSet.keep")
    }

    static var keepFooter: String {
      String(localized: "PracticeSet.keepFooter")
    }

    static var kept: String {
      String(localized: "PracticeSet.kept")
    }

    static var qrCodeLabel: String {
      String(localized: "PracticeSet.qrCodeLabel")
    }

    /// Under a QR code that carries only the first verbs of a longer list.
    static func qrCodeHolds(heldCount: Int, totalCount: Int) -> String {
      String(localized: "PracticeSet.qrCodeHolds \(heldCount) \(totalCount)")
    }

    static var qrCodeUnavailableTitle: String {
      String(localized: "PracticeSet.qrCodeUnavailableTitle")
    }

    static var qrCodeUnavailableDescription: String {
      String(localized: "PracticeSet.qrCodeUnavailableDescription")
    }

    /// The share menu's header for a custom quiz over My Verbs, which shares the starred verbs.
    static func sharesStarredVerbs(count: Int) -> String {
      String(localized: "PracticeSet.sharesStarredVerbs \(count)")
    }

    static func sharesLatestStarredVerbs(sharedCount: Int, starredCount: Int) -> String {
      String(localized: "PracticeSet.sharesLatestStarredVerbs \(sharedCount) \(starredCount)")
    }

    static var sharesNoStarredVerbs: String {
      String(localized: "PracticeSet.sharesNoStarredVerbs")
    }

    /// A shared My Verbs in the set's summary, before the count.
    static var starredVerbs: String {
      String(localized: "PracticeSet.starredVerbs")
    }

    static var scanNote: String {
      String(localized: "PracticeSet.scanNote")
    }

    static var scanTitle: String {
      String(localized: "PracticeSet.scanTitle")
    }

    static var shareLink: String {
      String(localized: "PracticeSet.shareLink")
    }

    static var showQRCode: String {
      String(localized: "PracticeSet.showQRCode")
    }

    static var startHint: String {
      String(localized: "PracticeSet.startHint")
    }

    static var shareHint: String {
      String(localized: "PracticeSet.shareHint")
    }

    static func shareText(summary: String, link: String, appStoreLink: String) -> String {
      String(localized: "PracticeSet.shareText \(summary) \(link) \(appStoreLink)")
    }
  }

  enum VerbEssentials {
    static var title: String {
      String(localized: "VerbEssentials.title")
    }

    /// The hub row's line under the title, with tener's key conjugations as the example.
    static var description: String {
      String(localized: "VerbEssentials.description")
    }

    static var startHint: String {
      String(localized: "VerbEssentials.startHint")
    }

    /// The results' button that continues the session, in place of Ten More.
    static var fiveMore: String {
      String(localized: "VerbEssentials.fiveMore")
    }

    static var fiveMoreHint: String {
      String(localized: "VerbEssentials.fiveMoreHint")
    }

    /// What VoiceOver says of a row answered right, after its form: "pretérito, yo tuve, right".
    static var spokenRight: String {
      String(localized: "VerbEssentials.spokenRight")
    }

    static var spokenWrong: String {
      String(localized: "VerbEssentials.spokenWrong")
    }

    /// What VoiceOver says of a row still to come: "participio, not yet asked".
    static var spokenPending: String {
      String(localized: "VerbEssentials.spokenPending")
    }
  }

  enum ModelPractice {
    /// What VoiceOver says of a Verb Models row whose practice shows.
    static var expanded: String {
      String(localized: "ModelPractice.expanded")
    }

    /// What VoiceOver says of a Verb Models row whose practice is hidden.
    static var collapsed: String {
      String(localized: "ModelPractice.collapsed")
    }

    /// The hub row and the list it opens.
    static var title: String {
      String(localized: "ModelPractice.title")
    }

    static var hubDescription: String {
      String(localized: "ModelPractice.hubDescription")
    }

    static var hubHint: String {
      String(localized: "ModelPractice.hubHint")
    }

    static var listIntro: String {
      String(localized: "ModelPractice.listIntro")
    }

    /// The card's heading on a model's page.
    static var heading: String {
      String(localized: "ModelPractice.heading")
    }

    /// The card's line for a model of ten verbs or fewer.
    static var descriptionAll: String {
      String(localized: "ModelPractice.descriptionAll")
    }

    /// The card's line for a model of more than ten verbs.
    static var descriptionFrequent: String {
      String(localized: "ModelPractice.descriptionFrequent")
    }

    static var alone: String {
      String(localized: "ModelPractice.alone")
    }

    static var aloneHint: String {
      String(localized: "ModelPractice.aloneHint")
    }

    static var mixed: String {
      String(localized: "ModelPractice.mixed")
    }

    static var mixedHint: String {
      String(localized: "ModelPractice.mixedHint")
    }

    /// Why Mixed is closed, and what opens it.
    static var mixedLocked: String {
      String(localized: "ModelPractice.mixedLocked")
    }

    /// "Mixed adds verbs of the models you know: tener, pensar, volver …"
    static func mixedWith(_ exemplars: String) -> String {
      String(localized: "ModelPractice.mixedWith \(exemplars)")
    }

    /// A mixed session's title: "Mixed: pensar".
    static func mixedTitle(exemplar: String) -> String {
      String(localized: "ModelPractice.mixedTitle \(exemplar)")
    }

    static var known: String {
      String(localized: "ModelPractice.known")
    }

    static var singleVerb: String {
      String(localized: "ModelPractice.singleVerb")
    }

    /// The results' button that continues the session, since a round may be fewer than five verbs.
    static var anotherRound: String {
      String(localized: "ModelPractice.anotherRound")
    }

    static var anotherRoundHint: String {
      String(localized: "ModelPractice.anotherRoundHint")
    }
  }

  enum Sentences {
    static var title: String {
      String(localized: "Sentences.title")
    }

    /// The hub row's line under the title, with a sentence as the example.
    static var description: String {
      String(localized: "Sentences.description")
    }

    static var startHint: String {
      String(localized: "Sentences.startHint")
    }

    /// The hub row's line when the learner's level asks no sentence.
    static var noneAtLevel: String {
      String(localized: "Sentences.noneAtLevel")
    }

    /// The card's label on a sentence not yet reviewed, which only a debug build asks.
    static var draft: String {
      String(localized: "Sentences.draft")
    }

    /// The correction's label above the completed sentence.
    static var completed: String {
      String(localized: "Sentences.completed")
    }
  }

  enum SpeedRound {
    static var title: String {
      String(localized: "SpeedRound.title")
    }

    /// The hub row's line under the title once the round opens.
    static var description: String {
      String(localized: "SpeedRound.description")
    }

    static func descriptionWithBest(_ best: Int) -> String {
      String(localized: "SpeedRound.descriptionWithBest \(best)")
    }

    /// The hub row's line until enough items are mastered.
    static func locked(needed: Int, mastered: Int) -> String {
      String(localized: "SpeedRound.locked \(needed) \(mastered)")
    }

    static var startHint: String {
      String(localized: "SpeedRound.startHint")
    }

    /// What VoiceOver reads for the countdown under the question.
    static func timeLeft(_ time: String) -> String {
      String(localized: "SpeedRound.timeLeft \(time)")
    }

    /// What VoiceOver reads before a missed question's right answer, which follows in Spanish.
    static var answerWas: String {
      String(localized: "SpeedRound.answerWas")
    }

    static var announceWarning: String {
      String(localized: "SpeedRound.announceWarning")
    }

    static func announceTimeUp(_ correctCount: Int) -> String {
      String(localized: "SpeedRound.announceTimeUp \(correctCount)")
    }

    /// The results' heading over the count of right answers.
    static var resultsHeading: String {
      String(localized: "SpeedRound.resultsHeading")
    }

    static var newBest: String {
      String(localized: "SpeedRound.newBest")
    }

    /// The best a round did not beat.
    static func best(_ best: Int) -> String {
      String(localized: "SpeedRound.best \(best)")
    }

    /// What VoiceOver reads for the right answers so far: "Correct: 12".
    static func correctSoFar(_ count: Int) -> String {
      String(localized: "SpeedRound.correctSoFar \(count)")
    }

    static var again: String {
      String(localized: "SpeedRound.again")
    }

    static var againHint: String {
      String(localized: "SpeedRound.againHint")
    }
  }

  /// The best ranked score at a level: a default quiz's first ten questions.
  enum PersonalBest {
    static var newBest: String {
      String(localized: "PersonalBest.newBest")
    }

    /// The best a ranked round did not beat.
    static func best(_ best: Int) -> String {
      String(localized: "PersonalBest.best \(best)")
    }

    /// The best a ranked round or a Speed Round did not beat, as VoiceOver announces it at the
    /// end: "Your best: 85."
    static func announceBest(_ best: Int) -> String {
      String(localized: "PersonalBest.announceBest \(best)")
    }

    /// The Quiz tab's line under Start.
    static func hubLine(_ best: Int) -> String {
      String(localized: "PersonalBest.hubLine \(best)")
    }
  }

  enum DailyChallenge {
    static var title: String {
      String(localized: "DailyChallenge.title")
    }

    /// The Quiz tab's row's line before today's challenge is taken.
    static var description: String {
      String(localized: "DailyChallenge.description")
    }

    static var startHint: String {
      String(localized: "DailyChallenge.startHint")
    }

    static var share: String {
      String(localized: "DailyChallenge.share")
    }

    static var shareHint: String {
      String(localized: "DailyChallenge.shareHint")
    }

    /// "Done today: 35 / 50", the Quiz tab's row once today's challenge is taken.
    static func doneToday(_ result: String) -> String {
      String(localized: "DailyChallenge.doneToday \(result)")
    }

    /// What VoiceOver reads for a result's dots.
    static func spokenResult(right: Int, secondTry: Int, count: Int, score: Int, maximum: Int) -> String {
      String(localized: "DailyChallenge.spokenResult \(right) \(secondTry) \(count) \(score) \(maximum)")
    }

    static func shareText(date: String, level: String, dots: String, score: Int, maximum: Int, link: String, appStoreLink: String) -> String {
      String(localized: "DailyChallenge.shareText \(date) \(level) \(dots) \(score) \(maximum) \(link) \(appStoreLink)")
    }

    /// The note before a challenge whose link came from another version of the app.
    static var anotherVersion: String {
      String(localized: "DailyChallenge.anotherVersion")
    }

    /// The note's button that starts the challenge anyway.
    static var takeIt: String {
      String(localized: "DailyChallenge.takeIt")
    }

    static var notNow: String {
      String(localized: "DailyChallenge.notNow")
    }

    /// The note for a link to a day that has begun nowhere yet.
    static func notYet(date: String) -> String {
      String(localized: "DailyChallenge.notYet \(date)")
    }

    /// The note for a link to a challenge the learner has taken: "35 / 50".
    static func taken(date: String, level: String, result: String) -> String {
      String(localized: "DailyChallenge.taken \(date) \(level) \(result)")
    }
  }

  enum DailySession {
    static var title: String {
      String(localized: "DailySession.title")
    }

    /// The Quiz tab's row's line while there is no streak.
    static var description: String {
      String(localized: "DailySession.description")
    }

    static var startHint: String {
      String(localized: "DailySession.startHint")
    }

    /// The results' button while a repair waits for its second session.
    static var another: String {
      String(localized: "DailySession.another")
    }

    static var anotherHint: String {
      String(localized: "DailySession.anotherHint")
    }

    /// The results' line after a daily session.
    static func streak(_ length: Int) -> String {
      String(localized: "DailySession.streak \(length)")
    }

    static func streakDoneToday(_ length: Int) -> String {
      String(localized: "DailySession.streakDoneToday \(length)")
    }

    static func streakKeepGoing(_ length: Int) -> String {
      String(localized: "DailySession.streakKeepGoing \(length)")
    }

    /// Yesterday was missed, and no session has been finished today.
    static func repairTwo(_ length: Int) -> String {
      String(localized: "DailySession.repairTwo \(length)")
    }

    /// One session of the repair's two has been finished today.
    static func repairOne(_ length: Int) -> String {
      String(localized: "DailySession.repairOne \(length)")
    }
  }

  enum DailyReminder {
    static var heading: String {
      String(localized: "DailyReminder.heading")
    }

    static var description: String {
      String(localized: "DailyReminder.description")
    }

    static var off: String {
      String(localized: "DailyReminder.off")
    }

    static var on: String {
      String(localized: "DailyReminder.on")
    }

    static var time: String {
      String(localized: "DailyReminder.time")
    }

    static var denied: String {
      String(localized: "DailyReminder.denied")
    }

    static var openSettings: String {
      String(localized: "DailyReminder.openSettings")
    }

    /// The notification's title.
    static var title: String {
      String(localized: "DailyReminder.title")
    }

    /// The notification's body on a day with nothing due.
    static var body: String {
      String(localized: "DailyReminder.body")
    }

    static func bodyDue(_ count: Int) -> String {
      String(localized: "DailyReminder.bodyDue \(count)")
    }
  }

  enum Choice {
    /// The choice's heading above its two sentences.
    static var prompt: String {
      String(localized: "Choice.prompt")
    }

    /// The card's line on an item whose answer is Spain's usage.
    static var inSpain: String {
      String(localized: "Choice.inSpain")
    }

    /// The card's line on an item whose answer is Latin America's usage.
    static var inLatinAmerica: String {
      String(localized: "Choice.inLatinAmerica")
    }

    /// A chosen sentence's VoiceOver value.
    static var yourChoice: String {
      String(localized: "Choice.yourChoice")
    }

    /// The right sentence's VoiceOver value once the learner has chosen.
    static var rightChoice: String {
      String(localized: "Choice.rightChoice")
    }

    /// A sentence's VoiceOver hint before the choice.
    static var optionHint: String {
      String(localized: "Choice.optionHint")
    }

    /// The announcement of a right choice, with its reason.
    static func announceRight(_ reason: String) -> String {
      String(localized: "Choice.announceRight \(reason)")
    }

    /// The announcement of a wrong choice: the right sentence, then the reason.
    static func announceWrong(right: String, reason: String) -> String {
      String(localized: "Choice.announceWrong \(right) \(reason)")
    }

    static func reasonActionUnderWay(_ tense: String) -> String {
      String(localized: "Choice.reasonActionUnderWay \(tense)")
    }

    static func reasonBelief(_ tense: String) -> String {
      String(localized: "Choice.reasonBelief \(tense)")
    }

    static func reasonComoSi(right: String, other: String) -> String {
      String(localized: "Choice.reasonComoSi \(right) \(other)")
    }

    static func reasonDescriptionInThePast(_ tense: String) -> String {
      String(localized: "Choice.reasonDescriptionInThePast \(tense)")
    }

    static func reasonDoubtOrDenial(_ tense: String) -> String {
      String(localized: "Choice.reasonDoubtOrDenial \(tense)")
    }

    static func reasonEarlierPast(_ tense: String) -> String {
      String(localized: "Choice.reasonEarlierPast \(tense)")
    }

    static func reasonEmotion(_ tense: String) -> String {
      String(localized: "Choice.reasonEmotion \(tense)")
    }

    static func reasonFinishedEvent(_ tense: String) -> String {
      String(localized: "Choice.reasonFinishedEvent \(tense)")
    }

    static func reasonFutureAfterCuando(_ tense: String) -> String {
      String(localized: "Choice.reasonFutureAfterCuando \(tense)")
    }

    static func reasonFutureInThePast(_ tense: String) -> String {
      String(localized: "Choice.reasonFutureInThePast \(tense)")
    }

    static func reasonGuessAboutThePresent(_ tense: String) -> String {
      String(localized: "Choice.reasonGuessAboutThePresent \(tense)")
    }

    static func reasonHabitAfterCuando(_ tense: String) -> String {
      String(localized: "Choice.reasonHabitAfterCuando \(tense)")
    }

    static func reasonHabitInThePast(_ tense: String) -> String {
      String(localized: "Choice.reasonHabitInThePast \(tense)")
    }

    static func reasonHopeWithOjalá(_ tense: String) -> String {
      String(localized: "Choice.reasonHopeWithOjala \(tense)")
    }

    static func reasonInfluence(_ tense: String) -> String {
      String(localized: "Choice.reasonInfluence \(tense)")
    }

    static func reasonInterruptingEvent(_ tense: String) -> String {
      String(localized: "Choice.reasonInterruptingEvent \(tense)")
    }

    static func reasonJudgment(_ tense: String) -> String {
      String(localized: "Choice.reasonJudgment \(tense)")
    }

    static func reasonLikelySi(right: String, other: String) -> String {
      String(localized: "Choice.reasonLikelySi \(right) \(other)")
    }

    static func reasonNegativeCommand(right: String, other: String) -> String {
      String(localized: "Choice.reasonNegativeCommand \(right) \(other)")
    }

    static func reasonPastTrigger(_ tense: String) -> String {
      String(localized: "Choice.reasonPastTrigger \(tense)")
    }

    static func reasonPeriodNowOver(_ tense: String) -> String {
      String(localized: "Choice.reasonPeriodNowOver \(tense)")
    }

    static func reasonResultOfCondition(_ tense: String) -> String {
      String(localized: "Choice.reasonResultOfCondition \(tense)")
    }

    static func reasonTimeAndAgeInThePast(_ tense: String) -> String {
      String(localized: "Choice.reasonTimeAndAgeInThePast \(tense)")
    }

    static func reasonTodayInLatinAmerica(_ tense: String) -> String {
      String(localized: "Choice.reasonTodayInLatinAmerica \(tense)")
    }

    static func reasonTodayInSpain(_ tense: String) -> String {
      String(localized: "Choice.reasonTodayInSpain \(tense)")
    }

    static func reasonUnlikelySi(right: String, other: String) -> String {
      String(localized: "Choice.reasonUnlikelySi \(right) \(other)")
    }

    static func reasonWishContraryToFact(_ tense: String) -> String {
      String(localized: "Choice.reasonWishContraryToFact \(tense)")
    }
  }

  enum Recognition {
    static var title: String {
      String(localized: "Recognition.title")
    }

    /// The hub row's line under the title, with fuera as the example.
    static var description: String {
      String(localized: "Recognition.description")
    }

    static var startHint: String {
      String(localized: "Recognition.startHint")
    }

    /// The heading above the form to name.
    static var promptHeading: String {
      String(localized: "Recognition.promptHeading")
    }

    static var tenseHeading: String {
      String(localized: "Recognition.tenseHeading")
    }

    static var personHeading: String {
      String(localized: "Recognition.personHeading")
    }

    /// The heading above the field, its placeholder, and what VoiceOver calls it.
    static var infinitiveHeading: String {
      String(localized: "Recognition.infinitiveHeading")
    }

    /// The button that checks a whole answer, beside Return.
    static var check: String {
      String(localized: "Recognition.check")
    }

    static var checkHint: String {
      String(localized: "Recognition.checkHint")
    }

    /// What VoiceOver says when Return or Check finds a part missing.
    static var incomplete: String {
      String(localized: "Recognition.incomplete")
    }

    static var fieldHint: String {
      String(localized: "Recognition.fieldHint")
    }

    /// What a second attempt's line names to check, before "Try once more."
    static var checkInfinitive: String {
      String(localized: "Recognition.checkInfinitive")
    }

    static var checkTense: String {
      String(localized: "Recognition.checkTense")
    }

    static var checkPerson: String {
      String(localized: "Recognition.checkPerson")
    }

    static var checkInfinitiveAndTense: String {
      String(localized: "Recognition.checkInfinitiveAndTense")
    }

    static var checkInfinitiveAndPerson: String {
      String(localized: "Recognition.checkInfinitiveAndPerson")
    }

    static var checkTenseAndPerson: String {
      String(localized: "Recognition.checkTenseAndPerson")
    }
  }

  enum Mastery {
    static var title: String {
      String(localized: "Mastery.title")
    }

    static func intro(level: String) -> String {
      String(localized: "Mastery.intro \(level)")
    }

    static var mastered: String {
      String(localized: "Mastery.mastered")
    }

    static var learning: String {
      String(localized: "Mastery.learning")
    }

    static var notPracticed: String {
      String(localized: "Mastery.notPracticed")
    }

    static var patterns: String {
      String(localized: "Mastery.patterns")
    }

    static var patternsDescription: String {
      String(localized: "Mastery.patternsDescription")
    }

    static var verbs: String {
      String(localized: "Mastery.verbs")
    }

    static var verbsDescription: String {
      String(localized: "Mastery.verbsDescription")
    }

    static func count(mastered: Int, total: Int) -> String {
      String(localized: "Mastery.count \(mastered) \(total)")
    }

    static func hubSummary(masteredPatterns: Int, patterns: Int, masteredVerbs: Int, verbs: Int) -> String {
      String(localized: "Mastery.hubSummary \(masteredPatterns) \(patterns) \(masteredVerbs) \(verbs)")
    }

    static var hubHint: String {
      String(localized: "Mastery.hubHint")
    }

    /// VoiceOver's name for one mark of a tense's grid: "-ar verbs: Mastered".
    static func patternMark(ending: String, state: String) -> String {
      String(localized: "Mastery.patternMark \(ending) \(state)")
    }
  }

  enum PracticeSession {
    static var heading: String {
      String(localized: "PracticeSession.heading")
    }

    static var review: String {
      String(localized: "PracticeSession.review")
    }

    static func reviewCount(count: Int) -> String {
      String(localized: "PracticeSession.reviewCount \(count)")
    }

    static var reviewEmpty: String {
      String(localized: "PracticeSession.reviewEmpty")
    }

    static func reviewNextDue(days: Int) -> String {
      String(localized: "PracticeSession.reviewNextDue \(days)")
    }

    static var reviewHint: String {
      String(localized: "PracticeSession.reviewHint")
    }

    static var mistakes: String {
      String(localized: "PracticeSession.mistakes")
    }

    static func mistakesCount(count: Int) -> String {
      String(localized: "PracticeSession.mistakesCount \(count)")
    }

    static var mistakesEmpty: String {
      String(localized: "PracticeSession.mistakesEmpty")
    }

    static var mistakesHint: String {
      String(localized: "PracticeSession.mistakesHint")
    }
  }

  enum Quiz {
    static var localizedTitle: String {
      String(localized: "Quiz.localizedTitle")
    }

    static var briefing: String {
      String(localized: "Quiz.briefing")
    }

    static var yourAnswer: String {
      String(localized: "Quiz.yourAnswer")
    }

    /// What VoiceOver says before the current spelling of a right answer typed in a retired one.
    static var correctSpelled: String {
      String(localized: "Quiz.correctSpelled")
    }

    static var start: String {
      String(localized: "Quiz.start")
    }

    static var quit: String {
      String(localized: "Quiz.quit")
    }

    static var gameCenter: String {
      String(localized: "Quiz.gameCenter")
    }

    static var gameCenterMessage: String {
      String(localized: "Quiz.gameCenterMessage")
    }

    static var no: String {
      String(localized: "Quiz.no")
    }

    static var yes: String {
      String(localized: "Quiz.yes")
    }

    static var conjugation: String {
      String(localized: "Quiz.conjugation")
    }

    /// What VoiceOver calls the answer field within its frame: "yo, blank".
    static var blank: String {
      String(localized: "Quiz.blank")
    }

    static var correctAnswer: String {
      String(localized: "Quiz.correctAnswer")
    }

    static var score: String {
      String(localized: "Quiz.score")
    }

    /// What VoiceOver reads for a score, under a question and on the results: "Score: 85".
    static func scoreSoFar(_ score: Int) -> String {
      String(localized: "Quiz.scoreSoFar \(score)")
    }

    /// What VoiceOver reads for the clock under a question: "Time Elapsed: 1:05".
    static func timeElapsed(_ time: String) -> String {
      String(localized: "Quiz.timeElapsed \(time)")
    }

    /// The label of the start screen's picker.
    static var scope: String {
      String(localized: "Quiz.scope")
    }

    static var allVerbs: String {
      String(localized: "Quiz.allVerbs")
    }

    static func myVerbsCount(count: Int) -> String {
      String(localized: "Quiz.myVerbsCount \(count)")
    }

    static var myVerbsEmpty: String {
      String(localized: "Quiz.myVerbsEmpty")
    }

    /// After the first twelve of My Verbs' chips: "+3 more".
    static func moreVerbs(count: Int) -> String {
      String(localized: "Quiz.moreVerbs \(count)")
    }

    static var questionsLabel: String {
      String(localized: "Quiz.questionsLabel")
    }

    /// The start screen's estimate of a round's length, the value of a tile labeled Minutes.
    static var sessionMinutes: String {
      String(localized: "Quiz.sessionMinutes")
    }

    static var minutesLabel: String {
      String(localized: "Quiz.minutesLabel")
    }

    /// What VoiceOver reads for `sessionMinutes`, which it would read as a subtraction.
    static var sessionLength: String {
      String(localized: "Quiz.sessionLength")
    }

    static var levelMenuHint: String {
      String(localized: "Quiz.levelMenuHint")
    }

    /// The start screen's row of the last round's results.
    /// The hub's heading over the ways to practice beside the quiz, such as Verb Essentials.
    static var exercises: String {
      String(localized: "Quiz.exercises")
    }

    static var lastQuiz: String {
      String(localized: "Quiz.lastQuiz")
    }

    /// Closes Test Me's sheet once its results show.
    static var done: String {
      String(localized: "Quiz.done")
    }

    /// Leaves a wrong answer's held correction for the next question.
    static var continueAfterCorrection: String {
      String(localized: "Quiz.continueAfterCorrection")
    }

    static var continueHint: String {
      String(localized: "Quiz.continueHint")
    }

    /// What VoiceOver says first on a wrong answer's correction.
    static var incorrect: String {
      String(localized: "Quiz.incorrect")
    }

    /// Under the field after a slip, which earns one more attempt.
    static var almost: String {
      String(localized: "Quiz.almost")
    }

    /// After a diagnosis's line, under the field, when the diagnosed answer earns one more
    /// attempt.
    static var tryOnceMore: String {
      String(localized: "Quiz.tryOnceMore")
    }

    /// On a question that a wrong answer brought back.
    static var askedAgain: String {
      String(localized: "Quiz.askedAgain")
    }

    /// On a wrong answer's correction, when its question will be asked again.
    static var willComeUpAgain: String {
      String(localized: "Quiz.willComeUpAgain")
    }

    /// What VoiceOver says before the letters of the right answer the learner missed.
    static var lettersDiffer: String {
      String(localized: "Quiz.lettersDiffer")
    }

    static var correctionHint: String {
      String(localized: "Quiz.correctionHint")
    }

    /// The hint of a correction's link to the verb's page or its model's.
    static var correctionLinkHint: String {
      String(localized: "Quiz.correctionLinkHint")
    }
  }

  enum Results {
    static var title: String {
      String(localized: "Results.title")
    }

    /// The hint of a right row's Example Use, which shows the verb's example sentence.
    static var exampleHint: String {
      String(localized: "Results.exampleHint")
    }

    /// The count of answers right on the first attempt: "Correct: 25 / 30".
    static var correct: String {
      String(localized: "Results.correct")
    }

    /// The count of answers right on the second attempt, after a slip.
    static var secondTry: String {
      String(localized: "Results.secondTry")
    }

    /// The results' count of re-asks answered right, as in "Asked Again: 1 / 2".
    static var askedAgain: String {
      String(localized: "Results.askedAgain")
    }

    static var tenMore: String {
      String(localized: "Results.tenMore")
    }

    static var tenMoreHint: String {
      String(localized: "Results.tenMoreHint")
    }

    /// Before the slip that a row's answer, right on the second attempt, followed.
    static var firstTry: String {
      String(localized: "Results.firstTry")
    }

    /// A row's label before the learner's answer.
    static var yourAnswerLabel: String {
      String(localized: "Results.yourAnswerLabel")
    }

    /// A row's label before the slip that its answer, right on the second attempt, followed.
    static var firstTryLabel: String {
      String(localized: "Results.firstTryLabel")
    }

    /// A row's label before the right answer, when the learner's was wrong.
    static var correctAnswerLabel: String {
      String(localized: "Results.correctAnswerLabel")
    }

    /// What VoiceOver reads of a row whose answer was right on the first attempt.
    static var spokenCorrect: String {
      String(localized: "Results.spokenCorrect")
    }

    /// What VoiceOver reads of a row whose answer was right on the second attempt.
    static var spokenSecondTry: String {
      String(localized: "Results.spokenSecondTry")
    }

    /// What VoiceOver reads of a row that a wrong answer brought back.
    static var spokenAskedAgain: String {
      String(localized: "Results.spokenAskedAgain")
    }

    /// What VoiceOver reads of a row's answer: "Your answer: hablo."
    static func spokenYourAnswer(_ answer: String) -> String {
      String(localized: "Results.spokenYourAnswer \(answer)")
    }

    /// What VoiceOver reads of a row's slip: "First try: habló."
    static func spokenFirstTry(_ answer: String) -> String {
      String(localized: "Results.spokenFirstTry \(answer)")
    }

    /// What VoiceOver reads of a wrong row's right answer: "Correct answer: hablo."
    static func spokenCorrectAnswer(_ answer: String) -> String {
      String(localized: "Results.spokenCorrectAnswer \(answer)")
    }
  }

  enum QuizLevel {
    nonisolated static var beginner: String {
      String(localized: "QuizLevel.beginner")
    }

    nonisolated static var elementary: String {
      String(localized: "QuizLevel.elementary")
    }

    nonisolated static var intermediate: String {
      String(localized: "QuizLevel.intermediate")
    }

    nonisolated static var advanced: String {
      String(localized: "QuizLevel.advanced")
    }
  }

  enum Region {
    static var spain: String {
      String(localized: "Region.spain")
    }

    static var latinAmerica: String {
      String(localized: "Region.latinAmerica")
    }
  }

  /// The card above the verb list that offers an irregular verb looked up or practiced some days
  /// ago.
  enum ReviewCard {
    static var dismiss: String {
      String(localized: "ReviewCard.dismiss")
    }

    /// "Looked up yesterday", "Looked up 3 days ago", or, for nil or less than a day, "Looked up
    /// earlier".
    static func lookedUp(daysAgo: Int?) -> String {
      guard let daysAgo, daysAgo > 0 else {
        return String(localized: "ReviewCard.lookedUpEarlier")
      }
      return String(localized: "ReviewCard.lookedUp \(daysAgo)")
    }

    /// "Practiced yesterday", "Practiced 3 days ago", or, for nil or less than a day, "Practiced
    /// earlier": the caption when a quiz answer, not a lookup, last touched the verb.
    static func practiced(daysAgo: Int?) -> String {
      guard let daysAgo, daysAgo > 0 else {
        return String(localized: "ReviewCard.practicedEarlier")
      }
      return String(localized: "ReviewCard.practiced \(daysAgo)")
    }

    static var openHint: String {
      String(localized: "ReviewCard.openHint")
    }

    static var prompt: String {
      String(localized: "ReviewCard.prompt")
    }
  }

  enum QuizClock {
    static var hide: String {
      String(localized: "QuizClock.hide")
    }

    static var show: String {
      String(localized: "QuizClock.show")
    }
  }

  enum ReviewCardSuppression {
    static var off: String {
      String(localized: "ReviewCardSuppression.off")
    }

    static var on: String {
      String(localized: "ReviewCardSuppression.on")
    }
  }

  enum Settings {
    static var localizedTitle: String {
      String(localized: "Settings.localizedTitle")
    }

    static var region: String {
      String(localized: "Settings.region")
    }

    static var regionDescription: String {
      String(localized: "Settings.regionDescription")
    }

    static var level: String {
      String(localized: "Settings.level")
    }

    static var levelDescription: String {
      String(localized: "Settings.levelDescription")
    }

    static var browse: String {
      String(localized: "Settings.browse")
    }

    static var browseDescription: String {
      String(localized: "Settings.browseDescription")
    }

    static var reviewCardSuppressionHeading: String {
      String(localized: "Settings.reviewCardSuppressionHeading")
    }

    static var reviewCardSuppressionDescription: String {
      String(localized: "Settings.reviewCardSuppressionDescription")
    }

    static var quizClockHeading: String {
      String(localized: "Settings.quizClockHeading")
    }

    static var quizClockDescription: String {
      String(localized: "Settings.quizClockDescription")
    }

    static var resetPracticeHeading: String {
      String(localized: "Settings.resetPracticeHeading")
    }

    static var resetPracticeDescription: String {
      String(localized: "Settings.resetPracticeDescription")
    }

    static var resetPractice: String {
      String(localized: "Settings.resetPractice")
    }

    static var resetPracticeHint: String {
      String(localized: "Settings.resetPracticeHint")
    }

    static var resetPracticeTitle: String {
      String(localized: "Settings.resetPracticeTitle")
    }

    static var resetPracticeMessage: String {
      String(localized: "Settings.resetPracticeMessage")
    }

    static var resetPracticeConfirm: String {
      String(localized: "Settings.resetPracticeConfirm")
    }

    static var quiz: String {
      String(localized: "Settings.quiz")
    }

    static var quizDescription: String {
      String(localized: "Settings.quizDescription")
    }

    static var enable: String {
      String(localized: "Settings.enable")
    }

    static var enableDescription: String {
      String(localized: "Settings.enableDescription")
    }

    static var ratingsAndReviews: String {
      String(localized: "Settings.ratingsAndReviews")
    }

    static var rateOrReview: String {
      String(localized: "Settings.rateOrReview")
    }

    static var addYours: String {
      String(localized: "Settings.addYours")
    }

    static var noRating: String {
      String(localized: "Settings.noRating")
    }

    // A deliberately Spanish exhortation appended after `noRating`, kept Spanish in
    // both localizations by design.
    static var beFirst: String {
      String(localized: "Settings.beFirst")
    }

    static var ratingsUnavailable: String {
      String(localized: "Settings.ratingsUnavailable")
    }

    static func ratings(count: Int) -> String {
      String(localized: "Settings.ratings \(count)")
    }

    static var appIcon: String {
      String(localized: "Settings.appIcon")
    }

    static var appIconDescription: String {
      String(localized: "Settings.appIconDescription")
    }
  }

  enum AppIcon {
    static var bull: String {
      String(localized: "AppIcon.bull")
    }

    static var dancer: String {
      String(localized: "AppIcon.dancer")
    }

    static var matador: String {
      String(localized: "AppIcon.matador")
    }

    static var classic: String {
      String(localized: "AppIcon.classic")
    }
  }

  /// The learner's starred and recent verbs.
  enum MyVerbs {
    static var title: String {
      String(localized: "MyVerbs.title")
    }

    static var starred: String {
      String(localized: "MyVerbs.starred")
    }

    static var recent: String {
      String(localized: "MyVerbs.recent")
    }

    /// Empties Recent and keeps the stars and the collections' progress. Also the alert's confirm.
    static var clearRecent: String {
      String(localized: "MyVerbs.clearRecent")
    }

    /// The alert Clear raises.
    static var clearTitle: String {
      String(localized: "MyVerbs.clearTitle")
    }

    static var clearMessage: String {
      String(localized: "MyVerbs.clearMessage")
    }

    /// A swipe's action, which takes a verb out of My Verbs and leaves the collections' progress.
    static var remove: String {
      String(localized: "MyVerbs.remove")
    }

    static var emptyTitle: String {
      String(localized: "MyVerbs.emptyTitle")
    }

    static var emptyDescription: String {
      String(localized: "MyVerbs.emptyDescription")
    }

    /// The alert a swipe on a starred verb raises: "Remove the star from “tener”?"
    static func unstarTitle(verb: String) -> String {
      String(localized: "MyVerbs.unstarTitle \(verb)")
    }

    static var unstarMessage: String {
      String(localized: "MyVerbs.unstarMessage")
    }

    static var unstarConfirm: String {
      String(localized: "MyVerbs.unstarConfirm")
    }
  }

  /// The collections at the top of the Models tab and the bar on every model's page.
  enum VerbCollection {
    static var heading: String {
      String(localized: "VerbCollection.heading")
    }

    static var top100Title: String {
      String(localized: "VerbCollection.top100Title")
    }

    static var top100Description: String {
      String(localized: "VerbCollection.top100Description")
    }

    static var goVerbsTitle: String {
      String(localized: "VerbCollection.goVerbsTitle")
    }

    static var goVerbsDescription: String {
      String(localized: "VerbCollection.goVerbsDescription")
    }

    static var strongPreteriteTitle: String {
      String(localized: "VerbCollection.strongPreteriteTitle")
    }

    static var strongPreteriteDescription: String {
      String(localized: "VerbCollection.strongPreteriteDescription")
    }

    static var irregularFutureTitle: String {
      String(localized: "VerbCollection.irregularFutureTitle")
    }

    static var irregularFutureDescription: String {
      String(localized: "VerbCollection.irregularFutureDescription")
    }

    static var irregularParticipleTitle: String {
      String(localized: "VerbCollection.irregularParticipleTitle")
    }

    static var irregularParticipleDescription: String {
      String(localized: "VerbCollection.irregularParticipleDescription")
    }

    /// Below a pattern list's description: where its verbs come from, and why compounds are absent.
    static var patternNote: String {
      String(localized: "VerbCollection.patternNote")
    }

    /// A model's collection, which titles its quiz and its shared text: "Verbs Like tener".
    static func modelTitle(exemplar: String) -> String {
      String(localized: "VerbCollection.modelTitle \(exemplar)")
    }

    static func progress(opened: Int, total: Int) -> String {
      String(localized: "VerbCollection.progress \(opened) \(total)")
    }

    static func quizHint(questionCount: Int) -> String {
      String(localized: "VerbCollection.quizHint \(questionCount)")
    }

    /// VoiceOver's word for a row's check.
    static var lookedUp: String {
      String(localized: "VerbCollection.lookedUp")
    }

    static func shareText(title: String, verbCount: String, sample: String, link: String, appStoreLink: String) -> String {
      String(localized: "VerbCollection.shareText \(title) \(verbCount) \(sample) \(link) \(appStoreLink)")
    }
  }

  enum VerbSort {
    static var frequency: String {
      String(localized: "VerbSort.frequency")
    }

    static var alphabetical: String {
      String(localized: "VerbSort.alphabetical")
    }
  }

  enum Verb {
    /// Test Me's button in a verb page's navigation bar.
    static var testMe: String {
      String(localized: "Verb.testMe")
    }

    static var matchesSearch: String {
      String(localized: "Verb.matchesSearch")
    }

    /// The accessibility label of the ⓘ beside a tense's heading.
    static var aboutThisTense: String {
      String(localized: "Verb.aboutThisTense")
    }

    /// Closes a tense's article, opened over the verb page.
    static var closeArticle: String {
      String(localized: "Verb.closeArticle")
    }

    static var irregular: String {
      String(localized: "Verb.irregular")
    }

    static var regular: String {
      String(localized: "Verb.regular")
    }

    static var defective: String {
      String(localized: "Verb.defective")
    }

    static var notDefective: String {
      String(localized: "Verb.notDefective")
    }

    static func irregularWithParent(exemplar: String) -> String {
      String(localized: "Verb.irregularWithParent \(exemplar)")
    }

    /// What VoiceOver reads for the "Irreg. ☛ tener" pill: "Irregular, like tener", without the glyph.
    static func irregularLike(exemplar: String) -> String {
      String(localized: "Verb.irregularLike \(exemplar)")
    }

    /// The VoiceOver hint on the pill that names the verb's model and opens its page.
    static var showsModel: String {
      String(localized: "Verb.showsModel")
    }

    /// The share button in the verb page's navigation bar, and the label the iPad's popover
    /// anchors to.
    static var share: String {
      String(localized: "Verb.share")
    }

    /// The star in the verb page's navigation bar, while the verb is not in My Verbs.
    static var star: String {
      String(localized: "Verb.star")
    }

    /// The star in the verb page's navigation bar, while the verb is in My Verbs.
    static var unstar: String {
      String(localized: "Verb.unstar")
    }

    /// The long-press menu's item, and the VoiceOver action, that copies a form.
    static var copy: String {
      String(localized: "Verb.copy")
    }

    /// What the share button sends: "tener, “have”", the key conjugations, and the App Store link.
    static func shareText(infinitive: String, gloss: String, keyConjugations: String, link: String) -> String {
      String(localized: "Verb.shareText \(infinitive) \(gloss) \(keyConjugations) \(link)")
    }

    /// The heading of the card at the bottom of the verb page.
    static var relatedHeading: String {
      String(localized: "Verb.relatedHeading")
    }

    /// The caption over the verbs built on the same base: "Built on tener".
    static func builtOn(root: String) -> String {
      String(localized: "Verb.builtOn \(root)")
    }

    /// The caption over other verbs of the same model: "Conjugated like cantar".
    static func conjugatedLike(exemplar: String) -> String {
      String(localized: "Verb.conjugatedLike \(exemplar)")
    }

    /// The chip that opens every verb of a relation: "All 9".
    static func allRelated(count: Int) -> String {
      String(localized: "Verb.allRelated \(count)")
    }

    static var etymology: String {
      String(localized: "Verb.etymology")
    }

    static var exampleUse: String {
      String(localized: "Verb.exampleUse")
    }

    static var exampleUses: String {
      String(localized: "Verb.exampleUses")
    }

    static var medievalExample: String {
      String(localized: "Verb.medievalExample")
    }

    static var nextMedievalExample: String {
      String(localized: "Verb.nextMedievalExample")
    }

    static func exampleSource(body: String) -> String {
      String(localized: "Verb.exampleSource \(body)")
    }

    static var exampleSourceClaude: String {
      String(localized: "Verb.exampleSourceClaude")
    }
  }

  enum Tutor {
    static var section: String {
      String(localized: "Tutor.section")
    }

    static var heading: String {
      String(localized: "Tutor.heading")
    }

    static var getSampleQuery: String {
      String(localized: "Tutor.getSampleQuery")
    }

    static var getSampleQueryDescription: String {
      String(localized: "Tutor.getSampleQueryDescription")
    }

    static var poweredBy: String {
      String(localized: "Tutor.poweredBy")
    }

    static var inputPlaceholder: String {
      String(localized: "Tutor.inputPlaceholder")
    }

    static var send: String {
      String(localized: "Tutor.send")
    }

    static var unavailable: String {
      String(localized: "Tutor.unavailable")
    }

    static var unableToAnswer: String {
      String(localized: "Tutor.unableToAnswer")
    }

    static var reasonAppleIntelligenceOff: String {
      String(localized: "Tutor.reasonAppleIntelligenceOff")
    }

    static var reasonDeviceNotEligible: String {
      String(localized: "Tutor.reasonDeviceNotEligible")
    }

    static var reasonModelNotReady: String {
      String(localized: "Tutor.reasonModelNotReady")
    }

    static var reasonUnknown: String {
      String(localized: "Tutor.reasonUnknown")
    }
  }

  // The Tip protocol's `title`/`message` properties are nonisolated, so these
  // accessors must be too.
  enum Tips {
    nonisolated static var tryQuizTitle: String {
      String(localized: "Tips.tryQuizTitle")
    }

    nonisolated static var tryQuizMessage: String {
      String(localized: "Tips.tryQuizMessage")
    }

    nonisolated static var exploreModelsTitle: String {
      String(localized: "Tips.exploreModelsTitle")
    }

    nonisolated static var exploreModelsMessage: String {
      String(localized: "Tips.exploreModelsMessage")
    }

    nonisolated static var changeLevelTitle: String {
      String(localized: "Tips.changeLevelTitle")
    }

    nonisolated static var changeLevelMessage: String {
      String(localized: "Tips.changeLevelMessage")
    }

    nonisolated static var enableGameCenterTitle: String {
      String(localized: "Tips.enableGameCenterTitle")
    }

    nonisolated static var enableGameCenterMessage: String {
      String(localized: "Tips.enableGameCenterMessage")
    }

    nonisolated static var redLettersTitle: String {
      String(localized: "Tips.redLettersTitle")
    }

    nonisolated static var redLettersMessage: String {
      String(localized: "Tips.redLettersMessage")
    }

    nonisolated static var scrollToBottomTitle: String {
      String(localized: "Tips.scrollToBottomTitle")
    }

    nonisolated static var scrollToBottomMessage: String {
      String(localized: "Tips.scrollToBottomMessage")
    }
  }
}
