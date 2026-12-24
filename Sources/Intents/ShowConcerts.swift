//
//  ShowConcerts.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 10/27/26.
//

@preconcurrency import AppIntents
import Foundation
import SiteCore
import SwiftUI

/// Answers a request for concerts with a dialog and a list, which Siri can show without the app.
private func concertResult(_ concerts: [ConcertEntity])
  -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog & ShowsSnippetView
{
  let dialog: IntentDialog =
    switch concerts.count {
    case 0: "No concerts found."
    case 1: "Found 1 concert."
    default: "Found \(concerts.count) concerts."
    }
  return .result(value: concerts, dialog: dialog) {
    ConcertsSnippetView(concerts: concerts)
  }
}

private struct ConcertsSnippetView: View {
  private static let limit = 6

  let concerts: [ConcertEntity]

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      ForEach(concerts.prefix(Self.limit)) { concert in
        VStack(alignment: .leading) {
          Text(concert.title).font(.headline).lineLimit(1)
          Text(concert.subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
        }
      }
      if concerts.count > Self.limit {
        Text("And \(concerts.count - Self.limit) more")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
  }
}

/// Any mix of what narrows concerts. Each Siri phrase names one part.
struct ShowConcerts: AppIntent {
  static let title = LocalizedStringResource("Show Concerts")

  static let description = IntentDescription(
    "Shows concerts by an artist, at a venue, in a city or on a date.",
    categoryName: "Discover", resultValueName: "Concerts")

  static let supportedModes: IntentModes = .background

  static var parameterSummary: some ParameterSummary {
    When(\.$artist, .hasAnyValue) {
      Summary("Show concerts by \(\.$artist)") {
        \.$venue
        \.$city
        \.$date
      }
    } otherwise: {
      When(\.$venue, .hasAnyValue) {
        Summary("Show concerts at \(\.$venue)") {
          \.$artist
          \.$city
          \.$date
        }
      } otherwise: {
        When(\.$city, .hasAnyValue) {
          Summary("Show concerts in \(\.$city)") {
            \.$artist
            \.$venue
            \.$date
          }
        } otherwise: {
          Summary("Show concerts") {
            \.$artist
            \.$venue
            \.$city
            \.$date
          }
        }
      }
    }
  }

  @Parameter(title: "Artist")
  var artist: ArtistEntity?

  @Parameter(title: "Venue")
  var venue: VenueEntity?

  @Parameter(title: "City")
  var city: CityEntity?

  @Parameter(title: "Date")
  var date: Date?

  @Dependency
  private var provider: VaultProvider

  func perform() async throws -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog
    & ShowsSnippetView
  {
    let vault = try await provider.vault()
    return concertResult(
      vault.concertEntities(
        matching: ConcertSearch(
          artistID: artist?.id.path, venueID: venue?.id.path, cityID: city?.id, date: date)))
  }
}

/// The concerts on this day of the year, in any year, as the Today tab shows.
struct ShowConcertsToday: AppIntent {
  static let title = LocalizedStringResource("Show Concerts Today")

  static let description = IntentDescription("Shows the concerts on this day of any year.")

  static let supportedModes: IntentModes = .background

  @Dependency
  private var provider: VaultProvider

  func perform() async throws -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog
    & ShowsSnippetView
  {
    let vault = try await provider.vault()
    let day = Date.now.dayOfLeapYear
    return concertResult(
      ((try? vault.concerts(on: day)) ?? []).compactMap { vault.concertEntity(for: $0.id) })
  }
}
