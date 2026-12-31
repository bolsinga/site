//
//  VenueDigest+RestorableActivity.swift
//
//
//  Created by Greg Bolsinga on 6/21/23.
//

import Foundation

extension VenueDigest {
  package var restorableActivity: RestorableActivity {
    RestorableActivity(
      id: id, title: name,
      searchDescription: String(localized: "See Shows At This Venue", bundle: #bundle))
  }
}
