//
//  PrøveViewModel.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 10/06/2026.
//

import SwiftUI
import SQLiteData

@MainActor
@Observable
class PrøveViewModel {
    @ObservationIgnored @Dependency(\.defaultDatabase) var database

    var prøve: Prover?
    var oppgaver: [Oppgaver] = []
    var deltakere: [Deltakere] = []
    var poenger: [PoengNøkkel: Poenger] = [:]
    var kategorier: [Kategorier] = []
    var oppgaverKategorier: [(OppgaverKategorier, Oppgaver)] = []
    
    var valgtKlasseID: Klasser.ID?
    var valgtPrøveID: Prover.ID?
    
    func  oppdaterPrøve(valgtKlasseID: Klasser.ID, valgtPrøveID: Prover.ID) async {
        self.valgtKlasseID = valgtKlasseID
        self.valgtPrøveID = valgtPrøveID
        
        async let nyPrøve = hentPrøve(prøveID: self.valgtPrøveID ?? "")
        async let nyeOppgaver = hentOppgaver(prøveID: self.valgtPrøveID ?? "")
        async let nyeDeltakere = hentDeltakere(prøveID: self.valgtPrøveID ?? "")
        async let nyeKategorier = hentKategorier(prøveID: self.valgtPrøveID ?? "")
        async let nyePoenger = hentPoenger(prøveID: self.valgtPrøveID ?? "")
        async let nyeOppgaverKategorier = hentOppgaverKategorierForProve(prøveID: self.valgtPrøveID ?? "")
        
        let (prøveResultat,
             oppgaverResultat,
             deltakereResultat,
             kategorierResultat,
             poengerResultat,
             oppgaverKategorierResultat) = await (nyPrøve,
                                                  nyeOppgaver,
                                                  nyeDeltakere,
                                                  nyeKategorier,
                                                  nyePoenger,
                                                  nyeOppgaverKategorier)
        print("antall poenger hentet \(oppgaverResultat.count)")
        self.prøve = prøveResultat
        self.oppgaver = oppgaverResultat
        self.deltakere = deltakereResultat
        self.kategorier = kategorierResultat
        self.poenger = poengerResultat
        self.oppgaverKategorier = oppgaverKategorierResultat

    }
    
    nonisolated func hentPrøve(prøveID: Prover.ID?) async -> Prover? {
        let nyPrøve = await withErrorReporting {
            try await database.read { db in
                try Prover
                    .where { $0.id.eq(prøveID ?? "")}
                    .fetchOne(db)
            }
        }
        return nyPrøve
    }
    
    nonisolated func hentOppgaver(prøveID: Prover.ID?) async -> [Oppgaver] {
        let nyeOppgaver = await withErrorReporting {
            try await database.read { db in
                try Oppgaver
                    .where { $0.proveId.eq(prøveID ?? "")}
                    .fetchAll(db)
            }
        }
        return nyeOppgaver ?? []
    }
    
    nonisolated func hentDeltakere(prøveID: Prover.ID?) async -> [Deltakere] {
        let nyeDeltakere = await withErrorReporting {
            try await database.read { db in
                try Deltakere
                    .where { $0.proveId.eq(prøveID ?? "")}
                    .order(by: {$0.navn.lower()})
                    .fetchAll(db)
            }
        }
        return nyeDeltakere ?? []
    }
    
    nonisolated func hentPoenger(prøveID: Prover.ID) async -> [PoengNøkkel: Poenger] {
        let poengerFraDatabase = await withErrorReporting {
            try await database.read { db in
                try Poenger.join(Oppgaver.all) {$0.oppgaveId.eq($1.id)}
                    .where{$1.proveId.eq(prøveID)}
                    .select {($0, $1.proveId)}
                    .fetchAll(db)
            }
        }
    
        var poengerDict: [PoengNøkkel: Poenger]  = [:]
        for poeng in poengerFraDatabase ?? [] {
            poengerDict[PoengNøkkel(deltakerId: poeng.0.deltakerId, oppgaveId: poeng.0.oppgaveId)] = poeng.0
        }
        return poengerDict
    }
    
    nonisolated func hentOppgaverKategorierForProve(prøveID:Prover.ID) async -> [(OppgaverKategorier, Oppgaver)]{
        let nyeOppgaverKategorier = await withErrorReporting {
            try await database.read { db in
                try OppgaverKategorier.join(Oppgaver.all) { $0.OppgaveId.eq($1.id) }
                    .where{ $1.proveId.eq(prøveID)}
                    .select{($0, $1)}
                    .fetchAll(db)
            }
        }
        return nyeOppgaverKategorier ?? []
    }
   
   
    nonisolated func hentKategorier(prøveID: Prover.ID) async  -> [Kategorier]{
       let nyeKategorier = await withErrorReporting {
           try await database.read { db in
               try Kategorier
                   .where{$0.proveId.eq(prøveID)}
                   .fetchAll(db)
           }
       }
       return nyeKategorier ?? []
   }
    
    func lagrePoeng(deltaker: Deltakere, oppgave: Oppgaver, nyVerdi: String) async {
        if var poeng = self.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)] {
            poeng.poeng = nyVerdi
            await withErrorReporting {
                try await database.write { db in
                        try Poenger.update(poeng).execute(db)
                }
            }
        }
    }
    
    func låsKarakarakterForDeltaker(nyVerdi: Bool, deltaker: Deltakere) async {
        
        if let indexTilDeltaker = self.deltakere.firstIndex(where: {$0.id == deltaker.id}) {
            self.deltakere[indexTilDeltaker].låstKarakter = nyVerdi
        }
        var midlertidigDeltaker = deltaker
        midlertidigDeltaker.låstKarakter = nyVerdi
        withErrorReporting {
            try database.write { db in
                try Deltakere.update(midlertidigDeltaker).execute(db)
            }
        }
    }
    
    nonisolated func oppdaterOppgaver(oppgave: Oppgaver) async {
        await withErrorReporting {
            try await database.write { db in
                try Oppgaver.update(oppgave)
                    .execute(db)
            }
        }
    }
}

struct PoengNøkkel: Hashable {
    var deltakerId: String
    var oppgaveId: String
}
