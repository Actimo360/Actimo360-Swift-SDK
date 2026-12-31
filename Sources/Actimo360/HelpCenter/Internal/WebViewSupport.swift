/// The Help Center needs the web engine of iOS 16.4, which matches Chrome 111 on Android.
func isWebViewSupported() -> Bool {
    if #available(iOS 16.4, macOS 13.3, *) { true } else { false }
}
