import SwiftUI

struct OptionOverlayButton: View {    
    let icon: String
    let text: String
    let action: () -> Void
    @Binding var erreurCouleur: String?
    
    var body: some View {
        Button(action: action) {
            ChevronBox(showChevron: true, erreurCouleur: erreurCouleur) {
                Image(systemName: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .foregroundColor(erreurCouleur == nil ? .primary : .red)
                
                Text(text)
                    .foregroundColor(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    @Previewable @State var error: String? = nil
    return OptionOverlayButton(
        icon: "clock",
        text: "10:00 to 11:00",
        action: {},
        erreurCouleur: $error
    )
}
