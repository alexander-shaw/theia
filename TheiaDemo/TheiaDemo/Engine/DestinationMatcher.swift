import Foundation

enum VoiceCommand: Equatable {
    case repeatLast, stop, emergency, whereAmI
}

enum MatchResult: Equatable {
    case destination(String)
    case command(VoiceCommand)
    case ambiguous([String])
    case noMatch
}

/// Turns a spoken or typed phrase into a destination or a voice command by matching whole words
/// against destination names and aliases.
struct DestinationMatcher {
    let building: Building

    func match(_ transcript: String) -> MatchResult {
        let text = Self.normalize(transcript)
        var best = 0
        var bestIDs: Set<String> = []
        for location in building.destinations {
            for phrase in phrases(for: location) where text.contains(" \(phrase) ") {
                if phrase.count > best {
                    best = phrase.count
                    bestIDs = [location.id]
                } else if phrase.count == best {
                    bestIDs.insert(location.id)
                }
            }
        }
        if bestIDs.count == 1, let id = bestIDs.first {
            return .destination(id)
        }
        if bestIDs.count > 1 {
            return .ambiguous(bestIDs.sorted())
        }

        if containsAny(text, ["where am i", "where are we", "where am"]) { return .command(.whereAmI) }
        if containsAny(text, ["repeat", "say again"]) { return .command(.repeatLast) }
        if containsAny(text, ["stop", "cancel"]) { return .command(.stop) }
        if containsAny(text, ["emergency", "help me"]) { return .command(.emergency) }
        return .noMatch
    }

    /// Lowercase, letters and digits only, single spaces, with one space on each side.
    static func normalize(_ text: String) -> String {
        let mapped = text.lowercased().map { character -> Character in
            character.isLetter || character.isNumber ? character : " "
        }
        let words = String(mapped).split(separator: " ").map(String.init)
        return " " + words.joined(separator: " ") + " "
    }

    private func phrases(for location: Location) -> [String] {
        var result: [String] = []
        for raw in location.aliases + [location.name] {
            let phrase = Self.normalize(raw).trimmingCharacters(in: .whitespaces)
            if !phrase.isEmpty { result.append(phrase) }
        }
        return result
    }

    private func containsAny(_ text: String, _ words: [String]) -> Bool {
        words.contains { text.contains(" \($0) ") }
    }
}

/// What the person said on the fall alert.
enum FallAlertReply: Equatable {
    case okay, callForHelp, unclear
}

extension DestinationMatcher {
    /// Understands "I'm okay" and "Call for help" on the fall alert (WRS Scenario 2, FR-14).
    /// Anything that mentions help, calling, an emergency, pain or "not okay" calls for help, so an
    /// unclear or negative reply can never cancel the alert. Only a plain "I'm okay" (or "I'm fine") cancels it.
    static func fallAlertReply(_ transcript: String) -> FallAlertReply {
        let text = normalize(transcript)
        let helpWords = [" help ", " call ", " emergency ", " hurt ", " pain ", " not ", " can t ", " cannot ", " no "]
        if helpWords.contains(where: text.contains) { return .callForHelp }
        let okayPhrases = [
            " i m okay ", " im okay ", " i am okay ", " i m ok ", " im ok ", " i am ok ",
            " i m fine ", " im fine ", " i am fine ", " okay ", " ok ", " fine ",
        ]
        if okayPhrases.contains(where: text.contains) { return .okay }
        return .unclear
    }
}
