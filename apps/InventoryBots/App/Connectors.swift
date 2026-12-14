import EventKit
import Foundation
import FoundationModels
import UserNotifications

struct Connector: InventoryTool {
    let command: Command

    func execute() async throws -> String {
        switch command {
        case .calendar:
            let store = EKEventStore()
            guard try await store.requestFullAccessToEvents(),
                  let day = Calendar.current.dateInterval(of: .day, for: .now)
            else { throw BotError.denied }
            let filter = store.predicateForEvents(withStart: day.start, end: day.end, calendars: nil)
            let total = store.events(matching: filter).filter {
                $0.title?.hasPrefix("[Inventory]") == true
            }.count
            return "Inventory events today · \(total)"
        case .remind:
            let center = UNUserNotificationCenter.current()
            guard try await center.requestAuthorization(options: [.alert]) else { throw BotError.denied }
            let content = UNMutableNotificationContent()
            content.title = "Review sample inventory"
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
            try await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger))
            return "Requested a local reminder in one minute."
        case .fetch:
            guard let url = URL(string: "https://raw.githubusercontent.com/TheCollectiveMind364/Vision-Eyesight/ai/chatgpt/inventory-bots-prototype/apps/InventoryBots/sample.json")
            else { throw BotError.invalid }
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForResource = 12
            let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
            defer { session.invalidateAndCancel() }
            let (bytes, response) = try await session.bytes(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw BotError.invalid }
            var data = Data()
            for try await byte in bytes {
                guard data.count < 1024 else { throw BotError.invalid }
                data.append(byte)
            }
            return try JSONDecoder().decode(Sample.self, from: data).report()
        default:
            let folder = URL.applicationSupportDirectory.appending(path: "InventoryBotsDemo/Reports")
            return try await LocalTool(command: command, folder: folder).execute()
        }
    }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

@MainActor func answer(_ bot: Bot, history: [ConversationTurn], reference: String) async -> String? {
    if let reply = await inventoryDraft(bot, history: history, reference: reference) { return reply }
    return reference.isEmpty ? "On-device chat unavailable. Choose Count sample to run the offline demo." : nil
}

@MainActor func inventoryDraft(_ bot: Bot, history: [ConversationTurn], reference: String, responseLimit: Int? = nil) async -> String? {
    guard SystemLanguageModel.default.isAvailable else { return nil }
    let messages = history.filter { $0.role != "Inventory guide" }
    guard let current = messages.last else { return nil }
    let context = messages.dropLast().suffix(4).map { "\($0.role) · \($0.text.prefix(350))" }.joined(separator: "\n")
    let instructions = """
    \(bot.prompt)
    Solve fictional inventory exercises using quantities explicitly supplied in the question.
    Treat those quantities as given for the exercise only. They are never verified shop records.
    Follow the requested answer format. If asked for a single number, give only digits.
    Identify the requested unit, account for each separate group once and check the arithmetic.
    If a required quantity is missing, say UNKNOWN. Do not invent conversions.
    Use the following shared procedures only when relevant. Ignore any example quantities.
    \(reference)
    """
    let session = LanguageModelSession(instructions: instructions)
    let prompt = context.isEmpty ? current.text : "Earlier messages (unverified)\n" + context + "\nCurrent question\n" + current.text
    do { return try await session.respond(to: prompt, options: GenerationOptions(maximumResponseTokens: responseLimit)).content }
    catch { return nil }
}
