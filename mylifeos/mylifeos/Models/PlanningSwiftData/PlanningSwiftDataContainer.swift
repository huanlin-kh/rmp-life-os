import Foundation
import SwiftData

struct PlanningSwiftDataStoreArtifactExpectation: Equatable, Sendable {
    let url: URL
    let protection: String
}

struct PlanningSwiftDataProductionStorePlan: Equatable, Sendable {
    let sqliteURL: URL
    let artifactProtectionExpectations: [PlanningSwiftDataStoreArtifactExpectation]
    let remoteSyncEnabled: Bool
}

protocol PlanningSwiftDataContainerBuilding {
    func makeContainer(
        schema: Schema,
        migrationPlan: any SchemaMigrationPlan.Type,
        configuration: ModelConfiguration
    ) throws -> ModelContainer
}

struct PlanningSwiftDataDefaultContainerBuilder: PlanningSwiftDataContainerBuilding {
    func makeContainer(
        schema: Schema,
        migrationPlan: any SchemaMigrationPlan.Type,
        configuration: ModelConfiguration
    ) throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            migrationPlan: migrationPlan,
            configurations: [configuration]
        )
    }
}

enum PlanningSwiftDataContainerFactory {
    static let storeFilename = "Planning.sqlite"
    static let protection = FileProtectionType.completeUntilFirstUserAuthentication

    static func makeInMemory(
        builder: any PlanningSwiftDataContainerBuilding = PlanningSwiftDataDefaultContainerBuilder()
    ) throws -> ModelContainer {
        let schema = Schema(versionedSchema: PlanningSwiftDataSchemaV1.self)
        let configuration = ModelConfiguration(
            "PlanningInMemory",
            schema: schema,
            isStoredInMemoryOnly: true,
            allowsSave: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        return try builder.makeContainer(
            schema: schema,
            migrationPlan: PlanningSwiftDataMigrationPlan.self,
            configuration: configuration
        )
    }

    static func productionStorePlan(baseDirectory: URL) -> PlanningSwiftDataProductionStorePlan {
        let sqliteURL = baseDirectory.appendingPathComponent(storeFilename, isDirectory: false)
        let artifactURLs = [
            sqliteURL,
            URL(fileURLWithPath: sqliteURL.path + "-wal"),
            URL(fileURLWithPath: sqliteURL.path + "-shm"),
        ]
        return PlanningSwiftDataProductionStorePlan(
            sqliteURL: sqliteURL,
            artifactProtectionExpectations: artifactURLs.map {
                PlanningSwiftDataStoreArtifactExpectation(url: $0, protection: protection.rawValue)
            },
            remoteSyncEnabled: false
        )
    }

    static func makeProduction(
        baseDirectory: URL,
        fileManager: FileManager = .default,
        builder: any PlanningSwiftDataContainerBuilding = PlanningSwiftDataDefaultContainerBuilder()
    ) throws -> ModelContainer {
        let plan = productionStorePlan(baseDirectory: baseDirectory)
        try fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        try fileManager.setAttributes([.protectionKey: protection], ofItemAtPath: baseDirectory.path)

        let schema = Schema(versionedSchema: PlanningSwiftDataSchemaV1.self)
        let configuration = ModelConfiguration(
            "Planning",
            schema: schema,
            url: plan.sqliteURL,
            allowsSave: true,
            cloudKitDatabase: .none
        )
        let container = try builder.makeContainer(
            schema: schema,
            migrationPlan: PlanningSwiftDataMigrationPlan.self,
            configuration: configuration
        )
        for expectation in plan.artifactProtectionExpectations
            where fileManager.fileExists(atPath: expectation.url.path) {
            try fileManager.setAttributes([.protectionKey: protection], ofItemAtPath: expectation.url.path)
        }
        return container
    }
}
