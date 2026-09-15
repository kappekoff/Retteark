//
//  NumericTextField.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 03/08/2022.
//

import SwiftUI

public extension String {
    func numericValue(allowDecimalSeparator: Bool) -> String {
        var hasFoundDecimal = false
        return self.filter {
            if $0.isWholeNumber {
                return true
            } else if allowDecimalSeparator && String($0) == (".") {
                defer { hasFoundDecimal = true }
                return !hasFoundDecimal
            }
            return false
        }
    }
}

public struct NumericTextField: View {

    @Binding private var number: Double?
    @State private var string: String
    private let isDecimalAllowed: Bool

    private let title: String
    private let onEditingChanged: (Bool) -> Void
    private let onCommit: () -> Void

    public init(_ titleKey: String, number: Binding<Double?>, isDecimalAllowed: Bool, onEditingChanged: @escaping (Bool) -> Void = { _ in }, onCommit: @escaping () -> Void = {}) {
        _number = number
        if let number = number.wrappedValue, let string = NumberFormatter.formatter.string(from: number as NSNumber) {
            _string = State(initialValue: string)
        } else {
            _string = State(initialValue: "")
        }
        self.isDecimalAllowed = isDecimalAllowed
        title = titleKey
        self.onEditingChanged = onEditingChanged
        self.onCommit = onCommit
    }

    public var body: some View {
        return TextField(title, text: $string, onEditingChanged: onEditingChanged, onCommit: onCommit)
            .onChange(of: string) {
                numberChanged(newValue: string)
            }
            .textFieldStyle(.plain)
            .background(.clear)
            .onChange(of: number) { _, nyVerdi in
                let formatertString: String
                if let nyVerdi, let formatert = NumberFormatter.formatter.string(from: nyVerdi as NSNumber) {
                    formatertString = formatert
                } else {
                    formatertString = ""
                }
                if formatertString != string {
                    string = formatertString
                }
            }
        
    }
    private func numberChanged(newValue: String) {
        let numeric = newValue.numericValue(allowDecimalSeparator: isDecimalAllowed)
        if newValue != numeric {
            string = numeric
        }
        number = NumberFormatter.formatter.number(from: string) as? Double
        
    }
}
