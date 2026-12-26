//
//  ShowDigest+RestorableActivity.swift
//
//
//  Created by Greg Bolsinga on 6/21/23.
//

import Foundation

extension ShowDigest {
  package var restorableActivity: RestorableActivity {
    RestorableActivity(
      id: id, title: formatted(.headlinerAndVenue),
      searchDescription: String(localized: "See More About This Show", bundle: #bundle))
  }
}
