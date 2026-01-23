//
// PlatformImage.swift
// FMIEKAPNG
//
// Created by fengming on 2025/11/17.
//
// 负责跨平台图像类型定义和扩展
//

import Foundation

/// 平台图像类型别名
///
/// 提供跨平台的图像类型抽象，支持iOS/macOS平台。
/// 根据平台自动选择合适的图像类型（UIImage或NSImage）。
#if canImport(UIKit)
import UIKit
public typealias PlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
public typealias PlatformImage = NSImage
#endif

/// 扩展PlatformImage支持CGImage初始化
///
/// 为PlatformImage类型添加便利的CGImage初始化方法。
/// 支持从Core Graphics图像数据创建平台特定的图像对象。
///
/// 使用示例：
/// ```swift
/// if let cgImage = context.makeImage() {
///     let platformImage = PlatformImage(cgImage: cgImage)
/// }
/// ```
///
/// - 注意：在iOS平台上使用UIImage(cgImage:)，在macOS平台上使用NSImage(cgImage:size:)
/// - 重要：如果平台不支持UIKit或AppKit，初始化将返回nil
extension PlatformImage {
    /// 使用CGImage初始化PlatformImage
    ///
    /// - 参数 cgImage: Core Graphics图像对象
    /// - 返回: 初始化成功的PlatformImage对象，如果初始化失败则返回nil
    convenience init?(cgImage: CGImage) {
        #if canImport(UIKit)
        self.init(cgImage: cgImage)
        #elseif canImport(AppKit)
        self.init(cgImage: cgImage, size: CGSize(width: cgImage.width, height: cgImage.height))
        #else
        return nil
        #endif
    }
}
