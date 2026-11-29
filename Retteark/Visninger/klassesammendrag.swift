//
//  klassesammendrag.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 20/12/2022.
//

import SwiftUI
import Charts
import SQLiteData

struct Klassesammendrag: View {
    @State var visFilvelger: Bool = false
    
    @Binding var pvm: PrøveViewModel
    
    var body: some View {
        VStack {
            HStack {
                Text("Klassesammendrag").font(.largeTitle)
                Button {
                  visFilvelger.toggle()
                }
                 label: {
                    Image(systemName: "square.and.arrow.up.fill")
                }
                 .fileExporter(isPresented: $visFilvelger, document: PDFDocument(pdfData: Data()), contentType: .pdf, defaultFilename: "\(pvm.prøve?.navn ?? "Fant ikke prøve") klassesammendrag.pdf") { result in
                   switch result {
                    case .success(let file):
                     lagPDF(innhold: VStack {
                         Text(pvm.prøve?.navn ?? "Fant ikke prøve").font(.largeTitle)
                         Text("Kategorier").font(.title)
                         kategoriSammendrag(pvm: $pvm)
                         Text("Karakterer").font(.title)
                         Stolpediagram(pvm: $pvm).frame(height: 500)
                     }, filplassering: file)
                    case .failure(let error):
                     print(error)
                  }
                }
            }
            ScrollView {
                Text("Oppgaver").font(.title)
                OppgaveKlasseSammendrag(pvm: pvm)
                Text("Kategorier").font(.title)
                kategoriSammendrag(pvm: $pvm)
                Text("Karakterer").font(.title)
                Stolpediagram(pvm: $pvm).frame(height: 500)
            }
        }
    }
}

struct OppgaveKlasseSammendrag: View {
    var pvm: PrøveViewModel
    let poengKolonner = [GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0),GridItem(.fixed(60), spacing: 0), GridItem(.fixed(60), spacing: 0)]
    
    var body: some View {
        ForEach(pvm.prøveDeler) { del in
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
            }
        }
        
    }
    
    func poengSomString(oppgaveId: Oppgaver.ID) -> String {
        var sum = 0.0
        
        for deltaker in pvm.deltakere {
            sum += hentPoengForOppgave(oppgaveId: oppgaveId, deltakerId: deltaker.id) ?? 0
        }
        
        return String(round(10*sum/Double(pvm.deltakere.count))/10)
    }
    
    func hentPoengForOppgave(oppgaveId: Oppgaver.ID, deltakerId: Deltakere.ID) -> Double? {
        let poeng = pvm.poenger[PoengNøkkel(deltakerId: deltakerId, oppgaveId: oppgaveId)]?.poeng
        if let poeng = poeng {
            if let poengVerdi = NumberFormatter.formatter.number(from: poeng)?.doubleValue {
                return poengVerdi
            }
        }
        return nil
    }
}
struct Stolpediagram: View {
    
    @Binding var pvm: PrøveViewModel
    @State var karakterer: [Karakter] = []
    
    var yAkse: [Int] {
        stride(from: 0, to: (karakterer.max(by: {$0.count < $1.count})?.count ?? 29) + 1, by: 1).map{$0}
    }
    
    var body: some View {
        Chart {
            ForEach(karakterer) { karakter in
                BarMark(
                    x: .value("Karakter", karakter.type),
                    y: .value("Antall", karakter.count)
                )
                .foregroundStyle(.blue)
            }
        }
        .chartXAxis(content: {
            AxisMarks { value in
                AxisValueLabel {
                    if let karakter = value.as(String.self) {
                        Text(karakter)
                            .font(.title2)
                        }
                    }
                }
            })
        .chartYAxis(content: {
            AxisMarks(position: .leading, values: yAkse) { value in
                AxisValueLabel {
                    if let antall = value.as(Int.self) {
                        Text(String(antall))
                            .font(.title2)
                        }
                }
                AxisGridLine(
                    centered: true,
                    stroke: StrokeStyle(dash: [2]))
                        .foregroundStyle(Color.gray)
                }
        })
        .task {
            karakterer = await finnKarakterSammensetning()
        }
    }
                
        
    func finnKarakterSammensetning() async -> [Karakter] {
        let karaktergrenser = Testdata().karaktergrenser_test
        var karakterer:[Karakter]  = []
        for karakter in karaktergrenser.reversed() {
            if(karakterer.firstIndex(where: {$0.type == String(karakter.karakter[karakter.karakter.startIndex])}) == nil){
                karakterer.append(Karakter(type: String(karakter.karakter[karakter.karakter.startIndex]), count: 0))
            }
        }
        
        for deltaker in pvm.deltakere {
            for j in 0..<karakterer.count {
                let karakter =  karakterView(deltaker: deltaker, pvm: pvm, indeks: 0, låstKarakter: Binding.constant(deltaker.låstKarakter)).finnKarakter()
                if let karakter = karakter {
                    if(String(Int(round(karakter))) == karakterer[j].type){
                        karakterer[j].count += 1
                    }
                }
            }
        }
        return karakterer
    }
}


struct Karakter: Identifiable, Equatable  {
    var type: String
    var count: Int
    var id = UUID()
}


struct kategoriSammendrag: View {
    
    @Binding var pvm: PrøveViewModel
    
    let kategoriKolonner = [
        GridItem(.fixed(150)), GridItem(.fixed(150)), GridItem(.fixed(150))]
    let farger: [Color] = [Color.teal, Color.red, Color.green, Color.indigo, Color.brown, Color.mint, Color.orange, Color.pink, Color.purple, Color.yellow, Color.gray, Color.cyan]
    
    var body: some View {
        LazyVGrid(columns: kategoriKolonner, spacing: 30) {
            ForEach(Array(pvm.kategorier.enumerated()), id: \.element.id) { index, kategori in
                if(maxPoengKategori(kategori: kategori) > 0) {
                    VStack {
                        Text(kategori.navn)
                        kakediagram(desimaltall: Double(deltakerPoengKategori(kategori: kategori)/maxPoengKategori(kategori: kategori)), farge:farger[index % farger.count])
                            .frame(width: 150, height: 150, alignment: .center)
                        Text(String(round(deltakerPoengKategori(kategori: kategori)*100)/100) + "/" + String(maxPoengKategori(kategori: kategori)))
                    }
                }
            }
        }
    }
    
    func deltakerPoengKategori(kategori: Kategorier) -> Double {
        var totalSum: Double = 0
        var antallDeltakere: Double  = 0
        for deltaker in pvm.deltakere {
            var deltakerSum: Double = 0
            if deltakerHarLevert(deltaker: deltaker){
                for oppgave in pvm.alleOppgaver {
                    if(pvm.oppgaverKategorier.contains(where: {$0.0.KategoriId == kategori.id && $0.0.OppgaveId == oppgave.id})){
                        guard let  poengSomString = (pvm.allePoenger[PoengNøkkel(deltakerId: deltaker.id, oppgaveId: oppgave.id)]?.poeng) else {
                            break
                        }
                        if let poengSomTall = NumberFormatter.formatter.number(from: poengSomString) {
                            deltakerSum += poengSomTall.doubleValue
                        }

                    }
                }
                antallDeltakere += 1
                totalSum += deltakerSum
            }
        }
        return antallDeltakere > 0 ? (totalSum/antallDeltakere) : 0
    }
    
    func deltakerHarLevert(deltaker: Deltakere) -> Bool {
        for poeng in pvm.allePoenger.values {
            if(poeng.deltakerId == deltaker.id) {
                if (NumberFormatter.formatter.number(from: poeng.poeng) != nil)  {
                    return true
                }
            }
        }
        return false
    }
    
    func maxPoengKategori(kategori: Kategorier) -> Double {
        var sum: Double = 0
        for oppgavekategori in pvm.oppgaverKategorier {
            if(oppgavekategori.0.KategoriId == kategori.id) {
                sum += oppgavekategori.1.maksPoeng ?? 0
            }
        }
        return sum
    }
}
