import SwiftUI

struct BackgroundView: View {
    let id: String

    var body: some View {
        GeometryReader { geo in
            ZStack {
                switch id {
                case "bg_room":
                    room(geo.size)
                case "bg_sunset":
                    sunset(geo.size)
                default:
                    classroom(geo.size)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func classroom(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1.0, green: 0.92, blue: 0.95), Color(red: 0.95, green: 0.88, blue: 0.95)],
                           startPoint: .top, endPoint: .bottom)
            VStack {
                Spacer()
                Rectangle()
                    .fill(LinearGradient(colors: [Color(red: 0.93, green: 0.77, blue: 0.55), Color(red: 0.80, green: 0.60, blue: 0.40)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(height: size.height * 0.28)
            }
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [Color(red: 0.62, green: 0.82, blue: 1.0), Color(red: 0.85, green: 0.93, blue: 1.0)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size.width * 0.36, height: size.height * 0.22)
                .overlay(Text("🌸🌸").font(.system(size: 44)))
                .position(x: size.width * 0.2, y: size.height * 0.36)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.2, green: 0.36, blue: 0.34))
                .frame(width: size.width * 0.36, height: size.height * 0.17)
                .overlay(Text("☆").font(.system(size: 54)).foregroundColor(Color.white.opacity(0.8)))
                .position(x: size.width * 0.8, y: size.height * 0.36)
        }
    }

    private func room(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.99, green: 0.93, blue: 0.82), Color(red: 0.96, green: 0.85, blue: 0.75)],
                           startPoint: .top, endPoint: .bottom)
            VStack {
                Spacer()
                Rectangle()
                    .fill(Color(red: 0.74, green: 0.55, blue: 0.42))
                    .frame(height: size.height * 0.26)
            }
            Text("🖼️").font(.system(size: 64)).position(x: size.width * 0.2, y: size.height * 0.34)
            Text("🪴").font(.system(size: 64)).position(x: size.width * 0.86, y: size.height * 0.62)
            Text("🎮").font(.system(size: 50)).position(x: size.width * 0.8, y: size.height * 0.34)
            Text("🛏️").font(.system(size: 80)).position(x: size.width * 0.16, y: size.height * 0.66)
        }
    }

    private func sunset(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.36, green: 0.35, blue: 0.75), Color(red: 0.98, green: 0.55, blue: 0.5), Color(red: 1.0, green: 0.82, blue: 0.5)],
                           startPoint: .top, endPoint: .bottom)
            Text("☁️").font(.system(size: 60)).position(x: size.width * 0.2, y: size.height * 0.3)
            Text("☁️").font(.system(size: 48)).position(x: size.width * 0.8, y: size.height * 0.38)
            Text("🌇").font(.system(size: 90)).position(x: size.width * 0.5, y: size.height * 0.28)
            VStack {
                Spacer()
                Rectangle()
                    .fill(Color(red: 0.28, green: 0.25, blue: 0.4))
                    .frame(height: size.height * 0.2)
            }
        }
    }
}
