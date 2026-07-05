//
//  kategoriView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 22/08/2022.
//

import SwiftUI
import SQLiteData


struct kategoriView: View {
    
    @Binding var viserSheet: VisElevTilbakemleding?
    @Dependency(\.defaultDatabase) var database
    @Binding var pvm: PrøveViewModel

    
    var body: some View {
        VStack {
            Text("Kategorier og oppgaver").font(.largeTitle)
            Grid(horizontalSpacing: 0, verticalSpacing: 0){
                GridRow{
                    Color.green.gridCellUnsizedAxes([.horizontal, .vertical])
                        .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                        .border(.primary)
                    ForEach($pvm.oppgaver){oppgave in
                        Text(oppgave.navn.wrappedValue)
                            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                            .border(.primary)
                            .background(.green)
                    }
                }
                ForEach($pvm.kategorier){ kategori in
                    GridRow() {
                        kategorierRad(kategori: kategori)
                            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                            .border(.primary)
                            .background(.orange)
                        ForEach(pvm.oppgaver){oppgave in
                            kategoriOgOppgaveCelleView(kategori: kategori.wrappedValue,
                                                       oppgave: oppgave,
                                                       pvm: $pvm,
                                                       verdi: pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id}),
                                                       oppgaveKategoriId: pvm.oppgaverKategorier.first(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})?.0.id
                            )
                        }
                    }
                }
                GridRow {
                    Button {
                        Task {
                            await leggTilKategori()
                        }
                    } label: {
                        Image(systemName: "plus.circle").foregroundColor(.green)
                    }
                    .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                    .border(.primary)
                    ForEach(pvm.oppgaver){oppgave in
                        Color.green.gridCellUnsizedAxes([.horizontal, .vertical])
                            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
                            .border(.primary)
                    }
                }
            }
            Button("Lukk") {
                viserSheet = nil
            }
        }
    }

    
    func leggTilKategori() async {
        let nyKategori = Kategorier(id: UUID().uuidString, navn: "Ny ketegori", proveId: pvm.valgtPrøveID ?? "")
        await withErrorReporting {
            try await database.write { db in
                try Kategorier.insert{nyKategori}.execute(db)
                
            }
        }
        pvm.kategorier.append(nyKategori)
    }
}

struct kategoriOgOppgaveCelleView : View {
    @Dependency(\.defaultDatabase) var database
   
    let kategori: Kategorier
    let oppgave: Oppgaver
    @Binding var pvm: PrøveViewModel

    @State var verdi: Bool
    let oppgaveKategoriId: String?
    
    var body: some View {
        Toggle("", isOn: $verdi)
            .frame(minWidth: 0, maxWidth: 75, minHeight: 0, maxHeight: 50)
            .border(.primary)
            .onChange(of: verdi) { oldValue, newValue in
                if(newValue == true) {
                    Task {
                        let midlertidigOppgaveKategori = OppgaverKategorier(id: UUID().uuidString, KategoriId: kategori.id, OppgaveId: oppgave.id)
                        await withErrorReporting {
                            try await database.write { db in
                                try  OppgaverKategorier.insert{midlertidigOppgaveKategori}.execute(db)
                                
                            }
                        }
                        pvm.oppgaverKategorier.append((midlertidigOppgaveKategori, oppgave))
                    }
                }
                else {
                    Task {
                        await withErrorReporting {
                            try await database.write { db in
                                let midlertidigOppgavveKategori = OppgaverKategorier(id: oppgaveKategoriId ?? "", KategoriId: kategori.id, OppgaveId: oppgave.id)
                                try OppgaverKategorier.delete(midlertidigOppgavveKategori).execute(db)
                            }
                        }
                    }

                }
            }
            .onAppear {
                verdi = oppgaveKategoriId != nil
            }
                    
            
    }
}
