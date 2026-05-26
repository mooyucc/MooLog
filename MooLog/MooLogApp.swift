//
//  MooLogApp.swift
//  MooLog
//

import SwiftUI
import SwiftData

@main
struct MooLogApp: App {
    var sharedModelContainer: ModelContainer = ModelContainerFactory.make()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    NotificationCenter.default.post(name: .documentOpenURL, object: url)
                }
        }
        .modelContainer(sharedModelContainer)
        .commands {
            DocumentCommands()
        }
    }
}

enum ModelContainerFactory {
    static func make() -> ModelContainer {
        let schema = Schema([
            Project.self,
            WeeklyReport.self,
            SourceMaterial.self,
            AssistantConversation.self,
            AssistantChatRecord.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            NSLog("ModelContainer creation failed: \(error.localizedDescription). Resetting store.")
            deleteStoreFiles(at: configuration.url)
            do {
                return try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("Could not create ModelContainer after reset: \(error)")
            }
        }
    }

    private static func deleteStoreFiles(at url: URL) {
        let fileManager = FileManager.default
        let relatedURLs = [
            url,
            URL(fileURLWithPath: url.path + "-shm"),
            URL(fileURLWithPath: url.path + "-wal"),
        ]
        for storeURL in relatedURLs where fileManager.fileExists(atPath: storeURL.path) {
            try? fileManager.removeItem(at: storeURL)
        }
    }
}
