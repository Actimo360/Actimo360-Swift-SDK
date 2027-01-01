#if canImport(os)
import os

private let logger = Logger(subsystem: "Actimo360", category: "Actimo360")
#endif

func logWarning(_ message: String) {
    #if canImport(os)
    logger.warning("\(message, privacy: .public)")
    #else
    print("Actimo360 warning: \(message)")
    #endif
}

func logMessage(_ message: String) {
    #if canImport(os)
    logger.debug("\(message, privacy: .public)")
    #else
    print("Actimo360: \(message)")
    #endif
}
