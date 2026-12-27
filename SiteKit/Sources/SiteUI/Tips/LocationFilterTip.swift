//
//  LocationFilterTip.swift
//  site
//
//  Created by Greg Bolsinga on 12/26/26.
//

import SwiftUI
import TipKit

package struct LocationFilterTip: Tip {
  static let filterableAppeared = Event(id: "filterableAppeared")

  package init() {}

  package var title: Text {
    Text("Filter Nearby", bundle: #bundle)
  }

  package var message: Text? {
    Text(
      "Use the location button to show only the shows near you, or in a city you choose.",
      bundle: #bundle)
  }

  package var image: Image? {
    Image(systemName: "location.circle")
  }

  package var rules: [Rule] {
    #Rule(Self.filterableAppeared) { $0.donations.count >= 3 }
  }
}
