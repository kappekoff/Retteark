//
//  klasseVisning.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 09/09/2022.
//

import SwiftUI
import SQLiteData

struct klasseVisning: View {
    @ObservationIgnored @Dependency(\.defaultDatabase) var database
    @Environment(\.openWindow) var openWindow
    @EnvironmentObject var valg: Valg
    
    @Binding var pvm: PrøveViewModel

    @State private var visSideKolonner = NavigationSplitViewVisibility.all
    
    @State private var trykketPåSlettKlasse: (vis: Bool, id: Klasser.ID?) = (false, nil)
    @State private var trykketPåSlettPrøve: (vis: Bool, id: Prover.ID?) = (false, nil)
    
    @Binding var klasser: [Klasser] 
    @Binding var prøver: [Prover]

    var body: some View {
        NavigationSplitView(columnVisibility: $visSideKolonner){
            List(selection: $valg.valgtKlasseID) {
                ForEach(klasser){ valgtKlasse in
                    HStack {
                        Text(valgtKlasse.navn)
                        Spacer()
                        Text(valgtKlasse.skoleår)
                    }
                    .font(.title)
                    .tag(valgtKlasse.id)
                    .contextMenu {
                        Button(role: .destructive) {
                            let id = valgtKlasse.id
                            trykketPåSlettKlasse = (true, id)
                        } label: {
                            Label("Slett", systemImage: "trash")
                        }
                        Button {
                            valg.valgtKlasseID = valgtKlasse.id
                            openWindow(id: "redigerKlasse")
                        } label: {
                            Label("Rediger", systemImage: "square.and.pencil")
                        }
                    }
                }
                .alert("Slett klasse?", isPresented: $trykketPåSlettKlasse.vis) {
                    Button("Avbryt", role: .cancel) {}
                    Button("Slett", role: .destructive) {
                        if let klasseId = trykketPåSlettKlasse.id {
                            if let klasse = klasser.first(where:  {klasse in klasse.id == klasseId}) {
                                Task {
                                    await slettKlasseFraListe(klasse: klasse)
                                }
                            }
                        }
                    }
                } message: {
                        Text("Er du sikker?")
                }
           }
            .navigationTitle("Klasser")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        openWindow(id: "nyKlasse")
                    } label: {
                        Image(systemName: "plus.circle").foregroundColor(.green)
                    }
                }
            }
            //.toolbar(removing: .sidebarToggle)
            } content: {
            if (valg.valgtKlasseID != nil) {
                List(selection: $valg.valgtPrøveID) {
                    ForEach(prøver){ valgtPrøve in
                        Text(valgtPrøve.navn).font(.title2)
                            .contextMenu {
                                Button(role: .destructive) {
                                    let id = valgtPrøve.id
                                    trykketPåSlettPrøve = (true, id)
                                } label: {
                                    Label("Slett", systemImage: "trash")
                                }
                                //
                            }
                    }
                    .alert("Slett Prøve?", isPresented: $trykketPåSlettPrøve.vis) {
                        Button("Avbryt", role: .cancel) {}
                        Button("Slett", role: .destructive) {
                            if let prøveId = trykketPåSlettPrøve.id {
                                if let valgtPrøve = prøver.first(where:  {$0.id == prøveId}) {
                                    Task {
                                        await slettPrøveFraKlasse(prøve: valgtPrøve)
                                    }
                                }
                            }
                        }
                    } message: {
                            Text("Er du sikker?")
                    }
                }
                .navigationTitle("Prøver")
                .toolbar{
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            openWindow(id: "leggTilPrøve")

                        } label: {
                            Image(systemName: "plus.circle").foregroundColor(.green)
                        }
                    }
                }
            }
            else {
                Text("Velg klasse")
            }
        } detail: {
            /*VStack {
                HStack {
                    Button {
                        print("visSideKolonner før \(visSideKolonner)")
                        withAnimation(.easeOut(duration: 0.2)){
                            switch visSideKolonner {
                            case .all:
                                visSideKolonner = .doubleColumn
                            case .doubleColumn:
                                visSideKolonner = .detailOnly
                            case .detailOnly:
                                visSideKolonner = .all
                            default:
                                visSideKolonner = .all
                            }
                            print("visSideKolonner etter \(visSideKolonner)")
                        }
                    } label: {
                        Image(systemName: "sidebar.left")
                            .font(.title2)
                    }
                    Spacer()
                }*/
                ContentView(valgtKlasseID: valg.valgtKlasseID, valgtPrøveID: valg.valgtPrøveID, pvm: $pvm)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            //}
            
        }
        .onChange(of: valg.valgtKlasseID) {
            Task {
                await hentProverForKlasse()
            }
        }
        .task {
            await hentKlasser()
        }
    }
    
    func slettKlasseFraListe(klasse: Klasser) async {
        let midlertidigKlasse = klasser.first(where: {$0.id == klasse.id}) ?? Klasser(id: klasse.id, navn: klasse.navn, skoleår: klasse.skoleår)
        await withErrorReporting {
            try await database.write { db in
                try Klasser.delete(midlertidigKlasse).execute(db)
            }
        }
        klasser.removeAll { kl in
            kl.id == klasse.id
        }
    }
    
    func slettPrøveFraKlasse(prøve: Prover) async {
        let midlertidigPrøve = prøver.first(where: {$0.id == prøve.id}) ?? Prover(id: prøve.id, navn: prøve.navn, visEleverKarakter: prøve.visEleverKarakter, klasseId: prøve.klasseId)
        await withErrorReporting {
            try await database.write { db in
                try Prover.delete(midlertidigPrøve).execute(db)
            }
        }
        prøver.removeAll { pr in
            pr.id == prøve.id
        }
    }
    
    func funksjonSomIkkeSletterNoe(at indeksset: IndexSet) {
        print("funksjonSomIkkeSletterNoe: Ingen skal noen gang komme hit. Hva gjør du her?")
    }
    
    func hentProverForKlasse() async {
        await withErrorReporting {
            try await database.read { db in
                prøver = try Prover
                    .where{ $0.klasseId.eq(self.valg.valgtKlasseID ?? "")}
                    .fetchAll(db)
            }
        }
    }

    
    func hentKlasser() async {
        await withErrorReporting {
            try await database.read { db in
                klasser = try Klasser
                    .fetchAll(db)
            }
        }
    }
}

