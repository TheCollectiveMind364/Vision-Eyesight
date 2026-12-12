import SwiftUI

/// App-wide camera indicator shown above every non-Vision tab while the camera is,
/// or may still be, running. Tapping it returns to the Vision tab and its controls.
struct CameraLiveBar: View {
    let text: String
    let openVision: () -> Void

    var body: some View {
        Button(action: openVision) {
            HStack(spacing: 8) {
                Image(systemName: "record.circle.fill")
                Text(text).font(.callout.weight(.semibold))
                Spacer()
                Text("Open Vision").font(.callout)
                Image(systemName: "chevron.right")
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(.red)
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(text). Open Vision to control the camera.")
    }
}
