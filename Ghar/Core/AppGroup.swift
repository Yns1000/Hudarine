import Foundation

enum AppGroup {
    static let suiteName = AppConstants.appGroupSuiteName

    static var shared: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
}
