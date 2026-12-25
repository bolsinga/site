//
//  OpenVenue.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/10/25.
//

import AppIntents
import Foundation
import SiteCore

struct OpenVenue: OpenIntent, URLRepresentableIntent {
  static let title = LocalizedStringResource("Open Venue")

  static let description = IntentDescription("Opens a venue's page in the app, with its concerts.")

  static var parameterSummary: some ParameterSummary {
    Summary("Open \(\.$target)")
  }

  @Parameter(title: "Venue", description: "The venue to open.")
  var target: VenueEntity
}
