import Foundation

/// The single place screen text formats dates and numbers, always with the app locale.
struct DisplayFormat {
    let locale: Locale

    func relative(_ date: Date, to now: Date = .now) -> String {
        date.formatted(.relative(presentation: .named).locale(locale))
    }

    func dateTime(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale))
    }
}
