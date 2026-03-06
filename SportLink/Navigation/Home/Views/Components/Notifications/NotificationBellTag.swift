import SwiftUI

struct NotificationBellTag: View {
    let count: Int

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "bell")
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)

            if count > 0 {
                Text("\(min(count, 99))")
                    .font(.system(size: count > 9 ? 7.5 : 8, weight: .bold))
                    .foregroundColor(.white)
                    .padding(count > 9 ? 4 : 5)
                    .background(Circle().fill(Color.red))
                    .offset(x: count > 9 ? 6 : 2, y: -6)
            }
        }
        .frame(width: 24, height: 24)
    }
}


#Preview {
    NotificationBellTag(count: 29)
}
