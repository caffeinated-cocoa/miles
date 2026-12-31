import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// The selected time range as a 1080×1920 PNG, rendered in memory when it is shared.
struct ShareImage: Transferable {
    let span: Span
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
        let dates = Periods(image.span, now: image.now, calendar: image.calendar).current

        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Running")
                    .font(.title.bold())
                Text(Format.dates(image.span, now: image.now, calendar: image.calendar))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            ForEach(Metric.allCases, id: \.self) { metric in
                StatSection(
                    metric: metric, span: image.span, dates: dates,
                    stat: Stat(metric, image.span, runs: image.runs, now: image.now, calendar: image.calendar),
                    failed: false, calendar: image.calendar, compact: true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxHeight: .infinity)
                    // A lift that shows on both ends of the gradient.
                    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
        // Clear of Instagram's controls.
        .padding(.vertical, 84)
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
