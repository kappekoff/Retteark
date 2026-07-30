//
//  ContentView.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 08/07/2022.
//

import SwiftUI
import SQLiteData


struct ContentView: View {
    var valgtKlasseID: Klasser.ID?
    var valgtPrøveID: Prover.ID?
    
    @Binding var pvm: PrøveViewModel
    
    @State var viserSheet: VisElevTilbakemleding? = nil
    @State var visFilvelger: Bool = false
    @State var tilbakemledingerLaget: Double = 0.0
    @State private var valgtProverdel: Proverdeler.ID?
    
    
    var body: some View {
        if let valgtKlasseID = valgtKlasseID {
            if let valgtPrøveID = valgtPrøveID {
                VStack {
                    HStack {
                        if pvm.prøveDeler.count > 1 {
                            Picker("Prøvedel", selection: $valgtProverdel) {
                                ForEach(pvm.prøveDeler) { provedel in
                                    Text(provedel.navn).tag(provedel.id as Proverdeler.ID?)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                        Button(action: {
                            viserSheet = .valgtKategorier
                            
                        }, label: {
                            Image(systemName: "squareshape.split.3x3")
                        })
                        .keyboardShortcut("k")
                        Button(action: {
                            viserSheet = .velgtInstillinger(proveID: valgtPrøveID)
                            
                        }, label: {
                            Image(systemName: "gear")
                        })
                        .keyboardShortcut("i")
                        Button {
                            visFilvelger.toggle()
                         } label: {
                             Image(systemName: "square.and.arrow.up.circle.fill")
                         }
                         .fileExporter(isPresented: $visFilvelger, documents: [PDFDocument(pdfData: Data())], contentType: .directory) { result in
                             switch result {
                             case .success(let file):
                                 viserSheet = .viserProgressView
                                 let dataPath = file.first!.deletingLastPathComponent().appendingPathComponent("\(file.first!.deletingPathExtension().lastPathComponent)")
                             do {
                                 try FileManager.default.removeItem(at: file.first!)
                                 try FileManager.default.createDirectory(atPath: dataPath.path, withIntermediateDirectories: true, attributes: nil)
                             } catch {
                                 print(error.localizedDescription)
                             }
                             for deltaker in pvm.deltakere {
                                 if let prøve = pvm.prøve {
                                     lagPDF(innhold: VStack {
                                         Text(deltaker.navn).font(.largeTitle)
                                         hovedinnhold(deltaker: deltaker, pvm: $pvm, visElevTilbakemleding: Binding.constant(.valgtElev(deltaker: deltaker)), lagerPDF: true)
                                     }, filplassering: dataPath.appendingPathComponent("\(prøve.navn)_\(deltaker.navn).pdf", conformingTo: .pdf))
                                 }
                             }
                             viserSheet = nil
                             case .failure(let error):
                             print(error)
                             }
                         }
                        Button(action: {
                            viserSheet = .velgtKlassesammendrag
                            
                        }, label: {
                            Image(systemName: "chart.bar.xaxis")
                        })
                        .keyboardShortcut("p")
                    }
                    .buttonStyle(.borderedProminent)
                    .fullScreenCover(item: $viserSheet, onDismiss: {
                        viserSheet = nil
                    })
                    { viserSheet in
                        switch viserSheet{
                        case .valgtKategorier:
                            kategoriView(viserSheet: $viserSheet, pvm: $pvm)
                        case .velgtInstillinger:
                            instillinger(viserSheet: $viserSheet, pvm: $pvm)
                        case .velgtKlassesammendrag:
                            Klassesammendrag(viserSheet: $viserSheet, pvm: $pvm)
                        case .viserProgressView:
                            ProgressView("Lagrer tilbakemeldinger", value: tilbakemledingerLaget)
                                .progressViewStyle(.circular)
                            
                        default:
                            Text("Du skal aldri komme hit")
                        }
                    }
                    if(pvm.lastetPrøveID == valgtPrøveID) {
                        ScrollView(.horizontal) {
                            poengTabellView(pvm: $pvm)
                                .padding([.bottom, .leading, .trailing])
                                .task(id: pvm.prøveDeler.map(\.id)) {
                                    if(valgtProverdel == nil || !pvm.prøveDeler.contains(where: {$0.id == valgtProverdel})) {
                                        valgtProverdel = pvm.prøveDeler.first?.id
                                    }
                                }
                                .task(id: valgtProverdel) {
                                    guard let valgtProverdel = valgtProverdel else {return}
                                    await pvm.oppdaterValgtPrøvedel(valgtPrøvedel: valgtProverdel)
                                }
                        }
                    }
                    else {
                        ProgressView()
                    }
                    
                    
                }
                .task(id: valgtPrøveID) {
                    await pvm.oppdaterPrøve(valgtKlasseID: valgtKlasseID, valgtPrøveID: valgtPrøveID)
                }
            }
            else {
                Text("Velg prøve")
            }
        }
    }
}
