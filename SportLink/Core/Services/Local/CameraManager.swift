//
//  CameraManager.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-02.
//

import AVFoundation
import Combine
import SwiftUI

class CameraManager: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    @Published var capturedImage: IdentifiableImage?
    @Published var exifData: ExifData?
    @Published var isSessionRunning = false
    @Published var authorizationStatus: AVAuthorizationStatus = .notDetermined
    
    @Published var flashMode: AVCaptureDevice.FlashMode = .off
    @Published var zoomFactor: CGFloat = 1.0
    
    private let minZoomFactor: CGFloat = 1.0
    private let maxZoomFactor: CGFloat = 5.0
    
    // AVFoundation components
    let session = AVCaptureSession()
    private let photoOuput = AVCapturePhotoOutput()
    private var currentInput: AVCaptureDeviceInput?
    
    private let sessionQueue = DispatchQueue(label: "com.customcamera.sessionQueue")
    private let rotateCapturedImage: Bool
    
    init(rotateCapturedImage: Bool = true) {
        self.rotateCapturedImage = rotateCapturedImage
        super.init()
    }
    
    func checkAuthorization() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            authorizationStatus = .authorized
            setupSession()
            
        case .notDetermined:
            authorizationStatus = .notDetermined
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.authorizationStatus = granted ? .authorized : .denied
                    if granted {
                        self?.setupSession()
                    }
                }
            }
            
        case .denied, .restricted:
            authorizationStatus = .denied
            
        @unknown default:
            authorizationStatus = .denied
        }
    }
    
    private func setupSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            if self.currentInput != nil {
                if !self.session.isRunning {
                    self.session.startRunning()
                }

                DispatchQueue.main.async {
                    self.isSessionRunning = self.session.isRunning
                }
                return
            }
            
            // set session preset
            self.session.beginConfiguration()
            if session.canSetSessionPreset(.hd1920x1080) {
                session.sessionPreset = .hd1920x1080
            }
            
            // camera input
            guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back), let input = try? AVCaptureDeviceInput(device: camera) else {
                print("Failted to access camera")
                self.session.commitConfiguration()
                return
            }
            
            if self.session.canAddInput(input) {
                self.session.addInput(input)
                self.currentInput = input
            }
            
            if self.session.canAddOutput(self.photoOuput) {
                self.session.addOutput(self.photoOuput)
                
                self.photoOuput.isHighResolutionCaptureEnabled = true
                self.photoOuput.maxPhotoQualityPrioritization = .quality
            }
            
            self.session.commitConfiguration()
            
            // start session
            self.session.startRunning()
            
            DispatchQueue.main.async {
                self.isSessionRunning = self.session.isRunning
            }
        }
    }
    
    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            if self.session.isRunning {
                self.session.stopRunning()
            }
            
            DispatchQueue.main.async {
                self.isSessionRunning = false
            }
        }
    }
    
    func capturePhoto() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            // config photo settings
            let settings = AVCapturePhotoSettings()
            settings.flashMode = flashMode
            
            // enable high resolution capture
            if self.photoOuput.isHighResolutionCaptureEnabled {
                settings.isHighResolutionPhotoEnabled = true
            }
            
            self.photoOuput.capturePhoto(with: settings, delegate: self)
        }
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            print("Photo capture error \(error.localizedDescription)")
            return
        }
        
        // extract image data
        guard let imageData = photo.fileDataRepresentation(), let uiImage = UIImage(data: imageData) else {
            print("Failed to convert photo to image")
            return
        }
        
        // update UI on main thread
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            
            if self.rotateCapturedImage,
               let uiImageR = uiImage.rotated(by: 270) {
                self.capturedImage = IdentifiableImage(uiImage: uiImageR)
            } else {
                self.capturedImage = IdentifiableImage(uiImage: uiImage)
            }
            
            let exif = ExifData(data: imageData)
            
            // Fallback when GPS tags are not embedded by the camera pipeline.
            if (exif.latitude == nil || exif.longitude == nil),
               let location = LocalizationManager.shared.location {
                exif.latitude = String(location.coordinate.latitude)
                exif.longitude = String(location.coordinate.longitude)
            }
            
            self.exifData = exif
        }
    }
    
    func toggleFlash() {
        flashMode = switch flashMode {
        case .off:
            .on
        case .on:
            .off
        case .auto:
            .off
        @unknown default:
            .off
        }
    }
    
    func zoom(factor: CGFloat) {
        sessionQueue.async { [weak self] in
            guard let self = self, let device = self.currentInput?.device else { return }
            
            do {
                try device.lockForConfiguration()
                
                // clamp
                let clampedView = max(self.minZoomFactor, min(factor, min(self.maxZoomFactor, device.activeFormat.videoMaxZoomFactor)))
                
                device.videoZoomFactor = clampedView
                
                DispatchQueue.main.async {
                    self.zoomFactor = clampedView
                }
                
                device.unlockForConfiguration()
            } catch {
                print("Zoom error: \(error.localizedDescription)")
            }
        }
    }
    
    func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            self.session.beginConfiguration()
            
            // remove current input
            if let currentInput = self.currentInput {
                self.session.removeInput(currentInput)
            }
            
            // new camera position
            let currentPosition = self.currentInput?.device.position ?? .back
            let newPosition: AVCaptureDevice.Position = (currentPosition == .back) ? .front : .back
            
            // get new camera device
            guard let newCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition),
                  let newInput = try? AVCaptureDeviceInput(device: newCamera) else {
                // fail to get new camera
                if let currentInput = self.currentInput,
                   self.session.canAddInput(currentInput) {
                    self.session.addInput(currentInput)
                }
                
                self.session.commitConfiguration()
                return
            }
            
            // add new camera output
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                self.currentInput = newInput
            }
            
            self.session.commitConfiguration()
        }
    }
}

struct IdentifiableImage: Identifiable {
    let id = UUID()
    let uiImage: UIImage
}

extension UIImage {
    func rotated(by degrees: CGFloat) -> UIImage? {
        let radians = degrees * .pi / 180

        var newSize = CGRect(origin: .zero, size: size)
            .applying(CGAffineTransform(rotationAngle: radians))
            .integral.size

        UIGraphicsBeginImageContextWithOptions(newSize, false, scale)
        guard let context = UIGraphicsGetCurrentContext() else { return nil }

        context.translateBy(x: newSize.width / 2, y: newSize.height / 2)
        context.rotate(by: radians)

        draw(in: CGRect(
            x: -size.width / 2,
            y: -size.height / 2,
            width: size.width,
            height: size.height
        ))

        let rotatedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return rotatedImage
    }
}
