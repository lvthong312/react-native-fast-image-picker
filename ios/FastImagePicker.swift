import PhotosUI
import UIKit
import NitroModules
enum FastImagePickerError: Error, LocalizedError {
    case noActiveViewController
    case selectionCancelled
    case noImageSelected
    case photoAccessDenied
    case imageProcessingFailed(underlyingError: Error?)
    case unknownAuthorizationStatus
    
    var errorDescription: String? {
        switch self {
        case .noActiveViewController:
            return "Could not find an active view controller to present the image picker."
        case .selectionCancelled:
            return "Image selection was cancelled by the user."
        case .noImageSelected:
            return "No image was selected."
        case .photoAccessDenied:
            return "Photo library access denied. Please check your app settings."
        case .imageProcessingFailed(let error):
            return "Failed to process the selected image(s): \(error?.localizedDescription ?? "Unknown error")."
        case .unknownAuthorizationStatus:
            return "Unknown photo library authorization status."
        }
    }
}

// MARK: - FastImagePicker Implementation

class FastImagePicker: HybridFastImagePickerSpec {
    
    // Holds a strong reference to the delegate instance to prevent deallocation
    private var activePickerDelegate: ImagePickerDelegate?
    private var activePHPickerDelegate: PHPickerDelegate?
    // MARK: - Utilities
    
    private func getCurrentViewController() throws -> UIViewController {
        // Safe way to find the topmost ViewController
        guard let windowScene = UIApplication.shared.connectedScenes
                .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            throw FastImagePickerError.noActiveViewController
        }
        
        var topController = rootVC
        while let presentedVC = topController.presentedViewController {
            topController = presentedVC
        }
        return topController
    }
    
    // MARK: - Permission Check (Provided by User)
    
    private func checkPhotoLibraryPermission() async throws {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        
        switch status {
        case .authorized, .limited:
            return
            
        case .notDetermined:
            return try await withCheckedThrowingContinuation { continuation in
                PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                    DispatchQueue.main.async {
                        if newStatus == .authorized || newStatus == .limited {
                            continuation.resume()
                        } else {
                            continuation.resume(throwing: FastImagePickerError.photoAccessDenied)
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            throw FastImagePickerError.photoAccessDenied
            
        @unknown default:
            throw FastImagePickerError.unknownAuthorizationStatus
        }
    }

    // MARK: - Private Picker Function

    private func presentImagePicker(sourceType: UIImagePickerController.SourceType, allowMultiple: Bool) async throws -> [String] {
        return try await withCheckedThrowingContinuation { continuation in
            do {
                let vc = try self.getCurrentViewController()
                
                let picker = UIImagePickerController()
                picker.sourceType = sourceType
                picker.allowsEditing = false
                
                // Create delegate instance and hold strong reference
                let delegate = ImagePickerDelegate(continuation: continuation, allowMultiple: allowMultiple)
                self.activePickerDelegate = delegate
                picker.delegate = delegate
                
                // Presenting UI must happen on the Main Thread
                DispatchQueue.main.async {
                    vc.present(picker, animated: true)
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
  
  private func presentPHPicker(allowMultiple: Bool) async throws -> [String] {
      try await withCheckedThrowingContinuation { continuation in
          do {
              let vc = try self.getCurrentViewController()
                DispatchQueue.main.async {
                  var config = PHPickerConfiguration()
                  config.filter = .images
                  config.selectionLimit = allowMultiple ? 0 : 1 // 0 = unlimited
                  
                  let picker = PHPickerViewController(configuration: config)
                  let delegate = PHPickerDelegate(continuation: continuation)
                  self.activePHPickerDelegate = delegate
                  picker.delegate = delegate
                  vc.present(picker, animated: true)
              }
          } catch {
              continuation.resume(throwing: error)
          }
      }
  }
    
    // MARK: - Pick single image
    
    func pickImage() throws -> NitroModules.Promise<String> {
        return Promise.async { [weak self] in
          guard let self = self else { throw FastImagePickerError.noActiveViewController }
             try await self.checkPhotoLibraryPermission()
             let urls = try await self.presentPHPicker(allowMultiple: false)
             self.activePickerDelegate = nil
          guard let firstURL = urls.first else {
              throw FastImagePickerError.noImageSelected
          }
          return firstURL

        }
    }

    // MARK: - Pick multiple images (Limitations of UIImagePickerController)
    
    func pickMultipleImage() throws -> NitroModules.Promise<[String]> {
        // NOTE: UIImagePickerController inherently only supports selecting ONE item at a time.
        // For true multiple selection, PHPickerViewController is required (as in previous answers).
        // This implementation will select one image and return it in an array.
        
        return Promise.async { [weak self] in
          guard let self = self else { throw FastImagePickerError.noActiveViewController }
             try await self.checkPhotoLibraryPermission()
             let urls = try await self.presentPHPicker(allowMultiple: true)
             self.activePickerDelegate = nil
             return urls
        }
    }
}




// MARK: - Error Definition (Assuming previous definition exists)
// enum FastImagePickerError: Error, LocalizedError { ... }

// MARK: - ImagePicker Delegate Helper
private class ImagePickerDelegate: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    // Continuation is used to bridge the Delegate callback back to the surrounding Swift async function
    private var continuation: CheckedContinuation<[String], Error>?
    
    // Flag to allow/disallow multiple selections (though UIImagePickerController only supports single selection by default)
    private let allowMultiple: Bool
    
    init(continuation: CheckedContinuation<[String], Error>, allowMultiple: Bool) {
        self.continuation = continuation
        self.allowMultiple = allowMultiple
        super.init()
    }
    
    // Delegate method called when the user selects an image
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        
        picker.dismiss(animated: true, completion: nil)
        guard let continuation = self.continuation else { return }

        // Get the selected image
        guard let uiImage = info[.originalImage] as? UIImage else {
            continuation.resume(throwing: FastImagePickerError.noImageSelected)
            self.continuation = nil
            return
        }

        // --- Process and Save Image to Temporary File ---
        // This is necessary to return a String (file path) as required by the Promise signature
        
        if let data = uiImage.jpegData(compressionQuality: 0.8) {
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".jpg")
            do {
                try data.write(to: tempURL)
                // Resume with the path of the saved file
                continuation.resume(returning: [tempURL.path])
            } catch {
                continuation.resume(throwing: FastImagePickerError.imageProcessingFailed(underlyingError: error))
            }
        } else {
             continuation.resume(throwing: FastImagePickerError.imageProcessingFailed(underlyingError: nil))
        }
        
        self.continuation = nil
    }
    
    // Delegate method called when the user taps Cancel
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
        self.continuation?.resume(throwing: FastImagePickerError.selectionCancelled)
        self.continuation = nil
    }
}

// MARK: - PHPicker Delegate Helper
private class PHPickerDelegate: NSObject, PHPickerViewControllerDelegate {
    
    private var continuation: CheckedContinuation<[String], Error>?
    
    init(continuation: CheckedContinuation<[String], Error>) {
        self.continuation = continuation
        super.init()
    }
    
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        DispatchQueue.main.async {
          picker.dismiss(animated: true, completion: nil)
        }
        guard let continuation = self.continuation else { return }
        
        if results.isEmpty {
            continuation.resume(throwing: FastImagePickerError.selectionCancelled)
            self.continuation = nil
            return
        }
        
        var paths: [String] = []
        let group = DispatchGroup()
        var processingError: Error?
        
        for result in results {
            group.enter()
            if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                result.itemProvider.loadObject(ofClass: UIImage.self) { object, error in
                    defer { group.leave() }
                    
                    if let error = error {
                        processingError = error
                        return
                    }
                    
                    guard let image = object as? UIImage else { return }
                    
                    if let data = image.jpegData(compressionQuality: 0.8) {
                        let tempURL = FileManager.default.temporaryDirectory
                            .appendingPathComponent(UUID().uuidString + ".jpg")
                        do {
                            try data.write(to: tempURL)
                            paths.append(tempURL.path)
                        } catch {
                            processingError = error
                        }
                    }
                }
            } else {
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            if let error = processingError {
                continuation.resume(throwing: FastImagePickerError.imageProcessingFailed(underlyingError: error))
            } else {
                continuation.resume(returning: paths)
            }
            self.continuation = nil
        }
    }
}
