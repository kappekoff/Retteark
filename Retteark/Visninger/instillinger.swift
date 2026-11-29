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
            Section("Prøvedeler"){
                ForEach($pvm.prøveDeler) { del in
                    prøvedelRad(del: del)
                }
                .onDelete(perform: slettDelFraListe)
                Button {
                    Task {
                        await leggTilDel()
                    }
                }
                label: {
                    Image(systemName: "plus.circle").foregroundColor(.green)
                }
            }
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
                .onDelete(perform: slettDeltakerFraListe)
                Button {
                    Task {
                        await leggTilDeltaker()
                    }
                }
                label: {
                    Image(systemName: "plus.circle").foregroundColor(.green)
                }
            }
            Section("Om prøven"){
                Toggle("Vis elever karakter", isOn: Binding(get: {
                    pvm.prøve?.visEleverKarakter ?? false
                }, set: { nyVerdi in
                    pvm.prøve?.visEleverKarakter = nyVerdi
                }))
                .onChange(of: pvm.prøve?.visEleverKarakter) {
                    Task {
                        await withErrorReporting {
                            try await database.write { db in
                                if var prøve = self.pvm.prøve {
                                    try Prover.update(prøve).execute(db)
                                }
                            }
                        }
                    }
                }
                TextInputField(title: "Prøvenavn", text: Binding(get: {
                    pvm.prøve?.navn ?? "Fant ikke prøvenavn"
                }, set: { nyVerdi in
                    pvm.prøve?.navn = nyVerdi
                }))
                .onChange(of: pvm.prøve?.navn) {
                    let midlertidigProve = Prover(id: pvm.prøve?.id ?? "", navn: pvm.prøve?.navn ?? "", visEleverKarakter:pvm.prøve?.visEleverKarakter ?? false, klasseId: pvm.prøve?.klasseId ?? "")
                    Task {
                        await withErrorReporting {
                            try await database.write { db in
                                try  Prover.update(midlertidigProve)
                                    .execute(db)
                            }
                        }
                    }
                }
            }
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
    
    func leggTilDel() async {
        let nyPrøveDel = Proverdeler(id: UUID().uuidString, navn: "", proveId: pvm.prøve?.id ?? "")
        Task {
            await withErrorReporting {
                try await database.write { db in
                    try Proverdeler.insert{nyPrøveDel}.execute(db)
                }
            }
        }
        pvm.prøveDeler.append(nyPrøveDel)
    }
    
    func leggTilDeltaker() async {
        let deltakerId = UUID().uuidString
        guard let proveId = pvm.prøve?.id else {
            print("fan ikke prøve når satte inn ny deltaker")
            return
        }
        let midlertidigDeltaker = Deltakere(id: deltakerId, navn: "", proveId: proveId, låstKarakter: false, karakter: "", framovermelding: "")
        await withErrorReporting {
            try await database.write { db in
                try  Deltakere.insert{midlertidigDeltaker}.execute(db)
            }
        }
        pvm.deltakere.append(midlertidigDeltaker)
        for oppgave in pvm.oppgaver {
            let midlertidigPoeng = Poenger(oppgaveId: oppgave.id, deltakerId: deltakerId, poeng: "", id: UUID().uuidString)
            await withErrorReporting {
                try await database.write { db in
                    try  Poenger.insert{midlertidigPoeng}.execute(db)
                }
            }
            pvm.poenger[PoengNøkkel(deltakerId: midlertidigDeltaker.id, oppgaveId: oppgave.id)] = midlertidigPoeng
        }
    }
    
    func leggTilOppgave() async {
        let nyOppgave = Oppgaver(id: UUID().uuidString, navn: "", provedelerId: pvm.prøveDeler.first?.id ?? "", maksPoeng: 2)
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
                pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: nyOppgave.id)] = midlertidigPoeng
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
        pvm.oppgaver.remove(atOffsets: offsets)
    }
    
    func slettDelFraListe(at offsets: IndexSet){
        if let delSomSkalSlettes = offsets.map({ pvm.prøveDeler[$0]}).first {
                Task {
                    await withErrorReporting {
                        try await database.write { db in
                            try  Proverdeler.delete(delSomSkalSlettes).execute(db)
                        }
                    }
                }
            pvm.prøveDeler.remove(atOffsets: offsets)
        }
    }
    
    func slettDeltakerFraListe(at offsets: IndexSet) {
        if let deltakereSomSkalSlettes = offsets.map({ pvm.deltakere[$0]}).first {
                Task {
                    await withErrorReporting {
                        try await database.write { db in
                            try  Deltakere.delete(deltakereSomSkalSlettes).execute(db)
                        }
                    }
                }
            pvm.deltakere.remove(atOffsets: offsets)
        }

    }
}

struct prøvedelRad: View {
    @Dependency(\.defaultDatabase) var database
    @Binding var del: Proverdeler
        
    var body: some View {
        TextField("Prøvedelnavn", text: $del.navn)
            .onChange(of: del) {
                let midlettidigDel = del
                Task {
                    await withErrorReporting {
                        try await database.write { db in
                            try Proverdeler.update(midlettidigDel)
                                .execute(db)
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


