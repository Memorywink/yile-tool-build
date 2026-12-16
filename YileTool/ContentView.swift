import SwiftUI

struct ContentView: View {
    @StateObject private var model = WebViewModel()
    @State private var showSettings = false
    @State private var didLoad = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.white.ignoresSafeArea()

                WebViewContainer(model: model)
                    .ignoresSafeArea(edges: .bottom)

                if model.progress > 0 && model.progress < 1 {
                    ProgressView(value: model.progress)
                        .progressViewStyle(.linear)
                        .tint(Theme.accent)
                        .frame(height: 2)
                        .background(Color.clear)
                }

                if let error = model.loadError {
                    errorOverlay(message: error)
                }
            }
            .navigationTitle("逸乐Tool")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomBar
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(model: model)
        }
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            model.openServer()
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            barButton(symbol: "chevron.left", enabled: model.canGoBack) { model.goBack() }
            barButton(symbol: "chevron.right", enabled: model.canGoForward) { model.goForward() }
            barButton(symbol: "arrow.clockwise", enabled: true) { model.reload() }
            barButton(symbol: "house", enabled: true) { model.goHome() }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    private func barButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 34)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .foregroundStyle(enabled ? Theme.accent : Color.gray.opacity(0.35))
    }

    private func errorOverlay(message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Theme.accent)
            Text("暂时连不上服务器")
                .font(.headline)
            Text(AppConfig.serverAddress)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            HStack(spacing: 12) {
                Button("重试") { model.reload() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                Button("换个地址") { showSettings = true }
                    .buttonStyle(.bordered)
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
    }
}
