//
//  TodaySiriTip.swift
//  site
//
//  Created by Greg Bolsinga on 12/24/26.
//

import AppIntents
import SwiftUI

struct TodaySiriTip: View {
  @Environment(\.appHooks) private var appHooks
  @AppStorage("today.tip") private var isVisible = true

  var body: some View {
    #if os(iOS)
      if let intent = appHooks.todayShortcut, isVisible {
        SiriTipView(intent: intent, isVisible: $isVisible)
      }
    #endif
  }
}
