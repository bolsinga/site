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

  private var signedTeamID: String? {
    var code: SecCode?
    var staticCode: SecStaticCode?
    var information: CFDictionary?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
      SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
      SecCodeCopySigningInformation(
        staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &information)
        == errSecSuccess
    else { return nil }
    return (information as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
  }

  func run() async throws {
    guard let teamID = signedTeamID else {
      throw ValidationError("The app isn't signed by a team.")
    }
    print(try AppSiteAssociation(teamID: teamID).json())
  }
}
