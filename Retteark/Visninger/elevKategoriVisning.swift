//
//  elevKategoriVisning.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 02/09/2022.
//

import SwiftUI
import SQLiteData

struct elevTilbakemeldingVisning: View {
    var lagerPDF: Bool = false
    
    var deltaker: Deltakere
    @Binding var pvm: PrøveViewModel
    
    var body: some View {

        ScrollView {
            VStack {
                top(deltaker: deltaker, pvm: $pvm)
                hovedinnhold(deltaker: deltaker, pvm: $pvm, lagerPDF: false)
            }
        }
    }
}

struct top: View {
    @Dependency(\.defaultDatabase) var database
    var deltaker: Deltakere
    @Binding var pvm: PrøveViewModel
    @State var visFilvelger = false
      
    var body: some View {
        HStack {
            Text(deltaker.navn).font(.largeTitle).frame(alignment: .center)
            Button {
                visFilvelger.toggle()
            } label: {
                Image(systemName: "square.and.arrow.up.circle.fill")
            }
            .fileExporter(isPresented: $visFilvelger, document: PDFDocument(pdfData: Data()), contentType: .pdf, defaultFilename: "\(pvm.prøve?.navn ?? "Fant ikke prøvenavn")_\(deltaker.navn).pdf") { result in
                switch result {
                case .success(let file):
                    lagPDF(innhold: VStack {
                        top(deltaker: deltaker, pvm:$pvm)
                        hovedinnhold(deltaker: deltaker, pvm: $pvm, lagerPDF: true)
                    }, filplassering: file)
                case .failure(let error):
                    print(error)
                }
            }
            
        }
    }
}

struct hovedinnhold: View {
    @Dependency(\.defaultDatabase) var database
    var deltaker: Deltakere
    @Binding var pvm: PrøveViewModel
  
    var lagerPDF: Bool = false

    @State var framovermelding: String = ""
    let kategoriKolonner = [GridItem(.fixed(150)), GridItem(.fixed(150)), GridItem(.fixed(150))]
    let poengKolonner = [GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0)]
  
    let farger: [Color] = [Color.teal, Color.red, Color.green, Color.indigo, Color.brown, Color.mint, Color.orange, Color.pink, Color.purple, Color.yellow, Color.gray, Color.cyan]
    
    var body: some View {
        VStack(alignment: .leading){
            Text("Oppgaver").font(.title2).bold()
            ForEach(pvm.prøveDeler) {del in
                if (pvm.prøveDeler.count > 1) {
                    Text(del.navn).font(.headline)
                }
                LazyVGrid(columns: poengKolonner, alignment: .center, spacing: 10) {
                    ForEach(pvm.alleOppgaver.filter({$0.provedelerId == del.id})) { oppgave in
                        VStack(spacing: 0) {
                            Text(oppgave.navn)
                                .frame(width: 60, height: 20, alignment: .center)
                                .background(.green)
                                .border(.primary)
                                .fontWeight(.bold)
                            Text(String(oppgave.maksPoeng ?? -1))
                                .frame(width: 60, height: 20, alignment: .center)
                                .border(.primary)
                                .background(.orange)
                            Text(poengSomString(oppgaveId: oppgave.id))
                                .frame(width: 60, height: 20, alignment: .center)
                                .border(.primary)
                        }
                    }
                    VStack(spacing: 0) {
                        Image(systemName: "sum")
                            .frame(width: 60, height: 20, alignment: .center)
                            .background(.green)
                            .border(.primary)
                            .fontWeight(.bold)
                        Text(String(pvm.alleOppgaver.filter({$0.provedelerId == del.id}).map({$0.maksPoeng ?? 0}).reduce(0, +)))
                            .frame(width: 60, height: 20, alignment: .center)
                            .border(.primary)
                            .background(.orange)
                        Text(sumPoengForPrøvedel(del: del))
                            .frame(width: 60, height: 20, alignment: .center)
                            .border(.primary)
                    }
                    VStack(spacing: 0) {
                        Image(systemName: "percent")
                            .frame(width: 60, height: 20, alignment: .center)
                            .background(.green)
                            .border(.primary)
                            .fontWeight(.bold)
                        Text("100%")
                            .frame(width: 60, height: 20, alignment: .center)
                            .border(.primary)
                            .background(.orange)
                        Text(prosentPoengForPrøvedel(del: del))
                            .frame(width: 60, height: 20, alignment: .center)
                            .border(.primary)
                    }
                }
            }
            Text("Temaer").font(.title2).bold().padding(.top, 15)
            LazyVGrid(columns: kategoriKolonner, spacing: 30) {
                ForEach(Array(pvm.kategorier.filter({$0.proveId == pvm.prøve?.id ?? ""}).enumerated()), id: \.element.id) { kategoriIndex, kategori in
                    if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id})) {
                        VStack {
                            Text(kategori.navn)
                            kakediagram(desimaltall: kategoriDetakerPoeng(kategori: kategori)/kategoriMaxPoeng(kategori: kategori), farge:farger[kategoriIndex % farger.count])
                                    .frame(width: 150, height: 150, alignment: .center)
                            let deltakerPoeng = String(kategoriDetakerPoeng(kategori: kategori))
                            let maxPoeng = String(kategoriMaxPoeng(kategori: kategori))
                            let total = deltakerPoeng + "/" + maxPoeng
                            Text(total)
                        }
                    }
                }
            }
                
            Text(.init(lagElevtilbakemelding()))
                .frame(alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                
            if(lagerPDF) {
                Text(deltaker.framovermelding)
            }
            else {
                TextField("Framovermelding", text: $framovermelding, axis: .vertical)
                    .onAppear {
                        framovermelding = deltaker.framovermelding
                    }
                    .onChange(of: framovermelding) {
                        Task {
                            await withErrorReporting {
                                try await database.write { db in
                                    var midlertidiDeltaker = deltaker
                                        midlertidiDeltaker.framovermelding = framovermelding
                                    try Deltakere.update(midlertidiDeltaker).execute(db)
                                        
                                }
                            }
                        }
                    }
            }
                
            if(pvm.prøve?.visEleverKarakter ?? true){
                HStack {
                    Text("Karakter: ")
                    karakterView(deltaker: deltaker, pvm: pvm, indeks: 1, låstKarakter: Binding.constant(deltaker.låstKarakter), lagerPDF: lagerPDF)
                }
            }
                
        }
        .padding(20)
        .fixedSize(horizontal: false, vertical: lagerPDF)
    }
    
    func sumPoengForPrøvedel(del: Proverdeler) -> String {
        var sum = 0.0
        for  oppgave in pvm.alleOppgaver.filter({$0.provedelerId == del.id}){
            let poeng = pvm.allePoenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng
            if let poeng = poeng {
                if let poengVerdi = NumberFormatter.formatter.number(from: poeng)?.doubleValue {
                    sum += poengVerdi
                }
            }
        }
        return String(round(sum*10)/10)
    }
    
    func prosentPoengForPrøvedel(del: Proverdeler) -> String {
        var sumPoengAlleOppgaver = 0.0
        for  oppgave in pvm.alleOppgaver.filter({$0.provedelerId == del.id}){
            let poeng = pvm.allePoenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng
            if let poeng = poeng {
                if let poengVerdi = NumberFormatter.formatter.number(from: poeng)?.doubleValue {
                    sumPoengAlleOppgaver += poengVerdi
                }
            }
        }
        
        let sumMakspoengAlleOppgaver = pvm.alleOppgaver.filter({$0.provedelerId == del.id}).map({$0.maksPoeng ?? 0}).reduce(0, +)
        
        return String(format: "%.0f %%", (sumPoengAlleOppgaver/sumMakspoengAlleOppgaver)*100)
    }
        

    func poengSomString(oppgaveId: Oppgaver.ID) -> String {
        let poengString = pvm.allePoenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgaveId)]?.poeng ?? "???"
        return poengString
    }
    
    func kategoriMaxPoeng(kategori: Kategorier) -> Double {
        var sum: Double = 0
        for oppgave in pvm.oppgaver {
            if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})) {
                if let maksPoeng = oppgave.maksPoeng {
                    sum += maksPoeng
                }
            }
        }
        return sum
    }
        
    func kategoriDetakerPoeng(kategori: Kategorier) -> Double {
        var sum: Double = 0
        for oppgave in pvm.oppgaver {
            if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})) {
                if let maksPoengString = pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng {
                    if let maksPoeng = NumberFormatter.formatter.number(from: maksPoengString) as? Double {
                        sum += maksPoeng
                    }
                }
            }
        }
        return round(sum*10)/10
    }
    
    func kategoriMaxAllePoeng(kategori: Kategorier) -> Double {
        var sum: Double = 0
        for oppgave in pvm.alleOppgaver {
            if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})) {
                if let maksPoeng = oppgave.maksPoeng {
                    sum += maksPoeng
                }
            }
        }
        return sum
    }
        
    func kategoriDetakerAllePoeng(kategori: Kategorier) -> Double {
        var sum: Double = 0
        for oppgave in pvm.alleOppgaver {
            if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})) {
                if let maksPoengString = pvm.poenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng {
                    if let maksPoeng = NumberFormatter.formatter.number(from: maksPoengString) as? Double {
                        sum += maksPoeng
                    }
                }
            }
        }
        return sum
    }
  
  func lagElevtilbakemelding() -> String {
      let tilbakemeldinger = Testdata().tilbakemeldinger
      var høy: String = "**" + tilbakemeldinger[0].tekst + ":** "
      var middels: String = "**" + tilbakemeldinger[1].tekst + ":** "
      var lav: String = "**" + tilbakemeldinger[2].tekst + ":** "
      var taMedHøy: Bool = false
      var taMedMiddels: Bool = false
      var taMedLav: Bool = false
      for kategori in pvm.kategorier {
          if(kategoriDetakerAllePoeng(kategori: kategori)/kategoriMaxAllePoeng(kategori: kategori) > 0.8) {
                  høy += kategori.navn + ", "
                  taMedHøy = true
          }
              
             else if(kategoriDetakerPoeng(kategori: kategori)/kategoriMaxPoeng(kategori: kategori) > 0.5) {
                  middels += kategori.navn + ", "
                  taMedMiddels = true
          }
          else if(kategoriDetakerPoeng(kategori: kategori)/kategoriMaxPoeng(kategori: kategori) > 0) {
                  lav += kategori.navn + ", "
                  taMedLav = true
          }
      }
      
      middels = String(middels.dropLast(2))
      middels += "\n \n"
      høy = String(høy.dropLast(2))
      høy += "\n \n"
      lav = String(lav.dropLast(2))
      lav += "\n"
      
      var tilbakemelding: String = ""
      if(taMedHøy) {
          tilbakemelding += høy
      }
      if(taMedMiddels) {
          tilbakemelding += middels
      }
      if(taMedLav) {
          tilbakemelding += lav
      }
      return tilbakemelding
  }
}
