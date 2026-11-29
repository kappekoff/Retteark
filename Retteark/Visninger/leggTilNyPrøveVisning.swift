//
//  leggTilNyPrøveVisning.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 26/09/2022.
//

import SwiftUI
import SQLiteData

struct leggTilNyPr_veVisning: View {
    @Dependency(\.defaultDatabase) var database
    @Environment(\.dismissWindow) private var dismissWindow
    var klasseID: String
    @Binding var prøver: [Prover]
    @State var prøveNavn: String = ""
    @State var oppgaver: [Oppgaver] = [];
    @State var visEleverKarakter = true;
    @State var nyeOppgaver: String = "";
    @State var maksPoeng: Double? = nil
    let proveid = UUID().uuidString
    @State var valgtProvedelerID = ""
    @State var elever: [Elever] = []
    @State var prøveDeler: [Proverdeler] = []
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Section("Om prøven"){
                    TextInputField(title: "Prøvenavn", text: $prøveNavn)
                    Toggle("Vis karakter til elever", isOn: $visEleverKarakter)
                }

                Section("Prøvedeler") {
                    List {
                        ForEach($prøveDeler) { del in
                            TextField("Navn på prøvedel", text: del.navn)
                        }
                        .onDelete(perform: slettPrøvedelFraListe)

                        Button {
                            prøveDeler.append(Proverdeler(id: UUID().uuidString, navn: "", proveId: proveid))
                        } label: {
                            Image(systemName: "plus.circle").foregroundColor(.green)
                        }
                    }
                    .onAppear {
                        if prøveDeler.isEmpty {
                            prøveDeler.append(Proverdeler(id: UUID().uuidString, navn: "Del 1", proveId: proveid))
                        }
                        valgtProvedelerID = prøveDeler.first?.id ?? ""
                    }
                }

                Section("Oppgaver") {
                    HStack {
                        TextField("Oppgavenavn: 1-15, 1.a-d", text: $nyeOppgaver)
                            .onSubmit {
                                leggTilNyeOppgaver(prøvedelerId: prøveDeler.first?.id ?? "")
                            }
                        NumericTextField("Makspoeng", number: $maksPoeng, isDecimalAllowed: true)
                        Picker("Prøvedel", selection: $valgtProvedelerID) {
                            ForEach(prøveDeler) { provedel in
                                Text(provedel.navn).tag(provedel.id as Proverdeler.ID?)
                            }
                        }
                        Button("Legg til") {
                            leggTilNyeOppgaver(prøvedelerId: valgtProvedelerID)
                        }
                    }

                    List {
                        ForEach($oppgaver) { oppgave in
                            HStack {
                                TextField("Oppgavenavn", text: oppgave.navn)
                                Spacer()
                                NumericTextField("Makspoeng", number: oppgave.maksPoeng, isDecimalAllowed: true)
                                Picker("Prøvedel", selection: oppgave.provedelerId) {
                                    ForEach(prøveDeler) { provedel in
                                        Text(provedel.navn).tag(provedel.id as Proverdeler.ID?)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                        }
                        .onDelete(perform: slettOppgaveFraListe)

                        Button {
                            oppgaver.append(Oppgaver(id: UUID().uuidString, navn: "",  provedelerId: prøveDeler.first?.id ?? "", maksPoeng: 1, gammelMaksPoeng: 1))
                        } label: {
                            Image(systemName: "plus.circle").foregroundColor(.green)
                        }
                    }
                }

                Button(action: {
                    Task {
                        await withErrorReporting {
                            try await database.write { db in
                                let midlertidigPrøve = Prover(id: proveid, navn: prøveNavn, visEleverKarakter: visEleverKarakter, klasseId: klasseID)
                                try  Prover.insert{midlertidigPrøve}.execute(db)
                                prøver.append(midlertidigPrøve)
                            }
                        }
                        for del in prøveDeler {
                            await withErrorReporting {
                                try await database.write { db in
                                    let midlertidigPrøvedel = del
                                    try  Proverdeler.insert{midlertidigPrøvedel}.execute(db)
                                }
                            }
                        }
                        await hentElever()
                        for oppgave in oppgaver {
                            await withErrorReporting {
                                try await database.write { db in
                                    let midlertidigOppgave = Oppgaver(id: oppgave.id, navn: oppgave.navn, provedelerId: oppgave.provedelerId, maksPoeng: oppgave.maksPoeng)
                                    try  Oppgaver.insert{midlertidigOppgave}.execute(db)
                                }
                            }
                        }
                        for elev in elever  {
                            let deltakerId = UUID().uuidString
                            await withErrorReporting {
                                try await database.write { db in
                                    let midlertidigDeltaker = Deltakere(id: deltakerId, navn: elev.navn, proveId: proveid, låstKarakter: false, karakter: "", framovermelding: "")
                                    try  Deltakere.insert{midlertidigDeltaker}.execute(db)
                                }
                            }
                            for oppgave in oppgaver {
                                await withErrorReporting {
                                    try await database.write { db in
                                        let midlertidigPoeng = Poenger(oppgaveId: oppgave.id, deltakerId: deltakerId, poeng: "", id: UUID().uuidString)
                                        try  Poenger.insert{midlertidigPoeng}.execute(db)
                                    }
                                }
                            }
                        }
                    }
                    dismissWindow()
                }, label: {
                    Text("Legg til").font(.title3)
                })
                .buttonStyle(.glassProminent)
                .padding()
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .navigationTitle("Legg til ny prøve")
    }
    
    func slettOppgaveFraListe(at offsets: IndexSet){
        oppgaver.remove(atOffsets: offsets)
    }
    
    func slettPrøvedelFraListe(at offsets: IndexSet){
        prøveDeler.remove(atOffsets: offsets)
    }
    
    
    func leggTilNyeOppgaver(prøvedelerId: String) {
        let listeMedNyeOppgaver:[Oppgaver] = oppgaverFraListeMedOppgavenavn(listeMedOppgavenavn: lagOppgaver(input: nyeOppgaver), maksPoeng: maksPoeng, prøvedelerId: prøvedelerId)
        oppgaver.append(contentsOf: listeMedNyeOppgaver)
        nyeOppgaver = ""
    }
    
    func hentElever() async {
        await withErrorReporting {
            try await database.read { db in
                elever = try Elever
                    .where{$0.klasseId.eq(self.klasseID)}
                    .fetchAll(db)
            }
        }
    }
}
