// intel_tex_2 bundles a C++ ASTC encoder but omits its runtime on Linux.
// Link it for the target, including when cross-compiling the pack builder.
fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("linux") {
        println!("cargo:rustc-link-lib=stdc++");
    }
}
