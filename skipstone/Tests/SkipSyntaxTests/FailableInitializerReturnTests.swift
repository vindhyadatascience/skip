import XCTest

/// A failable initializer's result in a context that requires the non-optional type (only valid in
/// Skip-only source, such as skip-foundation's `httpURLResponse(from:with:)`) is emitted as the plain
/// Kotlin constructor, which throws on failure, as `T(...)!` is. Optional contexts keep `null`.
final class FailableInitializerReturnTests: XCTestCase {
    func testFailableInitializerReturnedAsNonOptional() async throws {
        try await check(swift: """
        class C {
            init?(param: Int) {
            }
        }
        func h() -> C {
            return C(param: 0)
        }
        func k(_ value: Int) -> C {
            let c: C = C(param: value)
            return c
        }
        """, kotlin: """
        internal open class C {
            internal constructor(param: Int) {
            }
        }
        internal fun h(): C = C(param = 0)
        internal fun k(value: Int): C {
            val c: C = C(param = value)
            return c
        }
        """)
    }

    /// The skip-foundation shape: an argument whose type is unknown still matches the failable
    /// initializer, so the call is typed `C?`; the non-optional return still gets the plain call.
    func testFailableInitializerWithUnknownArgumentReturnedAsNonOptional() async throws {
        try await check(swift: """
        class B {
            init(url: String, mimeType: String?) {
            }
        }
        class C : B {
            override init(url: String, mimeType: String?) {
                super.init(url: url, mimeType: mimeType)
            }
            init?(url: String, statusCode: Int, headerFields: [String: String]?) {
                super.init(url: url, mimeType: nil)
            }
        }
        func h(response: Response, url: String) -> C {
            let headers = response.headers
            return C(url: url, statusCode: 200, headerFields: headers)
        }
        """, kotlin: """
        internal open class B {
            internal constructor(url: String, mimeType: String?) {
            }
        }
        internal open class C: B {
            internal constructor(url: String, mimeType: String?): super(url = url, mimeType = mimeType) {
            }
            internal constructor(url: String, statusCode: Int, headerFields: Dictionary<String, String>?): super(url = url, mimeType = null) {
            }
        }
        internal fun h(response: Response, url: String): C {
            val headers = response.headers.sref()
            return C(url = url, statusCode = 200, headerFields = headers)
        }
        """)
    }

    /// Negative controls: every context that accepts `C?` still maps failure to `null`.
    func testOptionalContextsKeepNullOnFailure() async throws {
        try await check(swift: """
        class C {
            init?(param: Int) {
            }
        }
        func a() -> C? {
            return C(param: 0)
        }
        func b(_ fallback: C) -> C {
            return C(param: 0) ?? fallback
        }
        func c() -> Bool {
            if let x = C(param: 0) {
                return true
            }
            return false
        }
        func d() {
            let y: C? = C(param: 0)
        }
        """, kotlin: """
        internal open class C {
            internal constructor(param: Int) {
            }
        }
        internal fun a(): C? = (try { C(param = 0) } catch (_: NullReturnException) { null })
        internal fun b(fallback: C): C = (try { C(param = 0) } catch (_: NullReturnException) { null }) ?: fallback
        internal fun c(): Boolean {
            (try { C(param = 0) } catch (_: NullReturnException) { null })?.let { x ->
                return true
            }
            return false
        }
        internal fun d() {
            val y: C? = (try { C(param = 0) } catch (_: NullReturnException) { null })
        }
        """)
    }
}
