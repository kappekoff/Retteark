//
//  navigationspiltviewvisability.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 10/08/2026.
//

import SwiftUI

extension NavigationSplitViewVisibility: @retroactive Hashable {
    
    public func hash(into hasher: inout Hasher) {
        switch self {
        case .all:
            hasher.combine(0)
        case .doubleColumn:
            hasher.combine(1)
        case .automatic:
            hasher.combine(2)
        case .detailOnly:
            hasher.combine(3)
        default:
            hasher.combine(4)
        }
    }
}
