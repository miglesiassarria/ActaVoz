import Foundation

public enum SecretStoreError: Error, LocalizedError, Equatable {
    case cannotRead(URL, reason: String)
    case cannotWrite(URL, reason: String)
    case invalidData

    public var errorDescription: String? {
        switch self {
        case .cannotRead(let url, let reason):
            return "No se pudo leer \(url.lastPathComponent): \(reason)"
        case .cannotWrite(let url, let reason):
            return "No se pudo escribir \(url.lastPathComponent): \(reason)"
        case .invalidData:
            return "El archivo de credenciales no es válido."
        }
    }
}

/// Credenciales en texto plano dentro de la carpeta de configuración.
/// El archivo se crea con permisos 0600, pero no está cifrado.
public struct FileSecretStore: SecretStore, @unchecked Sendable {
    public var fileURL: URL
    public var fileManager: FileManager

    public init(
        fileURL: URL = StorageLocations.production().providersSecretsFile,
        fileManager: FileManager = .default
    ) {
        self.fileURL = fileURL
        self.fileManager = fileManager
    }

    public func set(_ secret: String, for account: String) throws {
        var values = try load()
        values[account] = secret
        try save(values)
    }

    public func secret(for account: String) throws -> String? {
        try load()[account]
    }

    public func delete(account: String) throws {
        var values = try load()
        values.removeValue(forKey: account)
        try save(values)
    }

    private func load() throws -> [String: String] {
        guard fileManager.fileExists(atPath: fileURL.path) else { return [:] }
        do {
            let data = try Data(contentsOf: fileURL)
            guard !data.isEmpty else { return [:] }
            return try JSONDecoder().decode([String: String].self, from: data)
        } catch {
            throw SecretStoreError.cannotRead(fileURL, reason: error.localizedDescription)
        }
    }

    private func save(_ values: [String: String]) throws {
        do {
            try fileManager.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(values)
            try data.write(to: fileURL, options: .atomic)
            try fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
        } catch {
            throw SecretStoreError.cannotWrite(fileURL, reason: error.localizedDescription)
        }
    }
}
