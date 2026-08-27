import SwiftUI

struct ModalActionBar: View {
    @Environment(\.colorScheme) var colourScheme
    
    let onClose: () -> Void
    let onOK: () -> Void
    var unconstrained: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                Button {
                    onClose()
                } label: {
                    Text("cancel".localizedFirstCapitalized)
                        .frame(maxWidth: .infinity, maxHeight: 60)
                        .foregroundColor(.primary)
                        .fontWeight(.semibold)
                }

                Divider().frame(width: 1, height: 60)

                Button {
                    onOK()
                } label: {
                    Text("ok_2".localizedFirstCapitalized)
                        .frame(maxWidth: .infinity, maxHeight: 60)
                        .foregroundColor(colourScheme == .light ? .defaultColourPrimary : .defaultColourSecondary)
                        .fontWeight(.semibold)
                }
            }
            .font(unconstrained ? .system(size: 19) : .headline)
        }
    }
}

#Preview {
    ModalActionBar(onClose: {}, onOK: {})
}
