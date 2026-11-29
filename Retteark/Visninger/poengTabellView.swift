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
    
    @Environment(\.openWindow) var openWindow
    @EnvironmentObject var valg: Valg
    
    @Binding var pvm: PrøveViewModel
    
    @State var visElevTilbakemleding: VisElevTilbakemleding? = nil
    @State var fokus_posisjon: String = ""
    @FocusState var fokus: Fokus?
    
    let navnBredde: CGFloat = 100
    let oppgaveBredde: CGFloat = 60
    let radHøyde: CGFloat = 35
    @State private var horisontalOffset: CGFloat = 0
    @State var tilgjengeligBredde: CGFloat = 0
    @State var tilgjengeligHøyde: CGFloat = 0
    var trengerHorisontalScroll: Bool {
        oppgaveBredde * CGFloat(pvm.oppgaver.count) > tilgjengeligBredde
    }
    var trengerVertikalScroll: Bool {
        CGFloat(pvm.deltakere.count) * radHøyde > (tilgjengeligHøyde - 2*radHøyde)
    }
    var poegnOmrådeBredde: CGFloat {
        min(tilgjengeligBredde, oppgaveBredde * CGFloat(pvm.oppgaver.count))
    }
    
    private var oppsummeringsBredde: CGFloat {
        oppgaveBredde*3
    }

    
    var body: some View {
        GeometryReader { geometri in
            VStack(alignment: .leading, spacing: 0,) {
                oppgaveNavnRad
                maksPoengRad
                hovedTabell
            }
            .onAppear {
                tilgjengeligBredde = geometri.size.width - navnBredde - oppsummeringsBredde
                tilgjengeligHøyde = geometri.size.height
                
            }
            .onChange(of: geometri.size) { _, størrelse in
                tilgjengeligBredde = størrelse.width - navnBredde - oppsummeringsBredde
                tilgjengeligHøyde = størrelse.height
            }
        }
        .onAppear() {
            if(pvm.poenger.count > 0) {
                fokus_posisjon = pvm.poenger[PoengNøkkel(deltakerId: pvm.deltakere.first?.id ?? "", oppgaveId: pvm.oppgaver.first?.id ?? "")]?.id ?? ""
                fokus = .poengFokus(id: fokus_posisjon)
            }
        }
    }
    
    private var navneKolonne: some View {
        LazyVStack(spacing: 0){
            ForEach(Array(pvm.deltakere.enumerated()), id: \.element.id) { indeks, deltaker in
                Button(action: {
                    valg.valgtDeltaker = deltaker
                    openWindow(id: ".valgtElev")
                    //visElevTilbakemleding = .valgtElev(deltaker:  deltaker)
                }, label: {
                    Text(deltaker.navn)
                })
                .buttonStyle(.plain)
                .font(.title3)
                .frame(width: navnBredde, height: radHøyde, alignment: .leading)
                .border(.primary)
                .background(indeks % 2 == 1 ? Color.background : .orange)                    }
        }
        .frame(width: navnBredde, alignment: .leading)
    }
    
    private var poengOmråde: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(Array(pvm.deltakere.enumerated()), id: \.element.id) { deltakerIndeks, deltaker in
                    HStack(spacing: 0) {
                        ForEach(Array(pvm.oppgaver.enumerated()), id: \.element.id) { oppgaveIndeks, oppgave in
                            PoengView(deltaker: deltaker, oppgave: oppgave, pvm: $pvm)
                                .frame(width: oppgaveBredde, height: radHøyde)
                                .border(.primary)
                                .focused($fokus, equals: .poengFokus(id: pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.id ?? ""))
                                .onSubmit {
                                    let poeng = pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng ?? "fant ikke poeng"
                                    if(poeng == "" ) {
                                        pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng = oppgave.maksPoeng != nil ? String(oppgave.maksPoeng!) : "??"
                                    }
                                    let nesteOppgave = oppgaveIndeks >= (pvm.oppgaver.count-1) ? pvm.oppgaver[0] : pvm.oppgaver[oppgaveIndeks + 1]
                                    fokus = .poengFokus(id: pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: nesteOppgave.id)]?.id ?? "")
                                }
                        }
                    }
                    .background(deltakerIndeks % 2 == 1 ? Color.background : .orange)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDisabled(!trengerHorisontalScroll)
        .contentMargins(.zero, for: .scrollContent)
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentOffset.x
        } action: { _, nyVerdi in
            horisontalOffset = nyVerdi
        }
        .frame(width: poegnOmrådeBredde)
        .clipped()
    }
    
    private var oppsummeringsOmråde: some View {
        LazyVStack(spacing: 0){
            ForEach(Array(pvm.deltakere.enumerated()), id: \.element.id) { indeks, deltaker in
                HStack(spacing: 0) {
                    sumCelle(pvm: pvm, bredde: oppgaveBredde, høyde: radHøyde, deltaker: deltaker, indeks: indeks)
                    karakterCeller(deltaker: deltaker, pvm: $pvm, høyde: radHøyde, bredde: oppgaveBredde, indeks: indeks)
                }
                .frame(height: radHøyde)
                .border(.primary)
                .background(indeks % 2 == 1 ? Color.background : .orange)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: oppsummeringsBredde, alignment: .leading)
    }
    private var hovedTabell: some View {
        ScrollView(.vertical){
            HStack(alignment: .top , spacing: 0) {
                navneKolonne
                poengOmråde
                oppsummeringsOmråde
            }
        }
        .scrollDisabled(!trengerVertikalScroll)
    }
    
    private var maksPoengRad: some View {
        HStack(spacing: 0) {
            Image(systemName: "number")
                .frame(width: navnBredde, height: radHøyde)
                .border(.primary).background(.gray)
            HStack(spacing: 0) {
                ForEach($pvm.oppgaver) { oppgave in
                    maxPoengVisning(pvm: pvm, oppgave: oppgave)
                        .frame(width: oppgaveBredde, height: radHøyde)
                        .border(.primary).background(.gray)
                }
            }
            .offset(x: -horisontalOffset)
            .frame(width: poegnOmrådeBredde, alignment: .leading)
            .clipped()
            HStack(spacing: 0) {
                Text(String(pvm.oppgaver.map { $0.maksPoeng ?? 0 }.reduce(0, +))).frame(width: oppgaveBredde, height: radHøyde)
                Text("6").frame(width: oppgaveBredde, height: radHøyde)
                Color.clear.frame(width: oppgaveBredde, height: radHøyde)
            }
            .border(.primary).background(.gray)
        }
    }
    private var oppgaveNavnRad: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: navnBredde, height: radHøyde)
                .border(.primary).background(.green)
            HStack(spacing: 0) {
                ForEach(pvm.oppgaver) { oppgave in
                    oppgaveNavnCelle(oppgave: oppgave)
                        .frame(width: oppgaveBredde, height: radHøyde)
                        .border(.primary).background(.green)
                }
            }
            .offset(x: -horisontalOffset)
            .frame(width: poegnOmrådeBredde, alignment: .leading)
            .clipped()
            HStack(spacing: 0) {
                Image(systemName: "sum").frame(width: oppgaveBredde, height: radHøyde).bold()
                Image(systemName: "graduationcap.fill").frame(width: oppgaveBredde, height: radHøyde).bold()
                Image(systemName: "lock.fill").frame(width: oppgaveBredde, height: radHøyde).bold()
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
            .textFieldStyle(.plain)
            .background(.clear)
            .frame(alignment: .center)
            .multilineTextAlignment(.center)
            .bold()
            .onAppear {
                oppgaveNavn = oppgave.navn
            }
    }
}

struct karakterCeller: View {
    
    var deltaker: Deltakere
    @Binding var pvm: PrøveViewModel
    
    var høyde: CGFloat = 50
    var bredde: CGFloat = 75

    var indeks: Int
    
    @State var låstKarakter: Bool = true

    var body: some View {
        karakterView(deltaker: deltaker,pvm: pvm,bredde: bredde, høyde: høyde, indeks: indeks,låstKarakter: $låstKarakter)
            .border(.black)
        karakterLa_sView(pvm: $pvm, høyde: høyde, bredde: bredde, deltaker: deltaker, indeks: indeks, låstKarakter: $låstKarakter)
    }
}
    
            

