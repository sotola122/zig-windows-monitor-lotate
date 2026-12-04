//! Root of `zig build test-logic`: the pure-logic tests and the conformance
//! tests against the Lean vectors. Builds and runs on any host.

test {
    _ = @import("logic.zig");
    _ = @import("lean_vectors.zig");
}
