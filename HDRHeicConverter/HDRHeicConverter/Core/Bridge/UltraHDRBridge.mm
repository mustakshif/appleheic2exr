#include "UltraHDRBridge.h"
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdocumentation"
#include "ultrahdr_api.h"
#pragma clang diagnostic pop

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

namespace {

void copyError(const char *message, char *destination, size_t capacity) {
    if (destination == nullptr || capacity == 0) return;
    const char *source = message == nullptr ? "Ultra HDR encoding failed" : message;
    std::strncpy(destination, source, capacity - 1);
    destination[capacity - 1] = '\0';
}

bool succeeded(uhdr_error_info_t status, char *errorMessage, size_t errorCapacity) {
    if (status.error_code == UHDR_CODEC_OK) return true;
    copyError(status.has_detail ? status.detail : "Ultra HDR encoder rejected the image", errorMessage,
              errorCapacity);
    return false;
}

float halfToFloat(uint16_t bits) {
    __fp16 value;
    static_assert(sizeof(value) == sizeof(bits));
    std::memcpy(&value, &bits, sizeof(bits));
    return value;
}

float srgbToLinear(float value) {
    return value <= 0.04045f ? value / 12.92f
                             : std::pow((value + 0.055f) / 1.055f, 2.4f);
}

/// Finds the useful luminance-gain range while ignoring near-black division noise.
/// Per-channel extrema are unsuitable here: a channel close to zero can otherwise expand an
/// 8-bit gain map over tens of stops and visibly quantize smooth gradients.
void estimateContentBoost(
    const uint8_t *sdr,
    const uint16_t *hdr,
    size_t pixelCount,
    float contentHeadroom,
    float *minimumBoost,
    float *maximumBoost
) {
    constexpr float p3Red = 0.22897f;
    constexpr float p3Green = 0.69174f;
    constexpr float p3Blue = 0.07929f;
    constexpr float blackThreshold = 1.0f / 1024.0f;

    float observedMinimum = 1.0f;
    float observedMaximum = 1.0f;
    for (size_t pixel = 0; pixel < pixelCount; ++pixel) {
        const size_t offset = pixel * 4;
        const float sdrRed = srgbToLinear(sdr[offset] / 255.0f);
        const float sdrGreen = srgbToLinear(sdr[offset + 1] / 255.0f);
        const float sdrBlue = srgbToLinear(sdr[offset + 2] / 255.0f);
        const float hdrRed = halfToFloat(hdr[offset]);
        const float hdrGreen = halfToFloat(hdr[offset + 1]);
        const float hdrBlue = halfToFloat(hdr[offset + 2]);
        const float sdrLuminance = p3Red * sdrRed + p3Green * sdrGreen + p3Blue * sdrBlue;
        const float hdrLuminance = p3Red * hdrRed + p3Green * hdrGreen + p3Blue * hdrBlue;

        if (sdrLuminance < blackThreshold || hdrLuminance < blackThreshold) continue;
        const float boost = hdrLuminance / sdrLuminance;
        if (!std::isfinite(boost) || boost <= 0) continue;
        observedMinimum = std::min(observedMinimum, boost);
        observedMaximum = std::max(observedMaximum, boost);
    }

    const float safeHeadroom = std::max(contentHeadroom, 1.0f);
    *minimumBoost = std::max(observedMinimum, 1.0f / safeHeadroom);
    *maximumBoost = std::min(observedMaximum, safeHeadroom);
    if (*minimumBoost > *maximumBoost) {
        *minimumBoost = 1.0f;
        *maximumBoost = 1.0f;
    }
}

}  // namespace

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
) {
    if (sdrRGBA8 == nullptr || hdrRGBA16F == nullptr || width == 0 || height == 0 ||
        outputData == nullptr || outputSize == nullptr) {
        copyError("Invalid SDR/HDR image buffers", errorMessage, errorMessageCapacity);
        return 0;
    }

    *outputData = nullptr;
    *outputSize = 0;
    uhdr_codec_private_t *encoder = uhdr_create_encoder();
    if (encoder == nullptr) {
        copyError("Unable to create Ultra HDR encoder", errorMessage, errorMessageCapacity);
        return 0;
    }

    uhdr_raw_image_t sdr = {};
    sdr.fmt = UHDR_IMG_FMT_32bppRGBA8888;
    sdr.cg = UHDR_CG_DISPLAY_P3;
    sdr.ct = UHDR_CT_SRGB;
    sdr.range = UHDR_CR_FULL_RANGE;
    sdr.w = width;
    sdr.h = height;
    sdr.planes[UHDR_PLANE_PACKED] = const_cast<uint8_t *>(sdrRGBA8);
    sdr.stride[UHDR_PLANE_PACKED] = width;

    uhdr_raw_image_t hdr = {};
    hdr.fmt = UHDR_IMG_FMT_64bppRGBAHalfFloat;
    hdr.cg = UHDR_CG_DISPLAY_P3;
    hdr.ct = UHDR_CT_LINEAR;
    hdr.range = UHDR_CR_FULL_RANGE;
    hdr.w = width;
    hdr.h = height;
    hdr.planes[UHDR_PLANE_PACKED] = const_cast<uint16_t *>(hdrRGBA16F);
    hdr.stride[UHDR_PLANE_PACKED] = width;

    const int jpegQuality = std::clamp(quality, 0, 100);
    float minimumBoost = 1.0f;
    float maximumBoost = 1.0f;
    estimateContentBoost(
        sdrRGBA8,
        hdrRGBA16F,
        static_cast<size_t>(width) * height,
        contentHeadroom,
        &minimumBoost,
        &maximumBoost
    );
    const float targetPeakBrightness = std::clamp(203.0f * std::max(contentHeadroom, 1.0f),
                                                  203.0f, 10000.0f);
    bool ok =
        succeeded(uhdr_enc_set_raw_image(encoder, &hdr, UHDR_HDR_IMG), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_raw_image(encoder, &sdr, UHDR_SDR_IMG), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_quality(encoder, jpegQuality, UHDR_BASE_IMG), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_quality(encoder, jpegQuality, UHDR_GAIN_MAP_IMG), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_using_multi_channel_gainmap(encoder, 1), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_gainmap_scale_factor(encoder, 1), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_gainmap_gamma(encoder, 1.0f), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_min_max_content_boost(encoder, minimumBoost, maximumBoost),
                  errorMessage, errorMessageCapacity) &&
        succeeded(uhdr_enc_set_preset(encoder, UHDR_USAGE_BEST_QUALITY), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_enc_set_target_display_peak_brightness(encoder, targetPeakBrightness),
                  errorMessage, errorMessageCapacity) &&
        succeeded(uhdr_enc_set_output_format(encoder, UHDR_CODEC_JPG), errorMessage,
                  errorMessageCapacity) &&
        succeeded(uhdr_encode(encoder), errorMessage, errorMessageCapacity);

    if (ok) {
        uhdr_compressed_image_t *encoded = uhdr_get_encoded_stream(encoder);
        if (encoded == nullptr || encoded->data == nullptr || encoded->data_sz == 0) {
            copyError("Ultra HDR encoder returned no JPEG data", errorMessage, errorMessageCapacity);
            ok = false;
        } else {
            *outputData = static_cast<uint8_t *>(std::malloc(encoded->data_sz));
            if (*outputData == nullptr) {
                copyError("Unable to allocate the encoded JPEG buffer", errorMessage,
                          errorMessageCapacity);
                ok = false;
            } else {
                std::memcpy(*outputData, encoded->data, encoded->data_sz);
                *outputSize = encoded->data_sz;
            }
        }
    }

    uhdr_release_encoder(encoder);
    return ok ? 1 : 0;
}

void UHFreeBuffer(void *buffer) {
    std::free(buffer);
}

int UHIsUltraHDR(const uint8_t *data, size_t size) {
    if (data == nullptr || size == 0 || size > static_cast<size_t>(INT32_MAX)) return 0;
    return is_uhdr_image(const_cast<uint8_t *>(data), static_cast<int>(size));
}
