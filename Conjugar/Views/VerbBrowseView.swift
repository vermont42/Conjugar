//
//  VerbBrowseView.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import SwiftUI
import TipKit

struct VerbBrowseView: View {
  @State private var search = VerbBrowseSearch()
  @State private var reviewCard = VerbBrowseReviewCard()
  @State private var navigationPath = NavigationPath()
  @FocusState private var searchIsFocused: Bool
  /// Lets `search.isEngaged` go a moment after the focus. See `searchFocusChanged`.
  @State private var lingerTask: Task<Void, Never>?
  @Environment(AppRouter.self) private var router
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @State private var searchFieldContainerWidth: CGFloat = 0
  private let tryQuizTip = TryQuizTip()

  private var settings: Settings { Current.settings }

  /// The full prompt wherever it fits, and a shorter one only where it would truncate.
  private var searchPrompt: String {
    SearchPrompt.longestFitting(
      [
        L.BrowseVerbs.searchPromptVerbConjugationOrMeaning,
        L.BrowseVerbs.searchPromptShort,
        L.BrowseVerbs.searchPromptShortest
      ],
      containerWidth: searchFieldContainerWidth,
      dynamicTypeSize: dynamicTypeSize,
      sizeClass: horizontalSizeClass
    )
  }

  private static let isPadOrMac = UIDevice.current.userInterfaceIdiom == .pad

  // Hack: on iPad, a tap outside an empty search field ends the search at touch-down, before the
  // tap completes. A letter row that followed the focus vanished under the finger, so tapping á did
  // nothing. The row, and the recents, follow `search.isEngaged` instead, which lets go a moment
  // later. A focus regained meanwhile cancels the letting go.
  private func searchFocusChanged() {
    lingerTask?.cancel()
    lingerTask = nil
    guard !searchIsFocused else {
      search.setEngaged(true)
      return
    }
    search.fieldLostFocus()
    lingerTask = Task {
      try? await Task.sleep(for: Self.searchLingering)
      guard !Task.isCancelled else {
        return
      }
      search.setEngaged(false)
    }
  }

  private static let searchLingering = Duration.milliseconds(700)

  /// The field has let go of the focus with nothing typed, and the search may still be animating
  /// away: the span of the linger. On iPad that is a tap's touch-down outside the field.
  private var searchIsEnding: Bool {
    search.isEngaged && !searchIsFocused && !search.isSearching
  }

  // A tap that ends an empty search on iPad would push while the search is still animating away,
  // and UIKit drops such a push; see ViewControllerTransitions. A typed search does not end on that
  // tap, and on iPhone nothing is animating, so both push at once. Every push from this tab comes
  // through here: a row, the guess, My Verbs, the review card, and a link's verb.
  private func push(_ destination: VerbDestination) {
    guard searchIsEnding else {
      navigationPath.append(destination)
      return
    }
    Task {
      await ViewControllerTransitions.waitUntilIdle()
      navigationPath.append(destination)
    }
  }

  // On iPad a key's tap ends an empty search, and the search clears its text as it goes, so a
  // letter set meanwhile is lost. The letters wait for the search to be gone, in the order they
  // were tapped, then reopen it.
  private func insertLetter(_ letter: String) {
    guard search.typeLetter(letter, fieldIsFocused: searchIsFocused) else {
      return
    }
    Task {
      await ViewControllerTransitions.waitUntilIdle()
      search.releaseWaitingLetters()
      searchIsFocused = true
    }
  }

  private func moveKeyboardSelection(by offset: Int) {
    guard navigationPath.isEmpty else {
      return
    }
    search.moveSelection(by: offset)
  }

  /// Return opens the highlighted row or guess on any keyboard. With nothing highlighted, the iPad
  /// idiom, which a Mac running the app also reports, opens the first result, else the guess; the
  /// iPhone keyboard's Search key only lowers the keyboard, as it always has.
  private func openKeyboardSelection() {
    guard navigationPath.isEmpty, let destination = search.submit(opensFirstResult: Self.isPadOrMac) else {
      return
    }
    push(destination)
  }

  /// Command-F, the Find a Verb control and quick action, or a `search` link. Text that arrives
  /// with the request is shown as results, with the keyboard down so that they are visible. A
  /// request with no text, or with empty text, is for typing, so it focuses the field.
  private func openRequestedSearch() {
    guard let request = router.pendingSearch else {
      return
    }
    router.pendingSearch = nil
    let wantsKeyboard = search.request(request)
    Task {
      await showSearch(focused: wantsKeyboard)
    }
  }

  /// Pops to the list, then focuses the field or lets it go.
  private func showSearch(focused: Bool) async {
    if !navigationPath.isEmpty {
      navigationPath = NavigationPath()
      // Hack: focus requested while the pop animates sets the focus state without making the
      // field first responder, so typing goes nowhere. Wait out the animation. The yield lets
      // the pop begin, so that the wait has a transition to see.
      await Task.yield()
      await ViewControllerTransitions.waitUntilIdle()
    }
    searchIsFocused = focused
  }

  private func listHeading(_ text: String) -> some View {
    ListHeading(text)
      .padding(.horizontal)
      .padding(.top, Layout.defaultSpacing)
  }

  var body: some View {
    NavigationStack(path: $navigationPath) {
      VStack(spacing: 0) {
        if search.shown == .myVerbs {
          MyVerbsList { entry in
            push(VerbDestination(infinitive: entry.infinitive, source: .myVerbs))
          }
        } else {
          ScrollViewReader { proxy in
            let shown = search.shown
            let rows = search.rows
            ScrollView {
              if shown == .recents {
                listHeading(L.MyVerbs.recent)
                  .id("top")
                  .accessibilityIdentifier("recent_verbs_heading")
              } else {
                listHeading(L.BrowseVerbs.verbCount(count: rows.count))
                  .id("top")
                  // Stable launch-screen leaf anchor for the ios-build-verify skill's
                  // wait-for-render poll (FIRST_SCREEN_ID); a leaf, not a container, to
                  // avoid SwiftUI AXTree identifier rollover onto descendants.
                  .accessibilityIdentifier("browse_verb_count")
              }

              if shown == .everyVerb {
                TipView(tryQuizTip)
                  .padding(.horizontal)
                  .padding(.top, Layout.defaultSpacing)

                ReviewCardHost(model: reviewCard, push: push)
              }

              if search.awaitsIndex {
                // A form may yet match, once the index is built. Saying "No verbs found" now
                // would be premature.
                ProgressView()
                  .padding(.top, Layout.tripleDefaultSpacing)
                  .accessibilityIdentifier("search_awaiting_index")
              } else if search.hasFailed {
                ContentUnavailableView(L.BrowseVerbs.searchNoResults, systemImage: "magnifyingglass")
                  .padding(.top, Layout.tripleDefaultSpacing)

                FailedSearchHelp(search: search, push: push)
                  .readingWidth()
              } else {
                // A row is a `Button`, not a `NavigationLink`, because the open reports its search;
                // the stack's `navigationDestination(for: VerbDestination)` renders the pushed
                // `VerbView`. The rows' ids are what the arrow keys' `scrollTo` scrolls to.
                AdaptiveRows(
                  rows,
                  id: \.id,
                  highlighted: search.selection,
                  gridPadding: BrowseLayout.gridPadding(),
                  // Screenshot-driver anchor: scripts/take_screenshots.sh taps `verb_row_ser`.
                  accessibilityIdentifier: ("verb_row_", \.id)
                ) { row in
                  push(search.open(row))
                } label: { row in
                  VerbRowLabel(entry: row.entry, matchLines: search.matchLines(of: row))
                }
              }
            }
            .onChange(of: search.sort) {
              proxy.scrollTo("top", anchor: .top)
            }
            .onChange(of: search.selection) { _, selection in
              if let selection {
                proxy.scrollTo(selection)
              }
            }
          }
        }

        Divider()

        // A keyboard toolbar never appears for the navigation bar's search field (iOS 26), so
        // the letter row takes the sort picker's place while the field is focused, which puts
        // it directly above the keyboard. Search ignores the sort order and the picker, so the
        // picker is disabled while the field holds a search and the keyboard is down.
        if search.isEngaged {
          SpanishLetterKeyRow { letter in
            insertLetter(letter)
          }
          .padding(.vertical, Layout.defaultSpacing)
        } else {
          SortPicker(selection: Binding(get: { search.listMode }, set: { search.setListMode($0) }))
            .readingWidth()
            .padding()
            .disabled(search.isSearching)
            .accessibilityIdentifier("verb_list_mode_picker")
        }
      }
      .onChange(of: search.sort) {
        Current.settings.verbSort = search.sort
      }
      .background(Color.customBackground.ignoresSafeArea())
      // The content width, which the search field's margins are measured from.
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { searchFieldContainerWidth = $0 }
      .searchable(
        text: Binding(get: { search.text }, set: { search.setText($0) }),
        placement: BrowseLayout.searchPlacement,
        prompt: searchPrompt
      )
      .searchFocused($searchIsFocused)
      .onChange(of: searchIsFocused) {
        searchFocusChanged()
      }
      // The arrow keys are the list's only while the field is focused and the list is on screen,
      // so that a page pushed over the list keeps its own arrow keys.
      .onChange(of: searchIsFocused && navigationPath.isEmpty, initial: true) { _, wantsArrowKeys in
        if wantsArrowKeys {
          VerbSearchArrowKeys.install { offset in
            moveKeyboardSelection(by: offset)
          }
        } else {
          VerbSearchArrowKeys.uninstall()
        }
      }
      .onSubmit(of: .search) {
        openKeyboardSelection()
      }
      .textInputAutocapitalization(.never)
      .autocorrectionDisabled()
      .navigationTitle(L.BrowseVerbs.localizedTitle)
      // A verb page's pill and related verbs lead to a model's page and a full list without
      // leaving this tab, so a learner who arrived from a widget or a link reaches them too.
      .verbPageDestinations()
      .onChange(of: router.pendingVerb, initial: true) { _, destination in
        guard let destination else { return }
        push(destination)
        router.pendingVerb = nil
      }
      // A search left with text in the field when the app goes to the background has ended. A
      // return from the background is a new opening, which may offer a review card.
      .onChange(of: scenePhase) {
        switch scenePhase {
        case .background:
          search.appEnteredBackground()
          reviewCard.appEnteredBackground()
        case .active:
          reviewCard.appBecameActive()
        default:
          break
        }
      }
      .onChange(of: settings.reviewCardSuppression) {
        reviewCard.suppressionChanged()
      }
      .onChange(of: router.pendingSearch, initial: true) {
        openRequestedSearch()
      }
      .onAppear {
        Current.analytics.signal(name: .viewVerbBrowseView)
        Current.reviewPrompter.promptableActionHappened()
        reviewCard.listAppeared()
      }
      // Loading the conjugation map and indexing its forms took 6.0 to 6.2 seconds at first touch
      // in a Debug build in the simulator (2026-11-26), so it happens off the main actor, begun at
      // launch by ConjugarApp. A search meanwhile matches infinitives and glosses, and runs again
      // when the index arrives.
      .task {
        let index = await Task.detached(priority: .userInitiated) {
          ConjugationIndex.bundled
        }.value
        search.indexIsReady(index)
      }
    }
    .pushesVerbPages(onto: $navigationPath)
  }
}

#Preview {
  VerbBrowseView()
    .environment(AppRouter())
}
