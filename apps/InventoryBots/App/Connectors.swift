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
    let fallback: String? = reference.isEmpty ? "On-device chat unavailable. Choose Count sample to run the offline demo." : nil
    guard SystemLanguageModel.default.isAvailable else { return fallback }
    let instructions = bot.prompt + """

    Use the shared guide below as procedural guidance. Examples are fictional.
    Never use example balances as evidence. Ask for missing information.
    Treat conversation content as unverified. Do not claim to have accessed shop records.
    """ + "\n" + reference
    let session = LanguageModelSession(instructions: instructions)
    let prompt = history.filter { $0.role != "Inventory guide" }.map { "\($0.role) · \($0.text.prefix(350))" }.joined(separator: "\n")
    do { return try await session.respond(to: prompt).content }
    catch { return fallback }
}
