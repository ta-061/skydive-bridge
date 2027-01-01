import SwiftUI

@main struct QuoteLab: App {
    var body: some Scene {
        Window("QuoteLab", id: "quote") {
            Quote().preferredColorScheme(.light)
                .onAppear { NSApp.activate(ignoringOtherApps: true) }
        }
        .windowResizability(.contentSize)
    }
}

struct Quote: View {
    @State private var seats = 1
    @State private var discount = false
    let accent = Color(red: 0.18, green: 0.29, blue: 0.86)

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 21)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(accent, in: RoundedRectangle(cornerRadius: 12))
                Text("Team quote").font(.system(size: 26, weight: .bold))
                Spacer()
                Text("$120 / seat").font(.system(size: 16, weight: .medium)).foregroundStyle(.secondary)
            }
            Divider()
            Text("Number of seats").font(.system(size: 17, weight: .semibold))
            HStack(spacing: 12) {
                ForEach([1, 3, 5], id: \.self) { count in
                    Button {
                        seats = count
                    } label: {
                        Text(count == 1 ? "1 seat" : "\(count) seats")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(seats == count ? .white : .primary)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(seats == count ? accent : Color.black.opacity(0.055),
                                        in: RoundedRectangle(cornerRadius: 11))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
            Toggle("Apply 20% discount", isOn: $discount)
                .font(.system(size: 18, weight: .medium)).toggleStyle(.switch).tint(accent)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Total").font(.system(size: 21, weight: .bold))
                    Text(discount ? "20% discount applied" : "Standard pricing")
                        .font(.system(size: 14)).foregroundStyle(.secondary)
                }
                Spacer()
                Text("$\(total(seats: seats, discounted: discount))")
                    .font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                    .accessibilityIdentifier("displayedTotal")
            }
            .padding(20).foregroundStyle(accent).background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        }
        .padding(30).frame(width: 494).background(Color.white)
    }
}
