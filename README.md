# QRVerifier

An iOS app that scans QR codes and product barcodes (EAN/UPC), verifies them against a public product database, and keeps an offline history of every scan. Built as a take-home assignment for the iOS Developer role at Acviss.

## Quick Start

Requirements:
- Xcode 15 or later
- iOS 17 deployment target
- A physical iPhone (the simulator has no camera feed)

Steps:
1. Open `QRVerifier.xcodeproj` in Xcode.
2. Pick your team under Signing & Capabilities. Bundle id is `com.acviss.QRVerifier`.
3. Build and run on a device.
4. Allow camera access on first launch.
5. Scan any packaged product (e.g. the barcode on a Nutella jar, `3017624010701`) or a QR code.

No API key, no backend, no setup beyond opening the project.

## Project Structure

```
QRVerifier/
├── App/             AppDelegate, SceneDelegate, RootTabBarController
├── Models/          Product, VerificationStatus, APIError, OFF wire types
├── Views/           ScannerViewController, ProductDetailViewController, HistoryViewController
├── ViewModels/      ScannerViewModel
├── Services/        ProductAPIService, QRCaptureViewController
├── Persistence/     PersistenceController, ScanHistoryRepository, QRVerifier.xcdatamodeld
├── Localization/    Strings (centralised UI copy)
└── Resources/       Info.plist
```

## Architecture Decisions

### MVVM with a thin service layer
The view controllers own layout only. The view model owns state and the scan-to-verify flow. Networking and storage sit behind protocols (`ProductAPIServicing`, `ScanHistoryRepositing`) so the view model never knows whether a request is hitting Open Food Facts or a mock.

### State as a discriminated enum
`ScannerViewModel.State` is `idle | loading | success | failure`. The view controller renders off a single Combine sink, and the switch stays exhaustive. This avoids the flag-soup that UIKit screens often collect (isLoading, errorMessage, product).

### @MainActor on the view model
All state mutations happen on the main actor. No manual `DispatchQueue.main.async` inside the view model, and no "published from background thread" warnings.

### Capture wrapped in a child view controller
`QRCaptureViewController` is the AVFoundation camera. It's added as a child of `ScannerViewController` so `viewWillAppear` / `viewWillDisappear` drive session start/stop automatically when a detail VC is pushed or popped.

### Stop before notify
The scanner stops the capture session inside the metadata callback *before* calling the delegate. Otherwise the same code keeps firing 30 times per second while the view model is still working.

### Wire format separate from domain model
`OpenFoodFactsResponse` and `OpenFoodFactsProduct` match the JSON exactly. `Product` is what the rest of the app sees. Mapping lives in one place (`Product.from(response:fallbackCode:)`) so the UI never has to know the upstream quirks (lots of optional fields, empty stubs, `status == 0` vs `product == nil`).

### Verification rule
```
response.status == 1 AND product_name non-empty   →  Genuine
everything else                                    →  Unverified
```
OFF occasionally returns "found but empty" records; downgrading those to Unverified keeps the Genuine verdict meaningful.

### Offline failures aren't persisted; unverified scans are
For an anti-counterfeit workflow, an unverified scan is a real data point (a possible fake). A network blip is not: the user will just try again. So `APIError.offline` doesn't create a history row, but a 404/decoding/5xx does, with the scan marked unverified.

### Core Data with NSFetchedResultsController
The history list updates reactively when a new scan is saved; there is no manual refresh. Predicates are rebuilt whenever the search text or the status segment changes, and the FRC diffs row inserts/deletes/updates into the table.

### AVFoundation directly (no third-party scanner)
About 150 lines of `AVCaptureSession` + `AVCaptureMetadataOutput` cover everything we need. A library would add supply-chain risk for no functional win. The scanner accepts QR plus the common 1D symbologies (`ean13`, `ean8`, `upce`, `code128`, `code39`, `code93`, `pdf417`, `dataMatrix`, `itf14`) so real packaged goods scan out of the box.

### Centralised strings
Every user-facing string lives in `Localization/Strings.swift`. Swapping to `NSLocalizedString` + a String Catalog later is a one-file change.

## Libraries Used

None beyond the standard Apple frameworks:

| Framework | Used for |
|---|---|
| UIKit | All UI, programmatic layout, no storyboards |
| AVFoundation | Camera capture and metadata (QR + barcode) decoding |
| Core Data | Offline scan history via `NSFetchedResultsController` |
| URLSession + async/await | Networking |
| Combine (`@Published`) | ViewModel → ViewController state propagation |
| Foundation | Everything else |

No SPM / CocoaPods / Carthage dependencies. Kingfisher was considered for product images, but a plain `URLSession` data task with `prepareForReuse` cancellation is enough at this scope.

## Limitations

- No unit tests. The architecture is set up for them (protocols at every seam), but they weren't in scope for the time budget. Highest-value first: `ScannerViewModel` state transitions against a stubbed service, and the history repository's predicate building.
- No UI tests either.
- No image caching. Each render fires a new data task.
- No retry / offline queue. A failed verification isn't automatically retried when connectivity returns.
- No iPad-optimised layout. It runs on iPad but at phone size.
- No in-app permission primer before the iOS camera prompt. A pre-prompt usually has better grant rates.
- Open Food Facts is food-focused. For Acviss's real workflow this becomes a one-file swap in `ProductAPIService` thanks to the `ProductAPIServicing` protocol.
- No Core Data migration plan. Fine for version 1, but a real release would need a versioned model.
- English-only today. Strings are centralised (so localisation is ready), but no `.strings` / String Catalog files are shipped yet.
- No in-app torch toggle for low-light scanning.

## Improvements With More Time

Short term (hours):
- Unit tests for `ScannerViewModel`, `ScanHistoryRepository`, and `ProductAPIService` (with a `URLProtocol` stub).
- UI test covering scan → detail → history → delete.
- Torch toggle via `AVCaptureDevice.torchMode`.
- Pre-permission primer screen.
- Retry button on the failure card in addition to "Scan again".

Medium term (days):
- Migrate Core Data to SwiftData once dropping iOS 16 is realistic.
- Offline queue with `NWPathMonitor`: replay failed verifications when connectivity returns.
- Server-side signed payloads so tampered QR codes can be detected even when offline.
- Group the history screen by day (Today, Yesterday, This Week).
- CSV export of the history for field agents.
- Full image caching and prefetch on the history list.

Longer term:
- Deep links that open straight to a product detail view.
- App Clip for one-shot verification without a full install.
- Opt-in geotagging to surface geographic clusters of unverified scans.
- Analytics: genuine vs unverified rate over time, per-brand breakdown.

## Test Barcodes

Real packaged goods that resolve against Open Food Facts:

- `3017624010701` — Nutella (Ferrero)
- `5449000000996` — Coca-Cola
- `8001505005707` — San Pellegrino
- `3274080005003` — Evian

Anything else (a random URL QR, for example) will come back as Unverified, which is the correct behaviour.

## File Reference

| File | Responsibility |
|---|---|
| `AppDelegate.swift` | Entry point, owns the Core Data stack |
| `SceneDelegate.swift` | Installs the root tab controller on the window |
| `RootTabBarController.swift` | Scan + History tabs |
| `Product.swift` | Domain model, OFF wire types, mapping |
| `ScanResult.swift` | `APIError` enum |
| `ProductAPIService.swift` | Open Food Facts networking |
| `QRCaptureViewController.swift` | AVFoundation camera with delegate |
| `PersistenceController.swift` | Core Data stack (shared + in-memory preview) |
| `ScanHistoryRepository.swift` | Save / fetch / filter / delete |
| `ScannerViewModel.swift` | Debounce, verify, persist, publish state |
| `ScannerViewController.swift` | Camera preview, reticle, state card |
| `ProductDetailViewController.swift` | Full product details + Nutri-Score pill |
| `HistoryViewController.swift` | Searchable / filterable list driven by NSFetchedResultsController |
| `Strings.swift` | Central table of every user-facing string |

