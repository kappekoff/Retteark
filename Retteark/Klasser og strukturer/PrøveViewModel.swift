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
    var prøveDeler: [Proverdeler] = []
    var deltakere: [Deltakere] = []
    var kategorier: [Kategorier] = []
    var oppgaverKategorier: [(OppgaverKategorier, Oppgaver)] = []
    
    var oppgaver: [Oppgaver] = []
    var poenger: [PoengNøkkel: Poenger] = [:]
    
    var alleOppgaver: [Oppgaver] = []
    var allePoenger: [PoengNøkkel: Poenger] = [:]
    
    var valgtKlasseID: Klasser.ID?
    var valgtPrøveID: Prover.ID?
    
    func oppdaterValgtPrøvedel(valgtPrøvedel: Proverdeler.ID) async {
        
        async let nyeOppgaver = hentOppgaver(prøvedelerID: valgtPrøvedel)
        async let nyePoenger = hentPoenger(prøvedelerID: valgtPrøvedel)
        
        let (oppgaverResultat, poengerResultat) = await (nyeOppgaver,nyePoenger)
        self.oppgaver = oppgaverResultat
        self.poenger = poengerResultat
        
    }
    
    func  oppdaterPrøve(valgtKlasseID: Klasser.ID, valgtPrøveID: Prover.ID) async {
        self.valgtKlasseID = valgtKlasseID
        self.valgtPrøveID = valgtPrøveID
        
        async let nyPrøve = hentPrøve(prøveID: self.valgtPrøveID ?? "")
        async let nyeDeltakere = hentDeltakere(prøveID: self.valgtPrøveID ?? "")
        async let nyeKategorier = hentKategorier(prøveID: self.valgtPrøveID ?? "")
        async let nyeOppgaverKategorier = hentOppgaverKategorierForProve(prøveID: self.valgtPrøveID ?? "")
        
        let (prøveResultat,
             deltakereResultat,
             kategorierResultat,
             oppgaverKategorierResultat) = await (nyPrøve,
                                                  nyeDeltakere,
                                                  nyeKategorier,
                                                  nyeOppgaverKategorier)
        self.prøve = prøveResultat
        self.deltakere = deltakereResultat
        self.kategorier = kategorierResultat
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
    
    nonisolated func hentAlleOppgaver(prøveID: Proverdeler.ID?) async -> [Oppgaver] {
        let nyeOppgaver = await withErrorReporting {
            try await database.read { db in
                try Oppgaver
                    .join(Proverdeler.all) {$0.provedelerId.eq($1.id)}
                    .where { $1.proveId.eq(prøveID ?? "")}
                    .fetchAll(db)
            }
        }
        return nyeOppgaver?.map({$0.0}) ?? []
    }
    
    nonisolated func hentAllePoenger(prøveID: Prover.ID) async -> [PoengNøkkel: Poenger] {
        let poengerFraDatabase = await withErrorReporting {
            try await database.read { db in
                try Poenger
                    .join(Oppgaver.all) { poeng, oppgave in
                        poeng.oppgaveId.eq(oppgave.id)
                    }
                    .join(Proverdeler.all) { poeng, oppgave, del in
                        oppgave.provedelerId.eq(del.id)
                    }
                    .where{ poeng, oppgave, del in
                        del.proveId.eq(prøveID)
                        
                    }
                    .select { poeng, oppgave, del in
                        poeng
                    }
                    .fetchAll(db)
            }
        }
    
        var poengerDict: [PoengNøkkel: Poenger]  = [:]
        for poeng in poengerFraDatabase ?? [] {
            poengerDict[PoengNøkkel(deltakerId: poeng.deltakerId, oppgaveId: poeng.oppgaveId)] = poeng
        }
        return poengerDict
    }
    
    
    nonisolated func hentOppgaver(prøvedelerID: Proverdeler.ID?) async -> [Oppgaver] {
        let nyeOppgaver = await withErrorReporting {
            try await database.read { db in
                try Oppgaver
                    .where { $0.provedelerId.eq(prøvedelerID ?? "")}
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
    
    nonisolated func hentPoenger(prøvedelerID: Proverdeler.ID) async -> [PoengNøkkel: Poenger] {
        let poengerFraDatabase = await withErrorReporting {
            try await database.read { db in
                try Poenger
                    .join(Oppgaver.all) {$0.oppgaveId.eq($1.id)}
                    .where{$1.provedelerId.eq(prøvedelerID)}
                    .select {($0, $1.provedelerId)}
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
                try OppgaverKategorier
                    .join(Oppgaver.all) { oppkatt, oppgave in
                        oppkatt.OppgaveId.eq(oppgave.id)
                    }
                    .join(Proverdeler.all) { oppkatt, oppgave, del in
                        oppgave.provedelerId.eq(del.id)
                    }
                    .where{ oppkatt, oppgave, del in
                        del.proveId.eq(prøveID)
                    }
                    .select{ oppkatt, oppgave, del in
                        (oppkatt, oppgave)
                    }
                    .fetchAll(db)
            }
        }
        return nyeOppgaverKategorier ?? []
    }
   
   
    nonisolated func hentKategorier(prøveID: Prover.ID) async  -> [Kategorier] {
       let nyeKategorier = await withErrorReporting {
           try await database.read { db in
               try Kategorier
                   .where{$0.proveId.eq(prøveID)}
                   .fetchAll(db)
           }
       }
       return nyeKategorier ?? []
   }
    
    nonisolated func hentProverdeler(prøveID: Prover.ID) async -> [Proverdeler] {
        let nyeProverdeler = await withErrorReporting {
            try await database.read { db in
                try Proverdeler
                    .where{$0.proveId.eq(prøveID)}
                    .fetchAll(db)
            }
        }
        return nyeProverdeler ?? []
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

