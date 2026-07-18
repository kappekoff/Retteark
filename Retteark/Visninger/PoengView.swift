//
//  PoengView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 30/07/2022.
//

import SwiftUI
import SQLiteData

struct PoengView: View {

    var deltaker: Deltakere
    var oppgave: Oppgaver

    @Binding var pvm: PrøveViewModel
    var poengVerdi: String? {
        return pvm.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0.poeng
    }
    @State private var lagrePoengTimer: Task<Void, Never>?
    
    var body: some View {
        Group {
            if(poengVerdi != nil) {
                let binding = Binding<String>(get: {poengVerdi ?? ""},
                                              set: {nyVerdi in
                    if let index = pvm.poenger.firstIndex(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id}) {
                        pvm.poenger[index].0.poeng = nyVerdi
                    }})
                poengInputfelt(binding: binding)
            } else {
                Text("Laster...")
            }
        }
    }
    

    
    private func poengInputfelt(binding: Binding<String>) -> some View {
        tallEllerStrekVisning(tekst: binding, tittel: binding.wrappedValue)
            .font(.title3)
            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
            .border(.black)
            .multilineTextAlignment(.center)
            .onChange(of: binding.wrappedValue) {
                lagrePoengTimer?.cancel()
                lagrePoengTimer = Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else {return}
                    await pvm.lagrePoeng(deltaker: deltaker, oppgave: oppgave, nyVerdi: poengVerdi ?? "")
                }
            }
    }

}

