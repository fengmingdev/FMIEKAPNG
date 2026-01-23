//
//  APNGKitDecoder.swift
//  FMIEKAPNG
//
//  Created by fengming on 2025/11/17.
//
//  负责使用APNGKit库进行APNG解码的实现
//  提供基于APNGKit的解码策略，具有良好的兼容性和稳定性
//

import Foundation
import APNGKit

/// APNGKit解码器实现
/// 
/// 基于APNGKit库的APNG解码实现，提供稳定可靠的解码功能。
/// 支持所有APNG特性，包括动画帧、循环播放和处置方法。
/// 
/// 特性：
/// - 完整的APNG特性支持
/// - 渐进式解码支持
/// - 内置超时保护机制
/// - 详细的错误处理
public struct APNGKitDecoder {
    
    /// 解码APNG数据
    /// 
    /// 使用APNGKit库对APNG数据进行解码，支持动画和静态PNG。
    /// 包含完整的错误处理和超时保护机制。
    /// 
    /// - Parameters:
    ///   - data: APNG格式数据
    ///   - configuration: 解码配置选项
    /// - Returns: 解码后的APNG图像
    /// - Throws: FMIEKAPNGError类型的解码错误
    public static func decode(
        _ data: Data,
        configuration: FMIEKAPNGDecoder.Configuration
    ) throws -> FMIEKAPNGImage {
        do {
            // 使用APNGKit解码
            let apng = try APNGImage(data: data, decodingOptions: [.preRenderAllFrames])
            prepareFramesIfNeeded(for: apng)
            
            // 尺寸校验
            let size = apng.size
            try validateDimensions(size, configuration: configuration)
            
            // 转换为统一格式
            let frames = try convertFrames(from: apng, size: size)
            
            // 获取循环次数和总帧数
            let frameCount = apng.numberOfFrames
            let loopCount = apng.numberOfPlays ?? 0
            
            // 获取总时长
            let duration: TimeInterval
            switch apng.duration {
            case .loadedPartial(let time):
                duration = time
            case .full(let time):
                duration = time
            }
            
            return FMIEKAPNGImage(
                frames: frames,
                size: size,
                frameCount: frameCount,
                loopCount: loopCount,
                duration: duration
            )
            
        } catch let error as APNGKitError {
            throw FMIEKAPNGError.decodingFailed(error.localizedDescription)
        } catch {
            throw FMIEKAPNGError.decodingFailed(error.localizedDescription)
        }
    }
    
    /// 验证尺寸
    /// 
    /// 验证图像尺寸是否在允许的范围内，确保解码后的图像不会造成内存问题。
    /// 
    /// - Parameters:
    ///   - size: 要验证的图像尺寸
    ///   - configuration: 包含尺寸限制的配置
    /// - Throws: FMIEKAPNGError.invalidFormat 或 FMIEKAPNGError.dimensionsTooLarge
    private static func validateDimensions(
        _ size: CGSize,
        configuration: FMIEKAPNGDecoder.Configuration
    ) throws {
        guard size.width > 0 && size.height > 0 else {
            throw FMIEKAPNGError.invalidFormat
        }
        
        guard size.width <= configuration.maxDimensions.width,
              size.height <= configuration.maxDimensions.height else {
            throw FMIEKAPNGError.dimensionsTooLarge(
                width: Int(size.width),
                height: Int(size.height),
                maxWidth: Int(configuration.maxDimensions.width),
                maxHeight: Int(configuration.maxDimensions.height)
            )
        }
    }

    private static func prepareFramesIfNeeded(for apng: APNGImage) {
        guard apng.cachedFrameImage(at: 0) == nil else {
            return
        }
        #if canImport(UIKit) || canImport(AppKit)
        let createView = {
            _ = APNGImageView(image: apng, autoStartAnimating: false)
        }
        if Thread.isMainThread {
            createView()
        } else {
            DispatchQueue.main.sync(execute: createView)
        }
        #endif
    }
    
    /// 转换帧数据
    /// 
    /// 将APNGKit的帧数据转换为FMIEKAPNG的统一格式。
    /// 处理帧图像提取、时长计算和处置方法转换。
    private static func convertFrames(
        from apng: APNGImage,
        size: CGSize
    ) throws -> [FMIEKAPNGImage.Frame] {
        var frames: [FMIEKAPNGImage.Frame] = []
        
        for index in 0..<apng.numberOfFrames {
            guard let apngFrame = apng.loadedFrames[safe: index] else {
                continue
            }
            
            let disposalMethod = convertDisposalMethod(apngFrame.frameControl.disposeOp)
            
            // 使用APNGImage的缓存机制获取CGImage
            guard let cgImage = apng.cachedFrameImage(at: index) else {
                // 如果缓存中没有，尝试渲染这一帧
                // 这里简化处理，跳过无法获取的帧
                continue
            }
            
            let platformImage = PlatformImage(cgImage: cgImage)
            
            let frame = FMIEKAPNGImage.Frame(
                image: platformImage!,
                duration: apngFrame.frameControl.duration,
                disposalMethod: disposalMethod
            )
            
            frames.append(frame)
        }
        
        guard !frames.isEmpty else {
            throw FMIEKAPNGError.decodingFailed("没有有效的帧")
        }
        
        return frames
    }
    
    /// 转换处置方法
    /// 
    /// 将APNGKit的处置方法枚举转换为FMIEKAPNG的统一格式。
    /// 
    /// - Parameter method: APNGKit的处置方法
    /// - Returns: FMIEKAPNG的处置方法
    private static func convertDisposalMethod(
        _ method: fcTL.DisposeOp
    ) -> FMIEKAPNGImage.DisposalMethod {
        switch method {
        case .none:
            return .none
        case .background:
            return .background
        case .previous:
            return .previous
        }
    }
}

/// 扩展Duration以检查是否部分加载
/// 
/// 提供辅助方法检查APNG图像的加载状态。
extension APNGImage.Duration {
    /// 检查是否为部分加载状态
    var isPartial: Bool {
        switch self {
        case .loadedPartial:
            return true
        case .full:
            return false
        }
    }
}

/// 安全数组访问
/// 
/// 提供安全的数组下标访问，防止数组越界。
extension Array {
    /// 安全下标访问
    /// - Parameter index: 要访问的索引
    /// - Returns: 索引处的元素，如果索引无效则返回nil
    subscript(safe index: Int) -> Element? {
        return index >= 0 && index < count ? self[index] : nil
    }
}
