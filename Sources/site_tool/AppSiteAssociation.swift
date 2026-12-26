//
//  AppSiteAssociation.swift
//  site_tool
//
//  Created by Greg Bolsinga on 12/25/26.
//

import Foundation

/// The apple-app-site-association file web_generator installs on the website.
struct AppSiteAssociation: Codable, Equatable {
  struct AppLinks: Codable, Equatable {
    struct Detail: Codable, Equatable {
      struct Component: Codable, Equatable {
        enum CodingKeys: String, CodingKey {
          case path = "/"
          case comment
        }

        let path: String
        let comment: String
      }

      let appIDs: [String]
      let components: [Component]
    }

    let details: [Detail]
  }

  let applinks: AppLinks

  /// The website paths the app opens as universal links.
  static let components: [AppLinks.Detail.Component] = [
    .init(path: "/bands/*", comment: "Allows artists."),
    .init(path: "/dates/*", comment: "Allows shows and today."),
    .init(path: "/venues/*", comment: "Allows venues."),
    .init(path: "/stats.html", comment: "Allows Stats."),
    .init(path: "/settings.html", comment: "Allows Settings."),
    .init(path: "/search.html", comment: "Allows Search."),
  ]

  /// `appID` is the app's `<team>.<bundleID>`.
  init(appID: String) {
    self.applinks = AppLinks(details: [.init(appIDs: [appID], components: Self.components)])
  }

  func json() throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    guard let value = String(data: try encoder.encode(self), encoding: .utf8) else {
      throw OutputEncodingError(subject: "associated domains")
    }
    return value
  }
}
