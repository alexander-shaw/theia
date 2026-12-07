import Foundation

enum BuildingLoader {
    enum LoadError: Error {
        case missingResource(String)
    }

    static func load(named name: String = "building", bundle: Bundle = .main) throws -> Building {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw LoadError.missingResource(name)
        }
        return try decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> Building {
        try JSONDecoder().decode(Building.self, from: data)
    }
}
