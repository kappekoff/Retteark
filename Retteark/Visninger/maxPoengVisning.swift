//
//  maxPoengVisning.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 08/11/2022.
//

import SwiftUI
import SQLiteData

struct maxPoengVisning: View {
    var pvm: PrøveViewModel
    @Binding var oppgave: Oppgaver
    @Dependency(\.defaultDatabase) var database

    
    var body: some View {
        NumericTextField(String(oppgave.maksPoeng ?? 0), number: $oppgave.maksPoeng, isDecimalAllowed: true)
            .font(.title3)
            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
            .multilineTextAlignment(.center)
            .onChange(of: oppgave) {
                if let indexTilOppgave = pvm.alleOppgaver.firstIndex(where: {$0.id == oppgave.id}) {
                    pvm.alleOppgaver[indexTilOppgave].maksPoeng = oppgave.maksPoeng
                }
                
                Task {
                    await pvm.oppdaterOppgaver(oppgave: oppgave)
                }
            }
    }
}
