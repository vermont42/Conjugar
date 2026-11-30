//
//  QuizDraw.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Synchronization

/// Chooses the verbs of the default quiz, whose verbs the learner did not choose, once its cells
/// are drawn. The verbs come from the level's frequency band (`QuizLevel.band`), or from a band a
/// custom quiz chose, and the quiz is balanced:
///
/// - Half its questions, rounded down, ask a cell in which the verb is irregular, judged per cell
///   (`isIrregular(_:in:)`), since tener is irregular in the presente and regular in the imperfecto.
///   A tense in which few verbs are irregular, as only ser, ir, and ver are in the imperfecto, asks
///   at most one irregular question where the other tenses can make up the half, so a quiz does
///   not repeat era, iba, and veía.
/// - At least two questions ask a core verb (`coreVerbs`).
/// - A prefixed compound (`VerbRelations`) of the 300 most frequent verbs draws as freely as
///   a base verb, since mantener and conseguir are as basic as tener and seguir. Where the band
///   reaches past them, one to three questions ask a rarer compound and no other question does;
///   where it does not, at least one question asks a compound.
/// - The regular questions take the -ar, -er, and -ir endings in turn, each round's turn starting
///   at an ending of its own, so that over rounds no ending takes the short end of a round's five,
///   and a cell that has no regular verb of an ending gives the slot the ending used least.
/// - A draw over every verb, as Advanced's, asks a fifth of its questions (`beyondFrequentShare`)
///   of verbs beyond the 1,000 most frequent and the rest of verbs within them, so that any verb
///   can come up but the rare ones, four in five of all verbs, are not half the quiz.
/// - No question asks a command of a verb nobody commands (`uncommandedVerbs`).
/// - No question is asked twice in a round, and none that the session asked before while another
///   fits. A core, compound, or rare-compound slot keeps its role first, asking an earlier round's
///   question before it gives the role up, so that Ten More keeps the mix as the ranked round does.
///
/// Every slot gets its role, its reach, and its irregularity before any verb is drawn, so the
/// counts are exact rather than likely. A round's choice and its due items take slots of the mix
/// (`round(cells:band:placing:excluding:using:)`), so the counts are of the whole round.
nonisolated enum QuizDraw {
  /// The verbs a learner meets most and must know in every tense.
  static let coreVerbs: Set<String> = ["ser", "estar", "haber", "tener", "ir", "hacer"]
  static let minimumCoreQuestions = 2
  /// The endings a round's regular questions take in turn, from a start the round draws.
  static let endingTurn: [RegularRoot] = [.ar, .er, .ir]
  static let rareCompoundRange = 1...3
  static let frequentCompoundBand = FrequencyBand.top300
  /// A tense whose irregular verbs in the band come from fewer roots than this asks at most one
  /// irregular question. Roots, not verbs, so that prever and entrever count with ver.
  static let fewIrregularRoots = 5
  static let maximumIrregularWhereFew = 1
  /// The band within which a draw over every verb asks most of its questions.
  static let frequentBand = FrequencyBand.top1000
  static let beyondFrequentShare = 0.2

  /// How many of `questionCount` questions a draw over every verb asks of verbs beyond
  /// `frequentBand`: two of ten, one of five.
  static func beyondFrequentCount(of questionCount: Int) -> Int {
    Int((Double(questionCount) * beyondFrequentShare).rounded())
  }

  /// The verbs a level's default quiz draws from, the most frequent first.
  static func verbs(for level: QuizLevel) -> [VerbMapEntry] {
    bands[level.band]?.verbs ?? []
  }

  /// The verbs of a band, or of every verb for nil, the most frequent first.
  static func verbs(in frequencyBand: FrequencyBand?) -> [VerbMapEntry] {
    bands[frequencyBand]?.verbs ?? []
  }

  /// Whether the engine's form of the cell marks an irregular letter, a spelling change (llegué,
  /// cojo) included, as the verb page shows it in red. A compound tense is judged by its
  /// participle alone, since its haber is the same for every verb. Nil when the verb has no form
  /// for the cell.
  static func isIrregular(_ verb: String, in cell: ConjugationCell) -> Bool? {
    let judged = cell.tense.isCompound ? ConjugationCell(tense: .participio, personNumber: .none) : cell
    guard case let .success(form) = TenseBridge.conjugate(infinitive: verb, tense: judged.tense, personNumber: judged.personNumber) else {
      return nil
    }
    return form.contains(where: \.isUppercase)
  }

  static func isCore(_ verb: String) -> Bool {
    coreVerbs.contains(verb)
  }

  static func isRareCompound(_ entry: VerbMapEntry) -> Bool {
    entry.isCompound && !entry.isIn(frequentCompoundBand)
  }

  /// A round of the default quiz, one question per cell, in the cells' order, with no two the same
  /// (`QuizQuestion.Key`).
  ///
  /// The questions in `placing`, a round's choice and its due items, are part of the mix rather
  /// than added to it: once every slot has its role, each takes a slot of its own role, core, a
  /// compound, or free, that could have held a verb of its irregularity, and its reach and
  /// irregularity then count toward the round's, so that half of the whole round asks an irregular
  /// cell and a fifth of a round over every verb a verb beyond `frequentBand`. A slot so taken asks
  /// the placed question in place of its cell, and a placed question that is the same as an
  /// earlier one is dropped.
  ///
  /// No drawn question is one of `excluding`, a session's earlier rounds, while another fits its
  /// slot. A verb that `admitting` refuses for a cell is never drawn for it.
  static func round(
    cells: [ConjugationCell],
    band frequencyBand: FrequencyBand?,
    placing placed: [QuizQuestion] = [],
    excluding excluded: Set<QuizQuestion.Key> = [],
    admitting admits: Admission? = nil,
    using generator: inout some RandomNumberGenerator
  ) -> [QuizQuestion] {
    guard let band = bands[frequencyBand], !cells.isEmpty else {
      return []
    }
    var draw = Draw(band: band, admits: admits)
    return draw.questions(cells: cells, placing: placed, excluding: excluded, using: &generator)
  }

  /// A round as `round(cells:band:placing:excluding:admitting:using:)` draws it, from `verbs`, the
  /// most frequent first, in place of a band, so that a test can pin a draw that no change to the
  /// verb list moves.
  static func round(
    cells: [ConjugationCell],
    verbs: [VerbMapEntry],
    admitting admits: Admission? = nil,
    using generator: inout some RandomNumberGenerator
  ) -> [QuizQuestion] {
    guard !verbs.isEmpty, !cells.isEmpty else {
      return []
    }
    var draw = Draw(band: Band(frequencyBand: nil, verbs: verbs, isShared: false), admits: admits)
    return draw.questions(cells: cells, placing: [], excluding: [], using: &generator)
  }

  /// Whether a verb may be asked a cell, beyond what the draw itself requires.
  typealias Admission = @Sendable (String, ConjugationCell) -> Bool

  private enum Kind: Int, CaseIterable {
    case core
    case frequentCompound
    case rareCompound
    case other
  }

  private enum Role {
    case core
    case compound
    case rareCompound
    case free
  }

  /// Whether a slot of a draw over every verb takes a verb within `frequentBand` or beyond it.
  private enum Reach {
    case frequent
    case beyond
  }

  private struct Band {
    let frequencyBand: FrequencyBand?
    let verbs: [VerbMapEntry]
    /// One of `bands`, whose classes in a cell are kept for the next draw. Any other band's are
    /// not, since they would be kept under a shared band's name.
    let isShared: Bool
    let reachesRareCompounds: Bool
    let reachesBeyondFrequent: Bool
    /// The band's infinitives by class number, then by kind (`Kind.rawValue`), each list by
    /// frequency.
    let verbsByClass: [String: [[String]]]

    init(frequencyBand: FrequencyBand?, verbs: [VerbMapEntry], isShared: Bool = true) {
      self.frequencyBand = frequencyBand
      self.verbs = verbs
      self.isShared = isShared
      reachesRareCompounds = verbs.contains(where: QuizDraw.isRareCompound)
      reachesBeyondFrequent = verbs.contains { !$0.isIn(QuizDraw.frequentBand) }
      var verbsByClass: [String: [[String]]] = [:]
      for entry in verbs {
        verbsByClass[entry.classNumber, default: Array(repeating: [], count: Kind.allCases.count)][Self.kind(of: entry).rawValue].append(entry.infinitive)
      }
      self.verbsByClass = verbsByClass
    }

    private static func kind(of entry: VerbMapEntry) -> Kind {
      if QuizDraw.isCore(entry.infinitive) {
        return .core
      }
      if QuizDraw.isRareCompound(entry) {
        return .rareCompound
      }
      return entry.isCompound ? .frequentCompound : .other
    }

    func kinds(for role: Role) -> [Kind] {
      switch role {
      case .core:
        return [.core]
      case .compound:
        return [.frequentCompound, .rareCompound]
      case .rareCompound:
        return [.rareCompound]
      case .free:
        return reachesRareCompounds ? [.core, .frequentCompound, .other] : Kind.allCases
      }
    }
  }

  /// Each band, and every verb under nil.
  private static let bands: [FrequencyBand?: Band] = Dictionary(uniqueKeysWithValues: ([nil] + FrequencyBand.allCases).map { frequencyBand in
    let verbs = frequencyBand.map { VerbMap.shared.entries(in: $0) } ?? VerbMap.shared.entriesByFrequency
    return (frequencyBand, Band(frequencyBand: frequencyBand, verbs: verbs))
  })

  /// A model's features are end-anchored, so the verbs of a class are irregular in the same
  /// cells, with rare exceptions (prever and entrever share a class but not a marking), which
  /// the draw catches by judging the verb it chose. Judging one verb per class keeps a draw over
  /// every verb to about a hundred engine calls a cell.
  private static let representatives: [String: String] = {
    var representatives: [String: String] = [:]
    for entry in VerbMap.shared.entriesByFrequency where representatives[entry.classNumber] == nil {
      representatives[entry.classNumber] = entry.infinitive
    }
    return representatives
  }()

  private static let endingsByClass: [String: RegularRoot] = representatives.compactMapValues { RegularRoot(infinitive: $0) }

  private static let irregularityByCell = Mutex<[ConjugationCell: [(classNumber: String, isIrregular: Bool)]]>([:])

  /// One class of a band that can be asked a cell, without the verbs the quiz does not ask in it.
  /// Each kind's list is by frequency, so its first `frequentCountByKind` verbs are those within
  /// `frequentBand`.
  private struct ClassInCell {
    let isIrregular: Bool
    let ending: RegularRoot?
    let verbsByKind: [[String]]
    let frequentCountByKind: [Int]

    init(isIrregular: Bool, ending: RegularRoot?, verbsByKind: [[String]], cell: ConjugationCell) {
      self.isIrregular = isIrregular
      self.ending = ending
      let asked = cell.tense.isCommand ? verbsByKind.map { $0.filter { QuizDraw.asks($0, in: cell) } } : verbsByKind
      self.verbsByKind = asked
      frequentCountByKind = asked.map { verbs in
        verbs.prefix { VerbMap.shared.entry(for: $0)?.isIn(QuizDraw.frequentBand) ?? false }.count
      }
    }

    func verbs(of kind: Kind, reach: Reach?) -> ArraySlice<String> {
      let verbs = verbsByKind[kind.rawValue]
      let frequentCount = frequentCountByKind[kind.rawValue]
      switch reach {
      case nil:
        return verbs[...]
      case .frequent:
        return verbs[..<frequentCount]
      case .beyond:
        return verbs[frequentCount...]
      }
    }
  }

  private struct BandCell: Hashable {
    let frequencyBand: FrequencyBand?
    let cell: ConjugationCell
  }

  private static let classesByBandCell = Mutex<[BandCell: [ClassInCell]]>([:])

  /// The band's classes that can be asked the cell, in a fixed order so that a seed draws the
  /// same quiz in every process.
  private static func classes(of band: Band, in cell: ConjugationCell) -> [ClassInCell] {
    let key = BandCell(frequencyBand: band.frequencyBand, cell: cell)
    if band.isShared, let known = classesByBandCell.withLock({ $0[key] }) {
      return known
    }
    let computed = classIrregularity(in: cell).compactMap { classNumber, isIrregular in
      band.verbsByClass[classNumber].map { ClassInCell(isIrregular: isIrregular, ending: endingsByClass[classNumber], verbsByKind: $0, cell: cell) }
    }
    if band.isShared {
      classesByBandCell.withLock { $0[key] = computed }
    }
    return computed
  }

  /// Each class that can be asked the cell, with whether it is irregular there, in a fixed order
  /// so that a seed draws the same quiz in every process.
  private static func classIrregularity(in cell: ConjugationCell) -> [(classNumber: String, isIrregular: Bool)] {
    if let known = irregularityByCell.withLock({ $0[cell] }) {
      return known
    }
    let computed: [(classNumber: String, isIrregular: Bool)] = representatives
      .compactMap { classNumber, verb in isIrregular(verb, in: cell).map { (classNumber: classNumber, isIrregular: $0) } }
      .sorted { $0.classNumber < $1.classNumber }
    irregularityByCell.withLock { $0[cell] = computed }
    return computed
  }

  private struct Slot {
    var cell: ConjugationCell
    var role = Role.free
    var reach: Reach?
    var isIrregular: Bool?
    var ending: RegularRoot?
    /// A question placed in the slot (`round(cells:band:placing:excluding:using:)`), which the slot
    /// asks in place of a drawn one.
    var placed: QuizQuestion?
  }

  private struct CandidateKey: Hashable {
    let cell: ConjugationCell
    let role: Role
    let isIrregular: Bool?
    let ending: RegularRoot?
    var reach: Reach?
  }

  /// Verbs held as slices of the band's own lists, unjoined, so that no draw copies a band.
  private struct Candidates {
    let lists: [ArraySlice<String>]
    let count: Int

    init(lists: [ArraySlice<String>]) {
      self.lists = lists
      count = lists.reduce(0) { $0 + $1.count }
    }

    var isEmpty: Bool {
      count == 0
    }

    subscript(position: Int) -> String {
      var remaining = position
      for list in lists {
        if remaining < list.count {
          return list[list.startIndex + remaining]
        }
        remaining -= list.count
      }
      preconditionFailure("Candidate \(position) is beyond \(count).")
    }

    func first(where predicate: (String) -> Bool) -> String? {
      for list in lists {
        if let found = list.first(where: predicate) {
          return found
        }
      }
      return nil
    }
  }

  private struct Draw {
    let band: Band
    let admits: Admission?
    private var candidatesByKey: [CandidateKey: Candidates] = [:]

    init(band: Band, admits: Admission?) {
      self.band = band
      self.admits = admits
    }

    mutating func questions(
      cells: [ConjugationCell],
      placing placed: [QuizQuestion],
      excluding excluded: Set<QuizQuestion.Key>,
      using generator: inout some RandomNumberGenerator
    ) -> [QuizQuestion] {
      var slots = cells.map { Slot(cell: $0) }

      var roleNeeds: [(role: Role, count: Int)] = [(.core, QuizDraw.minimumCoreQuestions)]
      if band.reachesRareCompounds {
        roleNeeds.append((.rareCompound, generator.seededInt(in: QuizDraw.rareCompoundRange)))
      } else {
        roleNeeds.append((.compound, 1))
      }
      // A role goes to different cells where it can, since a cell may hold only one core verb
      // of the irregularity it is given (haces alone is regular among the core verbs' tú forms).
      var unassigned = slots.indices.seededShuffled(using: &generator)
      for (role, needed) in roleNeeds {
        var cellsGiven: Set<ConjugationCell> = []
        for _ in 0..<needed {
          let position = unassigned.firstIndex { !cellsGiven.contains(slots[$0].cell) && hasCandidate(slots[$0].cell, role, isIrregular: nil) }
            ?? unassigned.firstIndex { hasCandidate(slots[$0].cell, role, isIrregular: nil) }
          guard let position else {
            break
          }
          let index = unassigned.remove(at: position)
          slots[index].role = role
          cellsGiven.insert(slots[index].cell)
        }
      }

      place(placed, in: &slots)

      // The core verbs are all frequent, so the reach goes to the other slots.
      if band.reachesBeyondFrequent {
        var beyondNeeded = QuizDraw.beyondFrequentCount(of: cells.count) - slots.filter { $0.placed != nil && $0.reach == .beyond }.count
        for index in slots.indices.seededShuffled(using: &generator) where slots[index].role != .core && slots[index].placed == nil {
          let cell = slots[index].cell
          let role = slots[index].role
          if beyondNeeded > 0, hasCandidate(cell, role, isIrregular: nil, reach: .beyond) {
            slots[index].reach = .beyond
            beyondNeeded -= 1
          } else if hasCandidate(cell, role, isIrregular: nil, reach: .frequent) {
            slots[index].reach = .frequent
          }
        }
      }

      var flexible: [Int] = []
      for index in slots.indices where slots[index].placed == nil {
        let admitsIrregular = hasCandidate(slots[index].cell, slots[index].role, isIrregular: true, reach: slots[index].reach)
        let admitsRegular = hasCandidate(slots[index].cell, slots[index].role, isIrregular: false, reach: slots[index].reach)
        if admitsIrregular, admitsRegular {
          flexible.append(index)
        } else {
          slots[index].isIrregular = admitsIrregular
        }
      }
      let fewTenses = fewIrregularTenses(among: slots.filter { $0.placed == nil })
      var preferred: [Int] = []
      var deferred: [Int] = []
      var irregularWhereFew: [DisplayTense: Int] = [:]
      for slot in slots where slot.placed != nil && slot.isIrregular == true {
        irregularWhereFew[slot.cell.tense, default: 0] += 1
      }
      for index in flexible.seededShuffled(using: &generator) {
        let tense = slots[index].cell.tense
        if fewTenses.contains(tense) {
          let taken = irregularWhereFew[tense, default: 0]
          if taken < QuizDraw.maximumIrregularWhereFew {
            irregularWhereFew[tense] = taken + 1
            preferred.append(index)
          } else {
            deferred.append(index)
          }
        } else {
          preferred.append(index)
        }
      }
      // A cell's slots of one role and irregularity get no more questions than it has verbs to
      // give them, as Beginner's presente has only sois and vais irregular for vosotros, unless
      // the half cannot be made otherwise.
      func key(_ index: Int, isIrregular: Bool) -> CandidateKey {
        CandidateKey(cell: slots[index].cell, role: slots[index].role, isIrregular: isIrregular, ending: nil, reach: slots[index].reach)
      }
      var used: [CandidateKey: Int] = [:]
      for index in slots.indices where slots[index].placed == nil {
        if let isIrregular = slots[index].isIrregular {
          used[key(index, isIrregular: isIrregular), default: 0] += 1
        }
      }
      var irregularNeeded = cells.count / 2 - slots.filter { $0.isIrregular == true }.count
      var overflow: [Int] = []
      for index in preferred + deferred {
        let irregularKey = key(index, isIrregular: true)
        let regularKey = key(index, isIrregular: false)
        let hasIrregularRoom = used[irregularKey, default: 0] < candidates(for: irregularKey).count
        let hasRegularRoom = used[regularKey, default: 0] < candidates(for: regularKey).count
        let isIrregular: Bool
        if irregularNeeded > 0, hasIrregularRoom {
          isIrregular = true
          irregularNeeded -= 1
        } else {
          isIrregular = false
          if !hasIrregularRoom || !hasRegularRoom {
            overflow.append(index)
          }
        }
        slots[index].isIrregular = isIrregular
        used[isIrregular ? irregularKey : regularKey, default: 0] += 1
      }
      for index in overflow where irregularNeeded > 0 && slots[index].isIrregular == false {
        slots[index].isIrregular = true
        irregularNeeded -= 1
      }

      // The turn starts at an ending of the round's own, and each slot takes, of the endings its
      // cell has regular verbs of, the one used least so far, the turn breaking ties. A turn that
      // always began at -ar gave -ir one of a round's five regular questions, and a cell with no
      // -ir verb to ask gave it none.
      let start = generator.seededIndex(below: QuizDraw.endingTurn.count)
      let endings = Array(QuizDraw.endingTurn[start...] + QuizDraw.endingTurn[..<start])
      var endingCounts: [RegularRoot: Int] = [:]
      for slot in slots where slot.isIrregular == false {
        if let verb = slot.placed?.verb, let ending = RegularRoot(infinitive: verb) {
          endingCounts[ending, default: 0] += 1
        }
      }
      for index in slots.indices where slots[index].isIrregular == false && slots[index].role == .free && slots[index].placed == nil {
        let askable = endings.filter { ending in
          !candidates(for: CandidateKey(cell: slots[index].cell, role: .free, isIrregular: false, ending: ending, reach: slots[index].reach)).isEmpty
        }
        if let ending = askable.min(by: { endingCounts[$0, default: 0] < endingCounts[$1, default: 0] }) {
          slots[index].ending = ending
          endingCounts[ending, default: 0] += 1
        }
      }

      let placedQuestions = slots.compactMap(\.placed)
      var asked: [QuizQuestion] = []
      var askedSlots: [Slot] = []
      for slot in slots {
        if let question = slot.placed ?? question(for: slot, avoiding: asked + placedQuestions, excluding: excluded, using: &generator) {
          asked.append(question)
          askedSlots.append(slot)
        }
      }
      handOnLostIrregularity(of: askedSlots, in: &asked, excluding: excluded, using: &generator)
      return asked
    }

    /// Gives each question to place a slot of its own role that could have held its
    /// irregularity, else a free slot, else any, a core slot last. The slot takes the question's
    /// cell, reach, and irregularity, which the rest of the draw counts. A question the same as one
    /// placed already is dropped.
    private mutating func place(_ questions: [QuizQuestion], in slots: inout [Slot]) {
      var keys: Set<QuizQuestion.Key> = []
      for question in questions where keys.insert(question.key).inserted {
        let role = role(of: question)
        let isIrregular = QuizDraw.isIrregular(question.verb, in: question.cell) ?? false
        let open = slots.indices.filter { slots[$0].placed == nil }
        let index = open.first { slots[$0].role == role && hasCandidate(slots[$0].cell, role, isIrregular: isIrregular) }
          ?? open.first { slots[$0].role == .free && hasCandidate(slots[$0].cell, .free, isIrregular: isIrregular) }
          ?? open.first { slots[$0].role == .free }
          ?? open.first { slots[$0].role != .core }
          ?? open.first
        guard let index else {
          return
        }
        slots[index].cell = question.cell
        slots[index].isIrregular = isIrregular
        slots[index].reach = reach(of: question)
        slots[index].placed = question
      }
    }

    /// The role a question's verb would fill in this band.
    private func role(of question: QuizQuestion) -> Role {
      guard let entry = VerbMap.shared.entry(for: question.verb) else {
        return .free
      }
      if QuizDraw.isCore(entry.infinitive) {
        return .core
      }
      if band.reachesRareCompounds, QuizDraw.isRareCompound(entry) {
        return .rareCompound
      }
      return entry.isCompound && !band.reachesRareCompounds ? .compound : .free
    }

    private func reach(of question: QuizQuestion) -> Reach? {
      guard band.reachesBeyondFrequent else {
        return nil
      }
      return VerbMap.shared.entry(for: question.verb)?.isIn(QuizDraw.frequentBand) == false ? .beyond : .frequent
    }

    /// A cell's room is counted by role, so two roles can both count on the cell's one irregular
    /// verb (sois, given to a core slot and a free one), and the second slot then falls back to a
    /// regular verb. Each slot that lost its irregularity this way hands it to a regular free slot
    /// that can take an irregular verb, so that the half holds.
    private mutating func handOnLostIrregularity(
      of slots: [Slot],
      in asked: inout [QuizQuestion],
      excluding excluded: Set<QuizQuestion.Key>,
      using generator: inout some RandomNumberGenerator
    ) {
      func isIrregular(_ index: Int) -> Bool {
        QuizDraw.isIrregular(asked[index].verb, in: slots[index].cell) == true
      }
      var lost = slots.indices.filter { slots[$0].isIrregular == true && !isIrregular($0) }.count
      for index in slots.indices where lost > 0 && slots[index].role == .free && slots[index].placed == nil && slots[index].isIrregular == false && !isIrregular(index) {
        var irregularSlot = slots[index]
        irregularSlot.isIrregular = true
        irregularSlot.ending = nil
        var others = asked
        others.remove(at: index)
        if let question = question(for: irregularSlot, avoiding: others, excluding: excluded, using: &generator),
           QuizDraw.isIrregular(question.verb, in: irregularSlot.cell) == true {
          asked[index] = question
          lost -= 1
        }
      }
    }

    private mutating func hasCandidate(_ cell: ConjugationCell, _ role: Role, isIrregular: Bool?, reach: Reach? = nil) -> Bool {
      !candidates(for: CandidateKey(cell: cell, role: role, isIrregular: isIrregular, ending: nil, reach: reach)).isEmpty
    }

    /// The band's verbs of the role and reach whose class can be asked the cell with the
    /// irregularity wanted, by frequency within each class.
    private mutating func candidates(for key: CandidateKey) -> Candidates {
      if let known = candidatesByKey[key] {
        return known
      }
      let kinds = band.kinds(for: key.role)
      var lists: [ArraySlice<String>] = []
      for candidateClass in QuizDraw.classes(of: band, in: key.cell) {
        guard
          key.isIrregular.map({ $0 == candidateClass.isIrregular }) ?? true,
          key.ending.map({ $0 == candidateClass.ending }) ?? true
        else {
          continue
        }
        for kind in kinds {
          let verbs = candidateClass.verbs(of: kind, reach: key.reach)
          if !verbs.isEmpty {
            lists.append(verbs)
          }
        }
      }
      let found = Candidates(lists: lists)
      candidatesByKey[key] = found
      return found
    }

    /// The tenses among the slots whose irregular verbs in the band come from few roots.
    private mutating func fewIrregularTenses(among slots: [Slot]) -> Set<DisplayTense> {
      var cellByTense: [DisplayTense: ConjugationCell] = [:]
      for slot in slots where cellByTense[slot.cell.tense] == nil {
        cellByTense[slot.cell.tense] = slot.cell
      }
      var few: Set<DisplayTense> = []
      for (tense, cell) in cellByTense {
        let irregular = candidates(for: CandidateKey(cell: cell, role: .free, isIrregular: true, ending: nil)).lists
          + candidates(for: CandidateKey(cell: cell, role: .rareCompound, isIrregular: true, ending: nil)).lists
        var roots: Set<String> = []
        for verb in irregular.joined() {
          roots.insert(VerbRelations.shared.rootByVerb[verb] ?? verb)
          if roots.count >= QuizDraw.fewIrregularRoots {
            break
          }
        }
        if roots.count < QuizDraw.fewIrregularRoots {
          few.insert(tense)
        }
      }
      return few
    }

    /// A verb for the slot, confirmed against the engine, preferring one the quiz has not asked.
    /// A slot that no verb fits as assigned, which the class judgment or a crowded cell can
    /// rarely cause, gives up its ending, then its role, then its reach, and only then its
    /// irregularity.
    /// A question one of `excluded` is asked only when no other fits the slot. A slot of a role
    /// other than free keeps its role and irregularity before it avoids `excluded`: Ten More asks
    /// haces again before it drops one of the round's two core verbs.
    private mutating func question(
      for slot: Slot,
      avoiding asked: [QuizQuestion],
      excluding excluded: Set<QuizQuestion.Key>,
      using generator: inout some RandomNumberGenerator
    ) -> QuizQuestion? {
      let askedKeys = Set(asked.map(\.key))
      let askedVerbs = Set(asked.map(\.verb))
      if !excluded.isEmpty {
        if slot.role != .free {
          if let question = question(for: slot, avoiding: askedKeys.union(excluded), askedVerbs: askedVerbs, keepingRole: true, using: &generator) {
            return question
          }
          if let question = question(for: slot, avoiding: askedKeys, askedVerbs: askedVerbs, keepingRole: true, using: &generator) {
            return question
          }
        }
        if let question = question(for: slot, avoiding: askedKeys.union(excluded), askedVerbs: askedVerbs, using: &generator) {
          return question
        }
      }
      return question(for: slot, avoiding: askedKeys, askedVerbs: askedVerbs, using: &generator)
    }

    /// `keepingRole` tries only the keys that keep the slot's role and irregularity.
    private mutating func question(
      for slot: Slot,
      avoiding askedKeys: Set<QuizQuestion.Key>,
      askedVerbs: Set<String>,
      keepingRole: Bool = false,
      using generator: inout some RandomNumberGenerator
    ) -> QuizQuestion? {
      func fits(_ verb: String, isIrregular wanted: Bool?, allowingAskedVerb: Bool) -> Bool {
        guard allowingAskedVerb || !askedVerbs.contains(verb) else {
          return false
        }
        guard !askedKeys.contains(QuizQuestion.Key(verb: verb, cell: slot.cell)) else {
          return false
        }
        guard admits?(verb, slot.cell) ?? true else {
          return false
        }
        guard let isIrregular = QuizDraw.isIrregular(verb, in: slot.cell) else {
          return false
        }
        return wanted.map { $0 == isIrregular } ?? true
      }
      var keys = [
        CandidateKey(cell: slot.cell, role: slot.role, isIrregular: slot.isIrregular, ending: slot.ending, reach: slot.reach),
        CandidateKey(cell: slot.cell, role: slot.role, isIrregular: slot.isIrregular, ending: nil, reach: slot.reach),
        CandidateKey(cell: slot.cell, role: .free, isIrregular: slot.isIrregular, ending: nil, reach: slot.reach),
        CandidateKey(cell: slot.cell, role: .free, isIrregular: slot.isIrregular, ending: nil),
        CandidateKey(cell: slot.cell, role: slot.role, isIrregular: nil, ending: nil),
        CandidateKey(cell: slot.cell, role: .free, isIrregular: nil, ending: nil)
      ]
      if keepingRole {
        keys.removeAll { $0.role != slot.role || $0.isIrregular != slot.isIrregular }
      }
      var tried: Set<CandidateKey> = []
      keys.removeAll { !tried.insert($0).inserted }
      for key in keys {
        let pool = candidates(for: key)
        guard !pool.isEmpty else {
          continue
        }
        for attempt in 0..<Self.attempts {
          let verb = pool[generator.seededIndex(below: pool.count)]
          if fits(verb, isIrregular: key.isIrregular, allowingAskedVerb: attempt >= Self.attempts / 2) {
            return QuizQuestion(verb, slot.cell.tense, slot.cell.personNumber)
          }
        }
        if let verb = pool.first(where: { fits($0, isIrregular: key.isIrregular, allowingAskedVerb: true) }) {
          return QuizQuestion(verb, slot.cell.tense, slot.cell.personNumber)
        }
      }
      return nil
    }

    private static let attempts = 24
  }
}
