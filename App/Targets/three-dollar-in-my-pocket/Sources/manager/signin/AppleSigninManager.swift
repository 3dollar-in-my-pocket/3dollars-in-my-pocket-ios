import AuthenticationServices
import Combine

import AppInterface

final class AppleSigninManager: NSObject, AppInterface.SigninManagerProtocol {
    static let shared = AppleSigninManager()
    
    private var publisher = PassthroughSubject<String, Error>()
    
    deinit {
        publisher.send(completion: .finished)
    }
    
    func signin() -> PassthroughSubject<String, Error> {
        publisher = PassthroughSubject<String, Error>()
        
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        
        request.requestedScopes = [.fullName, .email]
        
        let authController = ASAuthorizationController(authorizationRequests: [request])
        
        authController.delegate = self
        authController.performRequests()
        return publisher
    }
    
    func signout() -> Future<Void, Error> {
        return succeedImmediatelyBecauseAppleProvidesNoAPI()
    }
    
    func logout() -> Future<Void, Error> {
        return succeedImmediatelyBecauseAppleProvidesNoAPI()
    }

    private func succeedImmediatelyBecauseAppleProvidesNoAPI() -> Future<Void, Error> {
        return .init { promise in
            promise(.success(()))
        }
    }
}

extension AppleSigninManager: ASAuthorizationControllerDelegate {
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        if let authorizationError = error as? ASAuthorizationError {
            switch authorizationError.code {
            case .canceled:
                break
                
            case .failed, .invalidResponse, .notHandled, .unknown:
                let error = BaseError.custom(authorizationError.localizedDescription)
                
                publisher.send(completion: .failure(error))
            default:
                let error = BaseError.custom(error.localizedDescription)
                
                publisher.send(completion: .failure(error))
            }
        } else {
            let error = BaseError.custom(
                "error is instance of \(error.self). not ASAuthorizationError"
            )
            
            publisher.send(completion: .failure(error))
        }
    }
    
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
           let accessToken = String(
            data: appleIDCredential.identityToken!,
            encoding: .utf8
           ) {
            publisher.send(accessToken)
            publisher.send(completion: .finished)
        } else {
            let signInError = BaseError.custom(
                "credential is not ASAuthorizationAppleIDCredential"
            )
            
            publisher.send(completion: .failure(signInError))
        }
    }
}
