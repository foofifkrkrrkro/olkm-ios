import SwiftUI

enum Theme {
    static let background = Color(red: 8/255, green: 14/255, blue: 27/255)
    static let surface = Color(red: 15/255, green: 24/255, blue: 40/255)
    static let surfaceHigh = Color(red: 22/255, green: 34/255, blue: 54/255)
    static let border = Color(red: 34/255, green: 48/255, blue: 72/255)
    static let primary = Color(red: 51/255, green: 204/255, blue: 255/255)
    static let accent = Color(red: 251/255, green: 191/255, blue: 60/255)
    static let text = Color(red: 230/255, green: 236/255, blue: 245/255)
    static let textDim = Color(red: 138/255, green: 152/255, blue: 172/255)
    static let danger = Color(red: 255/255, green: 107/255, blue: 107/255)
}

struct PrimaryButtonStyle: ButtonStyle {
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(enabled ? Theme.primary : Theme.border)
            )
            .foregroundColor(enabled ? Theme.background : Theme.textDim)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .foregroundColor(Theme.text)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct FieldBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Theme.surfaceHigh)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Theme.border, lineWidth: 1)
                    )
            )
            .foregroundColor(Theme.text)
    }
}

extension View {
    func fieldBox() -> some View { modifier(FieldBox()) }

    func cardStyle() -> some View {
        self
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Theme.border, lineWidth: 1)
                    )
            )
    }
}

struct ErrorBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundColor(Theme.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.danger.opacity(0.12))
            )
    }
}

struct InfoBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundColor(Theme.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.primary.opacity(0.12))
            )
    }
}

struct CountdownButton: View {
    let title: String
    let remaining: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(remaining > 0 ? "重新发送（\(remaining)s）" : title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(remaining > 0 ? Theme.textDim : Theme.primary)
        }
        .disabled(remaining > 0)
    }
}
