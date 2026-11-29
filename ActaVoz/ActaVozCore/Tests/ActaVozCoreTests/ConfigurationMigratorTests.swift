import XCTest
@testable import ActaVozCore

final class ConfigurationMigratorTests: XCTestCase {
    func testCopiesMissingFilesAndKeepsDestination() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let legacy = root.appendingPathComponent("legacy")
        let destination = root.appendingPathComponent("config")
        try FileManager.default.createDirectory(at: legacy, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        try "legacy-provider".write(to: legacy.appendingPathComponent("proveedores.json"), atomically: true, encoding: .utf8)
        try "legacy-secret".write(to: legacy.appendingPathComponent("proveedores.secretos.json"), atomically: true, encoding: .utf8)
        try "keep".write(to: destination.appendingPathComponent("config.json"), atomically: true, encoding: .utf8)
        try "destination-provider".write(to: destination.appendingPathComponent("proveedores.json"), atomically: true, encoding: .utf8)

        try ConfigurationMigrator().migrateIfNeeded(to: destination, legacy: legacy)

        XCTAssertEqual(try String(contentsOf: destination.appendingPathComponent("proveedores.json"), encoding: .utf8), "destination-provider")
        XCTAssertEqual(try String(contentsOf: destination.appendingPathComponent("proveedores.secretos.json"), encoding: .utf8), "legacy-secret")
        XCTAssertEqual(try String(contentsOf: destination.appendingPathComponent("config.json"), encoding: .utf8), "keep")
    }
}
