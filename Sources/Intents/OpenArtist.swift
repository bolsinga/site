//
//  OpenArtist.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/11/25.
//

import AppIntents
import Foundation
import SiteCore

struct OpenArtist: OpenIntent, URLRepresentableIntent {
  static let title = LocalizedStringResource("Open Artist")

  static let description = IntentDescription(
    "Opens an artist's page in the app, with their concerts.")

  static var parameterSummary: some ParameterSummary {
    Summary("Open \(\.$target)")
  }

  @Parameter(title: "Artist", description: "The artist to open.")
  var target: ArtistEntity
}
