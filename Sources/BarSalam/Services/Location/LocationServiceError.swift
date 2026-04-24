import Foundation

enum LocationServiceError: Error, LocalizedError {
    case servicesDisabled
    case permissionDenied
    case permissionRestricted
    case requestAlreadyInProgress
    case noLocationReturned
    case reverseGeocodingFailed

    var errorDescription: String? {
        switch self {
        case .servicesDisabled:
            return "Location Services are disabled in macOS settings."
        case .permissionDenied:
            return "Location permission is denied for BarSalam."
        case .permissionRestricted:
            return "Location access is restricted on this Mac."
        case .requestAlreadyInProgress:
            return "A location request is already in progress."
        case .noLocationReturned:
            return "macOS did not return a current location."
        case .reverseGeocodingFailed:
            return "The current location could not be resolved into a city or country."
        }
    }
}
