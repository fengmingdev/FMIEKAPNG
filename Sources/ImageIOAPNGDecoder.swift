//
//  ImageIOAPNGDecoder.swift
//  FMIEKAPNG
//
//  Created by fengming on 2025/11/17.
//
//  负责使用系统ImageIO框架进行APNG解码的实现
//  提供基于系统原生API的高性能解码策略
//

import Foundation
#if canImport(ImageIO)
import ImageIO
#endif

/// ImageIO APNG解码器实现
/// 
/// 基于系统ImageIO框架的APNG解码实现，提供高性能的原生解码功能。
/// 利用系统API的优势，具有更好的性能和更低的内存占用。
/// 
/// 系统要求：
/// - iOS 14.0+  
/// - macOS 11.0+
/// 
/// 特性：
/// - 原生性能优化
/// - 低内存占用
/// - 系统级错误处理
/// - 完整的APNG特性支持
@available(iOS 14.0, macOS 11.0, *)
public struct ImageIOAPNGDecoder {
    
    /// 解码APNG数据
    /// 
    /// 使用系统ImageIO框架对APNG数据进行解码，支持动画和静态PNG。
    /// 提供高性能的原生解码能力和完整的错误处理。
    /// 
    /// - Parameters:
    ///   - data: APNG格式数据
    ///   - configuration: 解码配置选项
    /// - Returns: 解码后的APNG图像
    /// - Throws: FMIEKAPNGError类型的解码错误或平台不支持错误
    public static func decode(
        _ data: Data,
        configuration: FMIEKAPNGDecoder.Configuration
    ) throws -> FMIEKAPNGImage {
        #if canImport(ImageIO)
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw FMIEKAPNGError.invalidFormat
        }
        
        // 获取图像信息
        let count = CGImageSourceGetCount(source)
        guard count > 0 else {
            throw FMIEKAPNGError.decodingFailed("没有图像帧")
        }
        
        // 获取第一帧的尺寸
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let pixelWidth = properties[kCGImagePropertyPixelWidth as String] as? Int,
              let pixelHeight = properties[kCGImagePropertyPixelHeight as String] as? Int else {
            throw FMIEKAPNGError.decodingFailed("无法获取图像尺寸")
        }
        
        let size = CGSize(width: pixelWidth, height: pixelHeight)
        try validateDimensions(size, configuration: configuration)
        
        // 解析APNG属性
        let apngProperties = properties[kCGImagePropertyPNGDictionary as String] as? [String: Any]
        let apngFrameCount = apngProperties?["FrameCount"] as? Int ?? count
        let loopCount = apngProperties?["LoopCount"] as? Int ?? 0
        let isAnimated = apngFrameCount > 1 || count > 1
        
        // 解码所有帧
        var frames: [FMIEKAPNGImage.Frame] = []
        var totalDuration: TimeInterval = 0
        
        for index in 0..<count {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, index, nil) else {
                continue
            }
            
            // 获取帧属性
            guard let frameProperties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any] else {
                continue
            }
            
            let duration = isAnimated ? extractFrameDuration(from: frameProperties) : 0
            let disposalMethod = extractDisposalMethod(from: frameProperties)
            
            let platformImage = PlatformImage(cgImage: cgImage)
            let frame = FMIEKAPNGImage.Frame(
                image: platformImage!,
                duration: duration,
                disposalMethod: disposalMethod
            )
            
            frames.append(frame)
            totalDuration += duration
        }
        
        guard !frames.isEmpty else {
            throw FMIEKAPNGError.decodingFailed("没有有效的帧")
        }
        
        return FMIEKAPNGImage(
            frames: frames,
            size: size,
            frameCount: frames.count,
            loopCount: loopCount,
            duration: totalDuration
        )
        #else
        throw FMIEKAPNGError.decodingFailed("ImageIO不支持")
        #endif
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
    
    /// 提取帧持续时间
    /// 
    /// 从ImageIO属性中提取帧的显示时长。
    /// 优先从PNG字典获取，其次从GIF字典获取，最后使用默认值。
    /// 
    /// - Parameter properties: 图像属性字典
    /// - Returns: 帧显示时长（秒），默认0.1秒
    private static func extractFrameDuration(from properties: [String: Any]) -> TimeInterval {
        #if canImport(ImageIO)
        // 尝试从PNG字典获取
        if let pngDict = properties[kCGImagePropertyPNGDictionary as String] as? [String: Any],
           let delayTime = pngDict["DelayTime"] as? Double {
            return delayTime
        }
        
        // 尝试从GIF字典获取（兼容性）
        if let gifDict = properties[kCGImagePropertyGIFDictionary as String] as? [String: Any],
           let delayTime = gifDict[kCGImagePropertyGIFDelayTime as String] as? Double {
            return delayTime
        }
        #endif
        
        return 0.1 // 默认100ms
    }
    
    /// 提取处置方法
    /// 
    /// 从ImageIO属性中提取帧的处置方法。
    /// 将数值型处置方法转换为FMIEKAPNG的枚举类型。
    /// 
    /// - Parameter properties: 图像属性字典
    /// - Returns: 帧处置方法，默认为.none
    private static func extractDisposalMethod(from properties: [String: Any]) -> FMIEKAPNGImage.DisposalMethod {
        #if canImport(ImageIO)
        if let pngDict = properties[kCGImagePropertyPNGDictionary as String] as? [String: Any],
           let disposal = pngDict["DisposalMethod"] as? Int {
            switch disposal {
            case 0: return .none
            case 1: return .background
            case 2: return .previous
            default: return .none
            }
        }
        #endif
        
        return .none
    }
}
