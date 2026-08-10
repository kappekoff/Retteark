//
//  VisElevTilbakemleding.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 05/09/2022.
//

import SwiftUI


enum VisElevTilbakemleding: Identifiable  {
    case valgtElev(deltaker: Deltakere)
    case velgtInstillinger(proveID: Prover.ID)
    case valgtKategorier
    case velgtKlassesammendrag
    case viserProgressView
    
    var id: String {
        switch self {
        case .valgtElev:
            return "valgtElev"
        case .velgtInstillinger:
            return "velgtInstillinger"
        case .valgtKategorier:
            return "valgtKategorier"
        case .velgtKlassesammendrag:
            return "velgtKlassesammendrag"
        case .viserProgressView:
          return "viserProgressView"
            
        }
            
    }
}
