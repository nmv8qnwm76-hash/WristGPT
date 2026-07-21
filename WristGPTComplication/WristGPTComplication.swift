import WidgetKit
import SwiftUI

struct WristGPTEntry: TimelineEntry {
    let date: Date
}

struct WristGPTProvider: TimelineProvider {
    func placeholder(
        in context: Context
    ) -> WristGPTEntry {
        WristGPTEntry(date: Date())
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (WristGPTEntry) -> Void
    ) {
        completion(
            WristGPTEntry(date: Date())
        )
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (
            Timeline<WristGPTEntry>
        ) -> Void
    ) {
        let entry = WristGPTEntry(date: Date())

        completion(
            Timeline(
                entries: [entry],
                policy: .never
            )
        )
    }
}

struct WristGPTComplicationView: View {
    @Environment(\.widgetFamily)
    private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()

                Image(systemName: "waveform")
                    .font(.title2)
                    .fontWeight(.semibold)
            }

        case .accessoryCorner:
            Image(systemName: "waveform")
                .font(.title3)
                .fontWeight(.semibold)
                .widgetLabel {
                    Text("Ask")
                }

        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(
                    systemName: "waveform.circle.fill"
                )
                .font(.title2)

                VStack(
                    alignment: .leading,
                    spacing: 1
                ) {
                    Text("WristGPT")
                        .font(.headline)

                    Text("Tap to ask")
                        .font(.caption)
                }
            }

        case .accessoryInline:
            Label(
                "Ask WristGPT",
                systemImage: "waveform"
            )

        default:
            Image(
                systemName: "waveform.circle.fill"
            )
        }
    }
}

struct WristGPTComplication: Widget {
    let kind = "WristGPTComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: WristGPTProvider()
        ) { _ in
            WristGPTComplicationView()
                .containerBackground(
                    .fill.tertiary,
                    for: .widget
                )
                .widgetURL(
                    URL(
                        string: "wristgpt://dictate"
                    )
                )
        }
        .configurationDisplayName("Ask WristGPT")
        .description(
            "Open WristGPT and start dictating."
        )
        .supportedFamilies([
            .accessoryCircular,
            .accessoryCorner,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}
