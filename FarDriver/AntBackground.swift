//
//  AntBackground.swift
//  蚂蚁 BMS 页面独立背景图存储
//
//  和全局「外观 → 背景」完全分开：
//  这里只影响蚂蚁 BMS 那一页，图片单独存成 Documents/ant-bg.jpg，
//  换掉/删掉都不会动到主界面或竞技仪表用的背景图。
//

import Foundation
import SwiftUI

enum AntBackgroundStore {

    /// 图片放这里：Documents/ant-bg.jpg
    static var fileURL: URL? {
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        return dir.appendingPathComponent("ant-bg.jpg")
    }

    /// 存一张图（压到合理尺寸，BMS 页是竖屏滚动页，不用太大）
    /// - Returns: 是否成功
    @discardableResult
    static func save(_ image: UIImage) -> Bool {
        guard let url = fileURL else { return false }
        let maxSide: CGFloat = 1600
        let scaled = image.resized(maxSide: maxSide)
        guard let data = scaled.jpegData(compressionQuality: 0.85) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    /// 读图
    static func load() -> UIImage? {
        guard let url = fileURL, FileManager.default.fileExists(atPath: url.path) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    static func delete() {
        guard let url = fileURL else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static var exists: Bool {
        guard let url = fileURL else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }
}
