import Foundation

/// Version strings read from the bundle's Info.plist. The release workflow stamps
/// `CFBundleShortVersionString` from the git tag and `CFBundleVersion` from the CI run number.
enum AppInfo {

    /// Marketing version, e.g. `1.1.0`. `dev` when running outside an `.app` bundle (`swift run`).
    static var shortVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }

    /// Build number, e.g. the CI run number.
    static var build: String? {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String
    }

    /// `1.1.0 (42)` — the build suffix is dropped when it is missing or same as the version.
    static var displayVersion: String {
        guard let build, build != shortVersion else { return shortVersion }
        return "\(shortVersion) (\(build))"
    }
}
