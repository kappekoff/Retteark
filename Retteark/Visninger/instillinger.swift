//
//  instillinger.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 06/09/2022.
//

import SwiftUI
import SQLiteData

struct instillinger: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var viserSheet: VisElevTilbakemleding?
    @Binding var pvm: PrøveViewModel
    @State var visEleverKarakter: Bool = false
   
    
    var body: some View {
        Text("Instillinger").font(.largeTitle)
        List(){
            Section("Kategorier"){
                ForEach($pvm.kategorier) { kategori in
                    kategorierRad(kategori: kategori)
                }
                Button {
                    Task {
                        await leggTilKategori()
                    }
                } label: {
                    Image(systemName: "plus.circle").foregroundColor(.green)
                }
            }
                /*Section("Tilbakemeldinger") {
                 ForEach($prøve.tilbakemeldinger, id: \.self){ tilbakemelding in
                 HStack {
                 TextField("Tilbakemelding", text: tilbakemelding.tekst)
                 NumericTextField("Grense", number: tilbakemelding.nedreGrense, isDecimalAllowed: false).frame(width: 25, alignment: .trailing)
                 Text("%")
                 }
                 }
                 }
                 Section("Karaktergrenser") {
                 ForEach($prøve.karaktergrenser, id: \.id){ karaktergrense in
                 HStack {
                 TextField("Karaktergrense", text: karaktergrense.karakter)
                 NumericTextField("Grense", number: karaktergrense.grense, isDecimalAllowed: false).frame(width: 25, alignment: .trailing)
                 Text("%")
                 }
                 }
                 }*/
            Section("Oppgaver") {
                ForEach($pvm.oppgaver) { oppgave in
                    oppgaverRad(pvm: pvm, oppgave: oppgave)
                }
                .onDelete(perform: slettOppgaveFraListe)
                Button {
                    Task {
                        await leggTilOppgave()
                    }
                }
                label: {
                    Image(systemName: "plus.circle").foregroundColor(.green)
                }
            }
            Section("Deltakere") {
                ForEach($pvm.deltakere) { deltaker in
                    deltakerRad(deltaker: deltaker)
                }
            }
            Section("Om prøven"){
                Toggle("Vis elever karakter", isOn: $visEleverKarakter)
                    .onChange(of: visEleverKarakter) { gammelverdi, nyVerdi in
                        Task {
                            await withErrorReporting {
                                try await database.write { db in
                                    if var prøve = self.pvm.prøve {
                                        prøve.visEleverKarakter = nyVerdi
                                        try Prover.update(prøve).execute(db)
                                    }
                                }
                            }
                        }
                    }
            }
        }
        .task {
            visEleverKarakter = pvm.prøve?.visEleverKarakter ?? false
        }
        Button("Lukk") {
            viserSheet = nil
        }
    }
    
    func leggTilKategori() async {
        let nyKategori = Kategorier(id: UUID().uuidString, navn: "", proveId: pvm.prøve?.id ?? "")
        await withErrorReporting {
            try await database.write { db in
                try Kategorier.insert{nyKategori}.execute(db)
            }
        }
        pvm.kategorier.append(nyKategori)
    }
    
    func leggTilOppgave() async {
        let nyOppgave = Oppgaver(id: UUID().uuidString, navn: "", provedelerId: pvm.prøve?.id ?? "", maksPoeng: 2)
        Task {
            await withErrorReporting {
                try await database.write { db in
                    try Oppgaver.insert{nyOppgave}.execute(db)
                }
            }
            for deltaker in pvm.deltakere {
                let midlertidigPoeng = Poenger(oppgaveId: nyOppgave.id, deltakerId: deltaker.id, poeng: "", id: UUID().uuidString)
                await withErrorReporting {
                    try await database.write { db in
                        try  Poenger.insert{midlertidigPoeng}.execute(db)
                    }
                }
                pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: nyOppgave.id)]
            }
        }
        pvm.oppgaver.append(nyOppgave)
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


struct oppgaverRad: View {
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
            let oppgaveSomSkalLagres = oppgave
            Task {
                await withErrorReporting {
                    try await database.write { db in
                        try Oppgaver.update(oppgaveSomSkalLagres)
                            .execute(db)
                    }
                }
            }
        }
            
    }
}

struct deltakerRad: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var deltaker: Deltakere
        
    var body: some View {
        TextField("Deltakernavn", text: $deltaker.navn)
            .onChange(of: deltaker) {
                let midlertidigDeltaker = deltaker
                Task {
                    await withErrorReporting {
                        try await database.write { db in
                            try Deltakere.update(midlertidigDeltaker)
                                .execute(db)
                        }
                    }
                }
            }
    }
}

struct kategorierRad: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var kategori: Kategorier
    
    
    var body: some View {
        TextField("Kategorinavn", text: $kategori.navn)
            .onChange(of: kategori) {
                let midlertidigKategori = kategori
                Task {
                    await withErrorReporting {
                        try await database.write { db in
                            try Kategorier.update(midlertidigKategori)
                                .execute(db)
                        }
                    }
                }
            }
    }
}


