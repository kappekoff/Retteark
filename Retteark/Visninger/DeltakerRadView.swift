//
//  DeltakerRadView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 02/09/2025.
//

import SwiftUI

struct deltakerRadView: View {
    let deltaker: Deltakere
    @Binding var pvm: PrøveViewModel
    @FocusState.Binding var fokus: Fokus?
    var indeks: Int
    @Binding var visElevTilbakemleding: VisElevTilbakemleding?
    var body: some View {
        GridRow(){
            Button(action: {
                visElevTilbakemleding = .valgtElev(deltaker:  deltaker)
            }, label: {
                Text(deltaker.navn)
            })
            ForEach(pvm.oppgaver.enumerated(), id: \.element.id){ oppgaveIndeks, oppgave in
                PoengView(deltaker: deltaker, oppgave: oppgave, poenger: $pvm.poenger)
                    .focused($fokus, equals: .poengFokus(id: pvm.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0.id ?? "fant ikke poeng for denne cellen"))
                    .onSubmit {
                        if(pvm.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0.poeng == "") {
                            let poengIndeks = pvm.poenger.firstIndex(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})
                            guard let poengIndeks = poengIndeks else {
                                return
                            }
                            pvm.poenger[poengIndeks].0.poeng = oppgave.maksPoeng != nil ? String(oppgave.maksPoeng!) : ""
                        }
                        let nesteOppgave:Oppgaver = oppgaveIndeks >= (pvm.oppgaver.count - 1) ? pvm.oppgaver[0] : pvm.oppgaver[oppgaveIndeks+1]
                        let nestePoenger:Poenger? = pvm.poenger.first(where: {$0.0.oppgaveId == nesteOppgave.id && $0.0.deltakerId == deltaker.id})?.0
                        let fokus_posisjon: Fokus = .poengFokus(id: nestePoenger?.id ?? "")
                         fokus = fokus_posisjon
                    }
            }
            sumCelle(pvm: pvm, deltaker: deltaker, indeks: indeks)
            karakterCeller(deltaker: deltaker, pvm: pvm,  indeks: indeks)
                .fullScreenCover(item: $visElevTilbakemleding, onDismiss: { visElevTilbakemleding = nil }) { visElevTilbakemleding in
                    switch visElevTilbakemleding{
                    case .valgtElev(let valgtDeltaker):
                        if let prøve = pvm.prøve {
                            elevTilbakemeldingVisning(visElevTilbakemleding: $visElevTilbakemleding, lagerPDF: false, deltaker: valgtDeltaker, pvm: $pvm)
                        }
                        else {
                            Text("Fant ikke prøve")
                        }
                        
                    default:
                        Text("Du skal aldri komme hit")
                    }
                }
        }
    }
}

