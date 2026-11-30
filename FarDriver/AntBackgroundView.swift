//
//  AntBackgroundView.swift
//  设置 → 蚂蚁 BMS 背景
//
//  独立的背景设置页：只换蚂蚁 BMS 页面的底图，
//  和「外观（背景 / 颜色）」里的全局背景互不影响。
//

import SwiftUI
import PhotosUI

struct AntBackgroundView: View {
    @ObservedObject var themeMgr: ThemeManager
    @Environment(\.dismiss) private var dismiss

    /// 只作用于 BMS 页的三个参数
    @AppStorage("antBgEnabled") private var enabled: Bool = false
    @AppStorage("antBgBlur") private var blur: Double = 0
    @AppStorage("antBgDim") private var dim: Double = 0.35

    @State private var pickedItem: PhotosPickerItem?
    @State private var busy = false
    @State private var showError = false

    var body: some View {
        NavigationStack {
            List {
                previewSection
                pickSection
                switchSection
                adjustSection
                resetSection
            }
            .navigationTitle("蚂蚁 BMS 背景")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .scrollContentBackground(.hidden)
            .background(themeMgr.backgroundView)
            .onChange(of: pickedItem) { _, item in
                guard let item else { return }
                loadPickedPhoto(item)
            }
            .alert("图片读取失败", isPresented: $showError) {
                Button("好", role: .cancel) { }
            } message: {
                Text("这个图片可能损坏或格式不支持，换一张试试。")
            }
        }
        .preferredColorScheme(themeMgr.isLight ? .light : .dark)
    }

    // MARK: - 从相册取图

    private func loadPickedPhoto(_ item: PhotosPickerItem) {
        busy = true
        Task {
            defer {
                Task { @MainActor in busy = false }
            }
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let img = UIImage(data: data) else {
                await MainActor.run { showError = true }
                return
            }
            let ok = await MainActor.run { themeMgr.setAntPhoto(img) }
            if ok {
                // 换图成功就顺手把开关打开，省得再点一次
                await MainActor.run { enabled = true }
            } else {
                await MainActor.run { showError = true }
            }
            await MainActor.run { pickedItem = nil }
        }
    }

    // MARK: - 预览

    private var previewSection: some View {
        Section {
            if let img = themeMgr.antPhotoImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 180)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .blur(radius: CGFloat(blur))
                    .overlay {
                        Color.black.opacity(dim)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topLeading) {
                        Text(enabled ? "当前使用中" : "已关闭")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.6))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                            .padding(8)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(themeMgr.cardBG)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "photo.badge.plus")
                        .foregroundStyle(themeMgr.color(.rpm))
                    Text("还没有选图片，BMS 页继续用全局背景")
                        .font(.caption)
                        .foregroundStyle(themeMgr.secondary)
                }
                .listRowBackground(themeMgr.cardBG)
            }
        } header: {
            Text("预览")
        } footer: {
            Text("预览带上了下面的模糊和暗度，和 BMS 页里实际看到的一致。")
                .font(.caption2)
        }
    }

    // MARK: - 选图 / 删图

    private var pickSection: some View {
        Section {
            PhotosPicker(selection: $pickedItem, matching: .images) {
                HStack {
                    if busy {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Image(systemName: "photo.on.rectangle.angled")
                            .foregroundStyle(themeMgr.color(.rpm))
                    }
                    Text(busy ? "正在处理…" : (themeMgr.antPhotoImage == nil ? "从相册选择图片" : "换一张图片"))
                        .foregroundStyle(themeMgr.foreground)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(themeMgr.secondary)
                }
            }
            .disabled(busy)

            if themeMgr.antPhotoImage != nil {
                Button(role: .destructive) {
                    themeMgr.clearAntPhoto()
                    enabled = false
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("删除背景图")
                    }
                }
            }
        } header: {
            Text("背景图片")
        } footer: {
            Text("只存在本机 Documents/ant-bg.jpg，不占相册空间，也不会同步到 GitHub。")
                .font(.caption2)
        }
        .listRowBackground(themeMgr.cardBG)
    }

    // MARK: - 开关

    private var switchSection: some View {
        Section {
            Toggle("BMS 页使用自定义背景", isOn: $enabled)
                .disabled(themeMgr.antPhotoImage == nil)
        } header: {
            Text("启用")
        } footer: {
            Text(themeMgr.antPhotoImage == nil
                 ? "先选一张图片，才能打开这个开关。"
                 : "关掉后 BMS 页立刻退回全局背景，图片还留着，随时能再打开。")
            .font(.caption2)
        }
        .listRowBackground(themeMgr.cardBG)
    }

    // MARK: - 调节

    private var adjustSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("模糊")
                        .foregroundStyle(themeMgr.foreground)
                    Spacer()
                    Text(String(format: "%.0f", blur))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(themeMgr.secondary)
                }
                Slider(value: $blur, in: 0...20, step: 1)
            }
            .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("暗度（让数字更清楚）")
                        .foregroundStyle(themeMgr.foreground)
                    Spacer()
                    Text(String(format: "%.0f%%", dim * 100))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(themeMgr.secondary)
                }
                Slider(value: $dim, in: 0...0.8, step: 0.05)
            }
            .padding(.vertical, 2)
        } header: {
            Text("调节")
        } footer: {
            Text("BMS 页信息密度大，背景花的话把暗度调高一点，白字更清楚。")
                .font(.caption2)
        }
        .listRowBackground(themeMgr.cardBG)
    }

    // MARK: - 重置

    private var resetSection: some View {
        Section {
            Button("恢复默认（关掉并使用全局背景）") {
                enabled = false
                blur = 0
                dim = 0.35
            }
            .foregroundStyle(.orange)
            .listRowBackground(themeMgr.cardBG)
        }
    }
}
