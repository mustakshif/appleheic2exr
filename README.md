# HDR HEIC Converter

[中文说明](README.zh-CN.md)

A native macOS utility that converts Apple Adaptive HDR HEIC/HEIF images directly to broadly compatible Ultra HDR JPEGs. No Photos.app export step is required.

## Why this exists

Recent iPhone photos and macOS HDR screenshots can store SDR and HDR renditions in one HEIC file. Conventional converters usually decode only the SDR rendition. Apple's Core Image JPEG writer can preserve HDR, but its Apple-specific gain-map signaling is not consistently recognized by non-Apple software, and its generated gain map can materially reduce highlight intensity.

This project instead decodes both renditions and gives their exact pixels to Google's `libultrahdr`:

```text
Apple Adaptive HDR HEIC
├── SDR rendition (Display P3 RGBA8) ─────┐
└── HDR rendition (linear P3 RGBA16F) ────┼──> JPEG base + full-resolution gain map
                                          ├──> Ultra HDR v1 XMP
                                          └──> ISO 21496-1 metadata
```

The SDR base remains an ordinary JPEG. Compatible HDR viewers apply the gain map; other viewers display the SDR base.

## Accuracy and compatibility

- The gain map is calculated from the decoded SDR and linear HDR pixels, at full image resolution and with three color channels.
- Near-black channel noise is excluded when selecting the encoded gain range. The range is derived from linear Display P3 luminance and bounded by the source headroom, preventing a few almost-zero pixels from wasting most of the 8-bit gain-map precision.
- JPEG quality controls base/gain-map compression only. It does not increase gain-map bit depth or repair a poorly selected gain range.
- Output includes the Ultra HDR v1 `hdrgm:Version="1.0"` signaling used by Chrome and Android, plus ISO 21496-1 metadata for newer decoders.
- Output is also decoded by Apple Image I/O before the conversion is accepted, so both the cross-platform Ultra HDR structure and Apple HDR reconstruction must validate.

The white UI screenshot used during regression testing retained `99.9898%` of mean HDR highlight luminance. Its reconstructed maximum was `1.5593438`, compared with `1.5593437` in the source HEIC. JPEG compression still introduces small local pixel differences.

On the gradient-heavy demo image, the previous automatic range covered `20.5` stops because of black-level outliers. The adaptive range covers the useful `3.84` stops instead, making each gain-map code approximately `5.3×` finer while reducing mean HDR reconstruction error by about `28%`.

Chrome must be running on an HDR-capable display with operating-system HDR enabled. Software that recompresses, resizes, or strips metadata can remove the gain map.

## Requirements

- macOS 15 or later
- Apple Silicon Mac
- Xcode 16 or later when building from source

The bundled Ultra HDR static library is currently arm64-only. Intel is deliberately not advertised as supported.

## Usage

1. Open `HDRHeicConverter/HDRHeicConverter.xcodeproj`.
2. Run the `HDRHeicConverter` scheme.
3. Drop HDR `.heic` or `.heif` files into the window.
4. Click **Convert All**.

Outputs are saved next to their inputs as `original-name_HDR.jpg` by default.

## Build

```bash
cd HDRHeicConverter
xcodebuild \
  -project HDRHeicConverter.xcodeproj \
  -scheme HDRHeicConverter \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  build
```

`libultrahdr` and `libjpeg-turbo` are statically bundled; Homebrew is not required to build or run the checked-in project.

## Conversion pipeline

1. Image I/O explicitly requests the HDR rendition with `kCGImageSourceDecodeToHDR`. This handles both older auxiliary gain-map HEIC files and newer TMAP-based Apple screenshots.
2. The SDR rendition is rendered as Display P3 RGBA8. The HDR rendition is rendered separately as extended-linear Display P3 RGBA16F while preserving EDR headroom.
3. The bridge measures the meaningful SDR-to-HDR luminance range, excludes near-black division noise, and passes that bounded range to `libultrahdr`.
4. `libultrahdr` computes and encodes a full-resolution, three-channel gain map without Core Image's automatic JPEG gain-map generator.
5. The output must pass `libultrahdr` structural validation and Apple Image I/O HDR decoding with `contentHeadroom > 1`.

Ordinary SDR HEIC files are rejected rather than being mislabeled as HDR.

## Project structure

- `HeicGainMapExtractor.swift`: HDR detection and dual-rendition decoding.
- `JpegGainMapWriter.swift`: pixel rendering, Ultra HDR encoding, and verification.
- `UltraHDRBridge.mm`: narrow C bridge between Swift and `libultrahdr`.
- `ConversionService.swift`: batch conversion coordination.
- `archive/python/`: historical Python prototypes; not the current workflow.

## Limitations

- Input must be decodable by macOS with `contentHeadroom > 1`.
- Output uses a Display P3 SDR base and gain map.
- The current bundled encoder supports Apple Silicon only.
- EXR output is not part of the current Swift workflow.

## Technical references

- [Android Ultra HDR image format](https://developer.android.com/media/platform/hdr-image-format)
- [AOSP libultrahdr](https://android.googlesource.com/platform/external/libultrahdr/)
- [Apple: Use HDR for dynamic image experiences in your app](https://developer.apple.com/videos/play/wwdc2024/10177/)

## License

Project code is available under the [MIT License](LICENSE). The bundled `libultrahdr` and `libjpeg-turbo` notices are preserved in `HDRHeicConverter/Vendor/UltraHDR/`.
