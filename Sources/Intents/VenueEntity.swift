//
//  VenueEntity.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/10/25.
//

import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation
import SiteCore

struct VenueEntity: AppEntity {
  static var typeDisplayRepresentation: TypeDisplayRepresentation {
    TypeDisplayRepresentation(
      name: LocalizedStringResource("Venue", table: "AppIntents"),
      numericFormat: LocalizedStringResource("\(placeholder: .int) Venue(s)", table: "AppIntents"),
      synonyms: [LocalizedStringResource("Club", table: "AppIntents")]
    )
  }

  static let defaultQuery = VenueEntityQuery()

  var id: EntityPath
  /// The message in-app sharing sends, for passing the entity on as text.
  let sharedText: String
  var address: String

  @Property(title: "URL", description: "The venue's page on the website of the archive.")
  var url: URL

  @Property(title: "Name", description: "The venue's name.")
  var name: String

  @Property(title: "City", description: "The city the venue is in.")
  var city: String

  @Property(title: "State", description: "The state or region the venue is in.")
  var state: String

  @Property(title: "Show Count", description: "How many concerts in the archive were at the venue.")
  var showCount: Int

  @Property(title: "Artist Count", description: "How many different artists played the venue.")
  var artistCount: Int

  @Property(
    title: "Name Or Related Names",
    description: "The names of venues related to this one in the archive.")
  var related: [String]

  // The concerts are linked entities, made only when asked for.
  @DeferredProperty(title: "Concerts", description: "The concerts in the archive at the venue.")
  var concerts: [ConcertEntity] {
    get async { await EntityVault.vault()?.concertEntities(venueID: id.path) ?? [] }
  }

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(
      title: "\(name)", subtitle: "\(address)", image: .init(systemName: "music.note.house"))
  }

  init(digest: VenueDigest, url: URL) {
    self.id = EntityPath(digest.id)
    self.sharedText = digest.message
    let location = digest.location
    self.address = location.formatted(.oneLineNoURL)

    self.url = url
    self.name = digest.name
    self.city = location.city
    self.state = location.state
    self.showCount = digest.shows.count
    self.artistCount = Array(digest.shows.flatMap { $0.performers }.uniqued()).count
    self.related = digest.related.map { $0.name }
  }
}

extension VenueEntity: URLRepresentableEntity {
  static var urlRepresentation: URLRepresentation {
    "\(\.$url)"
  }
}

extension VenueEntity: Transferable {
  static var transferRepresentation: some TransferRepresentation {
    ProxyRepresentation { $0.sharedText }
  }
}

#if !os(tvOS)
  extension VenueEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
      let attributes = defaultAttributeSet
      attributes.contentURL = url
      attributes.alternateNames = related
      attributes.city = city
      attributes.stateOrProvince = state
      attributes.namedLocation = address
      attributes.keywords = [city, state, "\(city), \(state)", address] + related
      attributes.contentDescription = address
      return attributes
    }
  }
#endif

extension VenueEntity: Equatable {
  static func == (lhs: VenueEntity, rhs: VenueEntity) -> Bool { lhs.id == rhs.id }
}
