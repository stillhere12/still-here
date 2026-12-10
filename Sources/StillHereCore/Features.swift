/// Parts of the app that are switched off for now. The code stays in place:
/// flip a flag to `true` and rebuild to bring a feature back.
public enum Features {
    /// Reading Microsoft Teams and the Telegram bot (forwarding, commands,
    /// setup screen). Off since 0.4.0.
    public static let messaging = false
}
