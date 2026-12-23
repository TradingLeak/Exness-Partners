import SwiftUI
import UIKit

/// Exness-inspired dark theme: black background, Exness yellow accent.
enum Theme {
    static let yellow = Color(red: 1.0, green: 0.84, blue: 0.0) // #FFD600
    static let background = Color(red: 0.04, green: 0.04, blue: 0.06)
    static let card = Color(red: 0.10, green: 0.10, blue: 0.13)
    static let cardBorder = Color.white.opacity(0.08)
    static let green = Color(red: 0.0, green: 0.80, blue: 0.45)
    static let red = Color(red: 1.0, green: 0.35, blue: 0.35)
    static let secondaryText = Color.white.opacity(0.6)
}

struct CardContainer<Content: View>: View {
    let content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .background(Theme.card)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Theme.cardBorder, lineWidth: 1)
            )
    }
}

struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                }
                Text(title)
                    .font(.headline)
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.yellow)
            .foregroundColor(.black)
            .cornerRadius(12)
        }
        .disabled(isLoading)
    }
}

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
            Spacer()
            if let trailing = trailing {
                Text(trailing)
                    .font(.subheadline)
                    .foregroundColor(Theme.secondaryText)
            }
        }
        .padding(.horizontal, 4)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let subtitle: String?
    var valueColor: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(Theme.secondaryText)
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(valueColor)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(Theme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.card)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
    }
}

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Theme.yellow))
                .scaleEffect(1.4)
            Text("Đang tải dữ liệu...")
                .font(.subheadline)
                .foregroundColor(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Text(icon)
                .font(.system(size: 44))
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundColor(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }
}

struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Theme.red)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.white)
            Spacer()
        }
        .padding(12)
        .background(Theme.red.opacity(0.15))
        .cornerRadius(10)
    }
}
