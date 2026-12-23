import SwiftUI

/// Lightweight bar chart drawn with SwiftUI (no Charts framework,
/// keeps iOS 15 compatibility).
struct RewardChartView: View {

    let data: [RewardByDay]
    @State private var selectedIndex: Int?

    private var maxValue: Double {
        data.map { $0.rewardUsd ?? 0 }.max() ?? 0
    }

    var body: some View {
        VStack(spacing: 8) {
            if data.isEmpty {
                Text("Không có dữ liệu 30 ngày qua")
                    .font(.subheadline)
                    .foregroundColor(Theme.secondaryText)
                    .frame(height: 120)
            } else {
                GeometryReader { geometry in
                    HStack(alignment: .bottom, spacing: 2) {
                        ForEach(data.indices, id: \.self) { index in
                            let item = data[index]
                            let value = item.rewardUsd ?? 0
                            let height = maxValue > 0 ? (value / maxValue) * geometry.size.height : 2
                            RoundedRectangle(cornerRadius: 2)
                                .fill(selectedIndex == index ? Theme.yellow : Theme.yellow.opacity(0.55))
                                .frame(width: barWidth(in: geometry.size.width), height: max(height, 2))
                                .onTapGesture {
                                    selectedIndex = (selectedIndex == index) ? nil : index
                                }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                .frame(height: 120)

                if let index = selectedIndex, data.indices.contains(index) {
                    let item = data[index]
                    HStack {
                        Text(AppFormatters.dateString(item.date))
                            .font(.caption)
                            .foregroundColor(Theme.secondaryText)
                        Spacer()
                        Text(AppFormatters.usdString(item.rewardUsd))
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(Theme.yellow)
                        Text("• \(AppFormatters.numberString(item.volumeLots)) lots")
                            .font(.caption)
                            .foregroundColor(Theme.secondaryText)
                    }
                    .padding(.top, 4)
                } else {
                    Text("Chạm vào cột để xem chi tiết")
                        .font(.caption2)
                        .foregroundColor(Theme.secondaryText)
                }
            }
        }
    }

    private func barWidth(in totalWidth: CGFloat) -> CGFloat {
        guard !data.isEmpty else { return 4 }
        let spacing: CGFloat = 2
        return max((totalWidth - spacing * CGFloat(data.count - 1)) / CGFloat(data.count), 2)
    }
}
