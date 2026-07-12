#ifndef UltraHDRBridge_h
#define UltraHDRBridge_h

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Encodes matching Display P3 SDR RGBA8 and linear Display P3 HDR RGBA16F images.
/// The returned JPEG contains both Ultra HDR v1 XMP and ISO 21496-1 metadata.
int UHEncodeJPEG(
    const uint8_t *sdrRGBA8,
    const uint16_t *hdrRGBA16F,
    uint32_t width,
    uint32_t height,
    float contentHeadroom,
    int quality,
    uint8_t **outputData,
    size_t *outputSize,
    char *errorMessage,
    size_t errorMessageCapacity
);

void UHFreeBuffer(void *buffer);
int UHIsUltraHDR(const uint8_t *data, size_t size);

#ifdef __cplusplus
}
#endif

#endif
