//
//  NameMatchingTests.swift
//
//
//  Created by Greg Bolsinga on 12/24/26.
//

import Foundation
import Testing

@testable import SiteCore

struct NameMatchingTests {
  let artists = [
    Artist(id: "ar0", name: "Pavement"),
    Artist(id: "ar1", name: "Pavement Tribute"),
    Artist(id: "ar2", name: "The Pavement Band"),
    Artist(id: "ar3", name: "Paveway"),
    Artist(id: "ar4", name: "Café Tacvba"),
  ]

  let venues = [
    Venue(id: "v0", location: Location(city: "Portland", state: "OR"), name: "Ballroom"),
    Venue(id: "v1", location: Location(city: "Chicago", state: "IL"), name: "Ballroom"),
    Venue(id: "v2", location: Location(city: "Portland", state: "OR"), name: "Ballroom East"),
  ]

  /// v1 and ar1 have the most shows.
  var shows: [Show] {
    [
      Show(artists: ["ar1"], date: PartialDate(year: 2001), id: "sh0", venue: "v1"),
      Show(artists: ["ar1"], date: PartialDate(year: 2002), id: "sh1", venue: "v1"),
      Show(artists: ["ar0"], date: PartialDate(year: 2003), id: "sh2", venue: "v0"),
      Show(artists: ["ar2", "ar3", "ar4"], date: PartialDate(year: 2004), id: "sh3", venue: "v2"),
    ]
  }

  func vault() async throws -> Vault {
    Vault(
      lookup: try await Lookup(
        bracket: try await Bracket(
          music: Music(
            albums: [], artists: artists, relations: [], shows: shows, songs: [],
            timestamp: Date(), venues: venues),
          timestamp: .now)),
      rootURL: URL(string: "https://www.example.com/")!)
  }

  @Test func exactNameIsTheOnlyMatch() async throws {
    let vault = try await vault()
    #expect(vault.artistIDs(matchingName: "pavement") == [.artist("ar0")])
  }

  @Test func exactMatchIgnoresDiacritics() async throws {
    let vault = try await vault()
    #expect(vault.artistIDs(matchingName: "cafe tacvba") == [.artist("ar4")])
  }

  @Test func prefixMatchesBeatContainsMatches() async throws {
    let vault = try await vault()
    #expect(
      vault.artistIDs(matchingName: "Pave") == [.artist("ar1"), .artist("ar0"), .artist("ar3")])
  }

  @Test func containsMatchesWhenNothingStartsWithTheName() async throws {
    let vault = try await vault()
    #expect(vault.artistIDs(matchingName: "Band") == [.artist("ar2")])
  }

  @Test func sameNamedVenuesAreAllMatchesMostShowsFirst() async throws {
    let vault = try await vault()
    #expect(vault.venueIDs(matchingName: "Ballroom") == [.venue("v1"), .venue("v0")])
  }

  @Test func matchesAreLimited() async throws {
    let vault = try await vault()
    #expect(vault.artistIDs(matchingName: "Pave", limit: 2) == [.artist("ar1"), .artist("ar0")])
  }

  @Test func emptyOrUnknownNameHasNoMatches() async throws {
    let vault = try await vault()
    #expect(vault.artistIDs(matchingName: "").isEmpty)
    #expect(vault.venueIDs(matchingName: "Stadium").isEmpty)
  }
}
