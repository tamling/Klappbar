import Darwin
let h = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
let f = dlsym(h, "SLSSetAppearanceThemeLegacy")
print("dark symbol", f != nil)
if let f { unsafeBitCast(f, to: (@convention(c) (Bool) -> Void).self)(true) }
sleep(1)
