//
//  PrøveViewModel.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 10/06/2026.
//

import SwiftUI
import SQLiteData


@Observable
class PrøveViewModel {
    @ObservationIgnored @Dependency(\.defaultDatabase) var database

    var prøve: Prover?
    var oppgaver: [Oppgaver] = []
    var deltakere: [Deltakere] = []
    var poenger: [(Poenger, Prover.ID)] = []
    var kategorier: [Kategorier] = []
    var oppgaverKategorier: [(OppgaverKategorier, Oppgaver)] = []
    
    var valgtKlasseID: Klasser.ID?
    var valgtPrøveID: Prover.ID?
    
    func  oppdaterPrøve(valgtKlasseID: Klasser.ID, valgtPrøveID: Prover.ID) async {
        self.valgtKlasseID = valgtKlasseID
        self.valgtPrøveID = valgtPrøveID
        
        await hentPrøve()
        await hentOppgaver()
        await hentDeltakere()
        await hentPoenger()
        await hentKategorier()
        await hentOppgaverKategorierForProve()
    }
    
    func hentPrøve() async {
        await withErrorReporting {
            try await database.read { db in
                prøve = try Prover
                    .where { $0.id.eq(self.valgtPrøveID ?? "")}
                    .fetchOne(db)
            }
        }
    }
    
    func hentOppgaver() async {
        await withErrorReporting {
            try await database.read { db in
                oppgaver = try Oppgaver
                    .where { $0.proveId.eq(self.valgtPrøveID ?? "")}
                    .fetchAll(db)
            }
        }
    }
    
    func hentDeltakere() async {
        await withErrorReporting {
            try await database.read { db in
                deltakere = try Deltakere
                    .where { $0.proveId.eq(self.valgtPrøveID ?? "")}
                    .order(by: {$0.navn.lower()})
                    .fetchAll(db)
            }
        }
    }
    
    func hentPoenger() async {
        await withErrorReporting {
            try await database.read { db in
                poenger = try Poenger.join(Oppgaver.all) {$0.oppgaveId.eq($1.id)}
                    .where{$1.proveId.eq(valgtPrøveID ?? "")}
                    .select {($0, $1.proveId)}
                    .fetchAll(db)
            }
        }
    }
    
    func hentOppgaverKategorierForProve() async {
        await withErrorReporting {
            try await database.read { db in
                oppgaverKategorier = try OppgaverKategorier.join(Oppgaver.all) { $0.OppgaveId.eq($1.id) }
                    .where{ $1.proveId.eq(valgtPrøveID ?? "")}
                    .select{($0, $1)}
                    .fetchAll(db)
            }
        }
    }
   
   
   func hentKategorier() async {
       await withErrorReporting {
           try await database.read { db in
               kategorier = try Kategorier
                   .where{$0.proveId .eq(valgtPrøveID ?? "ingenvalgtPRøveID")}
                   .fetchAll(db)
           }
       }
   }
    
    func lagrePoeng(deltaker: Deltakere, oppgave: Oppgaver, nyVerdi: String) async {
        await withErrorReporting {
            try await database.write { db in
                if let poeng = self.poenger.first(where: {$0.0.oppgaveId == oppgave.id && $0.0.deltakerId == deltaker.id})?.0{
                    let midlertidigPoeng = Poenger(oppgaveId: poeng.oppgaveId, deltakerId: poeng.deltakerId, poeng: nyVerdi, id: poeng.id)
                    try Poenger.update(midlertidigPoeng).execute(db)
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
