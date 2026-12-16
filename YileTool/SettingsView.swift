import SwiftUI
import WebKit

struct SettingsView: View {
    @ObservedObject var model: WebViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var address: String = AppConfig.serverAddress
    @State private var showClearConfirm = false
    @State private var clearing = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://192.168.71.62:8090", text: $address)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(.body, design: .monospaced))
                } header: {
                    Text("服务器地址")
                } footer: {
                    Text("填写黑豹 X2 上 逸乐Tool 的访问地址，例如 http://192.168.71.62:8090 。手机需与主机在同一个局域网内。")
                }

                Section {
                    Button {
                        AppConfig.serverAddress = address
                        address = AppConfig.serverAddress
                        model.openServer()
                        dismiss()
                    } label: {
                        Label("保存并打开", systemImage: "checkmark.circle")
                    }
                    .disabled(address.trimmingCharacters(in: .whitespaces).isEmpty)

                    Button {
                        AppConfig.serverAddress = AppConfig.defaultServer
                        address = AppConfig.defaultServer
                        model.openServer()
                        dismiss()
                    } label: {
                        Label("恢复默认地址", systemImage: "arrow.counterclockwise")
                    }
                }

                Section {
                    Button {
                        model.reload()
                        dismiss()
                    } label: {
                        Label("重新加载页面", systemImage: "arrow.clockwise")
                    }

                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        HStack {
                            Label("清除缓存与网站数据", systemImage: "trash")
                            if clearing {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                } footer: {
                    Text("清除后，工具里保存的本地设置、历史记录也会一并清空。")
                }

                Section {
                    LabeledContent("版本", value: appVersion)
                    LabeledContent("服务器", value: AppConfig.serverAddress)
                    LabeledContent("内核", value: "iOS \(UIDevice.current.systemVersion)")
                } header: {
                    Text("关于")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .confirmationDialog("确定清除全部网站数据？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清除", role: .destructive) {
                    clearing = true
                    model.clearWebsiteData {
                        clearing = false
                        dismiss()
                    }
                }
                Button("取消", role: .cancel) {}
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
