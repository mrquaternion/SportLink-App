import SwiftUI

struct ParticipantsPickerOverlay: View {
    @Binding var temporaryCount: Int
    let range: Range<Int>
    let currentCount: Int
    let onClose: () -> Void
    let onConfirm: (_ count: Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("select_number".localizedFirstCapitalized)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .padding(.bottom, 6)

                Text("this_number_does_not".localizedFirstCapitalized)
                    .font(.caption)
                    .foregroundStyle(.gray)

                Picker(
                    "",
                    selection: $temporaryCount
                ) {
                    ForEach(range, id: \.self) { value in
                        Text("\(value)")
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 150)
                .clipped()
            }
            .padding([.top, .leading, .trailing], 30)
            .padding(.bottom, 10)

            ModalActionBar(
                onClose: {
                    // reset to current committed value
                    temporaryCount = currentCount
                    onClose()
                },
                onOK: {
                    onConfirm(temporaryCount)
                }
            )
        }
        .frame(width: 300)
    }
}

#Preview {
    @Previewable @State var temp = 3
    return ParticipantsPickerOverlay(
        temporaryCount: $temp,
        range: 0..<16,
        currentCount: 2,
        onClose: {},
        onConfirm: { _ in }
    )
}
