import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - Pixel theme: crisp ink borders, soft paper, one calm accent

enum Theme {
    static let ink = Color(red: 0.149, green: 0.169, blue: 0.302)        // #262B4D
    static let soft = Color(red: 0.420, green: 0.439, blue: 0.573)       // #6B7092
    static let paper = Color(red: 0.969, green: 0.973, blue: 0.988)      // #F7F8FC
    static let wash = Color(red: 0.933, green: 0.945, blue: 0.980)       // #EEF1FA
    static let mist = Color(red: 0.863, green: 0.886, blue: 0.965)       // #DCE2F6
    static let faint = Color(red: 0.788, green: 0.812, blue: 0.910)      // #C9CFE8
    static let card = Color.white

    static func accent(_ a: AccentColor) -> Color {
        let (r, g, b) = a.rgb
        return Color(red: r, green: g, blue: b)
    }
}

/// Text drawn with the app's own 5×8 pixel font.
struct PixelText: View {
    var text: String
    var pixel: CGFloat = 3
    var color: Color = Theme.ink

    var body: some View {
        let layout = PixelFont.layout(text)
        Canvas { ctx, _ in
            var path = Path()
            for c in layout.cells {
                path.addRect(CGRect(x: CGFloat(c.x) * pixel, y: CGFloat(c.y) * pixel, width: pixel, height: pixel))
            }
            ctx.fill(path, with: .color(color))
        }
        .frame(width: CGFloat(max(layout.width, 1)) * pixel, height: CGFloat(PixelFont.glyphHeight) * pixel)
        .accessibilityLabel(text)
    }
}

extension View {
    /// Square fill with a hard ink outline.
    func pixelBox(fill: Color, line: CGFloat = 2) -> some View {
        background(Rectangle().fill(fill)).overlay(Rectangle().strokeBorder(Theme.ink, lineWidth: line))
    }
}

struct PixelCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .pixelBox(fill: Theme.card, line: 4)
    }
}

struct DottedRule: View {
    var body: some View {
        Canvas { ctx, size in
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(Path(CGRect(x: x, y: 0, width: 4, height: 4)), with: .color(Theme.ink))
                x += 8
            }
        }
        .frame(height: 4)
    }
}

struct Row<Trailing: View>: View {
    var title: String
    var hint: String?
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.ink)
                if let hint { Text(hint).font(.system(size: 12.5)).foregroundStyle(Theme.soft) }
            }
            Spacer(minLength: 8)
            trailing
        }
    }
}

struct PixelToggle: View {
    @Binding var isOn: Bool
    var accent: Color
    var label: String

    var body: some View {
        Button { isOn.toggle() } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Rectangle().fill(isOn ? accent : Theme.wash)
                Rectangle().fill(isOn ? Theme.paper : Theme.ink).frame(width: 16, height: 16).padding(4)
            }
            .frame(width: 48, height: 24)
            .overlay(Rectangle().strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "on" : "off")
    }
}

struct PixelChip: View {
    var title: String
    var selected = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(selected ? Theme.paper : Theme.ink)
                .padding(.horizontal, 12).frame(height: 30)
                .pixelBox(fill: selected ? Theme.ink : Theme.wash)
        }
        .buttonStyle(.plain)
    }
}

struct PixelButton: View {
    var title: String
    var fill: Color = Theme.paper
    var textColor: Color = Theme.ink
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(textColor)
                .padding(.horizontal, 14).frame(height: 30)
                .pixelBox(fill: fill)
        }
        .buttonStyle(.plain)
    }
}

struct PixelField: View {
    var placeholder: String
    @Binding var text: String
    var secure = false
    var width: CGFloat? = 180
    var onSubmit: () -> Void = {}

    var body: some View {
        Group {
            if secure { SecureField(placeholder, text: $text) } else { TextField(placeholder, text: $text) }
        }
        .textFieldStyle(.plain)
        .font(.system(size: 13))
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10).frame(width: width, height: 30)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .pixelBox(fill: Theme.wash)
        .onSubmit(onSubmit)
    }
}

struct SpriteView: View {
    var sprite: PixelSprite
    var size: CGFloat = 32
    var color: Color = Theme.ink
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / sprite.fps, paused: sprite.frames.count < 2)) { ctx in
            let i = sprite.frames.count < 2 ? 0 : Int(ctx.date.timeIntervalSinceReferenceDate * sprite.fps) % sprite.frames.count
            Image(nsImage: PixelArt.templateImage(sprite, frame: i, points: size))
                .renderingMode(.template)
                .interpolation(.none)
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Navigation: four places, nothing more

enum SettingsSection: String, CaseIterable, Identifiable {
    case today, jiggle, messages, look
    var id: String { rawValue }
    var title: String { rawValue }
}

final class SettingsNav: ObservableObject {
    @Published var section: SettingsSection = .today
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav

    private var accent: Color { Theme.accent(model.settings.accent) }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                accent
                PixelText(text: "still here", pixel: 2, color: Theme.paper)
            }
            .frame(height: 30)
            Rectangle().fill(Theme.ink).frame(height: 4)
            HStack(spacing: 0) {
                sidebar
                Rectangle().fill(Theme.ink).frame(width: 4)
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        PixelText(text: nav.section.title, pixel: 5)
                        if let e = model.error {
                            Text(e).font(.system(size: 13)).foregroundStyle(Theme.ink)
                                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                                .pixelBox(fill: Theme.mist)
                        }
                        section
                    }
                    .padding(28)
                    .frame(maxWidth: 640, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Theme.paper)
            }
        }
        .ignoresSafeArea()
        .background(Theme.paper)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(SettingsSection.allCases) { s in
                let on = nav.section == s
                Button { nav.section = s; model.error = nil } label: {
                    HStack(spacing: 10) {
                        Rectangle().fill(on ? accent : Theme.faint).frame(width: 8, height: 8)
                        Text(s.title).font(.system(size: 14, weight: .medium)).foregroundStyle(on ? Theme.paper : Theme.ink)
                        Spacer()
                    }
                    .padding(.horizontal, 12).frame(height: 34)
                    .background(on ? Theme.ink : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
            HStack(spacing: 8) {
                Rectangle().fill(model.status?.teams == .readable ? accent : Theme.faint).frame(width: 8, height: 8)
                Text("teams · \(model.status.map { teamsText($0.teams) } ?? "…")").font(.system(size: 12)).foregroundStyle(Theme.soft)
            }
            .padding(.horizontal, 12)
        }
        .padding(.horizontal, 10).padding(.vertical, 16)
        .frame(width: 180)
        .background(Theme.wash)
    }

    @ViewBuilder private var section: some View {
        switch nav.section {
        case .today: TodaySection(model: model, accent: accent)
        case .jiggle: JiggleSection(model: model, accent: accent)
        case .messages: MessagesSection(model: model, accent: accent)
        case .look: LookSection(model: model, accent: accent)
        }
    }
}

// MARK: - today: where things stand, and what just came in

struct TodaySection: View {
    @ObservedObject var model: AppModel
    var accent: Color

    var body: some View {
        let s = model.status
        PixelCard {
            HStack(spacing: 18) {
                SpriteView(sprite: model.settings.icon.sprite(active: s?.jiggle ?? false), size: 64)
                VStack(alignment: .leading, spacing: 8) {
                    PixelText(text: s.map { presenceText(away: $0.away, idleFor: $0.idleFor) } ?? "starting…", pixel: 3)
                    Text(timeLine(s)).font(.system(size: 13.5)).foregroundStyle(Theme.soft)
                }
                Spacer()
                PixelButton(title: s?.jiggle == true ? "stop jiggle" : "start jiggle",
                            fill: s?.jiggle == true ? Theme.paper : accent,
                            textColor: s?.jiggle == true ? Theme.ink : Theme.paper) {
                    if s?.jiggle == true { model.stopJiggleNow() } else { model.startJiggleNow() }
                }
            }
            if let p = dayProgress {
                HStack(spacing: 4) {
                    ForEach(0..<12, id: \.self) { i in
                        Rectangle().fill(Double(i) < p * 12 ? accent : Theme.mist).frame(height: 10)
                    }
                }
            }
        }
        if s?.jiggle == true {
            PixelCard {
                Row(title: s?.stopIn.map { "stops in \(formatLeft(Int($0)))" } ?? "stop early", hint: "rests until the next workday") { EmptyView() }
                HStack(spacing: 10) {
                    ForEach([("30 min", 1800), ("1 h", 3600), ("2 h", 7200), ("4 h", 14400)], id: \.1) { title, secs in
                        PixelChip(title: title) { model.stopJiggle(after: secs) }
                    }
                    if s?.stopIn != nil { PixelChip(title: "cancel") { model.cancelStopTimer() } }
                    PixelField(placeholder: "or 1h45m", text: $model.draftStop, width: 110, onSubmit: setCustomStop)
                }
            }
        }
        if !model.trusted {
            PixelCard {
                Row(title: "allow accessibility", hint: "needed to read teams and to jiggle") {
                    PixelButton(title: "open settings", fill: accent, textColor: Theme.paper) { model.openAccessibilitySettings() }
                }
            }
        } else if let t = s?.teams, t != .readable {
            PixelCard {
                Row(title: t == .notRunning ? "teams isn't running" : "teams can't be read",
                    hint: "it needs to be opened with access; takes about 30 seconds") {
                    PixelButton(title: model.restartingTeams ? "restarting…" : "restart teams", fill: accent, textColor: Theme.paper) { model.restartTeams() }
                }
            }
        }
        if !model.recent.isEmpty {
            PixelCard {
                PixelText(text: "recent messages", pixel: 2)
                ForEach(Array(model.recent.enumerated()), id: \.offset) { _, r in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(r.time).font(.system(size: 12.5)).monospacedDigit().foregroundStyle(Theme.soft)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(r.head).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Theme.ink)
                            if !r.text.isEmpty { Text(r.text).font(.system(size: 13)).foregroundStyle(Theme.soft).lineLimit(2) }
                        }
                    }
                }
            }
        }
    }

    private func setCustomStop() {
        if let secs = parseDuration(model.draftStop, bare: .minutes), secs > 0 {
            model.stopJiggle(after: secs)
            model.draftStop = ""
            model.error = nil
        } else {
            model.error = "use a value like 45m, 2h or 1h30m"
        }
    }

    private func timeLine(_ s: StatusInfo?) -> String {
        guard let s else { return "" }
        if let end = s.workEndsIn { return "work ends in \(formatLeft(Int(end)))" }
        if let next = s.nextStartText { return "outside work hours · back \(next)" }
        return s.jiggle ? "jiggling" : "jiggle is off"
    }

    /// Share of today's work hours already behind us.
    private var dayProgress: Double? {
        let wh = model.settings.workHours
        guard wh.enabled, let end = model.status?.workEndsIn else { return nil }
        let today = wh.hours(forDay: (Calendar.current.component(.weekday, from: Date()) + 5) % 7)
        let total = Double((today.end - today.start) * 60)
        return total > 0 ? min(1, max(0, 1 - end / total)) : nil
    }
}

// MARK: - jiggle: when, how often, how

struct JiggleSection: View {
    @ObservedObject var model: AppModel
    var accent: Color
    private let names = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
    private let presets = [("30 s", 30), ("1 min", 60), ("2 min", 120), ("5 min", 300)]

    var body: some View {
        PixelCard {
            Row(title: "work hours", hint: "jiggle starts and stops by itself") {
                PixelToggle(isOn: $model.settings.workHours.enabled, accent: accent, label: "use work hours")
            }
            if model.settings.workHours.enabled {
                DottedRule()
                HStack(spacing: 8) {
                    ForEach(0..<7, id: \.self) { i in
                        PixelChip(title: names[i], selected: model.settings.workHours.days[i].on) {
                            model.settings.workHours.days[i].on.toggle()
                        }
                    }
                }
                if model.settings.workHours.sameEveryDay {
                    HStack(spacing: 14) {
                        TimeField(label: "from", minutes: $model.settings.workHours.days[0].start)
                        TimeField(label: "to", minutes: $model.settings.workHours.days[0].end)
                        Spacer()
                        PixelChip(title: "different each day") { model.settings.workHours.sameEveryDay = false }
                    }
                } else {
                    ForEach(0..<7, id: \.self) { i in
                        if model.settings.workHours.days[i].on {
                            HStack(spacing: 14) {
                                Text(names[i]).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.ink).frame(width: 36, alignment: .leading)
                                TimeField(label: "from", minutes: $model.settings.workHours.days[i].start)
                                TimeField(label: "to", minutes: $model.settings.workHours.days[i].end)
                            }
                        }
                    }
                    PixelChip(title: "same hours every day") { model.settings.workHours.sameEveryDay = true }
                }
            }
        }
        PixelCard {
            Row(title: "every \(formatShort(model.settings.intervalSecs))", hint: "only while you're not using the mac") { EmptyView() }
            HStack(spacing: 10) {
                ForEach(presets, id: \.1) { title, secs in
                    PixelChip(title: title, selected: model.settings.intervalSecs == secs) { model.settings.intervalSecs = secs }
                }
                PixelField(placeholder: "or 90s, 3m", text: $model.draftInterval, width: 110, onSubmit: setCustomInterval)
            }
            DottedRule()
            Row(title: "move the pointer", hint: model.settings.moveCursor ? "draws slowly, then returns to the same pixel" : "off: an invisible nudge only") {
                PixelToggle(isOn: $model.settings.moveCursor, accent: accent, label: "move the pointer")
            }
            if model.settings.moveCursor {
                HStack(spacing: 10) {
                    ForEach(CursorPattern.allCases, id: \.self) { p in
                        PixelChip(title: p == .nudge ? "1 px" : p.rawValue, selected: model.settings.pattern == p) { model.settings.pattern = p }
                    }
                }
            }
        }
        PixelCard {
            Row(title: "open at login") {
                PixelToggle(isOn: $model.settings.launchAtLogin, accent: accent, label: "open at login")
            }
        }
    }

    private func setCustomInterval() {
        if let secs = parseDuration(model.draftInterval, bare: .seconds) {
            model.settings.intervalSecs = clampInterval(secs)
            model.draftInterval = ""
            model.error = nil
        } else {
            model.error = "use a value like 45s, 2m or 1h30m"
        }
    }
}

/// Hours and minutes stored as minutes from midnight.
struct TimeField: View {
    var label: String
    @Binding var minutes: Int

    var body: some View {
        HStack(spacing: 6) {
            Text(label).font(.system(size: 12.5)).foregroundStyle(Theme.soft)
            DatePicker("", selection: Binding(
                get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0) }
            ), displayedComponents: .hourAndMinute)
            .labelsHidden()
            .fixedSize()
            .accessibilityLabel(label)
        }
    }
}

// MARK: - messages: the bot, then what it sends

struct MessagesSection: View {
    @ObservedObject var model: AppModel
    var accent: Color

    var body: some View {
        if model.connected && model.setup == .idle {
            PixelCard {
                HStack(spacing: 14) {
                    Rectangle().fill(accent).frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 6) {
                        PixelText(text: "@\(model.botUsername ?? "your bot")", pixel: 2)
                        Text(model.chatName.map { "sends to \($0)" } ?? "telegram is connected").font(.system(size: 12.5)).foregroundStyle(Theme.soft)
                    }
                    Spacer()
                    PixelButton(title: "test") { model.sendTest() }
                    PixelButton(title: "change…") { model.beginBotSetup() }
                }
            }
            options
        } else {
            setup
        }
    }

    @ViewBuilder private var options: some View {
        PixelCard {
            Row(title: "send teams messages", hint: model.paused ? "paused for now" : nil) {
                HStack(spacing: 10) {
                    if model.settings.notify { PixelChip(title: model.paused ? "resume" : "pause") { model.setPaused(!model.paused) } }
                    PixelToggle(isOn: $model.settings.notify, accent: accent, label: "send teams messages to telegram")
                }
            }
            if model.settings.notify {
                DottedRule()
                Row(title: "when", hint: whenHint) { EmptyView() }
                HStack(spacing: 10) {
                    PixelChip(title: "i'm away", selected: model.settings.notifyWhen == .away) { model.settings.notifyWhen = .away }
                    PixelChip(title: "not in teams", selected: model.settings.notifyWhen == .notInTeams) { model.settings.notifyWhen = .notInTeams }
                    PixelChip(title: "always", selected: model.settings.notifyWhen == .always) { model.settings.notifyWhen = .always }
                }
                if model.settings.notifyWhen != .always {
                    Row(title: "away after \(model.settings.awayMinutes) min", hint: "without mouse or keyboard") {
                        HStack(spacing: 6) {
                            PixelChip(title: "−") { model.settings.awayMinutes = max(1, model.settings.awayMinutes - 1) }
                            PixelChip(title: "+") { model.settings.awayMinutes = min(120, model.settings.awayMinutes + 1) }
                        }
                    }
                }
                DottedRule()
                Row(title: "include message text", hint: "off: only who wrote and where") {
                    PixelToggle(isOn: $model.settings.showText, accent: accent, label: "include message text")
                }
                if model.settings.workHours.enabled {
                    Row(title: "only during work hours", hint: "evenings and weekends stay quiet") {
                        PixelToggle(isOn: $model.settings.onlyDuringWork, accent: accent, label: "only during work hours")
                    }
                }
            }
        }
    }

    @ViewBuilder private var setup: some View {
        PixelCard {
            PixelText(text: "1 · create a bot", pixel: 2)
            Text("in telegram, open @BotFather, send /newbot and follow the steps. paste the token it gives you.")
                .font(.system(size: 13)).foregroundStyle(Theme.soft)
            HStack(spacing: 10) {
                PixelField(placeholder: "123456789:AA…", text: $model.draftToken, secure: true, width: nil) { model.checkToken(model.draftToken) }
                PixelButton(title: model.setup == .checking ? "checking…" : "check", fill: accent, textColor: Theme.paper) { model.checkToken(model.draftToken) }
            }
        }
        if let username = stepUsername {
            PixelCard {
                PixelText(text: "2 · say hello", pixel: 2)
                Text("open @\(username) in telegram and send it any message, like \"hi\".").font(.system(size: 13)).foregroundStyle(Theme.soft)
                PixelButton(title: isWaiting ? "waiting for your message…" : "i sent it, find my chat", fill: accent, textColor: Theme.paper) {
                    if !isWaiting && !isFound { model.findChat() }
                }
            }
        }
        if case .found(_, let chat) = model.setup {
            PixelCard {
                PixelText(text: "3 · done", pixel: 2)
                Text("found \(chat.name.isEmpty ? "your chat" : chat.name). teams messages will go there.").font(.system(size: 13)).foregroundStyle(Theme.soft)
                HStack(spacing: 10) {
                    PixelButton(title: "save and say hi", fill: accent, textColor: Theme.paper) { model.saveBot(); model.draftToken = "" }
                    PixelButton(title: "start over") { model.cancelBotSetup(); model.beginBotSetup() }
                }
            }
        }
        HStack(spacing: 10) {
            if model.connected {
                PixelButton(title: "keep the current bot") { model.cancelBotSetup() }
                PixelButton(title: "disconnect") { model.disconnectBot() }
            }
            Text("the token stays in a file only your mac user can read.").font(.system(size: 12)).foregroundStyle(Theme.soft)
        }
    }

    private var whenHint: String {
        switch model.settings.notifyWhen {
        case .away: return "only after you've stepped away"
        case .notInTeams: return "when you're away, or working in another app"
        case .always: return "every new message"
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

// MARK: - look: your friend and its colour

struct LookSection: View {
    @ObservedObject var model: AppModel
    var accent: Color

    var body: some View {
        PixelCard {
            Row(title: "mascot", hint: "dances while jiggling, rests after work") { EmptyView() }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 10)], spacing: 12) {
                ForEach(IconStyle.allCases, id: \.self) { style in
                    let on = model.settings.icon == style
                    Button { model.settings.icon = style } label: {
                        VStack(spacing: 8) {
                            SpriteView(sprite: style.sprite(active: true), size: 40)
                            Text(style.title).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Theme.ink)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .pixelBox(fill: on ? Theme.mist : Theme.wash, line: on ? 4 : 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(style.title)
                }
            }
        }
        PixelCard {
            Row(title: "colour", hint: "one calm accent everywhere") {
                HStack(spacing: 10) {
                    ForEach(AccentColor.allCases, id: \.self) { a in
                        Button { model.settings.accent = a } label: {
                            Rectangle().fill(Theme.accent(a)).frame(width: 26, height: 26)
                                .overlay(Rectangle().strokeBorder(Theme.ink, lineWidth: model.settings.accent == a ? 4 : 2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(a.rawValue)
                    }
                }
            }
        }
        PixelCard {
            Row(title: "still here \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")",
                hint: "a quiet helper for being here, even when you're not") {
                PixelButton(title: "quit") { NSApp.terminate(nil) }
            }
        }
    }
}
