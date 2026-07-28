//
//  redigerPrøve.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 02/03/2023.
//

import SwiftUI
import SQLiteData

struct redigerPr_ve: View {
    @Binding var pvm: PrøveViewModel

    @Binding var visKlassevisningSheet:VisKlassevisningSheet?
    @Dependency(\.defaultDatabase) var database

    @State var prøvenavn: String = ""
    @State var visEleverKarakter: Bool = false

    var body: some View {
        NavigationStack {
            Section("Om prøven"){
                TextInputField(title: "Prøvenavn", text: $prøvenavn)
                Toggle("Vis karakter til elever", isOn: $visEleverKarakter)
            }
            .onChange(of: prøvenavn) {
                let midlertidigProve = Prover(id: pvm.prøve?.id ?? "", navn: pvm.prøve?.navn ?? "", visEleverKarakter: pvm.prøve?.visEleverKarakter ?? false, klasseId: pvm.prøve?.klasseId ?? "")
                Task {
                    await withErrorReporting {
                        try await database.write { db in

                            try  Prover.update(midlertidigProve)
                                .execute(db)
                        }
                    }
                }
            }
            Section("Oppgaver") {
                List() {
                    ForEach($pvm.oppgaver) { oppgave in
                        OppgaveVisning(pvm: pvm, oppgave: oppgave)
                    }
                    .onDelete(perform: slettOppgaveFraListe)
                    Button {
                        let midlertidigOppgave = Oppgaver(id: UUID().uuidString, navn: "", provedelerId: pvm.prøveDeler.first?.id ?? "", maksPoeng: 1)
                        Task {
                            await withErrorReporting {
                                try await database.write { db in
                                    
                                    try  Oppgaver.insert{midlertidigOppgave}.execute(db)
                                    
                                }
                            }
                        }
                        pvm.oppgaver.append(midlertidigOppgave)
                    } label: {
                        Image(systemName: "plus.circle").foregroundColor(.green)
                    }
                }
            }.navigationTitle("Legg til Ny prøve")
        }
        .onAppear() {
            prøvenavn = pvm.prøve?.navn ?? ""
            visEleverKarakter = pvm.prøve?.visEleverKarakter ?? false
        }
        HStack {
            Button("Lukk") {
                visKlassevisningSheet = nil
            }
        }
    }
            
    
    func slettOppgaveFraListe(at offsets: IndexSet){
        let oppgaverSomSkalSlettes = offsets.map { pvm.oppgaver[$0] }
        oppgaverSomSkalSlettes.forEach { oppgave in
            Task {
                await withErrorReporting {
                    try await database.write { db in
                        let midlertidigOppgave = Oppgaver(id: oppgave.id, navn: oppgave.navn, provedelerId: oppgave.provedelerId, maksPoeng: oppgave.maksPoeng)
                        try  Oppgaver.delete(midlertidigOppgave).execute(db)
                    }
                }
            }
        }
    }
        
}


struct OppgaveVisning: View {
    @Dependency(\.defaultDatabase) var database
    var pvm: PrøveViewModel
    @Binding var oppgave: Oppgaver

    var body: some View {
        HStack {
            TextField("Oppgavenavn", text: $oppgave.navn)
            Spacer()
            NumericTextField("Makspoeng", number: $oppgave.maksPoeng, isDecimalAllowed: true)
            Picker("Prøvedel", selection: $oppgave.provedelerId) {
                ForEach(pvm.prøveDeler) { provedel in
                    Text(provedel.navn).tag(provedel.id as Proverdeler.ID?)
                }
            }
        }
        .onChange(of: oppgave) {
            Task {
                await withErrorReporting {
                    try await database.write { db in
                        let midlertidigOppgave = Oppgaver(id: oppgave.id, navn: oppgave.navn, provedelerId: oppgave.provedelerId, maksPoeng: oppgave.maksPoeng)
                        try  Oppgaver.update(midlertidigOppgave)
                            .execute(db)
                    }
                }
            }
        }
        
    }
    
}
