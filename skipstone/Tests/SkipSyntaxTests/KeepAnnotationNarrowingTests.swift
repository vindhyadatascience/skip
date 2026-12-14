import XCTest
@testable import SkipSyntax

final class KeepAnnotationNarrowingTests: XCTestCase {
    private func rawTranspile(supportingSwift: String? = nil, swift swiftSource: String) async throws -> String {
        var files: [Source.FilePath] = []
        if let supportingSwift {
            let supportFile = try tmpFile(named: "Support.swift", contents: supportingSwift)
            files.append(Source.FilePath(path: supportFile.absoluteURL.path))
        }
        let mainFile = try tmpFile(named: "KeepNarrowing.swift", contents: swiftSource)
        files.append(Source.FilePath(path: mainFile.absoluteURL.path))

        let codebaseInfo = CodebaseInfo()
        let tp = Transpiler(
            transpileFiles: files,
            bridgeFiles: [],
            autoBridge: .none,
            codebaseInfo: codebaseInfo,
            transformers: builtinKotlinTransformers()
        )
        var mainOutput = ""
        try await tp.transpile { transpilation in
            if transpilation.output.file.name == "KeepNarrowing.kt" {
                mainOutput = transpilation.output.content
            }
        }
        return mainOutput
    }

    func testPlainTypesOmitKeepOnCompanions() async throws {
        let kotlin = try await rawTranspile(swift: """
        public struct PlainValue {
            public let x: Int
            public static func make() -> PlainValue { PlainValue(x: 1) }
        }
        public final class PlainFinalClass {
            public static let version = 1
        }
        open class PlainOpenClass {
            public static func helper() -> Int { 2 }
        }
        public enum PlainEnum {
            case a, b
            public static let first = PlainEnum.a
        }
        """)
        XCTAssertFalse(
            kotlin.contains(KotlinClassDeclaration.keepAnnotation),
            "Ordinary non-reflective types must not emit @androidx.annotation.Keep:\n\(kotlin)"
        )
    }

    func testReflectiveCompanionsKeepClassAndCompanion() async throws {
        let support = """
        protocol Decodable {}
        protocol CaseIterable {}
        protocol EnvironmentKey {
            associatedtype Value
            static var defaultValue: Value { get }
        }
        protocol PreferenceKey {
            associatedtype Value
            static var defaultValue: Value { get }
        }
        """
        let kotlin = try await rawTranspile(supportingSwift: support, swift: """
        public struct DecodedModel: Decodable {
            public let id: String
        }
        public enum EnumCases: CaseIterable {
            case one, two
        }
        public struct CustomEnvKey: EnvironmentKey {
            public static let defaultValue: Int = 42
        }
        public struct CustomPrefKey: PreferenceKey {
            public static let defaultValue: Int = 7
        }
        public protocol FactoryProtocol {
            static func create() -> Self
        }
        public struct ProtocolFactory: FactoryProtocol {
            public static func create() -> ProtocolFactory { ProtocolFactory() }
        }
        """)
        let lines = kotlin.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        func hasKeepBefore(_ token: String) -> Bool {
            guard let idx = lines.firstIndex(where: { $0.contains(token) }), idx > 0 else {
                return false
            }
            return lines[idx - 1].trimmingCharacters(in: .whitespaces) == KotlinClassDeclaration.keepAnnotation
        }

        XCTAssertTrue(hasKeepBefore("class DecodedModel:"), "Decodable class must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("companion object: DecodableCompanion<DecodedModel>"), "Decodable companion must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("enum class EnumCases:"), "CaseIterable enum must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("companion object: CaseIterableCompanion<EnumCases>"), "CaseIterable companion must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("class CustomEnvKey:"), "EnvironmentKey class must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("companion object: EnvironmentKeyCompanion<Int>"), "EnvironmentKey companion must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("class CustomPrefKey:"), "PreferenceKey class must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("companion object: PreferenceKeyCompanion<Int>"), "PreferenceKey companion must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("class ProtocolFactory:"), "Protocol-companion class must carry @Keep:\n\(kotlin)")
        XCTAssertTrue(hasKeepBefore("companion object: FactoryProtocolCompanion"), "Protocol companion must carry @Keep:\n\(kotlin)")
    }
}
