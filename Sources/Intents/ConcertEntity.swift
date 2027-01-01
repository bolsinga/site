//
//  ConcertEntity.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/12/25.
//

import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation
import SiteCore

struct ConcertEntity: AppEntity {
  static var typeDisplayRepresentation: TypeDisplayRepresentation {
    TypeDisplayRepresentation(
      name: LocalizedStringResource("Concert", table: "AppIntents"),
      numericFormat: LocalizedStringResource(
        "\(placeholder: .int) Concert(s)", table: "AppIntents"),
      synonyms: [LocalizedStringResource("Show", table: "AppIntents")]
    )
  }

  static let defaultQuery = ConcertEntityQuery()

  var id: EntityPath
  /// The message in-app sharing sends, for passing the entity on as text.
  let sharedText: String
  var title: String
  var subtitle: String

  @Property(title: "URL", description: "The concert's page on the website of the archive.")
  var url: URL

  // Plain stored values, for matching a search string.
  let venueID: ArchivePath
  let artistIDs: [ArchivePath]
  let venueName: String
  let artistNames: [String]

  // The venue and artists are linked entities, made only when asked for.
  @DeferredProperty(title: "Venue", description: "The venue where the concert was.")
  var venue: VenueEntity? {
    get async { await EntityVault.vault()?.venueEntity(for: venueID) }
  }

  @DeferredProperty(title: "Artists", description: "The artists who played the concert.")
  var artists: [ArtistEntity] {
    get async {
      guard let vault = await EntityVault.vault() else { return [] }
      return artistIDs.compactMap { vault.artistEntity(for: $0) }
    }
  }

  // The parts of the date, as a date can be partial. A part that is not known is 0.
  @Property(title: "Year", description: "The year of the concert, or 0 when unknown.")
  var year: Int

  @Property(
    title: "Month", description: "The month of the concert, from 1 to 12, or 0 when unknown.")
  var month: Int

  @Property(
    title: "Day of Month", description: "The day of the month of the concert, or 0 when unknown.")
  var dayOfMonth: Int

  // The date when every part is known, so a sort follows the calendar. It is the distant past if not.
  @Property(
    title: "Date",
    description: "The date of the concert, or the distant past when any part of it is unknown.")
  var date: Date

  @Property(
    title: "Unknown Date", description: "Whether any part of the concert's date is unknown.")
  var isDateUnknown: Bool

  @Property(title: "Artist Count", description: "How many artists played the concert.")
  var artistCount: Int

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(
      title: "\(title)", subtitle: "\(subtitle)",
      image: .init(systemName: "person.and.background.dotted"))
  }

  init(digest: ShowDigest, url: URL) {
    // The plain values first, as setting a property wrapper uses self.
    self.id = EntityPath(digest.id)
    self.sharedText = digest.message
    self.title = digest.performers.map { $0.name }.formatted(.list(type: .and, width: .narrow))
    self.subtitle = "\(digest.venue) - \(digest.date.formatted())"
    self.venueID = digest.venueID
    self.artistIDs = digest.performers.map { $0.id }
    self.venueName = digest.venue
    self.artistNames = digest.performers.map { $0.name }

    self.url = url
    self.year = digest.date.year ?? 0
    self.month = digest.date.month ?? 0
    self.dayOfMonth = digest.date.day ?? 0
    self.isDateUnknown = digest.date.isPartiallyUnknown
    self.date = digest.date.isPartiallyUnknown ? .distantPast : digest.date.date ?? .distantPast
    self.artistCount = digest.performers.count
  }
}

extension ConcertEntity: URLRepresentableEntity {
  static var urlRepresentation: URLRepresentation {
    "\(\.$url)"
  }
}

extension ConcertEntity: Transferable {
  static var transferRepresentation: some TransferRepresentation {
    ProxyRepresentation { $0.sharedText }
  }
}

#if !os(tvOS)
  extension ConcertEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
      let attributes = defaultAttributeSet
      attributes.contentURL = url
      attributes.keywords = artistNames + [venueName]
      return attributes
    }
  }
#endif
