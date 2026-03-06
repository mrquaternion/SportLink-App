//
//  ActivityDetailsNavigationBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI

struct ActivityDetailsNavigationBar: View {
    // MARK: Variables
    @EnvironmentObject var activitesVM: ActivityDetailsVM
    @Environment(\.hideEditableButton) private var hideEditableButton
    
    @Binding var headerOpacity: CGFloat
    let title: String
    @Binding var openAddAPhotoView: Bool
    let afterTapOptions: () -> Void
    let closeDetails: () -> Void
    
    // MARK: Body et viewbuilders
    var body: some View {
        VStack {
            HStack {
                boutonRetourArriere
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .opacity(headerOpacity)
                
                HStack{
                    addAPhotoButton
                    
                    if !hideEditableButton {
                        boutonParametres
                    } else { // Pour balancer le titre
                        HStack { EmptyView() }
                            .frame(width: 36, height: 36)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal)
            .padding(.bottom, 10)
            .background(
                Color.customBackgroundComponent
                    .ignoresSafeArea(edges: .top)
                    .opacity(headerOpacity)
                    .shadow(color: .black.opacity(0.15), radius: 5)
            )
            
            Spacer()
        }
        .zIndex(1)
    }
    
    @ViewBuilder
    private var boutonRetourArriere: some View {
        Button {
            closeDetails()
            activitesVM.snapshotImage = nil // Remettre l'image à nil pour éviter de la voir au chargement de la prochaine activité
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
    
    @ViewBuilder
    private var addAPhotoButton: some View {
        Button {
          openAddAPhotoView = true
        } label: {
            Image("add_a_photo")
                .renderingMode(.template)
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
    
    @ViewBuilder
    private var boutonParametres: some View {
        Button {
            afterTapOptions()
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
}

#Preview {
    ActivityDetailsNavigationBar(headerOpacity: .constant(1.0), title: "Soccer", openAddAPhotoView: .constant(false), afterTapOptions: {}, closeDetails: {})
}
