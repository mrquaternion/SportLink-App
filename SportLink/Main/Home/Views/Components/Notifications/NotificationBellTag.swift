import SwiftUI

struct NotificationBellTag: View {

    let count: Int
    var isPressed: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: isPressed ? "bell.fill" : "bell")
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.primary)
                .frame(width: 44, height: 44)
                .glassEffect(.clear, in: .circle)
                .animation(nil, value: isPressed)

            if count > 0 {
                Text("\(min(count, 99))")
                    .font(.system(size: count > 9 ? 7 : 8, weight: .bold))
                    .foregroundColor(.white)
                    .padding(count > 9 ? 3 : 4)
                    .background(Circle().fill(Color.red))
                    .offset(x: count > 9 ? -6 : -8, y: count > 9 ? 6 : 5)
            }
        }
        .compositingGroup()
        .opacity(isPressed ? 0.6 : 1.0)
    }
}

struct BellPressStyle: ButtonStyle {
    let count: Int
    
    func makeBody(configuration: Configuration) -> some View {
        NotificationBellTag(count: count, isPressed: configuration.isPressed)
            .contentShape(.circle)
            .scaleEffect(configuration.isPressed ? 1.3 : 1.0)
            .animation(.bouncy(duration: 0.4, extraBounce: 0.3), value: configuration.isPressed)
    }
}

#Preview {
    HStack {
        Button {
            //
        } label: {
            EmptyView()
        }
        .buttonStyle(BellPressStyle(count: 99))
        
        Button {
            //
        } label: {
            EmptyView()
        }
        .buttonStyle(BellPressStyle(count: 1))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.customBackgroundSecond)
}
