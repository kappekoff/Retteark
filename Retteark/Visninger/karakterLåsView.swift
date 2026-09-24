//
//  karakterLåsView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 01/09/2025.
//

import SwiftUI
import SQLiteData

struct karakterLa_sView: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var pvm: PrøveViewModel
    var høyde: CGFloat = 50
    var bredde: CGFloat = 75
    var deltaker: Deltakere
    var indeks: Int
    @Binding var låstKarakter: Bool
    
    
    var body: some View {
        Button(action: {
            Task {
                låstKarakter.toggle()
                await pvm.låsKarakarakterForDeltaker(nyVerdi: låstKarakter, deltaker: deltaker)
            }
        }, label: {
            Image(systemName: låstKarakter ? "lock.fill" : "lock.open.fill")
        })
        .font(.title3)
        .fontWeight(.bold)
        .frame(width: bredde, height: høyde)
        .border(.black)
        .background(indeks % 2 == 1 ? Color.background:.orange)
        .multilineTextAlignment(.center)
        .onAppear {
            låstKarakter = deltaker.låstKarakter
        }

    }
}
