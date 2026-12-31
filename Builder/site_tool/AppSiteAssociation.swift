//
//  AppSiteAssociation.swift
//  site_tool
//
//  Created by Greg Bolsinga on 12/25/26.
//

import Foundation
import SiteCore

/// The apple-app-site-association file web_generator installs on the website.
struct AppSiteAssociation: Codable, Equatable {
  struct AppLinks: Codable, Equatable {
    struct Detail: Codable, Equatable {
      struct Component: Codable, Equatable {
        enum CodingKeys: String, CodingKey {
          case path = "/"
        }

        let path: String
      }

      let appIDs: [String]
      let components: [Component]
    }

    let details: [Detail]
  }

  struct AppClips: Codable, Equatable {
    let apps: [String]
  }

  let applinks: AppLinks
  let appclips: AppClips

  /// The website pages the app opens as universal links: any artist, show or venue.
  static let components: [AppLinks.Detail.Component] = [
    ArchivePath.artist("*"), .show("*"), .venue("*"),
  ].map { .init(path: $0.formatted(ArchivePath.FormatStyle(.urlPath))) }

  /// SiteApp's bundle identifier, which the website's links open.
  static let bundleID = "gdb.SiteApp"

  /// `appID` is the app's `<team>.<bundleID>`; its App Clip is `<appID>.Clip`.
  init(appID: String) {
    self.applinks = AppLinks(details: [.init(appIDs: [appID], components: Self.components)])
    self.appclips = AppClips(apps: ["\(appID).Clip"])
  }

  init(teamID: String) {
    self.init(appID: "\(teamID).\(Self.bundleID)")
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
