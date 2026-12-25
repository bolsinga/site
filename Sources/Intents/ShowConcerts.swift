//
//  ShowConcerts.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 10/27/26.
//

@preconcurrency import AppIntents
import Foundation
import SiteCore

/// Answers a request for concerts with a dialog and a list, which Siri can show without the app.
private func concertResult(_ concerts: [ConcertEntity])
  -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog & ShowsSnippetIntent
{
  .result(
    value: concerts, dialog: concertDialog(concerts),
    snippetIntent: ConcertsSnippetIntent(concerts: concerts))
}

/// Names the first concert when spoken, as there may be no screen to show the list.
private func concertDialog(_ concerts: [ConcertEntity]) -> IntentDialog {
  guard let first = concerts.first else { return "No concerts found." }
  if concerts.count == 1 {
    return IntentDialog(
      full: "Found 1 concert: \(first.title) at \(first.venueName).",
      supporting: "Found 1 concert.")
  }
  return IntentDialog(
    full: "Found \(concerts.count) concerts. The first is \(first.title) at \(first.venueName).",
    supporting: "Found \(concerts.count) concerts.")
}

/// Any mix of what narrows concerts. Each Siri phrase names one part.
struct ShowConcerts: AppIntent {
  static let title = LocalizedStringResource("Show Concerts")

  static let description = IntentDescription(
    "Lists the concerts in the archive of shows attended, by an artist, at a venue, in a city or on a date. A parameter left out doesn't narrow the list.",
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

  @Parameter(title: "Artist", description: "The artist who played the concerts.")
  var artist: ArtistEntity?

  @Parameter(title: "Venue", description: "The venue where the concerts were.")
  var venue: VenueEntity?

  @Parameter(title: "City", description: "The city and state where the concerts were.")
  var city: CityEntity?

  @Parameter(title: "Date", description: "The exact day of the concerts, with its year.")
  var date: Date?

  @Dependency
  private var provider: VaultProvider

  func perform() async throws -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog
    & ShowsSnippetIntent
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

  static let description = IntentDescription(
    "Lists the concerts in the archive of shows attended that were on today's month and day, in any year."
  )

  static let supportedModes: IntentModes = .background

  @Dependency
  private var provider: VaultProvider

  func perform() async throws -> some IntentResult & ReturnsValue<[ConcertEntity]> & ProvidesDialog
    & ShowsSnippetIntent
  {
    let vault = try await provider.vault()
    let day = Date.now.dayOfLeapYear
    return concertResult(
      ((try? vault.concerts(on: day)) ?? []).compactMap { vault.concertEntity(for: $0.id) })
  }
}
