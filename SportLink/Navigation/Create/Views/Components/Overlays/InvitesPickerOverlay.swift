import SwiftUI

struct InvitesPickerOverlay: View {
    @Environment(\.colorScheme) var colourScheme
    
    @Binding var temporaryAllowInvites: Bool
    let currentAllowInvites: Bool
    let onClose: () -> Void
    let onConfirm: (_ allow: Bool) -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("guests_invitations".localizedFirstCapitalized)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                VStack(spacing: 20) {
                    Button {
                        temporaryAllowInvites = true
                    } label: {
                        Label("open_to_guests_invitations".localizedFirstCapitalized, systemImage: "figure.child.and.lock.open.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(bgColor(isSelected: temporaryAllowInvites))
                            .foregroundStyle(textColor(isSelected: temporaryAllowInvites))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(.systemGray2), lineWidth: 1)
                    )

                    Button {
                        temporaryAllowInvites = false
                    } label: {
                        Label("close_to_guests_invitations".localizedFirstCapitalized, systemImage: "figure.child.and.lock.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(bgColor(isSelected: !temporaryAllowInvites))
                            .foregroundStyle(textColor(isSelected: !temporaryAllowInvites))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(.systemGray2), lineWidth: 1)
                    )

                }
                .padding(.top, 20)
            }
            .padding([.top, .leading, .trailing], 20)
            .padding(.bottom, 25)
            
            ModalActionBar(
                onClose: {
                    // revert to committed value
                    if temporaryAllowInvites && !currentAllowInvites {
                        temporaryAllowInvites = false
                    } else if !temporaryAllowInvites && currentAllowInvites {
                        temporaryAllowInvites = true
                    }
                    onClose()
                },
                onOK: {
                    onConfirm(temporaryAllowInvites)
                }
            )
        }
        .frame(width: 300)
    }
    
    private func bgColor(isSelected: Bool) -> Color {
        if colourScheme == .dark {
            return isSelected ? .white : .clear
        } else {
            return isSelected ? .black : .clear
        }
    }
    
    private func textColor(isSelected: Bool) -> Color {
        if colourScheme == .dark {
            return isSelected ? .black : .white
        } else {
            return isSelected ? .white : .black
        }
    }
}

#Preview {
    @Previewable @State var allow = true
    InvitesPickerOverlay(
        temporaryAllowInvites: $allow,
        currentAllowInvites: true,
        onClose: {},
        onConfirm: { _ in }
    )
}
