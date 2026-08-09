import Foundation
import SwiftData

#if os(iOS) || PLANNING_SWIFTDATA_COORDINATOR_COMPOSITION_TESTING
private nonisolated struct PlanningUnavailableProductionRepository:
    PlanningAggregateRepository
{
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        throw error(goalId: request.aggregate.id)
    }

    func load(goalId: String) async throws -> PlanningLoadResult {
        throw error(goalId: goalId)
    }

    func list() async throws -> [PlanningStoredGoalSummary] {
        throw error(goalId: nil)
    }

    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        throw error(goalId: goalId)
    }

    private func error(goalId: String?) -> PlanningPersistenceBootstrapError {
        PlanningPersistenceBootstrapError(code: .unavailable, goalId: goalId)
    }
}

@MainActor
enum PlanningPersistenceProductionComposition {
    private static let productionRepository: any PlanningAggregateRepository = buildRepository(
        baseDirectory: nil,
        fileManager: .default,
        containerBuilder: nil
    )

    static func makeRepository() -> any PlanningAggregateRepository {
        productionRepository
    }

#if PLANNING_SWIFTDATA_COORDINATOR_COMPOSITION_TESTING
    static func makeRepository(
        baseDirectory: URL,
        fileManager: FileManager = .default,
        containerBuilder: (any PlanningSwiftDataContainerBuilding)? = nil
    ) -> any PlanningAggregateRepository {
        buildRepository(
            baseDirectory: baseDirectory,
            fileManager: fileManager,
            containerBuilder: containerBuilder
        )
    }
#endif

    private static func buildRepository(
        baseDirectory: URL?,
        fileManager: FileManager,
        containerBuilder: (any PlanningSwiftDataContainerBuilding)?
    ) -> any PlanningAggregateRepository {
        let directory: URL
        if let baseDirectory {
            directory = baseDirectory
        } else {
            guard let applicationSupport = fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first else {
                return PlanningUnavailableProductionRepository()
            }
            directory = applicationSupport
                .appendingPathComponent("Planning", isDirectory: true)
                .appendingPathComponent("SwiftData", isDirectory: true)
                .appendingPathComponent("v1", isDirectory: true)
        }

        do {
            let container = try PlanningSwiftDataContainerFactory.makeProduction(
                baseDirectory: directory,
                fileManager: fileManager,
                builder: containerBuilder ?? PlanningSwiftDataDefaultContainerBuilder()
            )
            let swiftDataRepository = PlanningSwiftDataRepository(modelContainer: container)
            let fileRepository = PlanningFileRepository()
            let migration = PlanningLegacyMigrationOrchestrator(
                fileSource: PlanningLegacyFileSource(repository: fileRepository),
                userDefaultsSource: PlanningLegacyUserDefaultsSource(
                    dataSource: PlanningLegacySystemUserDefaultsDataSource()
                ),
                planner: PlanningLegacyMigrationPlanner(),
                importer: swiftDataRepository,
                clock: PlanningLegacySystemMigrationClock(),
                idProvider: PlanningLegacyStableMigrationIDs()
            )
            return PlanningPersistenceBootstrap(
                swiftDataRepository: swiftDataRepository,
                migrationRunner: migration
            )
        } catch {
            return PlanningUnavailableProductionRepository()
        }
    }
}
#endif
