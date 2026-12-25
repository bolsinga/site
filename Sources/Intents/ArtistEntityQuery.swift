//
//  ArtistEntityQuery.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/11/25.
//

import Algorithms
@preconcurrency import AppIntents
import CoreSpotlight
import Foundation
import SiteCore
import os

extension Logger {
  fileprivate static let artistQuery = Logger(category: "artistQuery")
}

struct ArtistEntityQuery: EntityQuery {
  func entities(for identifiers: [ArtistEntity.ID]) async throws -> [ArtistEntity] {
    Logger.artistQuery.log("Identifiers: \(identifiers)")

    let vault = try await provider.vault()
    return identifiers.reduce(into: [ArtistEntity]()) { partialResult, id in
      guard let entity = vault.artistEntity(for: id.path) else { return }
      partialResult.append(entity)
    }
  }

  func suggestedEntities() async throws -> [ArtistEntity] {
    Logger.artistQuery.log("Suggested")

    let ids = try await provider.vault().artistIDs(on: Date.now.dayOfLeapYear, orRecentCount: 5)

    return try await entities(for: ids.reversed().map(EntityPath.init))
  }

  @Dependency
  private var provider: VaultProvider
}

extension ArtistEntityQuery: EntityStringQuery {
  func entities(matching string: String) async throws -> [ArtistEntity] {
    Logger.artistQuery.log("Matching: \(string)")

    return try await provider.vault().artistEntities(matchingName: string)
  }
}

extension ArtistEntityQuery: EntityPropertyQuery {
  typealias ComparatorMappingType = Predicate<ArtistEntity>

  static let properties = QueryProperties {
    Property(\ArtistEntity.$name) {
      ContainsComparator { searchValue in
        #Predicate<ArtistEntity> { $0.name.localizedStandardContains(searchValue) }
      }
      EqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.name == searchValue }
      }
      NotEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.name != searchValue }
      }
    }

    Property(\ArtistEntity.$showCount) {
      LessThanOrEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.showCount <= searchValue }
      }
      GreaterThanOrEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.showCount >= searchValue }
      }
      EqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.showCount == searchValue }
      }
      NotEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.showCount != searchValue }
      }
    }

    Property(\ArtistEntity.$venueCount) {
      LessThanOrEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.venueCount <= searchValue }
      }
      GreaterThanOrEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.venueCount >= searchValue }
      }
      EqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.venueCount == searchValue }
      }
      NotEqualToComparator { searchValue in
        #Predicate<ArtistEntity> { $0.venueCount != searchValue }
      }
    }

    Property(\ArtistEntity.$related) {
      ContainsComparator { searchValue in
        #Predicate<ArtistEntity> {
          $0.name.localizedStandardContains(searchValue)
            || !$0.related.filter { $0.localizedStandardContains(searchValue) }.isEmpty
        }
      }
    }
  }

  static let sortingOptions = SortingOptions {
    SortableBy(\ArtistEntity.$name)
    SortableBy(\ArtistEntity.$showCount)
    SortableBy(\ArtistEntity.$venueCount)
  }

  static var findIntentDescription: IntentDescription? {
    IntentDescription(
      "Search for Artists from Concerts based on complex criteria.",
      categoryName: "Discover",
      searchKeywords: ["artist", "band", "performer"],
      resultValueName: "Artists")
  }

  func entities(
    matching comparators: [Predicate<ArtistEntity>], mode: ComparatorMode,
    sortedBy: [EntityQuerySort<ArtistEntity>], limit: Int?
  ) async throws -> [ArtistEntity] {
    Logger.artistQuery.log("Predicate")

    var matchedEntities = try await entities(matching: comparators, mode: mode)

    for sortOperation in sortedBy {
      switch sortOperation.by {
      case \.$name:
        matchedEntities.sort(
          using: KeyPathComparator(\ArtistEntity.name, order: sortOperation.order.sortOrder))
      case \.$showCount:
        matchedEntities.sort(
          using: KeyPathComparator(\ArtistEntity.showCount, order: sortOperation.order.sortOrder))
      case \.$venueCount:
        matchedEntities.sort(
          using: KeyPathComparator(\ArtistEntity.venueCount, order: sortOperation.order.sortOrder))
      default:
        break
      }
    }

    if let limit, matchedEntities.count > limit {
      matchedEntities.removeLast(matchedEntities.count - limit)
    }

    return matchedEntities
  }

  private func entities(matching comparators: [Predicate<ArtistEntity>], mode: ComparatorMode)
    async throws -> [ArtistEntity]
  {
    try await provider.catalog().artists.compactMap { entity in
      var includeAsResult = mode == .and ? true : false
      let earlyBreakCondition = includeAsResult
      for comparator in comparators {
        guard includeAsResult == earlyBreakCondition else {
          break
        }

        includeAsResult = try comparator.evaluate(entity)
      }

      return includeAsResult ? entity : nil
    }
  }
}

#if !os(tvOS)
  extension ArtistEntityQuery: IndexedEntityQuery {
    func reindexEntities(
      for identifiers: [ArtistEntity.ID], indexDescription: CSSearchableIndexDescription
    ) async throws {
      Logger.artistQuery.log(
        "Reindex: \(identifiers.count, privacy: .public) \(String(describing: indexDescription), privacy: .public)"
      )
      try await provider.vault().reindexArtistsForSpotlight(ids: identifiers)
    }

    func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {
      Logger.artistQuery.log(
        "Reindex all: \(String(describing: indexDescription), privacy: .public)")
      try await provider.vault().indexForSpotlight(force: true)
    }
  }
#endif
