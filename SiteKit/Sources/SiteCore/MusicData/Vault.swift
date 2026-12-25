//
//  Vault.swift
//
//
//  Created by Greg Bolsinga on 4/12/23.
//

import Algorithms
import Foundation

public struct Vault: Sendable {
  package let rootURL: URL

  /// The artists in library order, for paging from one to the next.
  package let orderedArtistIDs: [ArchivePath]
  /// The venues in library order, for paging from one to the next.
  public let orderedVenueIDs: [ArchivePath]

  private let categoryURLLookup: [ArchiveCategory: URL]

  private let lookup: Lookup

  init(lookup: Lookup, rootURL: URL) {
    self.lookup = lookup
    self.rootURL = rootURL
    self.orderedArtistIDs = lookup.libraryOrder(of: lookup.artistMap.keys)
    self.orderedVenueIDs = lookup.libraryOrder(of: lookup.venueMap.keys)

    self.categoryURLLookup = ArchiveCategory.allCases.reduce(into: [ArchiveCategory: URL]()) {
      guard let url = $1.url(rootURL: rootURL) else { return }
      $0[$1] = url
    }
  }

  public init(url: URL, policy: Lookup.LoadPolicy) async throws {
    var signpost = Signpost(category: "vault", name: "process")
    signpost.start()

    guard let rootURL = url.rootURL else { throw VaultError.noRootURL(url.absoluteString) }

    async let asyncLookup = await Lookup(url: url, policy: policy)
    self.init(lookup: try await asyncLookup, rootURL: rootURL)
  }

  package var decadesMap: [Decade: [Annum: Int]] {
    lookup.decadesMap
  }

  package func decadesMap(showIDs: Set<ArchivePath>) -> [Decade: [Annum: Int]] {
    lookup.decadesMap(showIDs: showIDs)
  }

  /// The URL for this category.
  public func url(for category: ArchiveCategory) -> URL? {
    categoryURLLookup[category]
  }

  public func url(for path: ArchivePath) -> URL? {
    path.url(using: rootURL)
  }

  /// The shows on a day-of-leap-year or, if none, the most recent `recentCount` shows.
  public func concertIDs(on dayOfLeapYear: Int, orRecentCount recentCount: Int)
    -> any Collection<ArchivePath>
  {
    lookup.concertDayMap[dayOfLeapYear] ?? lookup.recentConcerts(recentCount)
  }

  /// Returns artist IDs for shows on a specific day or, if none, the most recent shows.
  ///
  /// If there are shows on the given day-of-leap-year index, the returned collection contains
  /// the artists who performed those shows. Otherwise, this falls back to the artists from the
  /// most recent `recentCount` shows.
  ///
  /// - Parameters:
  ///   - dayOfLeapYear: The day-of-leap-year index (1...366) to query.
  ///   - recentCount: The number of recent shows to consider when there are no shows on that day.
  /// - Returns: A collection of distinct artist IDs, capped to the most recent `recentCount`.
  public func artistIDs(on dayOfLeapYear: Int, orRecentCount recentCount: Int) -> any Collection<
    ArchivePath
  > {
    mostRecentDistinct(
      concertIDs(on: dayOfLeapYear, orRecentCount: recentCount).flatMap {
        lookup.artists(showID: $0)
      }, count: recentCount)
  }

  /// Returns venue IDs for shows on a specific day or, if none, the most recent shows.
  ///
  /// If there are shows on the given day-of-leap-year index, the returned collection contains
  /// the venues that hosted those shows. Otherwise, this falls back to the venues from the
  /// most recent `recentCount` shows.
  ///
  /// - Parameters:
  ///   - dayOfLeapYear: The day-of-leap-year index (1...366) to query.
  ///   - recentCount: The number of recent shows to consider when there are no shows on that day.
  /// - Returns: A collection of distinct venue IDs, capped to the most recent `recentCount`.
  public func venueIDs(on dayOfLeapYear: Int, orRecentCount recentCount: Int) -> any Collection<
    ArchivePath
  > {
    mostRecentDistinct(
      concertIDs(on: dayOfLeapYear, orRecentCount: recentCount).compactMap {
        lookup.venues(showID: $0)
      }, count: recentCount)
  }

  /// The last `count` distinct IDs, each where it last appears, in their original order.
  private func mostRecentDistinct(_ ids: [ArchivePath], count: Int) -> [ArchivePath] {
    Array(ids.reversed().uniqued().prefix(count).reversed())
  }

  public func concerts(on dayOfLeapYear: Int) throws -> [ShowDigest] {
    try sort(showIDs: lookup.concertDayMap[dayOfLeapYear] ?? []).compactMap {
      lookup.showDigest(showId: $0)
    }
  }

  public func sort(showIDs: any Collection<ArchivePath>) throws -> [ArchivePath] {
    try lookup.sort(showIDs: showIDs)
  }

  package func compareIDs(lhs: ArchivePath, rhs: ArchivePath) throws -> Bool {
    try lookup.compareIDs(lhs: lhs, rhs: rhs)
  }

  /// The artists a spoken name most likely means, for Siri to ask between.
  public func artistIDs(matchingName name: String, limit: Int = spokenMatchLimit) -> [ArchivePath] {
    bestMatches(lookup.artistMap, name: name, limit: limit) { lookup.shows(artistID: $0).count }
  }

  package func artists(filteredBy searchString: String) throws -> [ArchiveItem] {
    guard !searchString.isEmpty else { return [] }

    let matchingPairs: [(ArchivePath, Artist)] = artistIDs().compactMap {
      guard $0.1.filter(by: searchString) else { return nil }
      return $0
    }
    return try matchingPairs.sorted(by: {
      try lookup.compareIDs(lhs: $0.0, rhs: $1.0)
    }).map { ArchiveItem(id: $0.0, name: $0.1.name) }
  }

  /// The venues a spoken name most likely means, for Siri to ask between.
  public func venueIDs(matchingName name: String, limit: Int = spokenMatchLimit) -> [ArchivePath] {
    bestMatches(lookup.venueMap, name: name, limit: limit) { lookup.shows(venueID: $0).count }
  }

  /// Voice-only Siri reads every choice aloud, so it asks between at most this many.
  public static let spokenMatchLimit = 5

  /// Exact names if any, else names starting with `name`, else names containing it; most shows first.
  private func bestMatches<T: Nameable>(
    _ map: [ArchivePath: T], name: String, limit: Int, showCount: (ArchivePath) -> Int
  ) -> [ArchivePath] {
    guard !name.isEmpty else { return [] }
    let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
    let matches = map.compactMap { id, item -> (id: ArchivePath, item: T, tier: Int)? in
      guard item.filter(by: name) else { return nil }
      let tier =
        item.name.compare(name, options: options) == .orderedSame
        ? 0 : item.name.range(of: name, options: options.union(.anchored)) != nil ? 1 : 2
      return (id, item, tier)
    }
    guard let best = matches.map(\.tier).min() else { return [] }
    return matches.filter { $0.tier == best }
      .map { (id: $0.id, name: $0.item.name, shows: showCount($0.id)) }
      .sorted {
        if $0.shows != $1.shows { return $0.shows > $1.shows }
        if $0.name != $1.name {
          return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        return $0.id.formatted(.rawID) < $1.id.formatted(.rawID)
      }
      .prefix(limit).map(\.id)
  }

  package func venues(filteredBy searchString: String) throws -> [ArchiveItem] {
    guard !searchString.isEmpty else { return [] }

    let matchingPairs: [(ArchivePath, Venue)] = venueIDs().compactMap {
      guard $0.1.filter(by: searchString) else { return nil }
      return $0
    }
    return try matchingPairs.sorted(by: {
      try lookup.compareIDs(lhs: $0.0, rhs: $1.0)
    }).map { ArchiveItem(id: $0.0, name: $0.1.name) }
  }

  /// How a day of the leap year ranks among the days that have shows.
  package func dayRankDigest(on dayOfLeapYear: Int) -> RankDigest {
    lookup.dayRankDigest(on: dayOfLeapYear)
  }

  package func rankDistribution(_ kind: RankKind, _ metric: RankMetric) -> RankDistribution {
    lookup.rankDistribution(kind, metric)
  }

  package func firstSetCount(_ kind: RankKind) -> Int {
    lookup.firstSetCount(kind)
  }

  /// Whether the archive has the page this path names.
  package func contains(_ path: ArchivePath) -> Bool {
    switch path {
    case .show:
      lookup.showMap[path] != nil
    case .venue:
      lookup.venueMap[path] != nil
    case .artist:
      lookup.artistMap[path] != nil
    case .year:
      lookup.annumShows[path] != nil
    }
  }

  public func digest(annum: Annum) -> AnnumDigest? {
    lookup.annumDigest(annum: annum)
  }

  public func digest(artist: ArchivePath) -> ArtistDigest? {
    lookup.artistDigest(id: artist)
  }

  public func digest(venue: ArchivePath) -> VenueDigest? {
    lookup.venueDigest(id: venue)
  }

  public func digest(show: ArchivePath) -> ShowDigest? {
    lookup.showDigest(showId: show)
  }

  public func venueIDs() -> [(ArchivePath, Venue)] {
    lookup.venueMap.map { ($0, $1) }
  }

  public func artistIDs() -> [(ArchivePath, Artist)] {
    lookup.artistMap.map { ($0, $1) }
  }

  public func shows() -> [Show] {
    Array(lookup.showMap.values)
  }

  public func showIDs() -> Set<ArchivePath> {
    Set(lookup.showMap.keys)
  }

  package func artists(venueID: ArchivePath) -> Set<ArchivePath> {
    lookup.artists(venueID: venueID)
  }

  public func shows(artistID: ArchivePath) -> Set<ArchivePath> {
    lookup.shows(artistID: artistID)
  }

  public func shows(venueID: ArchivePath) -> Set<ArchivePath> {
    lookup.shows(venueID: venueID)
  }

  package func rankedArtist(id: ArchivePath) -> RankedArchiveItem? {
    lookup.artistMap[id]?.rankedArchiveItem(id: id, lookup.rankDigest(artist: id))
  }

  package func rankedVenue(id: ArchivePath) -> RankedArchiveItem? {
    lookup.venueMap[id]?.rankedArchiveItem(id: id, lookup.rankDigest(venue: id))
  }

  package var statisticsData:
    (showsCount: Int, venueCount: Int, artistCount: Int, dates: [Date], states: [String: Int])
  {
    (
      lookup.showMap.count,
      lookup.venueMap.count,
      lookup.artistMap.count,
      lookup.showMap.values.map { $0.date }.knownDates,
      lookup.venueMap.flatMap { (id, venue) in
        Array(repeating: venue.location, count: self.shows(venueID: id).count)
      }.stateCounts
    )
  }

  /// The statistics of just these venues and their shows.
  package func statisticsData(venueIDs: any Collection<ArchivePath>)
    -> (showsCount: Int, venueCount: Int, artistCount: Int, dates: [Date], states: [String: Int])
  {
    let venues = venueIDs.compactMap { id in lookup.venueMap[id].map { (id, $0) } }
    let showIDs = Set(venues.flatMap { shows(venueID: $0.0) })
    return (
      showIDs.count,
      venues.count,
      Set(venues.flatMap { artists(venueID: $0.0) }).count,
      showIDs.compactMap { lookup.showMap[$0]?.date }.knownDates,
      venues.flatMap { (id, venue) in
        Array(repeating: venue.location, count: self.shows(venueID: id).count)
      }.stateCounts
    )
  }

  public var timestamp: Date {
    lookup.timestamp
  }
}
