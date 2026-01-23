//
// FMIEKAPNGDecoderTests.swift（文件名）
// FMIEKAPNG （项目名）
//
// Created by fengming on 2025/11/17.
//
// 负责FMIEKAPNG解码器的单元测试
//

import XCTest
@testable import FMIEKAPNG

/// FMIEKAPNG解码器单元测试类
///
/// 提供全面的测试用例来验证FMIEKAPNG解码器的功能正确性和安全性。
/// 测试覆盖范围包括：基础解码、安全校验、策略选择、性能测试等。
///
/// 测试用例分类：
/// - 基础解码测试：验证正常APNG和静态PNG的解码
/// - 安全校验测试：验证数据大小、格式、尺寸等安全限制
/// - 策略选择测试：验证不同解码策略的正确性
/// - 性能测试：验证解码性能符合预期
///
/// 使用示例：
/// ```swift
/// let tests = FMIEKAPNGDecoderTests()
/// tests.testValidAPNGDecoding()
/// ```
final class FMIEKAPNGDecoderTests: XCTestCase {
    
    var decoder: FMIEKAPNGDecoder!
    
    override func setUp() {
        super.setUp()
        decoder = FMIEKAPNGDecoder()
    }
    
    override func tearDown() {
        decoder = nil
        super.tearDown()
    }
    
    /// 测试前置条件说明
    ///
    /// 在每个测试方法执行前设置测试环境，创建默认配置的解码器实例。
    /// 确保测试的独立性和可重复性。
    ///
    /// - 注意：使用默认配置创建FMIEKAPNGDecoder实例
    /// - 重要：测试完成后在tearDown中清理资源
    
    // MARK: - 基础解码测试
    
    /// 测试有效的APNG解码
    ///
    /// 验证解码器能够正确处理有效的APNG数据，
    /// 并返回包含正确帧数、持续时间和图像数据的FMIEKAPNGImage对象。
    ///
    /// - 预期结果：
    ///   - frames.count > 0（至少有一帧）
    ///   - frameCount > 0（帧计数正确）
    ///   - duration > 0（持续时间正确）
    ///
    /// - 注意：使用模拟的APNG测试数据
    /// - 重要：此测试验证了解码器的基本功能正确性
    func testValidAPNGDecoding() throws {
        // 创建有效的APNG测试数据
        let testData = createValidAPNGData()
        
        let image = try decoder.decode(testData)
        
        XCTAssertGreaterThan(image.frames.count, 0)
        XCTAssertGreaterThan(image.frameCount, 0)
        XCTAssertGreaterThan(image.duration, 0)
    }
    
    /// 测试静态PNG解码
    ///
    /// 验证解码器能够正确处理静态PNG数据（单帧），
    /// 并返回正确的帧数和持续时间。
    ///
    /// - 预期结果：
    ///   - frames.count == 1（只有一帧）
    ///   - frameCount == 1（帧计数为1）
    ///   - duration == 0（静态图像持续时间为0）
    ///
    /// - 注意：静态PNG是APNG的特殊情况（单帧）
    /// - 重要：验证了解码器对静态图像的处理能力
    func testStaticAPNGDecoding() throws {
        // 测试静态PNG（单帧）
        let staticData = createStaticPNGData()
        
        let image = try decoder.decode(staticData)
        
        XCTAssertEqual(image.frames.count, 1)
        XCTAssertEqual(image.frameCount, 1)
        XCTAssertEqual(image.duration, 0)
    }
    
    // MARK: - 安全校验测试
    
    /// 测试数据过大错误处理
    ///
    /// 验证当输入数据超过配置的最大数据大小限制时，
    /// 解码器能够正确抛出dataTooLarge错误。
    ///
    /// - 测试步骤：
    ///   1. 设置最大数据大小为1KB
    ///   2. 创建2KB的测试数据
    ///   3. 验证抛出dataTooLarge错误
    ///
    /// - 注意：测试安全限制功能的正确性
    /// - 重要：防止恶意或意外的大数据导致内存问题
    func testDataTooLarge() {
        var config = FMIEKAPNGDecoder.Configuration.default
        config.maxDataSize = 1024 // 1KB限制
        
        let decoder = FMIEKAPNGDecoder(configuration: config)
        let largeData = Data(repeating: 0xFF, count: 2048) // 2KB数据
        
        XCTAssertThrowsError(try decoder.decode(largeData)) { error in
            guard case FMIEKAPNGError.dataTooLarge = error else {
                XCTFail("期望dataTooLarge错误")
                return
            }
        }
    }
    
    /// 测试数据过小错误处理
    ///
    /// 验证当输入数据小于PNG文件签名长度时，
    /// 解码器能够正确抛出dataTooSmall错误。
    ///
    /// - 测试步骤：
    ///   1. 创建小于8字节的数据（PNG签名为8字节）
    ///   2. 验证抛出dataTooSmall错误
    ///
    /// - 注意：PNG签名长度为8字节（0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A）
    /// - 重要：确保输入数据至少包含完整的PNG签名
    func testDataTooSmall() {
        let smallData = Data(repeating: 0x00, count: 4) // 小于PNG签名
        
        XCTAssertThrowsError(try decoder.decode(smallData)) { error in
            guard case FMIEKAPNGError.dataTooSmall = error else {
                XCTFail("期望dataTooSmall错误")
                return
            }
        }
    }
    
    /// 测试无效格式错误处理
    ///
    /// 验证当输入数据不是有效的PNG格式时，
    /// 解码器能够正确抛出invalidFormat错误。
    ///
    /// - 测试步骤：
    ///   1. 创建不包含PNG签名的数据
    ///   2. 验证抛出invalidFormat错误
    ///
    /// - 注意：测试数据为普通文本"not a png"
    /// - 重要：确保解码器能够识别有效的PNG格式
    func testInvalidFormat() {
        let invalidData = Data("not a png".utf8)
        
        XCTAssertThrowsError(try decoder.decode(invalidData)) { error in
            guard case FMIEKAPNGError.invalidFormat = error else {
                XCTFail("期望invalidFormat错误")
                return
            }
        }
    }
    
    /// 测试尺寸过大错误处理
    ///
    /// 验证当输入图像尺寸超过配置的最大尺寸限制时，
    /// 解码器能够正确抛出dimensionsTooLarge错误。
    ///
    /// - 测试步骤：
    ///   1. 设置最大尺寸为100x100
    ///   2. 创建200x200的测试数据
    ///   3. 验证抛出dimensionsTooLarge错误
    ///
    /// - 注意：测试图像尺寸限制功能的正确性
    /// - 重要：防止处理过大图像导致内存问题
    func testDimensionsTooLarge() {
        var config = FMIEKAPNGDecoder.Configuration.default
        config.maxDimensions = CGSize(width: 100, height: 100)
        
        let decoder = FMIEKAPNGDecoder(configuration: config)
        let largeDimensionData = createLargeDimensionAPNGData() // 200x200
        
        XCTAssertThrowsError(try decoder.decode(largeDimensionData)) { error in
            guard case FMIEKAPNGError.dimensionsTooLarge = error else {
                XCTFail("期望dimensionsTooLarge错误")
                return
            }
        }
    }
    
    // MARK: - 策略选择测试
    
    /// 测试APNGKit解码策略
    ///
    /// 验证使用APNGKit策略时，解码器能够正确处理APNG数据。
    ///
    /// - 测试步骤：
    ///   1. 创建APNGKit策略的解码器
    ///   2. 使用有效的APNG测试数据
    ///   3. 验证成功解码且帧数大于0
    ///
    /// - 注意：测试特定解码策略的功能正确性
    /// - 重要：确保APNGKit策略能够正常工作
    func testAPNGKitStrategy() throws {
        let apngKitDecoder = FMIEKAPNGDecoder(strategy: .apngKit)
        let testData = createValidAPNGData()
        
        let image = try apngKitDecoder.decode(testData)
        
        XCTAssertGreaterThan(image.frames.count, 0)
    }
    
    /// 测试ImageIO解码策略
    ///
    /// 验证使用ImageIO策略时，解码器能够正确处理APNG数据。
    /// 需要iOS 14.0+或macOS 11.0+支持。
    ///
    /// - 测试步骤：
    ///   1. 创建ImageIO策略的解码器
    ///   2. 使用有效的APNG测试数据
    ///   3. 验证成功解码且帧数大于0
    ///
    /// - 注意：仅支持iOS 14.0+和macOS 11.0+
    /// - 重要：确保ImageIO策略在支持的平台上能够正常工作
    @available(iOS 14.0, macOS 11.0, *)
    func testImageIOStrategy() throws {
        let imageIODecoder = FMIEKAPNGDecoder(strategy: .imageIO)
        let testData = createValidAPNGData()
        
        let image = try imageIODecoder.decode(testData)
        
        XCTAssertGreaterThan(image.frames.count, 0)
    }
    
    /// 测试自动解码策略
    ///
    /// 验证使用自动策略时，解码器能够自动选择最合适的解码策略
    /// 并正确处理APNG数据。
    ///
    /// - 测试步骤：
    ///   1. 创建自动策略的解码器
    ///   2. 使用有效的APNG测试数据
    ///   3. 验证成功解码且帧数大于0
    ///
    /// - 注意：自动策略会根据平台和支持情况选择最佳策略
    /// - 重要：确保自动策略能够正确选择和使用可用的解码策略
    func testAutomaticStrategy() throws {
        let automaticDecoder = FMIEKAPNGDecoder(strategy: .automatic)
        let testData = createValidAPNGData()
        
        let image = try automaticDecoder.decode(testData)
        
        XCTAssertGreaterThan(image.frames.count, 0)
    }
    
    // MARK: - 性能测试
    
    /// 测试解码性能
    ///
    /// 验证解码器在处理标准APNG数据时的性能表现，
    /// 确保解码速度在可接受范围内。
    ///
    /// - 测试方法：使用XCTest的measure功能进行性能测试
    /// - 预期结果：解码操作应在合理时间内完成
    ///
    /// - 注意：使用标准的APNG测试数据
    /// - 重要：确保解码性能满足实际应用需求
    func testDecodingPerformance() throws {
        let testData = createValidAPNGData()
        
        measure {
            do {
                _ = try decoder.decode(testData)
            } catch {
                XCTFail("解码失败: \(error)")
            }
        }
    }
    
    // MARK: - 辅助方法

    private enum TestImageData {
        static let validAPNGBase64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACGFjVEwAAAACAAAAAPONk3AAAAAaZmNUTAAAAAAAAAABAAAAAQAAAAAAAAAAAAEACgAAWn8w0AAAAA1JREFUeJxj+M/A8B8ABQAB/4mZPR0AAAAaZmNUTAAAAAEAAAABAAAAAQAAAAAAAAAAAAEACgAAwQzaBAAAABFmZEFUAAAAAnicY2Bg+P8fAAMCAf/1e6XXAAAAAElFTkSuQmCC"
        static let staticPNGBase64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=="
        static let largePNGBase64 = "iVBORw0KGgoAAAANSUhEUgAAAMgAAADICAYAAACtWK6eAAACpElEQVR4nO3OMREAIAADMfybBgXM3yEXAznnAl95AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdgWR6AZXkAluUBWJYHYFkegGV5AJblAViWB2BZHoBleQCW5QFYlgdg2AOTFlm6bIxvlgAAAABJRU5ErkJggg=="

        static func decode(_ base64: String) -> Data {
            guard let data = Data(base64Encoded: base64) else {
                preconditionFailure("Invalid base64 test image data")
            }
            return data
        }
    }
    
    /// 创建有效的APNG测试数据
    ///
    /// 生成包含完整结构的APNG数据用于测试。
    ///
    /// - 返回: 包含PNG签名的测试数据
    ///
    private func createValidAPNGData() -> Data {
        return TestImageData.decode(TestImageData.validAPNGBase64)
    }
    
    /// 创建静态PNG测试数据
    ///
    /// 生成静态PNG数据用于测试单帧解码。
    ///
    /// - 返回: 静态PNG测试数据
    ///
    private func createStaticPNGData() -> Data {
        return TestImageData.decode(TestImageData.staticPNGBase64)
    }
    
    /// 创建大尺寸PNG测试数据
    ///
    /// 生成包含大尺寸信息的PNG数据用于测试尺寸限制。
    /// 数据中的IHDR chunk指定图像尺寸为200x200像素。
    ///
    /// - 返回: 大尺寸PNG测试数据（200x200）
    ///
    private func createLargeDimensionAPNGData() -> Data {
        return TestImageData.decode(TestImageData.largePNGBase64)
    }
}
