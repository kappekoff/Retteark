//
//  RettearkApp.swift
//  Retteark
//
//  Created by Stein Angel Braseth on 08/07/2022.
//

import SwiftUI
import SQLiteData
import OSLog
private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "RettearkApp", category: "Database")

@main
struct RettearkApp: App {
    init() {
        prepareDependencies {
            $0.defaultDatabase = appDatabase()
        }
    }
    var body: some Scene {
        WindowGroup {
            klasseVisning()
        }
    }
    
    func appDatabase() -> any DatabaseWriter {
        var config = Configuration()
        config.foreignKeysEnabled = true
        
        #if DEBUG
            config.prepareDatabase { db in
                db.trace(options: .profile) {
                    logger.debug("\($0.expandedDescription)")
                }
            }
        #endif
        var database: any DatabaseWriter
        let path = URL.documentsDirectory.appending(component: "Retteark.sqlite").path()
        logger.info(("open database at \( path )"))
        do {
            database = try DatabasePool(path: path, configuration: config)
        }
        catch {
            logger.error("Failed to open database: \(error)")
            fatalError("Failed to open database: \(error)")
        }
        
        var migrator = DatabaseMigrator()
          #if DEBUG
            migrator.eraseDatabaseOnSchemaChange = true
          #endif
        migrator.registerMigration("Create tables") { db in
            try #sql(
              """
              CREATE TABLE "Klasser" (
                  "id" TEXT PRIMARY KEY,
                  "navn" TEXT,
                  "skoleår" TEXT
              ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
               CREATE TABLE "Elever" (
                   "id" TEXT PRIMARY KEY,
                   "navn" TEXT,
                   "klasseId" TEXT NOT NULL REFERENCES "Klasser" ("id") ON DELETE CASCADE ON UPDATE NO ACTION  
              ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
              CREATE TABLE "Prover" (
                  "id" TEXT PRIMARY KEY,
                  "navn" TEXT,
                  "visEleverKarakter" INTEGER,
                  "klasseId" TEXT NOT NULL REFERENCES "Klasser" ("id") ON DELETE CASCADE ON UPDATE NO ACTION
              ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
              CREATE TABLE "Proverdeler" (
                  "id" TEXT PRIMARY KEY,
                  "navn" TEXT,
                  "proveId" TEXT NOT NULL REFERENCES "Prover" ("id") ON DELETE CASCADE ON UPDATE NO ACTION
              ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
               CREATE TABLE "Deltakere" (
                    "id" TEXT PRIMARY KEY,
                    "navn" TEXT,
                    "proveId" TEXT NOT NULL REFERENCES "Prover" ("id") ON DELETE CASCADE ON UPDATE NO ACTION,
                    "låstKarakter" INTEGER,
                    "karakter" TEXT,
                    "framovermelding" TEXT 
              ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
               CREATE TABLE "Oppgaver" (
                   "id" TEXT PRIMARY KEY,
                   "navn" TEXT,
                   "provedelerId" TEXT NOT NULL REFERENCES "Proverdeler" ("id") ON DELETE CASCADE ON UPDATE NO ACTION,
                   "maksPoeng" REAL,
                   "gammelMaksPoeng" REAL
               ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
                CREATE TABLE "Poenger" (
                    "id" TEXT PRIMARY KEY,
                    "oppgaveId" TEXT NOT NULL REFERENCES "Oppgaver" ("id") ON DELETE CASCADE ON UPDATE NO ACTION,
                    "deltakerId" TEXT NOT NULL REFERENCES "Deltakere" ("id") ON DELETE CASCADE ON UPDATE NO ACTION,
                    "poeng" TEXT
                ) STRICT
              """
            )
            .execute(db)
            try #sql(
              """
                CREATE TABLE Kategorier (
                    id TEXT PRIMARY KEY,
                    navn TEXT,
                    proveId TEXT NOT NULL REFERENCES Prover (id) ON DELETE CASCADE ON UPDATE NO ACTION
                ) STRICT
              """
            ).execute(db)
            try #sql(
              """
                CREATE TABLE OppgaverKategorier (
                    id TEXT PRIMARY KEY,
                    KategoriId TEXT NOT NULL REFERENCES Kategorier (id) ON DELETE CASCADE ON UPDATE NO ACTION,
                    OppgaveId TEXT NOT NULL REFERENCES Oppgaver (id) ON DELETE CASCADE ON UPDATE NO ACTION
                ) STRICT
              """
            ).execute(db)
          }
        
        migrator.registerMigration("Populate with test data") { db in

            // 1) Klasse
            try #sql(
                """
                INSERT INTO Klasser (id, navn, skoleår) VALUES
                ('klasse1', '3STA', '2025/2026')
                """
            ).execute(db)

            // 2) 30 elever med naturlige navn
            try #sql(
                """
                INSERT INTO Elever (id, navn, klasseId) VALUES
                ('elev1', 'Emma Hansen', 'klasse1'),
                ('elev2', 'Noah Johansen', 'klasse1'),
                ('elev3', 'Olivia Andersen', 'klasse1'),
                ('elev4', 'Jakob Kristiansen', 'klasse1'),
                ('elev5', 'Sofie Pedersen', 'klasse1'),
                ('elev6', 'Lucas Nilsen', 'klasse1'),
                ('elev7', 'Nora Larsen', 'klasse1'),
                ('elev8', 'William Karlsen', 'klasse1'),
                ('elev9', 'Sara Jensen', 'klasse1'),
                ('elev10', 'Oskar Olsen', 'klasse1'),
                ('elev11', 'Ingrid Berg', 'klasse1'),
                ('elev12', 'Filip Haugen', 'klasse1'),
                ('elev13', 'Maja Solberg', 'klasse1'),
                ('elev14', 'Aksel Strand', 'klasse1'),
                ('elev15', 'Frida Berge', 'klasse1'),
                ('elev16', 'Magnus Dahl', 'klasse1'),
                ('elev17', 'Emilie Vik', 'klasse1'),
                ('elev18', 'Tobias Rud', 'klasse1'),
                ('elev19', 'Amalie Foss', 'klasse1'),
                ('elev20', 'Elias Moen', 'klasse1'),
                ('elev21', 'Thea Bakke', 'klasse1'),
                ('elev22', 'Sander Lund', 'klasse1'),
                ('elev23', 'Mathilde Aas', 'klasse1'),
                ('elev24', 'Henrik Skogen', 'klasse1'),
                ('elev25', 'Julie Fjeld', 'klasse1'),
                ('elev26', 'Kristian Nygård', 'klasse1'),
                ('elev27', 'Vilde Sæther', 'klasse1'),
                ('elev28', 'Isak Rønning', 'klasse1'),
                ('elev29', 'Andrea Wold', 'klasse1'),
                ('elev30', 'Martin Eide', 'klasse1')
                """
            ).execute(db)

            // 3) To prøver
            try #sql(
                """
                INSERT INTO Prover (id, navn, visEleverKarakter, klasseId) VALUES
                ('proveKjemi', 'Naturfagsprøve: Kjemiske bindinger', 1, 'klasse1'),
                ('proveDerivasjon', 'Matematikkprøve: Derivasjon', 1, 'klasse1')
                """
            ).execute(db)

            // 4) Prøvedeler: Kjemiprøven har én del, Derivasjonsprøven har to
            try #sql(
                """
                INSERT INTO Proverdeler (id, navn, proveId) VALUES
                ('delKjemi1', 'Del 1', 'proveKjemi'),
                ('delDerivasjon1', 'Del 1', 'proveDerivasjon'),
                ('delDerivasjon2', 'Del 2', 'proveDerivasjon')
                """
            ).execute(db)

            // 5) Oppgaver: Kjemi = 30 oppgaver i én del
            try #sql(
                """
                WITH RECURSIVE seq(n) AS (
                    SELECT 1
                    UNION ALL
                    SELECT n + 1 FROM seq WHERE n < 30
                )
                INSERT INTO Oppgaver (id, navn, provedelerId, maksPoeng, gammelMaksPoeng)
                SELECT 'oppgaveKjemi' || n, CAST(n AS TEXT), 'delKjemi1', 10.0, NULL
                FROM seq
                """
            ).execute(db)

            // 6) Oppgaver: Derivasjon del 1 = 15 oppgaver (id 1–15)
            try #sql(
                """
                WITH RECURSIVE seq(n) AS (
                    SELECT 1
                    UNION ALL
                    SELECT n + 1 FROM seq WHERE n < 15
                )
                INSERT INTO Oppgaver (id, navn, provedelerId, maksPoeng, gammelMaksPoeng)
                SELECT 'oppgaveDerivasjon' || n, CAST(n AS TEXT), 'delDerivasjon1', 10.0, NULL
                FROM seq
                """
            ).execute(db)

            // 7) Oppgaver: Derivasjon del 2 = 20 oppgaver (id fortsetter 16–35, navn 1–20)
            try #sql(
                """
                WITH RECURSIVE seq(n) AS (
                    SELECT 1
                    UNION ALL
                    SELECT n + 1 FROM seq WHERE n < 20
                )
                INSERT INTO Oppgaver (id, navn, provedelerId, maksPoeng, gammelMaksPoeng)
                SELECT 'oppgaveDerivasjon' || (n + 15), CAST(n AS TEXT), 'delDerivasjon2', 10.0, NULL
                FROM seq
                """
            ).execute(db)

            // 8) 10 kategorier for hver prøve, med naturlige fagnavn
            try #sql(
                """
                INSERT INTO Kategorier (id, navn, proveId) VALUES
                ('kategoriKjemi1', 'Ionebinding', 'proveKjemi'),
                ('kategoriKjemi2', 'Kovalent binding', 'proveKjemi'),
                ('kategoriKjemi3', 'Polare bindinger', 'proveKjemi'),
                ('kategoriKjemi4', 'Upolare bindinger', 'proveKjemi'),
                ('kategoriKjemi5', 'Metallbinding', 'proveKjemi'),
                ('kategoriKjemi6', 'Hydrogenbinding', 'proveKjemi'),
                ('kategoriKjemi7', 'Elektronegativitet', 'proveKjemi'),
                ('kategoriKjemi8', 'Molekylgeometri', 'proveKjemi'),
                ('kategoriKjemi9', 'Van der Waals-krefter', 'proveKjemi'),
                ('kategoriKjemi10', 'Bindingsenergi', 'proveKjemi'),
                ('kategoriDerivasjon1', 'Derivasjonsregler', 'proveDerivasjon'),
                ('kategoriDerivasjon2', 'Produktregelen', 'proveDerivasjon'),
                ('kategoriDerivasjon3', 'Kvotientregelen', 'proveDerivasjon'),
                ('kategoriDerivasjon4', 'Kjerneregelen', 'proveDerivasjon'),
                ('kategoriDerivasjon5', 'Deriverte av polynomer', 'proveDerivasjon'),
                ('kategoriDerivasjon6', 'Deriverte av trigonometriske funksjoner', 'proveDerivasjon'),
                ('kategoriDerivasjon7', 'Deriverte av eksponentialfunksjoner', 'proveDerivasjon'),
                ('kategoriDerivasjon8', 'Tangentlinjer', 'proveDerivasjon'),
                ('kategoriDerivasjon9', 'Vekstfart', 'proveDerivasjon'),
                ('kategoriDerivasjon10', 'Optimering', 'proveDerivasjon')
                """
            ).execute(db)

            // 9) Kobling oppgave <-> kategori for Kjemiprøven (minst 3 ulike kategorier per oppgave, roterende)
            try #sql(
                """
                WITH oppgaveNum AS (
                    SELECT id AS oppgaveId,
                           CAST(SUBSTR(id, LENGTH('oppgaveKjemi') + 1) AS INTEGER) AS n
                    FROM Oppgaver
                    WHERE id LIKE 'oppgaveKjemi%'
                ),
                offsets(o) AS (
                    SELECT 0 UNION ALL SELECT 1 UNION ALL SELECT 2
                )
                INSERT INTO OppgaverKategorier (id, KategoriId, OppgaveId)
                SELECT
                    on2.oppgaveId || '_kat' || off.o,
                    'kategoriKjemi' || (((on2.n - 1 + off.o) % 10) + 1),
                    on2.oppgaveId
                FROM oppgaveNum on2
                JOIN offsets off
                """
            ).execute(db)

            // 10) Kobling oppgave <-> kategori for Derivasjonsprøven (n går 1–35 på tvers av begge deler)
            try #sql(
                """
                WITH oppgaveNum AS (
                    SELECT id AS oppgaveId,
                           CAST(SUBSTR(id, LENGTH('oppgaveDerivasjon') + 1) AS INTEGER) AS n
                    FROM Oppgaver
                    WHERE id LIKE 'oppgaveDerivasjon%'
                ),
                offsets(o) AS (
                    SELECT 0 UNION ALL SELECT 1 UNION ALL SELECT 2
                )
                INSERT INTO OppgaverKategorier (id, KategoriId, OppgaveId)
                SELECT
                    on2.oppgaveId || '_kat' || off.o,
                    'kategoriDerivasjon' || (((on2.n - 1 + off.o) % 10) + 1),
                    on2.oppgaveId
                FROM oppgaveNum on2
                JOIN offsets off
                """
            ).execute(db)

            // 11) Deltakere: alle 30 elever er deltaker på begge prøvene (30 x 2 = 60 rader)
            try #sql(
                """
                INSERT INTO Deltakere (id, navn, proveId, låstKarakter, karakter, framovermelding)
                SELECT
                    'deltaker_' || p.id || '_' || e.id,
                    e.navn,
                    p.id,
                    0,
                    '',
                    ''
                FROM Elever e
                CROSS JOIN Prover p
                """
            ).execute(db)

            // 12) Poeng for hver oppgave: én rad per (oppgave, deltaker) på samme prøve
            try #sql(
                """
                INSERT INTO Poenger (id, oppgaveId, deltakerId, poeng)
                SELECT
                    'poeng_' || o.id || '_' || d.id,
                    o.id,
                    d.id,
                    CAST(ROUND(o.maksPoeng * (0.5 + (ABS(RANDOM()) % 50) / 100.0), 1) AS TEXT)
                FROM Oppgaver o
                JOIN Proverdeler pd ON pd.id = o.provedelerId
                JOIN Deltakere d ON d.proveId = pd.proveId
                """
            ).execute(db)
        }
        do {
            try migrator.migrate(database)
        }
        catch {
            logger.error("Failed to migrate database: \(error)")
            fatalError("Failed to migrate database: \(error)")
        }
        return database
    }
}

@Table("Klasser")
struct Klasser: Codable, Identifiable {
    var id: String
    var navn: String
    var skoleår: String
}

@Table("Elever")
struct Elever: Codable, Identifiable {
    var id: String
    var navn: String
    var klasseId: String?
}

@Table("Prover")
struct Prover: Codable, Identifiable {
    var id: String
    var navn: String
    var visEleverKarakter: Bool
    var klasseId: String
}

@Table("Proverdeler")
struct Proverdeler: Codable, Identifiable {
    var id: String
    var navn: String
    var proveId: String
}

@Table("Oppgaver")
struct Oppgaver: Codable, Identifiable, Equatable {
    var id: String
    var navn: String
    var provedelerId: String
    var maksPoeng: Double?
    var gammelMaksPoeng: Double?
}

@Table("Deltakere")
struct Deltakere: Codable, Identifiable, Equatable {
    var id: String
    var navn: String
    var proveId: String
    var låstKarakter: Bool
    var karakter: String
    var framovermelding: String
}

@Table("Poenger")
struct Poenger: Codable, Identifiable {
    var oppgaveId: String
    var deltakerId: String
    var poeng: String
    var id: String
}
@Table("Kategorier")
struct Kategorier: Codable, Identifiable, Equatable {
    var id: String
    var navn: String
    var proveId: String
}

@Table("OppgaverKategorier")
struct OppgaverKategorier: Codable, Identifiable {
    var id: String
    var KategoriId: String
    var OppgaveId: String
}


