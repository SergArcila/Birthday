//
//  MessageTemplates.swift
//  Birthday
//
//  Birthday Pro: ready-made birthday messages. "{name}" becomes the person's first name and
//  "{age}" the age they're turning. Picking one opens Messages with the text filled in;
//  nothing is sent until you tap Send there.
//

import SwiftUI

enum MessageTemplates {
    static let key = "message_templates_v1"

    static var defaults: [String] {
        [String(localized: "Happy birthday, {name}! 🎉 Hope you have an amazing day!"),
         String(localized: "Happy birthday, {name}! 🎂 Wishing you a wonderful year ahead."),
         String(localized: "{age} years young! Happy birthday, {name}! 🥳")]
    }

    static func load(from store: UserDefaults = AppGroup.defaults) -> [String] {
        store.stringArray(forKey: key) ?? defaults
    }

    static func save(_ templates: [String], to store: UserDefaults = AppGroup.defaults) {
        store.set(templates, forKey: key)
    }

    /// Fills in {name} and {age}. Templates that need an age are skipped (nil) when it's unknown.
    static func render(_ template: String, name: String, age: Int?) -> String? {
        var text = template.replacingOccurrences(of: "{name}", with: name)
        if text.contains("{age}") {
            guard let age else { return nil }
            text = text.replacingOccurrences(of: "{age}", with: "\(age)")
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The rendered messages for one person (templates that can't be filled are left out).
    static func messages(for entry: BirthdayEntry, now: Date, templates: [String] = load()) -> [String] {
        templates.compactMap { render($0, name: entry.shortName, age: entry.ageTurning(from: now)) }
    }
}

// MARK: - Editor

struct MessageTemplatesView: View {
    @State private var templates = MessageTemplates.load()
    @FocusState private var focused: Int?

    var body: some View {
        List {
            Section {
                ForEach(templates.indices, id: \.self) { i in
                    TextField("Message", text: $templates[i], axis: .vertical)
                        .lineLimit(1...6)
                        .focused($focused, equals: i)
                }
                .onDelete { templates.remove(atOffsets: $0) }
                .onMove { templates.move(fromOffsets: $0, toOffset: $1) }
                Button("Add Template", systemImage: "plus") {
                    templates.append("")
                    focused = templates.count - 1
                }
            } footer: {
                Text("Use {name} for their first name and {age} for the age they’re turning. Choosing a template opens Messages with the text ready; you still tap Send.")
            }
            Section {
                Button("Restore Default Templates") { templates = MessageTemplates.defaults }
            }
        }
        .navigationTitle("Message Templates")
        .toolbar { EditButton() }
        .onChange(of: templates) { _, new in
            // Blank rows (one being typed) aren't saved.
            MessageTemplates.save(new.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        }
        .onDisappear {
            templates = templates.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            MessageTemplates.save(templates)
        }
    }
}
