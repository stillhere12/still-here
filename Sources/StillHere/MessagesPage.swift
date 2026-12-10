import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// Telegram bot and Teams forwarding. Hidden while `Features.messaging` is
// off; kept in the new style so it is ready when the flag comes back.

struct MessagesPage: View {
    @ObservedObject var model: AppModel
    var accent: Color

    var body: some View {
        if model.connected && model.setup == .idle {
            SettingsGroup(title: "Telegram") {
                SettingsRow(symbol: "paperplane.fill", title: "@\(model.botUsername ?? "your bot")",
                            hint: model.chatName.map { "Sends to \($0)" } ?? "Connected") {
                    HStack(spacing: 8) {
                        Button("Send Test") { model.sendTest() }.secondaryButton()
                        Button("Change…") { model.beginBotSetup() }.secondaryButton()
                    }
                }
            }
            options
        } else {
            setup
        }
    }

    @ViewBuilder private var options: some View {
        SettingsGroup(title: "Teams messages") {
            SettingsRow(symbol: "bubble.left.and.bubble.right.fill", title: "Forward to Telegram",
                        hint: model.paused ? "Paused for now" : nil) {
                HStack(spacing: 8) {
                    if model.settings.notify {
                        Button(model.paused ? "Resume" : "Pause") { model.setPaused(!model.paused) }.secondaryButton()
                    }
                    Toggle("Forward to Telegram", isOn: $model.settings.notify).labelsHidden().toggleStyle(.switch)
                }
            }
            if model.settings.notify {
                RowDivider()
                SettingsRow(title: "When", hint: whenHint) {
                    Picker("When", selection: $model.settings.notifyWhen) {
                        Text("I'm away").tag(NotifyWhen.away)
                        Text("Not in Teams").tag(NotifyWhen.notInTeams)
                        Text("Always").tag(NotifyWhen.always)
                    }
                    .labelsHidden()
                    .fixedSize()
                }
                if model.settings.notifyWhen != .always {
                    RowDivider()
                    SettingsRow(title: "Away after \(model.settings.awayMinutes) min", hint: "Without mouse or keyboard") {
                        Stepper("Away after", value: $model.settings.awayMinutes, in: 1...120).labelsHidden()
                    }
                }
                RowDivider()
                SettingsRow(title: "Include message text", hint: "Off: only who wrote and where") {
                    Toggle("Include message text", isOn: $model.settings.showText).labelsHidden().toggleStyle(.switch)
                }
                if model.settings.workHours.enabled {
                    RowDivider()
                    SettingsRow(title: "Only during work hours", hint: "Evenings and weekends stay quiet") {
                        Toggle("Only during work hours", isOn: $model.settings.onlyDuringWork).labelsHidden().toggleStyle(.switch)
                    }
                }
            }
        }
    }

    @ViewBuilder private var setup: some View {
        SettingsGroup(title: "1. Create a bot", footer: "In Telegram, open @BotFather, send /newbot and paste the token it gives you.") {
            GroupContent {
                HStack(spacing: 8) {
                    SecureField("123456789:AA…", text: $model.draftToken)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { model.checkToken(model.draftToken) }
                    Button(model.setup == .checking ? "Checking…" : "Check") { model.checkToken(model.draftToken) }
                        .primaryButton()
                }
            }
        }
        if let username = stepUsername {
            SettingsGroup(title: "2. Say hello", footer: "Open @\(username) in Telegram and send it any message.") {
                GroupContent {
                    Button(isWaiting ? "Waiting for your message…" : "Find My Chat") {
                        if !isWaiting && !isFound { model.findChat() }
                    }
                    .primaryButton()
                }
            }
        }
        if case .found(_, let chat) = model.setup {
            SettingsGroup(title: "3. Done", footer: "Found \(chat.name.isEmpty ? "your chat" : chat.name).") {
                GroupContent {
                    HStack(spacing: 8) {
                        Button("Save and Say Hi") { model.saveBot(); model.draftToken = "" }.primaryButton()
                        Button("Start Over") { model.cancelBotSetup(); model.beginBotSetup() }.secondaryButton()
                    }
                }
            }
        }
        if model.connected {
            HStack(spacing: 8) {
                Button("Keep Current Bot") { model.cancelBotSetup() }.secondaryButton()
                Button("Disconnect") { model.disconnectBot() }.secondaryButton()
            }
        }
    }

    private var whenHint: String {
        switch model.settings.notifyWhen {
        case .away: return "Only after you've stepped away"
        case .notInTeams: return "When you're away or in another app"
        case .always: return "Every new message"
        }
    }
    private var stepUsername: String? {
        switch model.setup {
        case .tokenOK(let u), .waiting(let u), .found(let u, _): return u
        default: return nil
        }
    }
    private var isWaiting: Bool { if case .waiting = model.setup { return true }; return false }
    private var isFound: Bool { if case .found = model.setup { return true }; return false }
}
