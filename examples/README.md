# Historical samples

[中文说明](README.zh-CN.md)

This directory contains samples and outputs from the early Python prototypes. They are not the test baseline for the current Swift application.

## Files

- `sample_heic.heic`: a 10-bit Display P3 HEIC. Current Image I/O decoding reports `contentHeadroom == 1`, so it is not considered an HDR input.
- `sample_apple_hdr.jpg`: an older Apple MPF JPEG whose second image was extracted manually by the legacy Python script.
- `sample_output*.exr`: historical outputs from the old Python workflow.

The previous README claimed that `sample_heic.heic` contained complete HDR information, but the system API and file metadata do not support that claim. The current application rejects this file rather than generating a JPEG that is nominally HDR but has no recoverable dynamic range.

Use an HDR screenshot from macOS Tahoe or an original HDR iPhone HEIC when testing the current application. See the [project README](../README.md) for usage and build instructions.
