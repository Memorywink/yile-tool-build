import SwiftUI

@main
struct YileToolApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
                .tint(Theme.accent)
        }
    }
}

enum Theme {
    static let accent = Color(red: 0.0, green: 0.678, blue: 0.710)   // #00ADB5
    static let barBackground = Color(red: 1.0, green: 1.0, blue: 1.0)
}

enum AppConfig {
    static let defaultServer = "http://192.168.71.62:8090"
    private static let key = "yile.server.address"

    static var serverAddress: String {
        get {
            let value = UserDefaults.standard.string(forKey: key) ?? ""
            return value.isEmpty ? defaultServer : value
        }
        set {
            var text = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty, !text.lowercased().hasPrefix("http") {
                text = "http://" + text
            }
            UserDefaults.standard.set(text, forKey: key)
        }
    }

    static var serverURL: URL? {
        URL(string: serverAddress)
    }
}
