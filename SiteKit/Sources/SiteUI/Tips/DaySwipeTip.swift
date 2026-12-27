//
//  DaySwipeTip.swift
//  site
//
//  Created by Greg Bolsinga on 12/26/26.
//

import SwiftUI
import TipKit

package struct DaySwipeTip: Tip {
  static let todayAppeared = Event(id: "todayAppeared")

  package init() {}

  package var title: Text {
    Text("Swipe Between Days", bundle: #bundle)
  }

  package var message: Text? {
    Text("Swipe left or right to see the shows on the days before and after.", bundle: #bundle)
  }

  package var image: Image? {
    Image(systemName: "hand.draw")
  }

  package var rules: [Rule] {
    #Rule(Self.todayAppeared) { $0.donations.count >= 2 }
  }
}
