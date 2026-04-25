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
    
    var body: some View {
        Group {
            if let image = vm.previewImage {
                VStack(spacing: 16) {
                    VStack(spacing: 0) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 150)
                        
                        Text(
                            vm.infrastructureError ??
                            (vm.selectedInfrastructure != nil
                             ? "a_marker_has_been".localizedFirstCapitalized
                             : "click_on_the_map".localizedFirstCapitalized)
                        )
                        .font(.caption)
                        .foregroundStyle(vm.infrastructureError != nil ? .defaultColourPrimary : .secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(8)
                        .background()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                (vm.infrastructureError != nil ? .red : .clear),
                                lineWidth: 1
                            )
                    }
                    
                    // adding a disclaimer
                    if vm.selectedInfrastructure != nil {
                        HStack(alignment: .top) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.body)
                                .foregroundStyle(.yellow)
                            Text("The map shows a general area. Once on-site, conditions may vary — the terrain could be occupied as no reservation has been made for this location.")
                                .font(.callout)
                                .foregroundStyle(.primary)
                        }
                        .padding(8)
                        .background(.yellow.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.yellow, lineWidth: 1)
                        }
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .frame(height: 150)
                    .shimmer(.default(for: colourScheme))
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
    MapPreview(vm: CreateActivityVM(activityService: ActivityService()))
}
