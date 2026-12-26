//
//  AssociatedDomainsCommand.swift
//  site
//
//  Created by Greg Bolsinga on 6/11/23.
//

import ArgumentParser
import Foundation
import Security

struct AssociatedDomainsCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "associatedDomains",
    abstract: "Output the associated domains file for site."
  )

  private var signedAppID: String? {
    guard let task = SecTaskCreateFromSelf(nil) else { return nil }
    return SecTaskCopyValueForEntitlement(task, "com.apple.application-identifier" as CFString, nil)
      as? String
  }

  func run() async throws {
    guard let appID = signedAppID else {
      throw ValidationError("The app isn't signed with an application identifier.")
    }
    print(try AppSiteAssociation(appID: appID).json())
  }
}
