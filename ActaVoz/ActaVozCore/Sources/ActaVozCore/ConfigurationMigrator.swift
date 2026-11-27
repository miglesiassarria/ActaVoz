import Foundation

/// Copia la configuración antigua de Application Support a ~/.ActaVoz/config.
/// No sobrescribe archivos existentes y no borra los originales.
public struct ConfigurationMigrator {
    public var fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public func migrateIfNeeded(to destination: URL, legacy: URL? = nil) throws {
        let source = legacy ?? defaultLegacyDirectory()
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: source.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            return
        }
        try fileManager.createDirectory(at: destination, withIntermediateDirectories: true)
        for name in ["config.json", "perfiles.json", "proveedores.json", "proveedores.secretos.json", "plantillas.json"] {
            let from = source.appendingPathComponent(name)
            let to = destination.appendingPathComponent(name)
            guard fileManager.fileExists(atPath: from.path),
                  !fileManager.fileExists(atPath: to.path) else { continue }
            try fileManager.copyItem(at: from, to: to)
        }
    }

    public func defaultLegacyDirectory() -> URL {
        let home = fileManager.homeDirectoryForCurrentUser
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? home.appendingPathComponent("Library/Application Support", isDirectory: true)
        return support.appendingPathComponent("ActaVoz", isDirectory: true)
    }
}
