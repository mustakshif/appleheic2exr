# AGENTS.md - appleheic2exr (HDRHeicConverter)

## OVERVIEW
Swift/SwiftUI macOS application for converting HEIC HDR images to JPEG with Gain Map. Leverages Core Image to extract auxiliary HDR data and embed it into standard JPEG files.

## STRUCTURE
```
HDRHeicConverter/
├── App/                # App entry point
├── Core/
│   ├── Models/         # Data structures (ExportSettings, GainMapMetadata)
│   ├── Services/       # Business logic (Conversion, Extraction, Writing)
│   └── Utilities/      # Helper functions
└── UI/
    ├── ViewModels/     # State management (ConversionViewModel)
    └── Views/          # SwiftUI components and screens
```

## WHERE TO LOOK
- `ConversionService.swift`: Primary actor coordinating extraction and writing. Handles batch processing via `AsyncStream`.
- `HeicGainMapExtractor.swift`: Logic for extracting `kCIImageAuxiliaryHDRGainMap` and parsing HDR metadata from HEIC.
- `ConversionViewModel.swift`: `@Observable` class managing the conversion queue, progress, and UI state.
- `JpegGainMapWriter.swift`: Renders SDR/HDR pixel buffers and writes cross-platform Ultra HDR JPEGs.
- `UltraHDRBridge.mm`: Narrow bridge to the statically bundled `libultrahdr` encoder.

## CONVENTIONS
- **Thread Safety**: Use `actor` for services involving heavy I/O or stateful processing (e.g., `ConversionService`).
- **Early Returns**: Use `guard` statements to handle invalid inputs or error conditions early.
- **Asynchrony**: Prefer `async/await` and `Task` for asynchronous operations.
- **Modern SwiftUI**: Use `@Observable` for view models (requires macOS 14+).
- **HDR detection**: Use `kCGImageSourceDecodeToHDR` and require `contentHeadroom > 1`; TMAP inputs may not expose a conventional auxiliary gain-map item.
- **Gain maps**: Keep SDR in Display P3 RGBA8 and HDR in extended-linear Display P3 RGBA16F. Never pass gamma-encoded HDR pixels to `libultrahdr` as linear data.
- **Gain-map range**: Do not let per-channel near-zero ratios choose metadata extrema. Estimate the useful range from linear Display P3 luminance above the black threshold and bound it by source headroom; otherwise an 8-bit map visibly bands smooth gradients even at JPEG quality 100.
- **Compatibility**: Output must pass both `is_uhdr_image()` and Apple Image I/O HDR reconstruction. Apple-only MPF metadata is not sufficient for Chrome compatibility.

## ANTI-PATTERNS
- **Main Thread Bloat**: Never perform image extraction or writing on the main thread. Always route through `ConversionService`.
- **Force Unwrapping**: Avoid `!` with URLs, images, or metadata. Use `guard let` or `if let`.
- **Direct UI State Mutation**: Do not mutate `ConversionViewModel` state directly from background tasks; ensure `@Observable` updates are handled correctly.
- **Synchronous I/O**: Avoid `Data(contentsOf:)` for large images; use `CIImage(contentsOf:)` or similar async-friendly APIs.
