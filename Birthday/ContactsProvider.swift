//
//  ContactsProvider.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//

import Foundation
import Contacts

enum ContactsProvider {
    private static let store = CNContactStore()

    static var authorizationStatus: CNAuthorizationStatus {
        CNContactStore.authorizationStatus(for: .contacts)
    }

    /// True for full or limited access (limited is iOS 18+).
    static var hasAccess: Bool {
        switch authorizationStatus {
        case .authorized, .limited: return true
        case .denied, .restricted, .notDetermined: return false
        @unknown default: return false
        }
    }

    static func requestAccess() async throws -> Bool {
        try await store.requestAccess(for: .contacts)
    }

    /// Reads every contact that has a birthday. Runs off the main thread.
    static func fetchBirthdays() async throws -> [BirthdayEntry] {
        try await Task.detached(priority: .userInitiated) {
            let keys: [CNKeyDescriptor] = [
                CNContactIdentifierKey as CNKeyDescriptor,
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactBirthdayKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactThumbnailImageDataKey as CNKeyDescriptor
            ]
            let request = CNContactFetchRequest(keysToFetch: keys)
            var items: [BirthdayEntry] = []
            try store.enumerateContacts(with: request) { c, _ in
                guard let b = c.birthday, let m = b.month, let d = b.day else { return }
                items.append(BirthdayEntry(
                    source: .contact(id: c.identifier),
                    firstName: c.givenName,
                    lastName: c.familyName,
                    month: m, day: d, year: b.year,
                    phoneNumbers: c.phoneNumbers.map { $0.value.stringValue },
                    imageData: c.thumbnailImageData
                ))
            }
            return items
        }.value
    }
}

struct ContactLite: Identifiable, Hashable {
    let id: String            // CNContact.identifier
    let givenName: String
    let familyName: String
    let month: Int?
    let day: Int?
    let year: Int?
}

extension ContactsProvider {
    static func searchContacts(matching name: String) async throws -> [ContactLite] {
        let q = name.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { return [] }

        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactBirthdayKey as CNKeyDescriptor
        ]
        let predicate = CNContact.predicateForContacts(matchingName: q)
        let results = try store.unifiedContacts(matching: predicate, keysToFetch: keys)

        return results.map { c in
            ContactLite(
                id: c.identifier,
                givenName: c.givenName,
                familyName: c.familyName,
                month: c.birthday?.month,
                day: c.birthday?.day,
                year: c.birthday?.year
            )
        }
    }

    static func fetchContactLite(by identifier: String) throws -> ContactLite {
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactBirthdayKey as CNKeyDescriptor
        ]
        let c = try store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
        return ContactLite(
            id: c.identifier,
            givenName: c.givenName,
            familyName: c.familyName,
            month: c.birthday?.month,
            day: c.birthday?.day,
            year: c.birthday?.year
        )
    }

    static func updateContactBirthday(identifier: String, month: Int, day: Int, year: Int?) throws {
        let keys: [CNKeyDescriptor] = [CNContactBirthdayKey as CNKeyDescriptor]
        let contact = try store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
        let mutable = contact.mutableCopy() as! CNMutableContact
        mutable.birthday = DateComponents(year: year, month: month, day: day)
        let req = CNSaveRequest(); req.update(mutable)
        try store.execute(req)
    }

    static func removeBirthday(identifier: String) throws {
        let keys: [CNKeyDescriptor] = [CNContactBirthdayKey as CNKeyDescriptor]
        let contact = try store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
        let mutable = contact.mutableCopy() as! CNMutableContact
        mutable.birthday = nil
        let req = CNSaveRequest(); req.update(mutable)
        try store.execute(req)
    }

    static func deleteContact(identifier: String) throws {
        let keys: [CNKeyDescriptor] = [CNContactIdentifierKey as CNKeyDescriptor]
        let contact = try store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
        let mutable = contact.mutableCopy() as! CNMutableContact
        let req = CNSaveRequest(); req.delete(mutable)
        try store.execute(req)
        NotesStore.remove(entryID: BirthdayEntry.Source.contact(id: identifier).entryID)
    }

    static func createContact(firstName: String,
                              lastName: String,
                              phone: String?,
                              month: Int, day: Int, year: Int?) throws {
        let new = CNMutableContact()
        new.givenName = firstName.trimmingCharacters(in: .whitespaces)
        new.familyName = lastName.trimmingCharacters(in: .whitespaces)
        if let phone, !phone.trimmingCharacters(in: .whitespaces).isEmpty {
            new.phoneNumbers = [
                CNLabeledValue(label: CNLabelPhoneNumberMobile,
                               value: CNPhoneNumber(stringValue: phone))
            ]
        }
        new.birthday = DateComponents(year: year, month: month, day: day)

        let req = CNSaveRequest()
        let containerId = store.defaultContainerIdentifier()
        req.add(new, toContainerWithIdentifier: containerId)
        try store.execute(req)
    }
}
