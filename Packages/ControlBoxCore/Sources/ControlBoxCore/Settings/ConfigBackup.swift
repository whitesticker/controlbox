import Foundation

/// Portable JSON snapshot of Control Box preferences stored in `UserDefaults`.
public struct ConfigBackup: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public static let includedPrefixes = [
        "controlbox.",
        "com.local.top."
    ]

    public static let excludedKeys: Set<String> = [
        "controlbox.legacyMigrated",
        "controlbox.controlCenter.migratedDarkMode"
    ]

    public var schemaVersion: Int
    public var appVersion: String
    public var exportedAt: Date
    public var entries: [String: ConfigBackupValue]

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        appVersion: String,
        exportedAt: Date = Date(),
        entries: [String: ConfigBackupValue]
    ) {
        self.schemaVersion = schemaVersion
        self.appVersion = appVersion
        self.exportedAt = exportedAt
        self.entries = entries
    }

    public static func shouldInclude(key: String) -> Bool {
        guard !excludedKeys.contains(key) else { return false }
        return includedPrefixes.contains { key.hasPrefix($0) }
    }

    public static func capture(
        from dictionary: [String: Any],
        appVersion: String,
        exportedAt: Date = Date()
    ) -> ConfigBackup {
        var entries: [String: ConfigBackupValue] = [:]
        for (key, raw) in dictionary where shouldInclude(key: key) {
            if let value = ConfigBackupValue.fromDefaults(raw) {
                entries[key] = value
            }
        }
        return ConfigBackup(
            appVersion: appVersion,
            exportedAt: exportedAt,
            entries: entries
        )
    }

    public static func capture(
        from defaults: UserDefaults,
        bundleIdentifier: String = Bundle.main.bundleIdentifier ?? "com.whitesticker.controlbox",
        appVersion: String,
        exportedAt: Date = Date()
    ) -> ConfigBackup {
        let domain = defaults.persistentDomain(forName: bundleIdentifier) ?? defaults.dictionaryRepresentation()
        return capture(from: domain, appVersion: appVersion, exportedAt: exportedAt)
    }

    public func encodeJSON() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    public static func decodeJSON(_ data: Data) throws -> ConfigBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(ConfigBackup.self, from: data)
        guard backup.schemaVersion <= currentSchemaVersion else {
            throw ConfigBackupError.unsupportedVersion(backup.schemaVersion)
        }
        return backup
    }

    /// Replaces all included keys in `defaults` with the entries from this backup.
    /// Returns the number of keys written.
    @discardableResult
    public func apply(
        to defaults: UserDefaults,
        bundleIdentifier: String = Bundle.main.bundleIdentifier ?? "com.whitesticker.controlbox"
    ) -> Int {
        let existing = defaults.persistentDomain(forName: bundleIdentifier) ?? defaults.dictionaryRepresentation()
        for key in existing.keys where Self.shouldInclude(key: key) {
            defaults.removeObject(forKey: key)
        }
        var written = 0
        for (key, value) in entries where Self.shouldInclude(key: key) {
            if let raw = value.toDefaults() {
                defaults.set(raw, forKey: key)
                written += 1
            }
        }
        defaults.synchronize()
        return written
    }
}

public enum ConfigBackupError: LocalizedError, Equatable {
    case unsupportedVersion(Int)

    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            return "This backup uses format version \(version), which is newer than this version of Control Box."
        }
    }
}

/// Lossless typed wrapper for `UserDefaults` values so JSON exports stay readable
/// while restoring exact Foundation types (`Data`, `Bool`, `Int`, `Double`, etc.).
public enum ConfigBackupValue: Codable, Equatable, Sendable {
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case stringArray([String])
    case stringDoubleMap([String: Double])
    case jsonData(JSONValue)
    case rawData(Data)

    private enum CodingKeys: String, CodingKey {
        case type, value
    }

    private enum Kind: String, Codable {
        case bool, int, double, string, stringArray, stringDoubleMap, jsonData, rawData
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .type)
        switch kind {
        case .bool:
            self = .bool(try container.decode(Bool.self, forKey: .value))
        case .int:
            self = .int(try container.decode(Int.self, forKey: .value))
        case .double:
            self = .double(try container.decode(Double.self, forKey: .value))
        case .string:
            self = .string(try container.decode(String.self, forKey: .value))
        case .stringArray:
            self = .stringArray(try container.decode([String].self, forKey: .value))
        case .stringDoubleMap:
            self = .stringDoubleMap(try container.decode([String: Double].self, forKey: .value))
        case .jsonData:
            self = .jsonData(try container.decode(JSONValue.self, forKey: .value))
        case .rawData:
            self = .rawData(try container.decode(Data.self, forKey: .value))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .bool(let v):
            try container.encode(Kind.bool, forKey: .type)
            try container.encode(v, forKey: .value)
        case .int(let v):
            try container.encode(Kind.int, forKey: .type)
            try container.encode(v, forKey: .value)
        case .double(let v):
            try container.encode(Kind.double, forKey: .type)
            try container.encode(v, forKey: .value)
        case .string(let v):
            try container.encode(Kind.string, forKey: .type)
            try container.encode(v, forKey: .value)
        case .stringArray(let v):
            try container.encode(Kind.stringArray, forKey: .type)
            try container.encode(v, forKey: .value)
        case .stringDoubleMap(let v):
            try container.encode(Kind.stringDoubleMap, forKey: .type)
            try container.encode(v, forKey: .value)
        case .jsonData(let v):
            try container.encode(Kind.jsonData, forKey: .type)
            try container.encode(v, forKey: .value)
        case .rawData(let v):
            try container.encode(Kind.rawData, forKey: .type)
            try container.encode(v, forKey: .value)
        }
    }

    static func fromDefaults(_ raw: Any) -> ConfigBackupValue? {
        if let number = raw as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return .bool(number.boolValue)
            }
            if CFNumberIsFloatType(number) {
                return .double(number.doubleValue)
            }
            return .int(number.intValue)
        }
        if let string = raw as? String {
            return .string(string)
        }
        if let data = raw as? Data {
            if let parsed = try? JSONDecoder().decode(JSONValue.self, from: data) {
                return .jsonData(parsed)
            }
            return .rawData(data)
        }
        if let strings = raw as? [String] {
            return .stringArray(strings)
        }
        if let dict = raw as? [String: NSNumber] {
            var mapped: [String: Double] = [:]
            for (k, v) in dict {
                mapped[k] = v.doubleValue
            }
            return .stringDoubleMap(mapped)
        }
        return nil
    }

    func toDefaults() -> Any? {
        switch self {
        case .bool(let v): return v
        case .int(let v): return v
        case .double(let v): return v
        case .string(let v): return v
        case .stringArray(let v): return v
        case .stringDoubleMap(let v): return v
        case .jsonData(let v):
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            return try? encoder.encode(v)
        case .rawData(let v): return v
        }
    }
}

/// Arbitrary JSON value for embedding JSON-encoded `UserDefaults` blobs readably.
public enum JSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case int(Int64)
    case double(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let int = try? container.decode(Int64.self) {
            self = .int(int)
        } else if let double = try? container.decode(Double.self) {
            self = .double(double)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let array = try? container.decode([JSONValue].self) {
            self = .array(array)
        } else if let object = try? container.decode([String: JSONValue].self) {
            self = .object(object)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .string(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        }
    }
}
