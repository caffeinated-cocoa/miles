import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// The selected time range as a 1080×1920 PNG, rendered in memory when it is shared.
struct ShareImage: Transferable {
    let span: Span
    /// A date in an earlier year or month, or nil for the current one.
    let period: Date?
    let runs: [Run]
    let now: Date
    let calendar: Calendar

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try await $0.png() }
            .suggestedFileName("Running.png")
    }

    @MainActor
    func png() throws -> Data {
        let renderer = ImageRenderer(content: ShareCard(image: self))
        renderer.scale = 3
        renderer.isOpaque = true
        guard let data = renderer.uiImage?.pngData() else { throw CocoaError(.featureUnsupported) }
        return data
    }
}

private struct ShareCard: View {
    let image: ShareImage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Running")
                    .font(.title.bold())
                Text(Format.dates(image.span, now: image.now, calendar: image.calendar, in: image.period))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            ForEach(Metric.allCases, id: \.self) { metric in
                StatSection(
                    metric: metric, span: image.span, period: image.period, runs: image.runs, now: image.now,
                    failed: false, calendar: image.calendar, compact: true)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    // The month letters bring their own space below.
                    .padding(.bottom, 3)
                    .frame(maxHeight: .infinity)
                    // A lift that shows on both ends of the gradient.
                    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
        // Starts where Instagram puts the profile row.
        .padding(.top, 60)
        .padding(.bottom, 40)
        .padding(.horizontal, 16)
        .frame(width: 360, height: 640)
        // The icon's gradient.
        .background(LinearGradient(
            colors: [Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255),
                     Color(red: 0x05 / 255, green: 0x05 / 255, blue: 0x06 / 255)],
            startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .dark)
    }
}
