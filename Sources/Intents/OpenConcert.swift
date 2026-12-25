//
//  OpenConcert.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/12/25.
//

import AppIntents
import Foundation
import SiteCore

struct OpenConcert: OpenIntent, URLRepresentableIntent {
  static let title = LocalizedStringResource("Open Concert")

  static let description = IntentDescription(
    "Opens a concert's page in the app, with its artists and venue.")

  static var parameterSummary: some ParameterSummary {
    Summary("Open \(\.$target)")
  }

  @Parameter(title: "Concert", description: "The concert to open.")
  var target: ConcertEntity

  init() {}

  init(target: ConcertEntity) {
    self.target = target
  }
}
