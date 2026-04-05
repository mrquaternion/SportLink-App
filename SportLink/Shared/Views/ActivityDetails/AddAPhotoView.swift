//
//  AddAPhotoView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-02.
//

import SwiftUI
import AVFoundation
import AVKit
import Combine
import CoreLocation

struct CapturedPhotoPayload: Identifiable {
    let id = UUID()
    let image: IdentifiableImage
    let exifData: ExifData
}

struct AddAPhotoView: View {
    @Environment(\.dismiss) var dismiss
    
    @StateObject private var cameraManager = CameraManager()
    @State private var capturedPayload: CapturedPhotoPayload?
    
    @State private var flashEffect = false
    
    let location: LocationSnapshot
    
    private var flashIcon: String {
        switch cameraManager.flashMode {
        case .off:
            return "bolt.slash.fill"
        case .on:
            return "bolt.fill"
        case .auto:
            return "bold.badge.automatic.fill"
        @unknown default:
            return "bolt.slash.fill"
        }
    }
    
    var body: some View {
        ZStack {
            if cameraManager.authorizationStatus == .authorized {
                CameraPreview(session: cameraManager.session, cameraManager: cameraManager)
                    .ignoresSafeArea(edges: [.bottom, .horizontal])
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "camera.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white)
                    Text("Camera Access Required")
                        .font(.largeTitle)
                        .foregroundStyle(.white)
                    
                    if cameraManager.authorizationStatus == .denied ||
                        cameraManager.authorizationStatus == .restricted {
                        Text("Please enable camera in settings")
                            .foregroundStyle(.white)
                        
                        Button("Open Settings") {
                            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(settingsURL)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.defaultColourPrimary)
                    }
                    Spacer()
                }
            }
            
            if cameraManager.authorizationStatus == .authorized && cameraManager.isSessionRunning {
                VStack {
                    HStack {
                        Button {
                            cameraManager.toggleFlash()
                        } label: {
                            Image(systemName: flashIcon)
                                .font(.title2)
                                .foregroundStyle(.white)
                                .padding()
                        }
                        
                        Spacer()
                    }
                    .padding()
                    
                    Spacer()
                    
                    /// Capture button
                    Button {
                        cameraManager.capturePhoto()
                        
                        flashEffect = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            flashEffect = false
                        }
                    } label: {
                        Circle()
                            .strokeBorder(.white, lineWidth: 3)
                            .frame(width: 70, height: 70)
                            .overlay {
                                Circle()
                                    .fill(.white)
                                    .frame(width: 60, height: 60)
                            }
                    }
                    .padding(.bottom, 40)
                }
                .sheet(item: $capturedPayload) { payload in
                    PhotoPreviewView(image: payload.image, exifData: payload.exifData, location: location, onDismiss: {
                        resetVariables()
                    })
                }
            }
            
            Color.black
                .ignoresSafeArea(edges: [.bottom])
                .opacity(flashEffect ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: flashEffect)
        }
        .task {
            do {
                try await LocalizationManager.shared.verifyAuthorization()
            } catch {
                print(error)
            }
            
            cameraManager.checkAuthorization()
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .onReceive(cameraManager.$capturedImage.combineLatest(cameraManager.$exifData)) { image, exif in
            guard let image, let exif else { return }
            capturedPayload = .init(image: image, exifData: exif)
        }
        .safeAreaInset(edge: .top) {
            HStack {
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.title3)
                        .foregroundStyle(.black)
                        .padding(8)
                        .background(.white, in: .circle)
                }
                .buttonStyle(.plain)
            }
            .padding()
        }
        .background(.black)
    }
    
    private func resetVariables() {
        capturedPayload = nil
        cameraManager.capturedImage = nil
        cameraManager.exifData = nil
    }
}

#Preview {
    let sampleLocation = CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.0090)
    
    AddAPhotoView(location: LocationSnapshot.mockSample)
}
