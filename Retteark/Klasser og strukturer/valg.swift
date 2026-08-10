//
//  valg.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 06/08/2026.
//

import SwiftUI


class Valg: ObservableObject {
    @Published var valgtKlasseID: Klasser.ID?
    @Published var valgtPrøveID: Prover.ID?
    @Published var valgtDeltakerID: Deltakere.ID?
    
}

