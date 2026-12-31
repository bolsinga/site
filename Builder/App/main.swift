//
//  main.swift
//  Builder
//
//  Created by Greg Bolsinga on 12/31/26.
//

import ArgumentParser
import Foundation

#if os(macOS)
  if CommandLine.isTool {
    await Program.asyncMain()
  } else {
    SiteBuilder.main()
  }
#else
  SiteBuilder.main()
#endif
