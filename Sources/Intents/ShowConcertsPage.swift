//
//  ShowConcertsPage.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/25/26.
//

import AppIntents
import Foundation
import Synchronization

/// Turns a concerts snippet to a page.
struct ShowConcertsPage: AppIntent {
  static let title = LocalizedStringResource("Show Concerts Page")

  static let isDiscoverable = false

  static let supportedModes: IntentModes = .background

  @Parameter(title: "Snippet")
  var snippetID: String

  @Parameter(title: "Page")
  var page: Int

  init() {}

  init(snippetID: String, page: Int) {
    self.snippetID = snippetID
    self.page = page
  }

  func perform() async throws -> some IntentResult {
    ConcertsSnippetIntent.pages.withLock { $0[snippetID] = page }
    return .result()
  }
}
