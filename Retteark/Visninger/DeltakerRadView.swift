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
                PoengView(deltaker: deltaker, oppgave: oppgave, pvm: $pvm)
                    .focused($fokus, equals: .poengFokus(id: pvm.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0.id ?? "fant ikke poeng for denne cellen"))
                    .onSubmit {
                        if(poengerErTom(oppgave: oppgave)) {
                            let poengIndeks = pvm.poenger.firstIndex(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})
                            guard let poengIndeks = poengIndeks else {
                                return
                            }
                            pvm.poenger[poengIndeks].0.poeng = oppgave.maksPoeng != nil ? String(oppgave.maksPoeng!) : ""
                        }
                        
                        let fokus_posisjon: Fokus = .poengFokus(id: nestePoenger(oppgaveIndeks: oppgaveIndeks)?.id ?? "")
                         fokus = fokus_posisjon
                    }
            }
            sumCelle(pvm: pvm, deltaker: deltaker, indeks: indeks)
            karakterCeller(deltaker: deltaker, pvm: $pvm,  indeks: indeks)
                .fullScreenCover(item: $visElevTilbakemleding, onDismiss: { visElevTilbakemleding = nil }) { visElevTilbakemleding in
                    switch visElevTilbakemleding{
                    case .valgtElev(let valgtDeltaker):
                        if pvm.prøve != nil {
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
    
    func nestePoenger(oppgaveIndeks: Int) -> Poenger? {
        let nesteOppgave:Oppgaver = oppgaveIndeks >= (pvm.oppgaver.count - 1) ? pvm.oppgaver[0] : pvm.oppgaver[oppgaveIndeks+1]
        return pvm.poenger.first(where: {$0.0.oppgaveId == nesteOppgave.id && $0.0.deltakerId == deltaker.id})?.0
    }
    
    func poengerErTom(oppgave: Oppgaver) -> Bool {
        return pvm.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0.poeng == ""
    }
}

