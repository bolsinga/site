//
//  BuilderLaunchModeTests.swift
//  Builder
//
//  Created by Greg Bolsinga on 12/31/26.
//

import Testing

@testable import Builder

struct BuilderLaunchModeTests {
  /// The Builder scheme's test action sets the key. A test run without it starts Builder's own work.
  @Test func theHostOfTheseTestsIsQuiet() {
    #expect(LaunchMode() == .quiet)
  }
}
