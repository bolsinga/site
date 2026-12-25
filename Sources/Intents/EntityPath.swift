//
//  EntityPath.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 10/25/26.
//

import AppIntents
import SiteCore

/// The identifier of an entity: the path of its archive item, as the system saves it.
struct EntityPath: EntityIdentifierConvertible, Hashable, Sendable {
  let path: ArchivePath

  init(_ path: ArchivePath) {
    self.path = path
  }

  var entityIdentifierString: String {
    path.formatted(.rawID)
  }

  static func entityIdentifier(for entityIdentifierString: String) -> EntityPath? {
    (try? ArchivePath(raw: entityIdentifierString)).map(EntityPath.init)
  }
}

extension EntityPath: Codable {
  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(entityIdentifierString)
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    let string = try container.decode(String.self)
    guard let path = Self.entityIdentifier(for: string) else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "Not an entity identifier: \(string)")
    }
    self = path
  }
}
