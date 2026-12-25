//
//  ConcertsSnippetIntent.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/25/26.
//

import AppIntents
import Foundation
import SwiftUI
import Synchronization

/// The list of found concerts, a page at a time, each opening its page when tapped.
struct ConcertsSnippetIntent: SnippetIntent {
  static let title = LocalizedStringResource("Concerts")

  static let isDiscoverable = false

  static let pageSize = 6

  /// The page each snippet shows, kept while the system keeps the app running for it.
  static let pages = Mutex<[String: Int]>([:])

  @Parameter(title: "Concerts")
  var concerts: [ConcertEntity]

  @Parameter(title: "Snippet")
  var snippetID: String

  init() {}

  init(concerts: [ConcertEntity]) {
    self.concerts = concerts
    self.snippetID = UUID().uuidString
  }

  func perform() async throws -> some IntentResult & ShowsSnippetView {
    let pageCount = max((concerts.count + Self.pageSize - 1) / Self.pageSize, 1)
    let page = min(Self.pages.withLock { $0[snippetID] } ?? 0, pageCount - 1)
    return .result(
      view: ConcertsSnippetView(
        concerts: Array(concerts.dropFirst(page * Self.pageSize).prefix(Self.pageSize)),
        snippetID: snippetID, page: page, pageCount: pageCount))
  }
}

private struct ConcertsSnippetView: View {
  let concerts: [ConcertEntity]
  let snippetID: String
  let page: Int
  let pageCount: Int

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      ForEach(concerts) { concert in
        Button(intent: OpenConcert(target: concert)) {
          VStack(alignment: .leading) {
            Text(concert.title).font(.headline).lineLimit(1)
            Text(concert.subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }
      if pageCount > 1 {
        HStack {
          Button(intent: ShowConcertsPage(snippetID: snippetID, page: page - 1)) {
            Label("Previous", systemImage: "chevron.left")
          }
          .disabled(page == 0)
          Spacer()
          Text("Page \(page + 1) of \(pageCount)")
            .font(.footnote)
            .foregroundStyle(.secondary)
          Spacer()
          Button(intent: ShowConcertsPage(snippetID: snippetID, page: page + 1)) {
            Label("Next", systemImage: "chevron.right")
          }
          .disabled(page == pageCount - 1)
        }
        .labelStyle(.iconOnly)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
  }
}
