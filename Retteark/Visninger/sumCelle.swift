//
//  sumCelle.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 05/08/2022.
//

import SwiftUI
import SQLiteData

struct sumCelle: View {
    @Dependency(\.defaultDatabase) var database

    var pvm: PrøveViewModel
    
    var bredde: CGFloat = 75
    var høyde: CGFloat = 50

    var deltaker: Deltakere
    var indeks: Int
    

    var sum: String {
        sumAvPoeng()
    }
    
    var body: some View {
        Text(sum)
            .font(.title3)
            .frame(width: bredde,height: høyde)
            .border(.black)
            .background(indeks % 2 == 1  ? Color.background:.orange)
            .multilineTextAlignment(.center)


    }
    
    func sumAvPoeng() -> String  {
        var tallsum: Double = 0
        for oppgave in pvm.oppgaver {
            tallsum += hentPoengForOppgave(oppgaveId: oppgave.id) ?? 0
        }
        return String(round(tallsum*10)/10)
    }
    
    func hentPoengForOppgave(oppgaveId: Oppgaver.ID) -> Double? {
        let poeng = pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgaveId)]?.poeng
        if let poeng = poeng {
            if let poengVerdi = NumberFormatter.formatter.number(from: poeng)?.doubleValue {
                return poengVerdi
            }
        }
        return nil
    }
}
