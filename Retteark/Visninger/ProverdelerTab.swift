//
//  ProverdelerTab.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 25/07/2026.
//

import SwiftUI

struct ProverdelerTab: View {
    @Binding var pvm: PrøveViewModel

    @State private var valgtProverdel: Proverdeler.ID?
    var body: some View {
        if(pvm.prøveDeler.count > 1) {
            TabView(selection: $valgtProverdel) {
                ForEach(pvm.prøveDeler) { provedel in
                    Tab(value: provedel.id) {
                        poengTabellView(pvm: $pvm)
                            .padding([.bottom, .leading, .trailing])
                    }
                }
            }
            .task(id: valgtProverdel) {
                await pvm.oppdaterValgtPrøvedel(valgtPrøvedel: valgtProverdel ?? "")
            }
        }
        else {
            poengTabellView(pvm: $pvm)
                .padding([.bottom, .leading, .trailing])
        }
        
    }
}

