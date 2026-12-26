//
//  ArtistDigest+RestorableActivity.swift
//
//
//  Created by Greg Bolsinga on 6/21/23.
//

import Foundation

extension ArtistDigest {
  package var restorableActivity: RestorableActivity {
    RestorableActivity(id: id) { userActivity, _ in
      userActivity.isEligibleForHandoff = true

      userActivity.isEligibleForSearch = true
      userActivity.title = self.name
      userActivity.addSearchableContent(
        description: String(localized: "See Shows With This Artist", bundle: #bundle))
    }
  }
}
