import SwiftUI

struct SportPickerOverlay: View {
    @Environment(\.colorScheme) var colourScheme
    
    @Binding var temporarySelection: Sport?
    let currentSelection: Sport
    let onClose: () -> Void
    let onConfirm: (_ confirmed: Sport?) -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("select_a_sport".localizedFirstCapitalized)
                    .font(.title3)
                    .fontWeight(.semibold)

                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(Sport.allCases, id: \.self) { sport in
                            Button {
                                temporarySelection = sport
                            } label: {
                                HStack {
                                    Image(systemName: sport.icon)
                                    Text(sport.displayName.capitalized)
                                    Spacer()
                                }
                                .foregroundColor(temporarySelection == sport ? (colourScheme == .light ? .defaultColourPrimary : .defaultColourSecondary) : .primary)
                                .padding(.horizontal)
                                .padding(.vertical, 14)
                                .background(.customBackgroundComponent)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color(.systemGray2), lineWidth: 1)
                                )
                                .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.top)
                .scrollIndicators(.hidden)
            }
            .padding(.top, 30)
            //.padding(.bottom, 10)
            .padding(.horizontal, 20)

            ModalActionBar(
                onClose: {
                    temporarySelection = currentSelection
                    onClose()
                },
                onOK: {
                    onConfirm(temporarySelection)
                }
            )
        }
        .frame(width: 300)
    }
}

#Preview {
    @Previewable @State var temp: Sport? = .soccer
    return SportPickerOverlay(
        temporarySelection: $temp,
        currentSelection: .soccer,
        onClose: {},
        onConfirm: { _ in }
    )
}

