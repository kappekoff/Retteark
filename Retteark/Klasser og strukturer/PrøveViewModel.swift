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
        
        async let nyPrøve = hentPrøve()
        async let nyeOppgaver = hentOppgaver()
        async let nyeDeltakere = hentDeltakere()
        async let nyeKategorier = hentKategorier()
        async let nyePoenger = hentPoenger()
        async let nyeOppgaverKategorier = hentOppgaverKategorierForProve()
        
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
    
    func hentPrøve() async -> Prover? {
        var nyPrøve: Prover? = nil
        let prøveID = valgtPrøveID
        await withErrorReporting {
            try await database.read { db in
                nyPrøve = try Prover
                    .where { $0.id.eq(prøveID ?? "")}
                    .fetchOne(db)
            }
        }
        return nyPrøve
    }
    
    func hentOppgaver() async -> [Oppgaver] {
        var nyeOppgaver: [Oppgaver] = []
        let prøveID = valgtPrøveID
        await withErrorReporting {
            try await database.read { db in
                nyeOppgaver = try Oppgaver
                    .where { $0.proveId.eq(prøveID ?? "")}
                    .fetchAll(db)
            }
        }
        return nyeOppgaver
    }
    
    func hentDeltakere() async -> [Deltakere] {
        var nyeDeltakere: [Deltakere] = []
        let prøveID = valgtPrøveID
        await withErrorReporting {
            try await database.read { db in
                nyeDeltakere = try Deltakere
                    .where { $0.proveId.eq(prøveID ?? "")}
                    .order(by: {$0.navn.lower()})
                    .fetchAll(db)
            }
        }
        return nyeDeltakere
    }
    
    func hentPoenger() async -> [PoengNøkkel: Poenger] {
        var poengerFraDatabase: [(Poenger, Prover.ID)] = []
        let prøveID = valgtPrøveID
        await withErrorReporting {
            try await database.read { db in
                poengerFraDatabase = try Poenger.join(Oppgaver.all) {$0.oppgaveId.eq($1.id)}
                    .where{$1.proveId.eq(prøveID ?? "")}
                    .select {($0, $1.proveId)}
                    .fetchAll(db)
            }
        }
        
        var poengerDict: [PoengNøkkel: Poenger]  = [:]
        for poeng in poengerFraDatabase {
            poengerDict[PoengNøkkel(deltakerId: poeng.0.deltakerId, oppgaveId: poeng.0.oppgaveId)] = poeng.0
        }
        
        return poengerDict
        
        
    }
    
    func hentOppgaverKategorierForProve() async -> [(OppgaverKategorier, Oppgaver)]{
        var nyeOppgaverKategorier:[(OppgaverKategorier, Oppgaver)] = []
        let prøveID = valgtPrøveID
        await withErrorReporting {
            try await database.read { db in
                nyeOppgaverKategorier = try OppgaverKategorier.join(Oppgaver.all) { $0.OppgaveId.eq($1.id) }
                    .where{ $1.proveId.eq(prøveID ?? "")}
                    .select{($0, $1)}
                    .fetchAll(db)
            }
        }
        return nyeOppgaverKategorier
    }
   
   
   func hentKategorier() async  -> [Kategorier]{
       var nyeKategorier: [Kategorier] = []
       let prøveID = valgtPrøveID
       await withErrorReporting {
           try await database.read { db in
               nyeKategorier = try Kategorier
                   .where{$0.proveId .eq(prøveID ?? "ingenvalgtPRøveID")}
                   .fetchAll(db)
           }
       }
       return nyeKategorier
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
    
    func oppdaterOppgaver(oppgave: Oppgaver) async {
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
