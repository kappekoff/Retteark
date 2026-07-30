//
//  numberformatter.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 28/07/2026.
//

import Foundation

extension NumberFormatter {
    static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.decimalSeparator = "."
        formatter.groupingSeparator = ""
        return formatter
    }()
}
