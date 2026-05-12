import SwiftUI

struct OfflineBanner: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi.slash")
                .font(.caption)
            Text("Offline — showing cached data")
                .font(.caption).fontWeight(.medium)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color(hex: "#C0395F").opacity(0.85))
        .clipShape(Capsule())
        .padding(.vertical, 6)
    }
}
