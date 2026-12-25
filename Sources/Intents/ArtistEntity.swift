//
//  ArtistEntity.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/11/25.
//

import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation
import SiteCore

struct ArtistEntity: AppEntity {
  static var typeDisplayRepresentation: TypeDisplayRepresentation {
    TypeDisplayRepresentation(
      name: LocalizedStringResource("Artist", table: "AppIntents"),
      numericFormat: LocalizedStringResource("\(placeholder: .int) Artist(s)", table: "AppIntents"),
      synonyms: [
        LocalizedStringResource("Performer", table: "AppIntents"),
        LocalizedStringResource("Band", table: "AppIntents"),
      ]
    )
  }

  static let defaultQuery = ArtistEntityQuery()

  var id: EntityPath
  /// The message in-app sharing sends, for passing the entity on as text.
  let sharedText: String

  @Property(title: "URL")
  var url: URL

  @Property(title: "Name")
  var name: String

  @Property(title: "Show Count")
  var showCount: Int

  @Property(title: "Venue Count")
  var venueCount: Int

  @Property(
    title: "Name Or Related Names")
  var related: [String]

  // The concerts are linked entities, made only when asked for.
  @DeferredProperty(
    title: "Concerts")
  var concerts: [ConcertEntity] {
    get async { await EntityVault.vault()?.concertEntities(artistID: id.path) ?? [] }
  }

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(
      title: "\(name)", image: .init(systemName: "person.and.background.dotted"))
  }

  init(digest: ArtistDigest, url: URL) {
    self.id = EntityPath(digest.id)
    self.sharedText = digest.message
    self.url = url
    self.name = digest.name
    self.showCount = digest.shows.count
    self.venueCount = Array(digest.shows.map { $0.venue }.uniqued()).count
    self.related = digest.related.map { $0.name }
  }
}

extension ArtistEntity: URLRepresentableEntity {
  static var urlRepresentation: URLRepresentation {
    "\(\.$url)"
  }
}

extension ArtistEntity: Transferable {
  static var transferRepresentation: some TransferRepresentation {
    ProxyRepresentation { $0.sharedText }
  }
}

#if !os(tvOS)
  extension ArtistEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
      let attributes = defaultAttributeSet
      attributes.contentURL = url
      attributes.alternateNames = related
      attributes.keywords = related
      return attributes
    }
  }
#endif

extension ArtistEntity: Equatable {
  static func == (lhs: ArtistEntity, rhs: ArtistEntity) -> Bool { lhs.id == rhs.id }
}
