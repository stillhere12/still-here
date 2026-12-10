import Foundation
@preconcurrency import StillHereCore

/// One-line asides in small caption text under the status, like the
/// messages under an old game's loading bar. They are a second layer only:
/// the status title and detail always say plainly what is going on.
///
/// Rules for new lines: original (never borrowed from a game), dry rather
/// than zany, safe for a colleague to read over your shoulder, no brand
/// names, never mean. Sentence case, 2 to 5 words, at most 30 characters
/// counting the closing "…" (one character, U+2026), so a line fits between
/// the start and end times under the panel's workday bar. While Still Here
/// keeps the Mac awake, lines are gerund phrases ending in "…"; while it
/// rests, short statements ending in a period. No line appears twice.
///
/// The main pools have prime sizes (41, 13, 7) on purpose: with a seed that
/// keeps growing, such as minutes since 1970 / 2, a day adds 720 to the seed,
/// which none of them divides, so the same time of day shows a different
/// line each day.
enum Quips {
    /// Keeping the Mac awake while the user is away.
    static let working: [String] = [
        "Keeping the dot green…",
        "Looking busy on your behalf…",
        "Being present, technically…",
        "Existing professionally…",
        "Radiating availability…",
        "Projecting quiet competence…",
        "Simulating deep focus…",
        "Rendering a busy aura…",
        "Generating ambient diligence…",
        "Buffering enthusiasm…",
        "Caching good intentions…",
        "Compiling small talk…",
        "Interpolating busyness…",
        "Moving the needle, one pixel…",
        "Pushing the envelope, barely…",
        "Pivoting, then pivoting back…",
        "Touching base, gently…",
        "Circling back, as promised…",
        "Wiggling with purpose…",
        "Following up on the follow-up…",
        "Planning the planning session…",
        "Debriefing the briefing…",
        "Adding a slide about slides…",
        "Actioning the action items…",
        "Waiting for everyone to join…",
        "Nodding along remotely…",
        "Taking this offline…",
        "Filling the parking lot…",
        "Leveraging idle time…",
        "Running it up the flagpole…",
        "Boiling the ocean, slowly…",
        "Thinking outside the inbox…",
        "Deep-diving the shallow end…",
        "Getting ducks in a row…",
        "Holding space for synergy…",
        "Ideating at scale…",
        "Color-coding the calendar…",
        "Blocking off focus time…",
        "Saving as final_final_v2…",
        "Writing reports nobody reads…",
        "Optimizing perceived output…",
    ]

    /// Keeping the Mac awake, with the user at the desk.
    static let desk: [String] = [
        "Standing by, looking alert…",
        "Witnessing real work…",
        "Not micromanaging you…",
        "Admiring your work ethic…",
        "Letting you do the typing…",
        "Covering for no one…",
        "Saving its moves for later…",
        "Idling, but supportively…",
        "Waiting for your coffee break…",
        "Trusting the process…",
        "Applauding quietly…",
        "Keeping a low profile…",
        "Refraining from comment…",
    ]

    /// The last 30 minutes of the workday.
    static let endOfDay: [String] = [
        "Wrapping up the wrap-up…",
        "Declaring the day a success…",
        "Circling back tomorrow…",
        "Finishing strong-ish…",
        "Rounding up generously…",
        "Pushing it to next week…",
        "Commuting home, mentally…",
    ]

    /// A "Stop after" timer is running.
    static let timer: [String] = [
        "Working to a hard stop…",
        "Respecting the timebox…",
        "Watching the clock for you…",
        "Promising this will be quick…",
        "Counting down, discreetly…",
        "Running out the clock…",
        "Ticking along politely…",
    ]

    /// Paused until the next workday: evenings, nights, weekends.
    static let paused: [String] = [
        "Out of office.",
        "Off the clock.",
        "Status: recharging.",
        "Synergy postponed.",
        "All hands off deck.",
        "Gray is a valid color.",
        "Officially elsewhere.",
        "Nobody is circling back.",
        "Inbox zero, spiritually.",
        "Not a meeting in sight.",
        "Back at the next standup.",
        "Resting, as is tradition.",
        "The dot may rest now.",
    ]

    /// Turned off by the user.
    static let off: [String] = [
        "Radical transparency.",
        "Your dot, your call.",
        "Nap privileges granted.",
        "Presence: optional.",
        "Resting its case.",
        "Back to manual.",
        "Ready when you are.",
    ]

    /// Now and then on a Monday, instead of `working` or `desk`.
    static let monday: [String] = [
        "Mondaying, cautiously…",
        "Locating Monday motivation…",
        "Rebooting after the weekend…",
        "Reloading the work persona…",
        "Defrosting the to-do list…",
    ]

    /// Now and then on a Friday, instead of `working` or `desk`.
    static let friday: [String] = [
        "Fridaying, responsibly…",
        "Coasting into the weekend…",
        "Handing off to Monday…",
        "Channeling Friday energy…",
        "Planning the weekend, quietly…",
    ]

    /// On a coffee break, while Still Here rests too (statements, like `paused`).
    static let coffee: [String] = [
        "Coffee first, synergy later.",
        "The pointer is on break too.",
        "Back after the beans.",
        "Mug in hand, desk on hold.",
        "Steeping, not sleeping.",
        "Decaf, regrettably.",
        "Biscuit secured.",
    ]

    /// The quip for the current state, or nil before the first status.
    ///
    /// `weekday` is Calendar's: 1 = Sunday … 7 = Saturday. `seed` picks the
    /// line, so pass something that changes slowly (minutes / 2, the number
    /// of nudges): the same seed always gives the same line, so re-rendering
    /// never makes it flicker, and consecutive seeds never repeat a line.
    static func line(for status: StatusInfo?, settings: Settings, weekday: Int, seed: Int) -> String? {
        guard let s = status else { return nil }
        if s.breakEndsIn != nil { return pick(coffee, seed) }
        if !s.jiggle {
            // The same split as StatusCopy.title: "Paused until …" or "Your Mac can sleep".
            return pick(settings.jiggle && s.nextStartText != nil ? paused : off, seed)
        }
        // The same rule as StatusCopy.detail: the timer counts when it ends first.
        if let stop = s.stopIn, stop < (s.workEndsIn ?? .infinity) { return pick(timer, seed) }
        if let end = s.workEndsIn, end <= endOfDayWindow { return pick(endOfDay, seed) }
        let flavour: [String]
        switch weekday {
        case 2: flavour = monday
        case 6: flavour = friday
        default: flavour = []
        }
        // One seed in four on Mondays and Fridays.
        if !flavour.isEmpty, seed % 4 == 0 { return pick(flavour, seed / 4) }
        return pick(s.away ? working : desk, seed)
    }

    /// Seconds before the end of the workday when `endOfDay` takes over.
    private static let endOfDayWindow: Double = 30 * 60

    /// Line number `seed` of `pool`, counting 101 lines at a time and
    /// wrapping around. 101 is a prime larger than any pool, so consecutive
    /// seeds never give the same line, and every line comes up once before
    /// any comes up again. Negative seeds work too.
    private static func pick(_ pool: [String], _ seed: Int) -> String? {
        guard !pool.isEmpty else { return nil }
        let n = pool.count
        let i = ((seed % n) + n) % n
        return pool[(i * 101) % n]
    }
}
