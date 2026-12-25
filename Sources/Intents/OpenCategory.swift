//
//  OpenCategory.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 9/7/25.
//

import AppIntents
import Foundation

struct OpenCategory: OpenIntent, URLRepresentableIntent {
  static let title = LocalizedStringResource("Open Category")

  static let description = IntentDescription(
    "Opens a section of the app: Today, Shows, Venues or Artists.")

  static var parameterSummary: some ParameterSummary {
    Summary("Open \(\.$target)")
  }

  @Parameter(title: "Category", description: "The section to open.")
  var target: CategoryEnum
}
