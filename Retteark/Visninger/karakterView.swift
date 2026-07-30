//
//  karakterView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 15/08/2022.
//

import SwiftUI
import SQLiteData

struct karakterView: View {
    @Dependency(\.defaultDatabase) var database
    
    var deltaker: Deltakere
    var pvm: PrøveViewModel

    let indeks: Int
    
    @Binding var låstKarakter: Bool

    var karakter: String {
        eksporterKarakter()
    }
    
    @State var låstkarakter = ""
    
    var lagerPDF: Bool = false
    
    
    var body: some View {
        Group {
            if (lagerPDF) {
                Text(eksporterKarakter())
                    .font(.title3)
                    .fontWeight(.bold)
                    .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                    .background(indeks % 2 == 1 ? Color.background:.orange)
                    .multilineTextAlignment(.center)
            }
            else {
                if(låstKarakter) {
                    TextField("", text: $låstkarakter)
                        .font(.title3)
                        .fontWeight(.bold)
                        .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                        .background(indeks % 2 == 1  ? Color.background:.orange)
                        .multilineTextAlignment(.center)
                        .onChange(of: låstkarakter) { _, nyVerdi in
                            Task {
                                await pvm.oppdaterKarakterForDeltaker(nyVerdi: nyVerdi, deltaker: deltaker)
                                if let i = pvm.deltakere.firstIndex(where: {$0.id == deltaker.id}) {
                                    pvm.deltakere[i].låstKarakter = true
                                    pvm.deltakere[i].karakter = nyVerdi
                                }
                            }
                        }
                        .onAppear {
                            låstkarakter = deltaker.karakter
                        }
                }
                else {
                    Text(karakter)
                        .font(.title3)
                        .fontWeight(.bold)
                        .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                        .background(indeks % 2 == 1 ? Color.background:.orange)
                        .multilineTextAlignment(.center)

                }
            }
        }
    }
    
    func sumAvPoeng() -> Double  {
        var tallsum: Double = 0
        for oppgave in pvm.alleOppgaver {
            let poeng =  hentPoengForOppgave(oppgaveId: oppgave.id)
            if let poeng = poeng {
                tallsum += poeng
            }
        }
        return tallsum
    }
    
    func hentPoengForOppgave(oppgaveId: Oppgaver.ID) -> Double? {
        let poeng = pvm.allePoenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgaveId)]?.poeng
        if let poeng = poeng {
            if let poengVerdi = NumberFormatter.formatter.number(from: poeng)?.doubleValue {
                return poengVerdi
            }
        }
        return nil
    }
    
    func finnKarakter() -> Double? {
        let maxPoeng = pvm.alleOppgaver.map({$0.maksPoeng ?? 0}).reduce(0, +)
        let sumPoeng = sumAvPoeng()
        let fått_til = sumPoeng/maxPoeng
        
        if (fått_til > 1 || fått_til < 0) {
            return nil
        }
        let karakter = -153.1769717724*pow(fått_til, 6) + 501.1992257331*pow(fått_til,5) - 611.1185796626*pow(fått_til,4) + 338.014298882*pow(fått_til,3) - 78.7918096649*pow(fått_til,2) + 8.8738364848*fått_til + 1
        return round(karakter*10)/10
    }
    
    func eksporterKarakter() -> String {
        if(deltaker.låstKarakter) {
            return deltaker.karakter
        }
        else {
            let karakterTall = finnKarakter()
            if let karakterTall = karakterTall {
                return String(karakterTall)
            }
            else {
                return "?"
            }
        }
    }

}
