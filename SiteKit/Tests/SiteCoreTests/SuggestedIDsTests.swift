//
//  SuggestedIDsTests.swift
//
//
//  Created by Greg Bolsinga on 12/24/26.
//

import Foundation
import Testing

@testable import SiteCore

struct SuggestedIDsTests {
  let venues = [
    Venue(id: "v0", location: Location(city: "Portland", state: "OR"), name: "Hall"),
    Venue(id: "v1", location: Location(city: "Hollywood", state: "CA"), name: "Palladium"),
    Venue(id: "v2", location: Location(city: "Portland", state: "OR"), name: "Ballroom"),
  ]

  let artists = [
    Artist(id: "ar0", name: "A Artist"),
    Artist(id: "ar1", name: "B Artist"),
    Artist(id: "ar2", name: "C Artist"),
  ]

  func show(_ id: String, year: Int, day: Int, venue: String, artists: [String]) -> Show {
    Show(
      artists: artists, date: PartialDate(year: year, month: 1, day: day), id: id, venue: venue)
  }

  func createVault(shows: [Show]) async throws -> Vault {
    Vault(
      lookup: try await Lookup(
        bracket: try await Bracket(
          music: Music(
            albums: [],
            artists: artists,
            relations: [],
            shows: shows,
            songs: [],
            timestamp: Date(),
            venues: venues),
          timestamp: .now)),
      rootURL: URL(string: "https://www.example.com/")!)
  }

  /// A day with no shows, so the most recent shows are used.
  var dayWithoutShows: Int {
    get throws { try #require(PartialDate(year: 2000, month: 7, day: 1).date).dayOfLeapYear }
  }

  /// Five recent shows, three of them at one venue and by one artist.
  var recentShows: [Show] {
    [
      show("sh0", year: 2001, day: 10, venue: "v1", artists: ["ar1"]),
      show("sh1", year: 2002, day: 11, venue: "v0", artists: ["ar0"]),
      show("sh2", year: 2003, day: 12, venue: "v0", artists: ["ar0"]),
      show("sh3", year: 2004, day: 13, venue: "v0", artists: ["ar0"]),
      show("sh4", year: 2005, day: 14, venue: "v2", artists: ["ar2"]),
    ]
  }

  @Test func recentVenuesAreDistinct() async throws {
    let vault = try await createVault(shows: recentShows)
    let ids = Array(vault.venueIDs(on: try dayWithoutShows, orRecentCount: 5))
    #expect(ids == [.venue("v1"), .venue("v0"), .venue("v2")])
  }

  @Test func recentArtistsAreDistinct() async throws {
    let vault = try await createVault(shows: recentShows)
    let ids = Array(vault.artistIDs(on: try dayWithoutShows, orRecentCount: 5))
    #expect(ids == [.artist("ar1"), .artist("ar0"), .artist("ar2")])
  }

  @Test func venuesOfTheDayAreDistinct() async throws {
    let shows = [
      show("sh0", year: 2001, day: 10, venue: "v0", artists: ["ar0"]),
      show("sh1", year: 2002, day: 10, venue: "v0", artists: ["ar1"]),
    ]
    let vault = try await createVault(shows: shows)
    let day = try #require(PartialDate(year: 2001, month: 1, day: 10).date).dayOfLeapYear
    #expect(Array(vault.venueIDs(on: day, orRecentCount: 5)) == [.venue("v0")])
  }

  @Test func countIsOfDistinctIDs() async throws {
    let vault = try await createVault(shows: recentShows)
    let ids = Array(vault.venueIDs(on: try dayWithoutShows, orRecentCount: 2))
    #expect(ids == [.venue("v0"), .venue("v2")])
  }
}
