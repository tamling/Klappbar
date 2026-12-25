import AppKit

/// Asks GitHub for the newest release, only when the user chooses "Check for Updates…".
/// Klappbar never downloads or installs anything itself; it only opens the release page.
final class UpdateChecker {
    /// GitHub forwards this address to the newest release, for example ".../releases/tag/v1.6.0".
    /// Unlike GitHub's API it has no hourly limit per IP address, which shared networks quickly use up.
    /// It is also the page that gets opened, so nothing in GitHub's answer decides that.
    private static let latestRelease = URL(string: "https://github.com/tamling/Klappbar/releases/latest")!

    private enum Failure: LocalizedError {
        case unexpectedAnswer
        var errorDescription: String? { "GitHub did not give a usable answer. Please try again later." }
    }

    private var checking = false

    func check() {
        guard !checking else { return }
        checking = true
        // No cookies, and nothing is stored on disk.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForResource = 15
        var request = URLRequest(url: Self.latestRelease)
        // Only the address matters, not the page itself.
        request.httpMethod = "HEAD"
        // Otherwise macOS adds its own version and the user's languages.
        request.setValue("Klappbar", forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        let session = URLSession(configuration: configuration)
        session.dataTask(with: request) { [weak self] _, response, error in
            let result = Self.version(response: response, error: error)
            DispatchQueue.main.async {
                self?.show(result)
                self?.checking = false
            }
        }.resume()
        session.finishTasksAndInvalidate()
    }

    private static func version(response: URLResponse?, error: Error?) -> Result<String, Error> {
        if let error = error { return .failure(error) }
        guard (response as? HTTPURLResponse)?.statusCode == 200, let page = response?.url,
              page.deletingLastPathComponent().lastPathComponent == "tag",
              let numbers = Logic.versionNumbers(page.lastPathComponent) else { return .failure(Failure.unexpectedAnswer) }
        return .success(numbers.map(String.init).joined(separator: "."))
    }

    private func show(_ result: Result<String, Error>) {
        let own = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let alert = NSAlert()
        var opensPage = false
        switch result {
        case .failure(let error):
            alert.messageText = "Couldn’t Check for Updates"
            alert.informativeText = error.localizedDescription
        case .success(let latest) where Logic.isNewer(latest, than: own):
            opensPage = true
            alert.messageText = "Klappbar \(latest) Is Available"
            alert.informativeText = "You have version \(own). Download the new version from GitHub, quit Klappbar "
                + "and replace the app in the Applications folder."
            alert.addButton(withTitle: "Open Download Page")
            alert.addButton(withTitle: "Later")
        case .success:
            alert.messageText = "Klappbar Is Up to Date"
            alert.informativeText = "Version \(own) is the newest version."
        }
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn, opensPage {
            NSWorkspace.shared.open(Self.latestRelease)
        }
    }
}
