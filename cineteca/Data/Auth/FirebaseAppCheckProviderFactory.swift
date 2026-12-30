import FirebaseAppCheck
import FirebaseCore
import Foundation

final class FirebaseAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        #if DEBUG
        return AppCheckDebugProvider(app: app)
        #else
        guard #available(iOS 14.0, *) else {
            return DeviceCheckProvider(app: app)
        }
        return AppAttestProvider(app: app)
        #endif
    }
}
