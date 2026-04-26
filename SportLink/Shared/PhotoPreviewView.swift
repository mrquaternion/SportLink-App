//
//  PhotoPreviewView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-02.
//

import SwiftUI
import AVFoundation
import CoreLocation
import ActivityIndicatorView

struct PhotoPreviewView: View {
    let image: IdentifiableImage
    let exifData: ExifData
    let location: LocationSnapshot
    let onDismiss: () -> Void
    
    static let API_URL = "https://fastapi-ml-model-service-121917133535.us-east1.run.app/validation"
    
    @State private var showRequirements = false
    @State private var isBeingSubmit = false
    @State private var responseType: HTTPResponseType?
    @State private var hasSucceeded = false
    
    var body: some View {
        VStack(spacing: 36) {
            HStack {
                Button(NSLocalizedString("photo_preview_retake", comment: "")) {
                    onDismiss()
                }
                
                Spacer()
            }
            .padding([.top, .horizontal], 24)
            .buttonStyle(.plain)
            
            VStack {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(NSLocalizedString("photo_preview_submit_title", comment: ""))
                            .font(.title3.weight(.semibold))
                        
                        Text("Beta")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background {
                                Capsule()
                                    .foregroundStyle(.defaultColourPrimary)
                            }
                        
                    }
                    
                    Text(NSLocalizedString("photo_preview_submit_description", comment: ""))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Image(uiImage: image.uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.top, 8)
                
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.shield.fill")
                    Text(NSLocalizedString("photo_preview_reviewed_badge", comment: ""))
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(Color.customBackgroundComponent)
                .clipShape(Capsule())
                
                Button {
                    showRequirements = true
                } label: {
                    Label(NSLocalizedString("photo_preview_requirements_button", comment: ""), systemImage: "info.circle")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.defaultColourPrimary)
                .padding(.top, 12)
                .popover(isPresented: $showRequirements) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(NSLocalizedString("photo_preview_requirements_title", comment: ""))
                            .font(.headline)
                        
                        Text(NSLocalizedString("photo_preview_requirement_1", comment: ""))
                        Text(NSLocalizedString("photo_preview_requirement_2", comment: ""))
                        Text(NSLocalizedString("photo_preview_requirement_3", comment: ""))
                        Text(NSLocalizedString("photo_preview_requirement_4", comment: ""))
                    }
                    .padding(.horizontal)
                    .presentationDetents([.height(220)])
                    .presentationCompactAdaptation(.sheet)
                }
                
                Spacer()
                
                RoundedFilledButton(fill: .defaultColourPrimary) {
                    Task {
                        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
                            return
                        }
                        
                        isBeingSubmit = true
                        let result = await submitForReview(image: image.uiImage, exif: exifData, location: location)
                        switch result {
                        case .success:
                            hasSucceeded = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                hasSucceeded = false
                                onDismiss()
                            }
                        default:
                            responseType = result
                        }
                        isBeingSubmit = false
                    }
                } label: {
                    if isBeingSubmit {
                        ActivityIndicatorView(isVisible: $isBeingSubmit, type: .arcs(count: 1, lineWidth: 3))
                            .foregroundStyle(.white)
                    } else {
                        HStack {
                            Image("upload")
                                .renderingMode(.template)
                                .foregroundStyle(.white)
                            Text(NSLocalizedString("photo_preview_submit_button", comment: ""))
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .background(.customBackground)
        .overlay {
            if hasSucceeded {
                ValidationSuccessOverlay(text: HTTPResponseType.success.message)
            }
        }
        .animation(.easeOut(duration: 0.2), value: hasSucceeded)
        .alert(
            "photo_validation_failed".localizedFirstCapitalized,
            isPresented: Binding(
                get: { responseType != nil },
                set: { isPresented in
                    if !isPresented { responseType = nil }
                }
            ),
            presenting: responseType
        ) { _ in
            Button("close".localizedFirstCapitalized) { }
        } message: { response in
            Text(response.message)
        }
    }
    
    private func submitForReview(image: UIImage, exif: ExifData, location: LocationSnapshot) async -> HTTPResponseType {
        do {
            let request = try await sendRequest(image: image, exif: exif, location: location)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else { return .networkError }
            
            if (200..<300).contains(httpResponse.statusCode) { return .success }
            
            if let decoded = try? JSONDecoder().decode(ValidationResponse.self, from: data) {
                return HTTPResponseType(detail: decoded.detail)
            }
            
            return .networkError
        } catch {
            return .networkError
        }
    }
    
    private func sendRequest(image: UIImage, exif: ExifData, location: LocationSnapshot) async throws -> URLRequest {
        guard let imageData = image.jpegData(compressionQuality: 0.9) else { throw URLError(.cannotDecodeContentData) }
        
        let url = URL(string: Self.API_URL)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // file
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        
        // exif
        let exifData = [
            "cam_lat": exif.latitude,
            "cam_lon": exif.longitude,
            "date_taken": exif.dateTimeOriginal,
        ]
        let exifDataJSON = try JSONSerialization.data(withJSONObject: exifData)
        
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"exif\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/json\r\n\r\n".data(using: .utf8)!)
        body.append(exifDataJSON)
        body.append("\r\n".data(using: .utf8)!)
        
        // infrastructure
        let infraData = [
            "infra_id": location.infrastructureId,
            "sport": location.sport,
            "lat": String(location.latitude),
            "lon": String(location.longitude),
        ]
        let infraDataJSON = try JSONSerialization.data(withJSONObject: infraData)
        
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"infrastructure\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/json\r\n\r\n".data(using: .utf8)!)
        body.append(infraDataJSON)
        body.append("\r\n".data(using: .utf8)!)
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        return request
    }
}

struct ValidationResponse: Decodable {
    let detail: String
}

enum HTTPResponseType: Equatable {
    case success
    case tooFarFromInfrastructure
    case invalidPrediction
    case networkError
    
    init(detail: String) {
        switch detail.lowercased() {
        case "too_far_from_infrastructure":
            self = .tooFarFromInfrastructure
        case "invalid_prediction":
            self = .invalidPrediction
        default:
            self = .networkError
        }
    }
    
    var message: String {
        switch self {
        case .success:
            return NSLocalizedString("photo_validation_success", comment: "")
        case .tooFarFromInfrastructure:
            return NSLocalizedString("photo_validation_too_far_message", comment: "")
        case .invalidPrediction:
            return NSLocalizedString("photo_validation_invalid_prediction_message", comment: "")
        case .networkError:
            return NSLocalizedString("photo_validation_network_error_message", comment: "")
        }
    }
}

#Preview {
    @Previewable @State var isShowing = true
    
    let sampleLocation = CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.0090)
    
    VStack {
        Spacer()
        Button {
            isShowing.toggle()
        } label: {
            Text("Click here")
        }
        Spacer()
    }
    .sheet(isPresented: $isShowing) {
        PhotoPreviewView(
            image: IdentifiableImage(uiImage: UIImage(named: "baseball-min")!),
            exifData: ExifData(image: UIImage(named: "baseball-min")!),
            location: LocationSnapshot.mockSample,
            onDismiss: {}
        )
    }
}
