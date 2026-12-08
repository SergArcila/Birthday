//
//  DeepLink.swift
//  Shared by the app and the widget
//
//  URLs the widget (and notifications) use to open a specific screen in the app.
//

import Foundation

enum DeepLink: Equatable {
    case person(String)   // BirthdayEntry.id
    case upcoming

    static let scheme = "birthdayreminders"

    var url: URL {
        var c = URLComponents()
        c.scheme = Self.scheme
        switch self {
        case .person(let id):
            c.host = "person"
            c.queryItems = [URLQueryItem(name: "id", value: id)]
        case .upcoming:
            c.host = "upcoming"
        }
        return c.url!
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme,
              let c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        switch c.host {
        case "person":
            guard let id = c.queryItems?.first(where: { $0.name == "id" })?.value, !id.isEmpty else { return nil }
            self = .person(id)
        case "upcoming":
            self = .upcoming
        default:
            return nil
        }
    }
}
