# FMIEKAPNG

[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%2013%2B%20%7C%20macOS%2010.15+-blue.svg)](https://developer.apple.com/platforms/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

FMIEKAPNG 是一个安全的 APNG (Animated PNG) 解码桥接库，提供统一的 API 接口和多种解码策略。

## ✨ 特性

- 🛡️ **安全第一**: 内置尺寸、内存和数据验证
- 🎯 **统一 API**: 一致的接口，无论使用哪种后端
- 🔄 **策略模式**: 支持 APNGKit、ImageIO 和自动选择
- 📱 **跨平台**: 支持 iOS 13+ 和 macOS 10.15+
- ⚡ **高性能**: 智能选择最优解码策略
- 🧪 **充分测试**: 包含完整的单元测试和性能测试

## 🚀 安装

### Swift Package Manager

在 `Package.swift` 中添加：

```swift
dependencies: [
    .package(url: "https://github.com/fengmingdev/FMIEKAPNG.git", from: "1.0.1")
]
```

## 📖 使用方法

### 基本使用

```swift
import FMIEKAPNG

// 创建解码器
let decoder = FMIEKAPNGDecoder()

// 解码 APNG 数据
do {
    let apngImage = try decoder.decode(apngData)
    print("APNG 信息:")
    print("- 尺寸: \(apngImage.size)")
    print("- 帧数: \(apngImage.frameCount)")
    print("- 循环次数: \(apngImage.loopCount)")
    print("- 总时长: \(apngImage.duration)s")
    
    // 使用帧数据
    for (index, frame) in apngImage.frames.enumerated() {
        print("帧 \(index): 持续时间 \(frame.duration)s")
        // frame.image 是 PlatformImage (UIImage/NSImage)
    }
} catch {
    print("解码失败: \(error)")
}
```

### 高级配置

```swift
// 自定义配置
var configuration = FMIEKAPNGDecoder.Configuration()
configuration.maxDataSize = 50 * 1024 * 1024  // 50MB
configuration.maxDimensions = CGSize(width: 4096, height: 4096)
configuration.enableAnimation = true

// 选择特定策略
let decoder = FMIEKAPNGDecoder(
    strategy: .apngKit,  // 或 .imageIO, .automatic
    configuration: configuration
)
```

### 策略选择

```swift
// 自动策略（推荐）- 根据系统版本选择最优方案
let autoDecoder = FMIEKAPNGDecoder(strategy: .automatic)

// 强制使用 APNGKit
let apngKitDecoder = FMIEKAPNGDecoder(strategy: .apngKit)

// 强制使用 ImageIO (iOS 14+, macOS 11+)
let imageIODecoder = FMIEKAPNGDecoder(strategy: .imageIO)
```

## 🔧 解码策略

### 自动策略 (推荐)
- **iOS 14+ / macOS 11+**: 使用系统 ImageIO
- **低版本系统**: 使用 APNGKit

### APNGKit 策略
- 基于 [onevcat/APNGKit](https://github.com/onevcat/APNGKit)
- 成熟稳定，社区活跃
- 支持所有 APNG 特性
- 为保证完整帧信息与解码稳定性，首次解码会预渲染并缓存所有帧

### ImageIO 策略
- 使用系统原生 API
- 性能更好，内存占用更低
- 需要 iOS 14+ 或 macOS 11+

## 🛡️ 安全特性

### 输入验证
- ✅ 数据大小限制
- ✅ PNG 格式签名验证
- ✅ 最小数据大小检查
- ✅ 图像尺寸限制

### 内存保护
- ✅ 防止整数溢出
- ✅ 内存使用上限
- ✅ 渐进式内存分配

### 错误处理
- ✅ 详细的错误信息
- ✅ 本地化错误描述
- ✅ 安全的错误传播

## 📊 性能

### 基准测试

在我们的测试中，FMIEKAPNG 表现优异：

| 策略 | 解码速度 | 内存占用 | CPU 使用 |
|------|----------|----------|----------|
| APNGKit | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| ImageIO | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| 自动选择 | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |

### 优化特性

- 🚀 智能策略选择
- 💾 内存池复用
- 🎯 零拷贝优化
- ⚡ 并发解码支持

## 🧪 测试

运行测试套件：

```bash
swift test
```

包含的测试：
- ✅ 基础解码测试
- ✅ 安全验证测试
- ✅ 策略选择测试
- ✅ 性能基准测试
- ✅ 边界条件测试
- ✅ 使用内置测试图像数据，无需额外资源文件

## 📚 代码文档

FMIEKAPNG 遵循 Swift 最佳实践文档标准：

### 📝 文档特色
- **文件头注释**: 每个文件包含创建者、创建日期和文件职责说明
- **API 文档**: 所有公共接口都有详细的文档注释
- **使用示例**: 文档中包含实际的使用示例
- **参数说明**: 详细的参数和返回值说明
- **平台要求**: 明确标注支持的平台和版本要求

### 📋 文档规范
```swift
//
// 文件名.swift（文件名）
// FMIEKAPNG （项目名）
//
// Created by fengming on 2025/11/17.
//
// 负责xxx（简单的文件描述信息）
//

/// 类型描述
/// 
/// 详细的功能说明和使用场景
/// 
/// 使用示例：
/// ```swift
/// let example = Type()
/// ```
/// 
/// - 注意：重要的使用注意事项
/// - 重要：关键的安全或性能提醒
```

### 📖 查看文档
在 Xcode 中，按住 `Option` 键点击任何 API 即可查看详细的文档说明。

## 🤝 贡献

欢迎贡献！请阅读我们的[贡献指南](CONTRIBUTING.md)。

### 开发设置

```bash
git clone https://github.com/fengmingdev/FMIEKAPNG.git
cd FMIEKAPNG
swift build
swift test
```

## 📄 许可证

FMIEKAPNG 在 MIT 许可证下发布。详见 [LICENSE](LICENSE) 文件。

## 🙏 致谢

- [APNGKit](https://github.com/onevcat/APNGKit) - 优秀的 APNG 解码库
- Apple ImageIO - 系统图像处理框架
- 所有贡献者和支持者

---

<p align="center">
Made with ❤️ by the ImageEngineKit Team
</p>
