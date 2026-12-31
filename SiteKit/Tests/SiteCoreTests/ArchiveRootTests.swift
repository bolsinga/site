//
//  ArchiveRootTests.swift
//  site
//

import Foundation
import Testing

@testable import SiteCore

struct ArchiveRootTests {
  @Test func showsAreInTheArchiveJSON() {
    #expect(URL.archiveShows == "https://www.bolsinga.com/json/shows.json")
  }
}
