import BarSalamCore
import CoreLocation
import Foundation

@MainActor
final class CoreLocationService: NSObject, LocationProviding {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var continuation: CheckedContinuation<LocationContext, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    }

    var authorizationStatusDescription: String {
        switch manager.authorizationStatus {
        case .notDetermined:
            return "Not requested"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedAlways, .authorizedWhenInUse:
            return "Allowed"
        @unknown default:
            return "Unknown"
        }
    }

    func currentLocation() async throws -> LocationContext {
        guard CLLocationManager.locationServicesEnabled() else {
            throw LocationServiceError.servicesDisabled
        }

        guard continuation == nil else {
            throw LocationServiceError.requestAlreadyInProgress
        }

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            handleAuthorizationStatus(manager.authorizationStatus)
        }
    }

    private func handleAuthorizationStatus(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied:
            resume(throwing: LocationServiceError.permissionDenied)
        case .restricted:
            resume(throwing: LocationServiceError.permissionRestricted)
        @unknown default:
            resume(throwing: LocationServiceError.permissionDenied)
        }
    }

    private func resolve(_ location: CLLocation) async throws -> LocationContext {
        let placemark = try? await reverseGeocode(location).first
        let timezone = placemark?.timeZone ?? TimeZone.current

        return LocationContext(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            city: placemark?.locality ?? placemark?.subAdministrativeArea,
            region: placemark?.administrativeArea,
            countryCode: placemark?.isoCountryCode,
            timezoneIdentifier: timezone.identifier,
            isManual: false
        )
    }

    private func reverseGeocode(_ location: CLLocation) async throws -> [CLPlacemark] {
        try await withCheckedThrowingContinuation { continuation in
            geocoder.reverseGeocodeLocation(location) { placemarks, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let placemarks, !placemarks.isEmpty else {
                    continuation.resume(throwing: LocationServiceError.reverseGeocodingFailed)
                    return
                }

                continuation.resume(returning: placemarks)
            }
        }
    }

    private func resume(returning locationContext: LocationContext) {
        continuation?.resume(returning: locationContext)
        continuation = nil
    }

    private func resume(throwing error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }
}

extension CoreLocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard continuation != nil else {
                return
            }

            handleAuthorizationStatus(status)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            Task { @MainActor in
                resume(throwing: LocationServiceError.noLocationReturned)
            }
            return
        }

        Task { @MainActor in
            do {
                let locationContext = try await resolve(location)
                resume(returning: locationContext)
            } catch {
                resume(throwing: error)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            resume(throwing: error)
        }
    }
}
