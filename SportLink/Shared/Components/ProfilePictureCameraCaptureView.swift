//
//  ProfilePictureCamera.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-12.
//

import SwiftUI

struct ProfilePictureCameraCaptureView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var cameraManager: CameraManager
    let onCapture: (UIImage) -> Void

    @State private var flashEffect = false

    private var flashIcon: String {
        switch cameraManager.flashMode {
        case .off:
            return "bolt.slash.fill"
        case .on:
            return "bolt.fill"
        case .auto:
            return "bolt.badge.automatic.fill"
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
                    
                    Button {
                        cameraManager.switchCamera()
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath.camera")
                            .font(.largeTitle)
                            .foregroundStyle(.white)
                    }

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
            }

            Color.black
                .ignoresSafeArea(edges: [.bottom])
                .opacity(flashEffect ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: flashEffect)
        }
        .onAppear {
            cameraManager.checkAuthorization()
        }
        .onDisappear {
            cameraManager.stopSession()
            cameraManager.capturedImage = nil
            cameraManager.exifData = nil
        }
        .onReceive(cameraManager.$capturedImage) { image in
            guard let image else { return }
            onCapture(image.uiImage)
            cameraManager.capturedImage = nil
            dismiss()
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
}
