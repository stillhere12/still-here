import AppKit
@preconcurrency import StillHereCore
import SwiftUI
import UserNotifications

/// The heads-up when a scheduled coffee break begins: a quiet banner in the
/// companion's voice, saying Still Here pauses until the break ends. Only from the app bundle; the command-line build and
/// the self-check have no bundle to post from.
@MainActor
enum CoffeeNotice {
    private static var available: Bool {
        Bundle.main.bundleURL.pathExtension == "app" && Bundle.main.bundleIdentifier != nil
    }

    private static let presenter = Presenter()

    /// Shows the banner even while a Settings window is in front.
    static func setUp() {
        guard available else { return }
        UNUserNotificationCenter.current().delegate = presenter
    }

    /// macOS asks once and remembers the answer.
    static func requestPermission() {
        guard available else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    static func post(companion: IconStyle, until end: Date) {
        guard available else { return }
        let content = UNMutableNotificationContent()
        content.title = "Coffee break"
        content.body = "\(companion.title) is taking five too. Still Here pauses until \(StatusCopy.clock(at: end.timeIntervalSinceNow))."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "coffee-break", content: content, trigger: nil))
    }

    private final class Presenter: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            completionHandler([.banner])
        }
    }
}

/// Coffee breaks on the Schedule page: whether they come on schedule, at
/// what times (up to three), and how long each lasts.
struct CoffeeBreakRows: View {
    @ObservedObject var model: AppModel
    /// Shows the times and lengths while breaks are off too, faded, as a
    /// preview of what the switch turns on (the welcome does).
    var keepRows = false
    @ObservedObject var hover = HoverState.settings
    @Environment(\.ink) private var ink

    private var cb: CoffeeBreak { model.settings.coffeeBreak }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PaperRow(label: "Coffee break", symbol: "cup.and.saucer",
                     hint: "Sends you off at these times and pauses for the break. The pointer stays put.") {
                Toggle("Coffee breaks on schedule", isOn: $model.settings.coffeeBreak.scheduled)
                    .toggleStyle(PrintedSwitchStyle())
            }
            if cb.scheduled || keepRows {
                Group {
                    PaperRow(label: "At") { times }
                    PaperRow(label: "For") { lengths }
                }
                .opacity(cb.scheduled ? 1 : 0.4)
                .disabled(!cb.scheduled)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .motion(Motion.calm, value: cb.scheduled)
        .motion(Motion.calm, value: cb.times.count)
    }

    private var times: some View {
        HStack(spacing: 14) {
            ForEach(Array(cb.times.indices), id: \.self) { i in
                HStack(spacing: 4) {
                    TimeChip(prefix: "", label: "Coffee break \(i + 1)", minutes: time(i))
                    if cb.times.count > 1 {
                        Button { remove(i) } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .frame(width: 18, height: 18)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(ink)
                        .accessibilityLabel("Remove the \(StatusCopy.clock(cb.times[i])) break")
                        .help("Remove this break")
                    }
                }
            }
            if cb.times.count < CoffeeBreak.most {
                Pill(title: "Add", hovered: hover.id == "coffee.add", spoken: "Add a coffee break", width: 64) { add() }
                    .onHover(perform: hover.track("coffee.add"))
            }
        }
    }

    private var lengths: some View {
        HStack(spacing: 8) {
            ForEach(CoffeeBreak.lengths, id: \.self) { m in
                Pill(title: "\(m) min", selected: cb.minutes == m, hovered: hover.id == "coffee.\(m)",
                     spoken: "\(m) minutes", width: 72) {
                    model.settings.coffeeBreak.minutes = m
                }
                .onHover(perform: hover.track("coffee.\(m)"))
            }
        }
    }

    /// One break's time, safe while a removal is on its way.
    private func time(_ i: Int) -> Binding<Int> {
        Binding(get: { i < model.settings.coffeeBreak.times.count ? model.settings.coffeeBreak.times[i] : 0 },
                set: { v in if i < model.settings.coffeeBreak.times.count { model.settings.coffeeBreak.times[i] = v } })
    }

    /// A new break two hours after the last one, or at 10:30.
    private func add() {
        let next = cb.times.max().map { min($0 + 120, 23 * 60) } ?? 10 * 60 + 30
        Motion.run { model.settings.coffeeBreak.times.append(next) }
        A11y.announce("Break added at \(StatusCopy.clock(next))")
    }

    private func remove(_ i: Int) {
        guard i < cb.times.count else { return }
        let t = cb.times[i]
        Motion.run { _ = model.settings.coffeeBreak.times.remove(at: i) }
        A11y.announce("\(StatusCopy.clock(t)) break removed")
    }
}
