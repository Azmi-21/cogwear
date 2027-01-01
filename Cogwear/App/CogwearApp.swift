import SwiftUI
import SwiftData

@main
struct CogwearApp: App {
    private let container: ModelContainer
    @State private var session = SpinSession()
    @State private var feedback = FeedbackPreferences()

    init() {
        FontRegistration.register()
        let schema = Schema([Piece.self, WearEntry.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Schema drift during development: fall back to an empty in-memory store.
            do {
                container = try ModelContainer(
                    for: schema,
                    configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]
                )
            } catch {
                fatalError("SwiftData container failed: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(session)
                .environment(feedback)
                .preferredColorScheme(.light)
                .task {
                    SampleDataSeeder.seedIfNeeded(in: ModelContext(container))
                }
        }
        .modelContainer(container)
    }
}
