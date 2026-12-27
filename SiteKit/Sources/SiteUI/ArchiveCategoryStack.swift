//
//  ArchiveCategoryStack.swift
//  site
//
//  Created by Greg Bolsinga on 10/11/24.
//

import SiteCore
import SwiftUI
import TipKit

extension ArchivePath {
  fileprivate func isSameKind(as other: ArchivePath) -> Bool {
    switch (self, other) {
    case (.show, .show), (.venue, .venue), (.artist, .artist), (.year, .year): true
    default: false
    }
  }
}

private struct LocationSettingsSheet: View {
  #if os(macOS)
    @Environment(\.dismiss) private var dismiss
  #endif

  var body: some View {
    #if os(macOS)
      VStack {
        SettingsView()
        Button(String(localized: "Done", bundle: #bundle)) { dismiss() }
          .keyboardShortcut(.defaultAction)
      }
      .padding()
    #else
      SettingsView()
    #endif
  }
}

struct ArchiveCategoryStack: View {
  @Environment(VaultModel.self) var model
  @Environment(\.archiveNavigationState) private var navigationState

  let category: ArchiveCategory
  @Binding var path: [ArchivePath]
  @Binding var venueSort: RankingSort
  @Binding var artistSort: RankingSort
  @Binding var venuesMode: VenuesMode
  @Binding var showsDescending: Bool
  @Binding var dayOfLeapYear: Int

  let reloadModel: @MainActor () async -> Void
  let navigateToPath: (ArchivePath) -> Void

  @State private var artistSearchString: String = ""
  @State private var venueSearchString: String = ""

  /// The navigation state the settings sheet was presented in. The sheet only shows while the
  /// state is unchanged, so an external URL or activity that navigates dismisses it.
  @State private var settingsPresentedState: ArchiveNavigation.State?

  private var showNearbyDistanceSettings: Binding<Bool> {
    Binding(
      get: { settingsPresentedState == navigationState },
      set: { settingsPresentedState = $0 ? navigationState : nil })
  }

  @ViewBuilder private var summary: some View {
    switch category {
    case .today:
      DaySummary(dayOfLeapYear: $dayOfLeapYear)
    case .shows:
      ShowsSummary(descending: $showsDescending)
    case .venues:
      VenuesSummary(
        sort: venueSort,
        searchString: $venueSearchString,
        mode: $venuesMode,
        navigateToPath: navigateToPath)
    case .artists:
      ArtistsSummary(sort: artistSort, searchString: $artistSearchString)
    case .settings:
      SettingsView()
    case .search:
      EmptyView()
    }
  }

  /// Swiping between years, artists or venues changes the last path element, so it always names
  /// the one shown.
  private func showPath(_ shown: ArchivePath) {
    guard let last = path.last, last != shown, last.isSameKind(as: shown) else { return }
    path[path.count - 1] = shown
  }

  var body: some View {
    NavigationStack(path: $path) {
      summary
        // A popover tip from the navigation bar isn't presented, so the tip goes above the content.
        .safeAreaInset(edge: .top) {
          if category.isLocationFilterable {
            TipView(LocationFilterTip())
              .padding(.horizontal)
          }
        }
        .refreshable { await reloadModel() }
        .sheet(isPresented: showNearbyDistanceSettings) {
          LocationSettingsSheet()
            .presentationDetents([.medium, .large])
        }
        .navigationDestination(for: ArchivePath.self) {
          $0.destination(
            vault: model.vault, isPathNavigable: path.isPathNavigable(_:),
            didShowPath: showPath(_:)
          )
          // A pushed page is drawn over the page beneath on macOS, so it needs its own background.
          .background(.background)
        }
        .toolbar {
          ArchiveCategoryToolbarContent(
            category: category,
            venueSort: $venueSort,
            artistSort: $artistSort,
            showNearbyDistanceSettings: showNearbyDistanceSettings,
            venuesMode: $venuesMode)
        }
    }
  }
}

// Preview only extension
extension ArchiveCategoryStack {
  init(withPreviewCategory category: ArchiveCategory) {
    self.init(
      category: category,
      path: .constant([]),
      venueSort: .constant(.alphabetical),
      artistSort: .constant(.alphabetical),
      venuesMode: .constant(.default),
      showsDescending: .constant(false),
      dayOfLeapYear: .constant(Date.now.dayOfLeapYear),
      reloadModel: {},
      navigateToPath: { _ in })
  }
}

#Preview("Today", traits: .nearbyModel, .vaultModel) {
  ArchiveCategoryStack(withPreviewCategory: .today)
}

#Preview("Shows", traits: .nearbyModel, .vaultModel) {
  ArchiveCategoryStack(withPreviewCategory: .shows)
}

#Preview("Venues", traits: .nearbyModel, .vaultModel) {
  ArchiveCategoryStack(withPreviewCategory: .venues)
}

#Preview("Artists", traits: .nearbyModel, .vaultModel) {
  ArchiveCategoryStack(withPreviewCategory: .artists)
}
