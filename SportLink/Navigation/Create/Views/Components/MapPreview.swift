//
//  MapPreview.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-06.
//

import SwiftUI
import MapKit

struct MapPreview: View {
    @Environment(\.colorScheme) var colourScheme
    @ObservedObject var vm: CreateActivityVM
    @State private var previewImage: UIImage?
    @Binding var error: String?
    
    var body: some View {
        Group {
            if let image = vm.previewImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(
                                (error != nil ? .red : .clear),
                                lineWidth: 1
                            )
                    }
            } else {
                ProgressView()
                    .frame(height: 150)
            }
        }
        .onAppear { refresh() }
        .onChange(of: colourScheme) { _, _ in refresh() }
        .onChange(of: vm.selectedInfrastructure) { _, _ in refresh() }
    }
    
    private func refresh() {
        previewImage = nil
        Task {
            await vm.refreshPreview()
            previewImage = vm.previewImage
        }
    }
}

#Preview {
    MapPreview(vm: CreateActivityVM(activityService: ActivityService()), error: .constant(""))
}
