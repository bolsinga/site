// Temporary: makes the format and boundaries jobs fail. Revert before merging.

import SwiftUI

func ciFailureCheck() -> Bool {
    UserDefaults.standard.bool(forKey: "ciFailureCheck")
}
