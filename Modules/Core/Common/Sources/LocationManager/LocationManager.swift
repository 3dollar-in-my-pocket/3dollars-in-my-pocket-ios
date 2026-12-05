import Foundation
import CoreLocation
import Combine

public protocol LocationManagerProtocol {
    func getCurrentLocationPublisher() -> LocationManager.LocationPublisher
    
    func getCurrentLocation() async throws -> CLLocation
}

public class LocationManager: NSObject, LocationManagerProtocol {
    public static let shared = LocationManager()
    
    private let locationManager: CLLocationManager
    private let lock = NSLock()
    private var pendingContinuations: [CheckedContinuation<CLLocation, Error>] = []
    
    public override convenience init() {
        self.init(locationManager: CLLocationManager())
    }
    
    init(locationManager: CLLocationManager) {
        self.locationManager = locationManager
        super.init()
        locationManager.delegate = self
    }
    
    public func getCurrentLocationPublisher() -> LocationPublisher {
        return LocationPublisher()
    }
    
    public func getCurrentLocation() async throws -> CLLocation {
        return try await withCheckedThrowingContinuation { continuation in
            guard type(of: locationManager).locationServicesEnabled() else {
                continuation.resume(throwing: LocationError.disableLocationService)
                return
            }
            
            lock.withLock { pendingContinuations.append(continuation) }
            if locationManager.authorizationStatus == .notDetermined {
                locationManager.requestWhenInUseAuthorization()
            } else {
                locationManager.startUpdatingLocation()
            }
        }
    }
    
    private var hasPendingRequest: Bool {
        lock.withLock { pendingContinuations.isNotEmpty }
    }
    
    private func resumePendingRequests(with result: Result<CLLocation, Error>) {
        let continuations = lock.withLock {
            let continuations = pendingContinuations
            pendingContinuations.removeAll()
            return continuations
        }
        continuations.forEach { $0.resume(with: result) }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.first {
            locationManager.stopUpdatingLocation()
            resumePendingRequests(with: .success(location))
        }
    }
    
    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationManager.stopUpdatingLocation()
        resumePendingRequests(with: .failure(error))
    }
    
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            resumePendingRequests(with: .failure(LocationError.denied))
        case .authorizedAlways, .authorizedWhenInUse:
            if hasPendingRequest {
                locationManager.startUpdatingLocation()
            }
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        default:
            resumePendingRequests(with: .failure(LocationError.unknown))
        }
    }
}

extension LocationManager {
    public struct LocationPublisher: Publisher {
        public typealias Output = CLLocation
        public typealias Failure = Error
        
        public func receive<S>(subscriber: S) where S: Subscriber, Failure == S.Failure, Output == S.Input {
            let subscription = LocationSubscription(subscriber: subscriber)
            subscriber.receive(subscription: subscription)
        }
        
        final class LocationSubscription<S: Subscriber>: NSObject, CLLocationManagerDelegate, Subscription where S.Input == Output, S.Failure == Failure {
            var subscriber: S
            var locationManager = CLLocationManager()
            
            init(subscriber: S) {
                self.subscriber = subscriber
                super.init()
                locationManager.delegate = self
            }
            
            func request(_ demand: Subscribers.Demand) {
                DispatchQueue.global().async { [weak self] in
                    if CLLocationManager.locationServicesEnabled() {
                        if self?.locationManager.authorizationStatus == .notDetermined {
                            self?.locationManager.requestWhenInUseAuthorization()
                        } else {
                            self?.locationManager.startUpdatingLocation()
                        }
                    } else {
                        self?.subscriber.receive(completion: .failure(LocationError.disableLocationService))
                    }
                    self?.locationManager.startUpdatingLocation()
                    self?.locationManager.requestWhenInUseAuthorization()
                }
            }
            
            func cancel() {
                locationManager.stopUpdatingLocation()
            }
            
            func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
                locationManager.stopUpdatingHeading()
                
                guard let lastLocation = locations.last else {
                    subscriber.receive(completion: .failure(LocationError.unknown))
                    return
                }
                
                _ = subscriber.receive(lastLocation)
                subscriber.receive(completion: .finished)
            }
            
            func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
                switch manager.authorizationStatus {
                case .denied, .restricted:
                    subscriber.receive(completion: .failure(LocationError.denied))
                    
                case .authorizedAlways, .authorizedWhenInUse:
                    locationManager.startUpdatingHeading()
                    
                case .notDetermined:
                    locationManager.requestWhenInUseAuthorization()
                    
                default:
                    subscriber.receive(completion: .failure(LocationError.unknown))
                }
            }
        }
    }
}
