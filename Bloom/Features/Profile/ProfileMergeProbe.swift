//
//  ProfileMergeProbe.swift
//  Bloom
//

import CoreGraphics
import Foundation

#if DEBUG
    /// DEBUG probe: `-ProfileMerge 0.5` pretends the screen is scrolled half way, so a screenshot
    /// can show the merge without a real scroll gesture.
    enum ProfileMergeProbe {
        static var forcedProgress: CGFloat? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-ProfileMerge"),
                  arguments.indices.contains(index + 1),
                  let value = Double(arguments[index + 1])
            else {
                return nil
            }
            return CGFloat(min(max(value, 0), 1))
        }
    }
#endif
