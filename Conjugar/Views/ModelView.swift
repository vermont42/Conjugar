//
//  ModelView.swift
//  Conjugar
//
//  A model's page: a carded header (gloss, tinted metadata pills, and non-finite
//  forms), a horizontally scrollable pronoun-by-tense grid whose irregular spans
//  render red, the model as a collection, its practice, and the verbs using it,
//  each opening its verb page.
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import TipKit

struct ModelView: View {
  let model: ModelInfo
  /// Where the page was opened, which `viewCollection` reports: `tab` from the Models tab's list,
  /// `verbPage` from a verb page's model pill, or a `list` link's source.
  let source: AnalyticsSource
  /// Whether the title at the top of the page is on screen. See `WrappingTitle`.
  @State private var isTitleVisible = true

  /// Futuro is among the rows because Spanish concentrates irregularity in the future stem.
  static let gridTenses: [(label: String, tense: DisplayTense)] = [
    ("Ind. Presente", .presenteDeIndicativo),
    ("Imperativo", .imperativoPositivo),
    ("Pretérito", .pretérito),
    ("Futuro", .futuroDeIndicativo),
    ("Subj. Presente", .presenteDeSubjuntivo),
    ("Subj. Imperfecto", .imperfectoDeSubjuntivo1)
  ]

  /// The second-singular column follows `Settings.secondSingularBrowse` as `VerbView`'s rows do,
  /// so a vos learner is not shown tú forms here after asking for vos everywhere else. `.both`
  /// yields a seven-column grid, which the card scrolls horizontally.
  static func gridPersons(for secondSingular: SecondSingularBrowse) -> [DisplayPersonNumber] {
    var persons: [DisplayPersonNumber] = [.firstSingular]
    switch secondSingular {
    case .tu:
      persons.append(.secondSingularTú)
    case .vos:
      persons.append(.secondSingularVos)
    case .both:
      persons.append(contentsOf: [.secondSingularTú, .secondSingularVos])
    }
    persons.append(contentsOf: [.thirdSingular, .firstPlural, .secondPlural, .thirdPlural])
    return persons
  }

  /// The model as a collection, whose bar sits between the grid and the verbs. Its verbs are the
  /// model's (`ModelInfo.verbs`), so the bar, its quiz, and its share count the listed verbs.
  private let collection: VerbCollection

  private let gloss: String
  private let isDefective: Bool
  private let participio: String
  private let gerundio: String
  /// The page always opens on the alphabetical order, which is not saved.
  private let entriesBySort: [VerbSort: [VerbMapEntry]]
  private let gridPersons: [DisplayPersonNumber]
  /// Indexed `[tenseIndex][personIndex]`, `nil` where a slot has no form.
  private let gridForms: [[String?]]

  init(model: ModelInfo, source: AnalyticsSource) {
    self.model = model
    self.source = source
    collection = .model(model.classNumber)
    gloss = VerbMap.shared.entry(for: model.exemplar)?.gloss ?? ""
    isDefective = Conjugator.isDefective(infinitive: model.exemplar)
    participio = Self.form(model.exemplar, .participio)
    gerundio = Self.form(model.exemplar, .gerundio)
    entriesBySort = VerbSort.sortedLists(ofMapEntries: model.verbs)
    let persons = Self.gridPersons(for: Current.settings.secondSingularBrowse)
    gridPersons = persons
    gridForms = Self.gridTenses.map { gridTense in
      persons.map { person in
        if case .success(let form) = TenseBridge.conjugate(infinitive: model.exemplar, tense: gridTense.tense, personNumber: person) {
          return form
        }
        return nil
      }
    }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Layout.doubleDefaultSpacing) {
        WrappingTitle(title: model.exemplar.capitalized, isSpanish: true, isVisible: $isTitleVisible)
        headerCard
        gridCard
        VerbCollectionBar(collection: collection, title: L.VerbCollection.modelTitle(exemplar: model.exemplar), verbs: model.verbs, source: source)
        ModelPracticeCard(classNumber: model.classNumber)

        SortableVerbList(lists: entriesBySort, initialSort: .alphabetical, source: .model, showsLookedUp: true) { count in
          L.Model.verbsUsing(count: count)
        }
      }
      .padding()
      // Caps the column to reading width so it does not stretch across a 13" iPad.
      .readingWidth()
    }
    .background(Color.customBackground.ignoresSafeArea())
    .wrappingTitleBar(model.exemplar.capitalized, isSpanish: true, isTitleVisible: isTitleVisible)
    .onAppear {
      ExploreModelsTip().invalidate(reason: .actionPerformed)
      Current.analytics.signal(name: .viewModelView)
    }
    .signalsCollectionView(collection, source: source)
  }

  private var headerCard: some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      if !gloss.isEmpty {
        Text(gloss)
          .font(.title3)
          .foregroundStyle(Color.customForeground)
      }

      HStack(spacing: Layout.defaultSpacing) {
        Text(L.Model.modelLabel(number: model.classNumber))
          .metadataPill(tint: .customBlue)
        Text(verbatim: "\(model.irregularityPercent)%")
          .metadataPill(tint: ModelPalette.tint(forPercent: model.irregularityPercent))
        if isDefective {
          Text(L.Verb.defective).metadataPill(tint: .customRed)
        }
      }

      VStack(alignment: .leading, spacing: 4) {
        nonFiniteRow(DisplayTense.participio.titleCaseName, form: participio)
        nonFiniteRow(DisplayTense.gerundio.titleCaseName, form: gerundio)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .card()
  }

  private func nonFiniteRow(_ label: String, form: String) -> some View {
    HStack(spacing: Layout.defaultSpacing) {
      Text(label)
        .font(.subheadline)
        .foregroundStyle(.secondary)
      ConjugationText(form: form)
        .font(.body)
        .speakOnTapFlash(ConjugationText.plain(form))
    }
  }

  private var gridCard: some View {
    ScrollView(.horizontal) {
      Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Layout.doubleDefaultSpacing, verticalSpacing: 6) {
        GridRow {
          Text(verbatim: "")
          ForEach(gridPersons, id: \.self) { person in
            Text(person.pronoun)
              .font(.caption.weight(.semibold))
              .foregroundStyle(Color.customBlue)
          }
        }
        ForEach(Array(Self.gridTenses.enumerated()), id: \.element.label) { tenseIndex, gridTense in
          GridRow {
            Text(gridTense.label)
              .font(.caption.weight(.semibold))
              .foregroundStyle(Color.customBlue)
              .gridColumnAlignment(.leading)
            ForEach(Array(gridPersons.enumerated()), id: \.element) { personIndex, _ in
              gridCell(form: gridForms[tenseIndex][personIndex])
            }
          }
        }
      }
      .padding(.vertical, 4)
    }
    .scrollIndicators(.visible)
    .card()
  }

  @ViewBuilder
  private func gridCell(form: String?) -> some View {
    if let form {
      ConjugationText(form: form)
        .font(.subheadline)
        .speakOnTapFlash(ConjugationText.plain(form))
    } else {
      // A slot with no form (yo has no imperative; a defective verb's gaps).
      Text(verbatim: "—")
        .font(.subheadline)
        .foregroundStyle(.tertiary)
    }
  }

  private static func form(_ verb: String, _ tense: DisplayTense) -> String {
    if case .success(let value) = TenseBridge.conjugate(infinitive: verb, tense: tense, personNumber: .none) {
      return value
    }
    return ""
  }
}
