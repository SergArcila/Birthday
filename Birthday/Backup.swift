//
//  Backup.swift
//  Birthday
//
//  Export / import of what only lives in this app: "In App Only" birthdays, notes and gift lists.
//  (Contacts birthdays are already backed up by Contacts / iCloud.)
//
//  The file is plain JSON the user saves wherever they like (Files, iCloud Drive, AirDrop).
//  Nothing is uploaded by the app.
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct BirthdayBackup: Codable, Equatable {
    struct Note: Codable, Equatable {
        /// BirthdayEntry.id on the phone that exported it.
        var entryID: String
        /// Name + date let the note find the same person on another phone, where contact ids differ.
        var name: String
        var month: Int
        var day: Int
        var text: String
    }

    /// A person's gift list, matched like notes.
    struct GiftList: Codable, Equatable {
        var entryID: String
        var name: String
        var month: Int
        var day: Int
        var items: [GiftItem]
    }

    var version = 1
    var exportedAt: Date
    var manual: [ManualBirthday]
    var notes: [Note]
    /// Added later; missing in older backups.
    var gifts: [GiftList]?

    static func make(manual: [ManualBirthday], entries: [BirthdayEntry],
                     notes: [String: String], gifts: [String: [GiftItem]] = [:],
                     now: Date = Date()) -> BirthdayBackup {
        let byID = Dictionary(entries.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let exportedNotes = notes.compactMap { id, text -> Note? in
            guard let e = byID[id] else { return nil }   // person no longer exists
            return Note(entryID: id, name: e.fullName, month: e.month, day: e.day, text: text)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let exportedGifts = gifts.compactMap { id, items -> GiftList? in
            guard let e = byID[id], !items.isEmpty else { return nil }
            return GiftList(entryID: id, name: e.fullName, month: e.month, day: e.day, items: items)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return BirthdayBackup(exportedAt: now, manual: manual, notes: exportedNotes,
                              gifts: exportedGifts.isEmpty ? nil : exportedGifts)
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    static func decode(_ data: Data) throws -> BirthdayBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(BirthdayBackup.self, from: data)
    }

    struct MergeResult: Equatable {
        var manual: [ManualBirthday]
        var notes: [String: String]
        var addedBirthdays: Int
        var importedNotes: Int
        var gifts: [String: [GiftItem]] = [:]
        var importedGifts = 0
    }

    /// Adds birthdays that aren't already here (same id, or same name + date) and attaches
    /// notes to the matching person. Existing notes are kept; a different imported note is appended.
    func merge(intoManual currentManual: [ManualBirthday], entries: [BirthdayEntry],
               notes currentNotes: [String: String],
               gifts currentGifts: [String: [GiftItem]] = [:]) -> MergeResult {
        var manual = currentManual
        var known = Set(entries.map(\.dedupeKey))
        let knownIDs = Set(currentManual.map(\.id))
        var added = 0
        for item in self.manual where !knownIDs.contains(item.id) && !known.contains(item.entry.dedupeKey) {
            manual.append(item)
            known.insert(item.entry.dedupeKey)
            added += 1
        }

        // Everyone who will exist after the import, by id and by name + date.
        let everyone = BirthdayEntry.merge(contacts: entries.filter { !$0.isManual },
                                           manual: manual.map(\.entry))
        let ids = Set(everyone.map(\.id))
        let idByKey = Dictionary(everyone.map { ($0.dedupeKey, $0.id) }, uniquingKeysWith: { a, _ in a })

        func target(_ entryID: String, _ name: String, _ month: Int, _ day: Int) -> String? {
            let key = BirthdayEntry(source: .manual(id: UUID()), firstName: name, lastName: "",
                                    month: month, day: day, year: nil).dedupeKey
            return ids.contains(entryID) ? entryID : idByKey[key]
        }

        var notes = currentNotes
        var imported = 0
        for note in self.notes {
            guard let target = target(note.entryID, note.name, note.month, note.day) else { continue }
            let existing = notes[target]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let incoming = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if incoming.isEmpty || existing == incoming || existing.contains(incoming) { continue }
            notes[target] = existing.isEmpty ? note.text : existing + "\n" + note.text
            imported += 1
        }
        var gifts = currentGifts
        var importedGifts = 0
        for list in self.gifts ?? [] {
            guard let target = target(list.entryID, list.name, list.month, list.day) else { continue }
            var existing = gifts[target] ?? []
            for item in list.items where !existing.contains(where: { $0.id == item.id }) {
                existing.append(item)
                importedGifts += 1
            }
            gifts[target] = existing
        }
        return MergeResult(manual: manual, notes: notes, addedBirthdays: added, importedNotes: imported,
                           gifts: gifts, importedGifts: importedGifts)
    }
}

/// Wraps the backup for SwiftUI's file exporter.
struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
