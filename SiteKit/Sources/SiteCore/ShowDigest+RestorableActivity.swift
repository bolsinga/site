//
//  ShowDigest+RestorableActivity.swift
//
//
//  Created by Greg Bolsinga on 6/21/23.
//

import Foundation

extension ShowDigest {
  package var restorableActivity: RestorableActivity {
    RestorableActivity(id: id) { userActivity, _ in
      userActivity.isEligibleForHandoff = true

      userActivity.isEligibleForSearch = true
      userActivity.title = self.formatted(.headlinerAndVenue)
      userActivity.addSearchableContent(
        description: String(localized: "See More About This Show", bundle: #bundle))
    }
  }
}
