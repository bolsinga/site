//
//  AppSiteAssociationTests.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/25/26.
//

#if os(macOS)
  import Foundation
  import Testing

  @testable import Builder

  struct AppSiteAssociationTests {
    private let association = AppSiteAssociation(appID: "TEAM.gdb.SiteApp")

    private func object(_ association: AppSiteAssociation) throws -> [String: Any] {
      let data = try #require(try association.json().data(using: .utf8))
      return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func appLinksNameTheAppAndItsPaths() throws {
      let applinks = try #require(try object(association)["applinks"] as? [String: Any])
      let details = try #require(applinks["details"] as? [[String: Any]])
      #expect(details.count == 1)
      #expect(details.first?["appIDs"] as? [String] == ["TEAM.gdb.SiteApp"])
      let components = try #require(details.first?["components"] as? [[String: String]])
      #expect(
        components.map { $0["/"] } == [
          "/bands/*.html", "/dates/*.html", "/venues/*.html",
        ])
    }

    @Test func appClipsAreTheAppIDWithClip() throws {
      let appclips = try #require(try object(association)["appclips"] as? [String: Any])
      #expect(appclips["apps"] as? [String] == ["TEAM.gdb.SiteApp.Clip"])
    }

    @Test func theTeamIDNamesSiteApp() {
      #expect(AppSiteAssociation(teamID: "TEAM") == association)
    }

    @Test func slashesAreNotEscaped() throws {
      let json = try association.json()
      #expect(json.contains("\"/bands/*.html\""))
      #expect(!json.contains("\\/"))
    }
  }
#endif
