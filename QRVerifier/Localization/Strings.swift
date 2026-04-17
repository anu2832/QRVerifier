import Foundation

enum Strings {

    enum App {
        static let defaultSceneConfiguration = "Default Configuration"
    }

    enum Tabs {
        static let scan    = "Scan"
        static let history = "History"
    }

    enum Common {
        static let unknownProduct = "Unknown product"
        static let unknownError   = "Unknown error"
        static let cancel         = "Cancel"
    }

    enum Status {
        static let genuine    = "Genuine"
        static let unverified = "Unverified"
    }

    enum Scanner {
        static let title                  = "Scan"
        static let cameraLabel            = "Camera viewfinder"
        static let cameraHint             = "Point the camera at a QR code to scan it"
        static let reticleHint            = "Align QR inside the frame"
        static let verifying              = "Verifying…"
        static let verificationFailed     = "Verification failed"
        static let scanAgain              = "Scan again"

        static func codePrefix(_ code: String) -> String {
            "Code: \(code)"
        }

        static func verifyingCodeAccessibility(_ code: String) -> String {
            "Verifying code \(code)"
        }

        static func successCardAccessibility(status: String,
                                             name: String) -> String {
            "\(status). \(name). Tap for details."
        }
    }

    enum Camera {
        static let unavailable         = "Camera unavailable on this device."
        static let scannerInitFailed   = "Scanner could not be initialized."
        static let permissionDenied    = "Camera permission denied."
        static let permissionEnableInSettings =
            "Camera permission denied. Enable it in Settings."
        static let unknownAuthState    = "Unknown camera permission state."
    }

    enum Detail {
        static let title              = "Product"
        static let genuineDescription = "This product matches our records."
        static let unverifiedDescription =
            "This product could not be verified against the database."
        static let brand        = "Brand"
        static let category     = "Category"
        static let quantity     = "Quantity"
        static let nutriScore   = "Nutri-Score"
        static let code         = "Code"
        static let ingredients  = "Ingredients"
        static let scanAnother  = "Scan another"

        static func statusAccessibility(_ status: String) -> String {
            "Status: \(status)"
        }
    }

    enum History {
        static let title              = "History"
        static let searchPlaceholder  = "Search code, product, brand"
        static let clearAllAccessibility = "Clear all history"
        static let clearConfirmTitle  = "Clear all scan history?"
        static let clearAll           = "Clear All"

        static let filterAll          = "All"
        static let filterGenuine      = "Genuine"
        static let filterUnverified   = "Unverified"

        static let emptyTitle         = "No scans yet"
        static let emptyMessage       =
            "Scanned codes will appear here and stay available offline."
        static let noResultsTitle     = "No Results"
        static let noResultsFilter    = "No scans match the selected filter."

        static func noResultsSearch(_ query: String) -> String {
            "No scans match \"\(query)\"."
        }

        static func rowAccessibility(status: String,
                                     name: String,
                                     scannedAt: String) -> String {
            "\(status). \(name). Scanned \(scannedAt)."
        }
    }

    enum Errors {
        static let invalidURL      = "The request URL was invalid."
        static let invalidCode     = "The scanned code was empty."
        static let notFound        = "No product matches this code."
        static let decodingFailed  = "The server response couldn't be read."
        static let offline         = "You're offline. Connect and try again."
        static let nonHTTPResponse = "Non-HTTP response"

        static func server(status: Int) -> String {
            "Server error (\(status)). Try again later."
        }

        static func unexpectedStatus(_ status: Int) -> String {
            "Unexpected status \(status)"
        }
    }
}
