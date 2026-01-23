//
//  FMIEKAPNGDecoder.swift
//  FMIEKAPNG
//
//  Created by fengming on 2025/11/17.
//
//  负责FMIEKAPNG统一APNG解码桥接库的主要解码器实现
//  提供安全的APNG解码，支持多种后端策略
//

import Foundation
import APNGKit

/// FMIEKAPNG 统一APNG解码桥接库
/// 
/// 提供安全的APNG (Animated PNG) 解码功能，支持多种后端解码策略。
/// 内置安全校验机制，包括数据大小验证、格式验证和内存保护。
/// 
/// 主要特性：
/// - 安全第一：内置尺寸、内存和数据验证
/// - 统一API：一致的接口，无论使用哪种后端
/// - 策略模式：支持APNGKit、ImageIO和自动选择
/// - 跨平台：支持iOS 13+和macOS 10.15+
/// 
/// 使用示例：
/// ```swift
/// let decoder = FMIEKAPNGDecoder()
/// let image = try decoder.decode(apngData)
/// ```
public struct FMIEKAPNGDecoder {
    
    /// 解码策略
    private let strategy: APNGDecodingStrategy
    
    /// 配置选项
    private let configuration: Configuration
    
    /// 默认解码器
    public static let `default` = FMIEKAPNGDecoder()
    
    /// 初始化解码器
    /// 
    /// 创建一个新的FMIEKAPNG解码器实例，支持自定义解码策略和配置选项。
    /// 
    /// - Parameters:
    ///   - strategy: 解码策略，默认自动选择最优策略
    ///   - configuration: 配置选项，使用默认配置以确保安全性
    public init(
        strategy: APNGDecodingStrategy = .automatic,
        configuration: Configuration = .default
    ) {
        self.strategy = strategy
        self.configuration = configuration
    }
    
    /// 解码APNG数据
    /// 
    /// 对输入的APNG格式数据进行解码，返回包含所有帧信息的FMIEKAPNGImage对象。
    /// 在解码前会进行安全校验，包括数据大小验证和格式验证。
    /// 
    /// - Parameter data: APNG格式数据，必须包含有效的PNG签名
    /// - Returns: 解码后的APNG图像，包含帧数组、尺寸、时长等信息
    /// - Throws: FMIEKAPNGError类型的解码错误，包括数据过大、格式无效等
    public func decode(_ data: Data) throws -> FMIEKAPNGImage {
        // 安全校验
        try validateInput(data)
        
        // 执行解码
        return try strategy.decode(data, configuration: configuration)
    }
    
    /// 验证输入数据
    private func validateInput(_ data: Data) throws {
        // 数据大小检查
        guard data.count <= configuration.maxDataSize else {
            throw FMIEKAPNGError.dataTooLarge(size: data.count, maxSize: configuration.maxDataSize)
        }
        
        // 最小数据检查
        guard data.count >= configuration.minDataSize else {
            throw FMIEKAPNGError.dataTooSmall(size: data.count, minSize: configuration.minDataSize)
        }
        
        // 格式验证
        guard isValidAPNGSignature(data) else {
            throw FMIEKAPNGError.invalidFormat
        }
    }
    
    /// 检查APNG文件签名
    private func isValidAPNGSignature(_ data: Data) -> Bool {
        guard data.count >= 8 else { return false }
        let signature = data.prefix(8)
        return signature == Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    }
}

/// APNG解码策略
/// 
/// 定义APNG解码的不同后端策略，支持自动选择最优解码器。
/// 
/// - `apngKit`: 使用APNGKit库进行解码，兼容性最好
/// - `imageIO`: 使用系统ImageIO框架，性能更优（需要iOS 14+/macOS 11+）
/// - `automatic`: 自动选择最优策略，优先使用ImageIO
public enum APNGDecodingStrategy {
    case apngKit
    case imageIO
    case automatic
    
    /// 执行解码
    /// 
    /// 根据选择的策略执行APNG解码，自动处理平台兼容性问题。
    /// 
    /// - Parameters:
    ///   - data: APNG格式数据
    ///   - configuration: 解码配置选项
    /// - Returns: 解码后的APNG图像
    /// - Throws: 解码错误或平台不支持错误
    func decode(_ data: Data, configuration: FMIEKAPNGDecoder.Configuration) throws -> FMIEKAPNGImage {
        switch self {
        case .apngKit:
            return try APNGKitDecoder.decode(data, configuration: configuration)
            
        case .imageIO:
            if #available(iOS 14.0, macOS 11.0, *) {
                return try ImageIOAPNGDecoder.decode(data, configuration: configuration)
            } else {
                throw FMIEKAPNGError.decodingFailed("ImageIO APNG解码需要iOS 14.0+或macOS 11.0+")
            }
            
        case .automatic:
            // 优先使用ImageIO（iOS 14+），低版本回退到APNGKit
            if #available(iOS 14.0, macOS 11.0, *) {
                return try ImageIOAPNGDecoder.decode(data, configuration: configuration)
            } else {
                return try APNGKitDecoder.decode(data, configuration: configuration)
            }
        }
    }
}

/// 配置选项
/// 
/// FMIEKAPNG解码器的配置参数，用于控制解码行为和安全限制。
/// 所有参数都有合理的默认值，确保解码过程的安全性。
public extension FMIEKAPNGDecoder {
    struct Configuration {
        /// 最大数据大小 (100MB)
        /// 
        /// 限制APNG文件的最大大小，防止内存溢出攻击。
        /// 默认值为100MB，可根据实际需求调整。
        public var maxDataSize: Int = 100 * 1024 * 1024
        
        /// 最小数据大小 (8 bytes for PNG signature)
        /// 
        /// PNG文件的最小大小，必须包含8字节的PNG签名。
        /// 小于此值的数据将被视为无效格式。
        public var minDataSize: Int = 8
        
        /// 最大图像尺寸 (8192x8192)
        /// 
        /// 限制解码后图像的最大宽度和高度，防止超大图像导致的内存问题。
        /// 默认值为8192x8192像素。
        public var maxDimensions: CGSize = CGSize(width: 8192, height: 8192)
        
        /// 是否启用动画支持
        /// 
        /// 控制是否解码动画帧。如果设置为false，将只解码第一帧。
        /// 对于静态PNG文件，此设置无效。
        public var enableAnimation: Bool = true
        
        /// 默认配置
        /// 
        /// 使用推荐的安全默认配置。
        /// 适用于大多数场景的通用配置。
        public static let `default` = Configuration()
    }
}

/// 解码后的APNG图像
/// 
/// 包含APNG解码后的所有信息，包括帧数据、尺寸、时长和循环信息。
/// 支持访问各个帧的图像数据和播放参数。
public struct FMIEKAPNGImage {
    /// 帧数组，包含所有动画帧
    public let frames: [Frame]
    
    /// 图像尺寸（宽度和高度）
    public let size: CGSize
    
    /// 帧数量
    public let frameCount: Int
    
    /// 循环次数（0表示无限循环）
    public let loopCount: Int
    
    /// 总时长（秒）
    public let duration: TimeInterval
    
    /// 动画帧信息
    /// 
    /// 包含单帧动画的所有信息，包括图像数据、显示时长和处置方法。
    public struct Frame {
        /// 帧图像（UIImage或NSImage）
        public let image: PlatformImage
        
        /// 帧显示时长（秒）
        public let duration: TimeInterval
        
        /// 帧处置方法，决定下一帧如何显示
        public let disposalMethod: DisposalMethod
    }
    
    /// 帧处置方法
    /// 
    /// 定义动画帧显示完毕后的处理方式，影响下一帧的渲染。
    /// - `none`: 不处置，保留当前帧内容
    /// - `background`: 清除为背景色
    /// - `previous`: 恢复到上一帧内容
    public enum DisposalMethod {
        case none
        case background
        case previous
    }
}

/// 错误类型
/// 
/// FMIEKAPNG解码过程中可能发生的各种错误，提供详细的错误信息和本地化描述。
/// 所有错误都包含明确的错误原因和解决建议。
public enum FMIEKAPNGError: LocalizedError {
    /// 数据过大错误
    /// 
    /// - Parameters:
    ///   - size: 实际数据大小
    ///   - maxSize: 允许的最大大小
    case dataTooLarge(size: Int, maxSize: Int)
    
    /// 数据过小错误
    /// 
    /// - Parameters:
    ///   - size: 实际数据大小
    ///   - minSize: 要求的最小大小
    case dataTooSmall(size: Int, minSize: Int)
    
    /// 无效格式错误
    /// 
    /// 数据不符合PNG/APNG格式规范
    case invalidFormat
    
    /// 图像尺寸过大错误
    /// 
    /// - Parameters:
    ///   - width: 实际宽度
    ///   - height: 实际高度
    ///   - maxWidth: 允许的最大宽度
    ///   - maxHeight: 允许的最大高度
    case dimensionsTooLarge(width: Int, height: Int, maxWidth: Int, maxHeight: Int)
    
    /// 解码失败错误
    /// 
    /// - Parameter message: 详细的错误信息
    case decodingFailed(String)
    
    /// 本地化错误描述
    public var errorDescription: String? {
        switch self {
        case .dataTooLarge(let size, let maxSize):
            return "APNG数据过大: \(size) bytes，最大允许: \(maxSize) bytes"
        case .dataTooSmall(let size, let minSize):
            return "APNG数据过小: \(size) bytes，最小需要: \(minSize) bytes"
        case .invalidFormat:
            return "无效的APNG格式"
        case .dimensionsTooLarge(let width, let height, let maxWidth, let maxHeight):
            return "图像尺寸过大: \(width)x\(height)，最大允许: \(maxWidth)x\(maxHeight)"
        case .decodingFailed(let message):
            return "APNG解码失败: \(message)"
        }
    }
}