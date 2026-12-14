import XCTest
@testable import SkipBuild

final class TestModuleDependencyTests: XCTestCase {
    func testTestOnlyDependenciesUseTestImplementationNotApi() {
        let commands = SkipstoneCommand.gradleProjectDependencyCommands(
            primaryModuleName: "FoxCoreTests",
            moduleNames: ["FoxCoreTests", "FoxCore", "SkipFoundation", "SkipLib", "SkipUnit", "FoxTestSupport", "FoxTemporary"],
            testOnlyModules: ["SkipUnit", "FoxTestSupport", "FoxTemporary"]
        )
        XCTAssertEqual(commands, [
            "api(project(\":SkipFoundation\"))",
            "api(project(\":SkipLib\"))",
            "testImplementation(project(\":SkipUnit\"))",
            "androidTestImplementation(project(\":SkipUnit\"))",
            "testImplementation(project(\":FoxTestSupport\"))",
            "androidTestImplementation(project(\":FoxTestSupport\"))",
            "testImplementation(project(\":FoxTemporary\"))",
            "androidTestImplementation(project(\":FoxTemporary\"))",
        ])
    }

    func testRegularModuleKeepsApiForAllDependenciesExceptSkipUnit() {
        let commands = SkipstoneCommand.gradleProjectDependencyCommands(
            primaryModuleName: "FoxTestSupport",
            moduleNames: ["FoxTestSupport", "FoxCore", "SkipFoundation", "SkipLib"],
            testOnlyModules: []
        )
        XCTAssertEqual(commands, [
            "api(project(\":FoxCore\"))",
            "api(project(\":SkipFoundation\"))",
            "api(project(\":SkipLib\"))",
        ])
    }
}
