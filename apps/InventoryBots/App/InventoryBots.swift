import SwiftUI
import SwiftData
#if os(iOS)
import BackgroundTasks
#endif

@main struct InventoryBots: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer?
    @State private var issue = ""
    #if os(macOS)
    private let scheduler = NSBackgroundActivityScheduler(identifier: "org.collective.InventoryBots.hourly")
    #endif

    init() {
        let config = ModelConfiguration("InventoryBotsDemo", cloudKitDatabase: .none)
        let store = try? ModelContainer(for: Bot.self, ConversationTurn.self, MemoryEntry.self,
                                        Routine.self, configurations: config)
        container = store
        #if os(iOS)
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "org.collective.InventoryBots.processing",
                                        using: .main) { task in
            let work = Task { @MainActor in
                guard let store, !Task.isCancelled else {
                    task.setTaskCompleted(success: false)
                    return
                }
                do {
                    try MemoryManager(store).tick(now: .now, opened: false)
                    task.setTaskCompleted(success: true)
                } catch { task.setTaskCompleted(success: false) }
            }
            task.expirationHandler = { work.cancel() }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                let manager = MemoryManager(container)
                Chat(memory: manager)
                    .modelContainer(container)
                    .task {
                        do {
                            try manager.seed()
                            try manager.tick(now: .now, opened: true)
                            schedule(manager)
                        } catch { issue = "Could not initialize local demo memory." }
                    }
                    .onChange(of: phase) { _, value in
                        if value == .background {
                            #if os(iOS)
                            schedule(manager)
                            #endif
                        }
                        if value == .active {
                            do { try manager.tick(now: .now, opened: true) }
                            catch { issue = "Unable to check routines." }
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        if !issue.isEmpty { Text(issue).foregroundStyle(.red) }
                    }
            } else {
                Text("Demo storage unavailable. Existing files were left in place.")
            }
        }
        #if os(iOS)
        .backgroundTask(.appRefresh("org.collective.InventoryBots.refresh")) {
            await refresh()
        }
        #endif
    }

    @MainActor private func refresh() {
        guard let container else { return }
        let manager = MemoryManager(container)
        do { try manager.tick(now: .now, opened: false) }
        catch { issue = "Background count failed." }
        schedule(manager)
    }

    private func schedule(_ manager: MemoryManager) {
        #if os(macOS)
        scheduler.interval = 3600
        scheduler.repeats = true
        scheduler.schedule { done in
            Task { @MainActor in
                do {
                    try manager.tick(now: .now, opened: false)
                    done(.finished)
                } catch { done(.deferred) }
            }
        }
        #else
        let active = (try? manager.context.fetch(FetchDescriptor<Routine>()))?
            .contains { $0.enabled && $0.trigger == "Hourly" } ?? false
        guard active else {
            BGTaskScheduler.shared.cancelAllTaskRequests()
            return
        }
        let request = BGAppRefreshTaskRequest(identifier: "org.collective.InventoryBots.refresh")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 3600)
        do { try BGTaskScheduler.shared.submit(request) }
        catch {
            let fallback = BGProcessingTaskRequest(identifier: "org.collective.InventoryBots.processing")
            fallback.earliestBeginDate = request.earliestBeginDate
            do { try BGTaskScheduler.shared.submit(fallback) }
            catch { issue = "Background work unavailable. Routines can run on open." }
        }
        #endif
    }
}

struct Chat: View {
    let memory: MemoryManager
    @Query(sort: \Bot.name) private var bots: [Bot]
    @Query(sort: \ConversationTurn.time) private var turns: [ConversationTurn]
    @Query(sort: \MemoryEntry.time, order: .reverse) private var audit: [MemoryEntry]
    @Query private var routines: [Routine]
    @State private var practiceChat = Gate.PracticeConversation()
    @Environment(\.scenePhase) private var chatPhase
    @State private var name = "Coordinator"
    @State private var companies = false
    @State private var guide = false
    @State private var input = ""
    @State private var pending: Command?
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Practice only · Messages stay on this device. Use fictional data.")
                    .font(.caption).foregroundStyle(.secondary)
                Picker("Bot", selection: $name) {
                    ForEach(bots) { bot in Text(bot.name).tag(bot.name) }
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if !turns.contains(where: { $0.bot == name }) {
                            Text("Start with Count sample to check one six-pack and eight loose units.")
                        }
                        ForEach(turns.filter { $0.bot == name }.suffix(40)) { turn in
                            VStack(alignment: .leading) {
                                Text(turn.role).font(.caption.bold()).foregroundStyle(.secondary)
                                Text(turn.text).textSelection(.enabled)
                            }.padding(10).background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.defaultScrollAnchor(.bottom)
                if busy { ProgressView() }
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
                HStack {
                    Button("Count sample") { run(.status) }.buttonStyle(.borderedProminent)
                    Menu("Tools") {
                        ForEach(Command.allCases, id: \.self) { command in
                            Button(command.rawValue) {
                                if command.needsConsent { pending = command } else { run(command) }
                            }
                        }
                    }
                    Menu("Routines") {
                        if let latest = turns.last(where: { $0.bot == name && $0.role == "Tool" }), latest.text == (try? Sample.demo.report()),
                           !routines.contains(where: { $0.bot == name && $0.trigger == "Hourly" && $0.enabled }) {
                            Button("Repeat sample count hourly") {
                                perform { try memory.changeRoutine(name, trigger: "Hourly", now: .now) }
                            }
                        }
                        ForEach(["Hourly", "On open"], id: \.self) { trigger in
                            let active = routines.contains { $0.bot == name && $0.trigger == trigger && $0.enabled }
                            Button((active ? "Disable" : "Enable") + " sample count · " + trigger) {
                                perform { try memory.changeRoutine(name, trigger: trigger, now: .now) }
                            }
                        }
                    }
                }
                HStack {
                    TextField("Ask about demo inventory", text: $input).textFieldStyle(.roundedBorder)
                    Button("Send") { send() }.disabled(input.isEmpty || input.count > 500)
                }
                if name == "Coordinator" && !input.isEmpty {
                    Button("Hand draft to " + destination) {
                        let target = destination
                        perform {
                            memory.context.insert(MemoryEntry(name, "Handed draft to " + target))
                            try memory.record(target, "Coordinator", input)
                            input = ""
                            name = target
                        }
                    }.disabled(input.count > 500)
                }
                DisclosureGroup("Recent activity") {
                    ForEach(audit.filter { $0.bot == name }.prefix(4)) { item in
                        Text(item.event).font(.caption)
                    }
                }
            }
            .padding().disabled(busy)
            .onChange(of: name) { _, _ in practiceChat.reset() }
            .onChange(of: companies) { _, _ in practiceChat.reset() }
            .onChange(of: chatPhase) { _, _ in practiceChat.reset() }
            .onDisappear { practiceChat.reset() }
            .navigationTitle("Inventory Bots")
            .toolbar {
                Button("Guide") { guide = true }
                Button("Company bots") { companies = true }
            }
            .sheet(isPresented: $guide) { InventoryGuideView() }
            .sheet(isPresented: $companies) { CompanyPicker() }
            .confirmationDialog("Allow once?", isPresented: Binding(
                get: { pending != nil }, set: { if !$0 { pending = nil } }
            ), titleVisibility: .visible, presenting: pending) { command in
                Button("Allow once") { run(command, approved: true) }
                Button("Decline", role: .cancel) { run(command) }
            } message: { command in Text(command.detail) }
        }
    }

    private var destination: String {
        input.localizedCaseInsensitiveContains("bot") ? "BotBuilder" : "Counter"
    }

    private func perform(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        error = ""
        Task { @MainActor in
            defer { busy = false }
            do { try await action() }
            catch BotError.denied { error = "Permission declined." }
            catch { self.error = "Operation failed. Check permissions, saved reports or network." }
        }
    }

    private func run(_ command: Command, approved: Bool = false) {
        practiceChat.reset()
        perform { try await memory.run(Connector(command: command), bot: name, approved: approved) }
    }

    private func send() {
        guard let bot = bots.first(where: { $0.name == name }) else { return }
        perform {
            var next = practiceChat
            practiceChat.reset()
            let decision = next.answer(input, bot: name)
            let reference = InventoryGuide.reference(for: input)
            try memory.record(name, "You", input)
            input = ""
            if let explanation = decision.explanation {
                try memory.record(name, "Calculation · check inputs", explanation)
                practiceChat = next
                return
            }
            let history = try memory.history(name)
            if !reference.isEmpty {
                try memory.record(name, "Inventory guide", reference)
            }
            if let reply = await answer(bot, history: history, reference: reference) {
                try memory.record(name, "AI draft", reply)
            }
        }
    }
}
