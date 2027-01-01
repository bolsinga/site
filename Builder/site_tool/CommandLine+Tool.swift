//
//  CommandLine+Tool.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/31/26.
//

import Foundation

extension CommandLine {
  /// Whether the app was launched to run a command rather than show its windows.
  static var isTool: Bool {
    arguments.count > 1 && !arguments[1].contains("NSTreatUnknownArgumentsAsOpen")
  }
}
