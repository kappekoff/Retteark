//
//  poengTabellView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 22/08/2022.
//

import SwiftUI
import SQLiteData

struct poengTabellView: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var pvm: PrøveViewModel
    
    @State var visElevTilbakemleding: VisElevTilbakemleding? = nil
    @State var fokus_posisjon: String = ""
    @FocusState var fokus: Fokus?
    
    var navnBredde: CGFloat = 150
    var oppgaveBredde: CGFloat = 75
    var radHøyde: CGFloat = 50
    @State private var horisontalOffset: CGFloat = 0

    
    var body: some View {
        VStack(spacing: 0) {
            topRader
            //deltakerRader
            //bunnRader
        }

        .onAppear() {
            if(pvm.poenger.count > 0) {
                fokus_posisjon = pvm.poenger[PoengNøkkel(deltakerId: pvm.deltakere.first?.id ?? "", oppgaveId: pvm.oppgaver.first?.id ?? "")]?.id ?? ""
                fokus = .poengFokus(id: fokus_posisjon)
            }
        }
    }
    private var topRader: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: navnBredde, height: radHøyde)
                .border(.primary).background(.green)
            HStack(spacing: 0) {
                ForEach(pvm.oppgaver) { oppgave in
                    oppgaveNavnCelle(oppgave: oppgave)
                        .frame(width: navnBredde, height: radHøyde)
                        .border(.primary).background(.green)
                }
                .offset(x: -horisontalOffset)
                .frame(width: nil, height: radHøyde)
                .clipped()
                .frame(maxWidth: .infinity, alignment: .center)
            }
            HStack {
                Image(systemName: "sum").frame(width: oppgaveBredde, height: radHøyde)
                Image(systemName: "graduationcap.fill").frame(width: oppgaveBredde, height: radHøyde)
                Image(systemName: "lock.fill").frame(width: oppgaveBredde, height: radHøyde)
            }
            .border(.primary).background(.green)
        }
    }
}

struct oppgaveNavnCelle: View {
    var oppgave: Oppgaver
    @State var oppgaveNavn = ""
    
    var body : some View {
        TextField("Oppgave navn", text: $oppgaveNavn)
            .frame(alignment: .center)
            .onAppear {
                oppgaveNavn = oppgave.navn
            }
    }
}

struct karakterCeller: View {
    
    var deltaker: Deltakere
    @Binding var pvm: PrøveViewModel

    var indeks: Int
    
    @State var låstKarakter: Bool = true

    
    var body: some View {
        karakterView(deltaker: deltaker,pvm: pvm, indeks: indeks,låstKarakter: $låstKarakter)
            .border(.black)
        karakterLa_sView(pvm: $pvm, deltaker: deltaker, indeks: indeks, låstKarakter: $låstKarakter)
    }
}
    
            


