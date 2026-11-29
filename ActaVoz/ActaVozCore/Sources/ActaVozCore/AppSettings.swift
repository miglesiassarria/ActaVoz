import Foundation

/// Configuración básica de la aplicación. Los proveedores y sus credenciales pertenecen a 0006.
public struct AppConfiguration: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var hasCompletedFirstRun: Bool
    public var audioRetentionPolicy: AudioRetentionPolicy
    public var defaultMicrophoneDeviceID: String?
    public var microphoneEnabledByDefault: Bool
    public var systemAudioEnabledByDefault: Bool
    public var defaultLanguage: SessionLanguage
    public var labelsMicrophoneAsMeByDefault: Bool
    public var savesVoiceProfilesByDefault: Bool

    public static let current = AppConfiguration(schemaVersion: 1, hasCompletedFirstRun: false)

    public init(
        schemaVersion: Int = 1,
        hasCompletedFirstRun: Bool = false,
        audioRetentionPolicy: AudioRetentionPolicy = .alwaysKeep,
        defaultMicrophoneDeviceID: String? = nil,
        microphoneEnabledByDefault: Bool = true,
        systemAudioEnabledByDefault: Bool = true,
        defaultLanguage: SessionLanguage = .spanish,
        labelsMicrophoneAsMeByDefault: Bool = true,
        savesVoiceProfilesByDefault: Bool = true
    ) {
        self.schemaVersion = schemaVersion
        self.hasCompletedFirstRun = hasCompletedFirstRun
        self.audioRetentionPolicy = audioRetentionPolicy
        self.defaultMicrophoneDeviceID = defaultMicrophoneDeviceID
        self.microphoneEnabledByDefault = microphoneEnabledByDefault
        self.systemAudioEnabledByDefault = systemAudioEnabledByDefault
        self.defaultLanguage = defaultLanguage
        self.labelsMicrophoneAsMeByDefault = labelsMicrophoneAsMeByDefault
        self.savesVoiceProfilesByDefault = savesVoiceProfilesByDefault
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case hasCompletedFirstRun
        case audioRetentionPolicy
        case defaultMicrophoneDeviceID
        case microphoneEnabledByDefault
        case systemAudioEnabledByDefault
        case defaultLanguage
        case labelsMicrophoneAsMeByDefault
        case savesVoiceProfilesByDefault
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        hasCompletedFirstRun = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedFirstRun) ?? false
        audioRetentionPolicy = try container.decodeIfPresent(AudioRetentionPolicy.self, forKey: .audioRetentionPolicy) ?? .alwaysKeep
        defaultMicrophoneDeviceID = try container.decodeIfPresent(String.self, forKey: .defaultMicrophoneDeviceID)
        microphoneEnabledByDefault = try container.decodeIfPresent(Bool.self, forKey: .microphoneEnabledByDefault) ?? true
        systemAudioEnabledByDefault = try container.decodeIfPresent(Bool.self, forKey: .systemAudioEnabledByDefault) ?? true
        defaultLanguage = try container.decodeIfPresent(SessionLanguage.self, forKey: .defaultLanguage) ?? .spanish
        labelsMicrophoneAsMeByDefault = try container.decodeIfPresent(Bool.self, forKey: .labelsMicrophoneAsMeByDefault) ?? true
        savesVoiceProfilesByDefault = try container.decodeIfPresent(Bool.self, forKey: .savesVoiceProfilesByDefault) ?? true
    }
}

public enum SettingsError: Error, LocalizedError, Equatable {
    case cannotRead(URL, reason: String)
    case invalidContents(URL, reason: String)
    case cannotWrite(URL, reason: String)

    public var errorDescription: String? {
        switch self {
        case .cannotRead(let url, let reason):
            return "No se pudo leer la configuración «\(url.path)»: \(reason)"
        case .invalidContents(let url, let reason):
            return "La configuración «\(url.path)» no es válida: \(reason)"
        case .cannotWrite(let url, let reason):
            return "No se pudo guardar la configuración «\(url.path)»: \(reason)"
        }
    }
}

/// Guarda la configuración como JSON con reemplazo atómico.
public struct SettingsStore {
    public var fileURL: URL
    public var fileManager: FileManager

    public init(fileURL: URL, fileManager: FileManager = .default) {
        self.fileURL = fileURL
        self.fileManager = fileManager
    }

    public func load() throws -> AppConfiguration {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .current }

        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw SettingsError.cannotRead(fileURL, reason: error.localizedDescription)
        }
        guard !data.isEmpty else { return .current }

        do {
            return try JSONDecoder().decode(AppConfiguration.self, from: data)
        } catch {
            throw SettingsError.invalidContents(fileURL, reason: error.localizedDescription)
        }
    }

    public func save(_ configuration: AppConfiguration) throws {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(configuration)
            try fileManager.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw SettingsError.cannotWrite(fileURL, reason: error.localizedDescription)
        }
    }
}
