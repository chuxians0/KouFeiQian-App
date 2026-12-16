import SwiftUI

/// 设置：账单署名、外观（随系统/亮/暗）。
struct SettingsView: View {
    @AppStorage("ownerName") private var ownerName = "浩平"
    @AppStorage("appearance") private var appearance = "system"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("账单署名") {
                    TextField("名字", text: $ownerName)
                    Text("月账单顶部会显示这个名字").font(.footnote).foregroundStyle(.secondary)
                }
                Section("外观") {
                    Picker("主题", selection: $appearance) {
                        Text("随系统").tag("system")
                        Text("亮色").tag("light")
                        Text("暗色").tag("dark")
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Text("PayPulse · Muse 代记账").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
        }
    }
}
