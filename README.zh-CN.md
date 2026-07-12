# HDR HEIC Converter

[English README](README.md)

一个原生macOS工具，将Apple Adaptive HDR HEIC/HEIF直接转换为兼容范围更广的Ultra HDR JPEG，无需先通过「照片」App导出。

## 为什么需要它

较新的iPhone照片和macOS HDR截图可以在同一HEIC文件中保存SDR与HDR两种呈现。普通转换器通常只解码SDR呈现。Apple的Core Image虽然能写出HDR JPEG，但它使用的Apple专用Gain Map标记无法被部分非Apple软件识别，而且自动生成的Gain Map可能明显削弱高光强度。

本项目改为分别解码两种呈现，并将准确的像素数据交给Google的`libultrahdr`：

```text
Apple Adaptive HDR HEIC
├── SDR呈现（Display P3 RGBA8）────────┐
└── HDR呈现（线性P3 RGBA16F）─────────┼──> JPEG主图＋全分辨率Gain Map
                                      ├──> Ultra HDR v1 XMP
                                      └──> ISO 21496-1元数据
```

SDR主图仍是普通JPEG。支持HDR的查看器会应用Gain Map；不支持的查看器则显示SDR主图。

## 精度与兼容性

- Gain Map根据实际解码出的SDR像素和线性HDR像素计算，采用原图分辨率和三个颜色通道。
- 选择编码范围时会排除接近纯黑的通道噪声。范围根据线性Display P3亮度自适应计算，并受原图headroom约束，避免少数接近零的像素浪费8-bit Gain Map的大部分精度。
- JPEG画质只控制主图与Gain Map的压缩，既不会提高Gain Map位深，也无法修正错误的增益范围。因此100%画质仍出现色彩分块，并不意味着质量设置没有生效。
- 输出同时写入Chrome和Android识别的Ultra HDR v1标记`hdrgm:Version="1.0"`，以及供新式解码器使用的ISO 21496-1元数据。
- 写出后同时通过`libultrahdr`结构验证和Apple ImageIO HDR重建验证；任意一项失败都不会把文件判定为转换成功。

回归测试使用的白色UI截图保留了`99.9898%`的HDR高光平均亮度。重建后的最大值为`1.5593438`，原HEIC为`1.5593437`。JPEG压缩仍会造成细小的局部像素差异。

在包含大面积平滑渐变的demo图像中，旧版自动范围因黑位离群值覆盖了`20.5`档；自适应范围只覆盖实际有效的`3.84`档，使Gain Map每一级的精度提高约`5.3倍`，HDR平均重建误差同时下降约`28%`。

Chrome还要求HDR显示器和系统HDR模式均已启用。若平台重新压缩、缩放或清理元数据，Gain Map仍可能被删除。

## 系统要求

- macOS 15或更高版本
- Apple Silicon Mac
- 从源码构建时需要Xcode 16或更高版本

当前内置的Ultra HDR静态库只有arm64版本，因此不宣称支持Intel Mac。

## 使用方法

1. 用Xcode打开`HDRHeicConverter/HDRHeicConverter.xcodeproj`。
2. 运行`HDRHeicConverter`scheme。
3. 将HDR `.heic`或`.heif`文件拖入窗口。
4. 点击「转换全部」。

输出默认保存在输入文件旁，文件名为`原文件名_HDR.jpg`。

## 构建

```bash
cd HDRHeicConverter
xcodebuild \
  -project HDRHeicConverter.xcodeproj \
  -scheme HDRHeicConverter \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  build
```

项目已静态内置`libultrahdr`和`libjpeg-turbo`，构建和运行均不依赖Homebrew。

## 转换流程

1. ImageIO通过`kCGImageSourceDecodeToHDR`显式请求HDR呈现，同时兼容旧式辅助Gain Map HEIC与新式Apple TMAP截图。
2. SDR呈现渲染为Display P3 RGBA8；HDR呈现单独渲染为extended-linear Display P3 RGBA16F，并保留EDR headroom。
3. 桥接层测量SDR到HDR之间有意义的亮度范围，排除接近纯黑时的除法噪声，并把受约束的范围交给编码器。
4. `libultrahdr`计算并编码全分辨率三通道Gain Map，不再使用Core Image的JPEG Gain Map自动生成器。
5. 输出必须通过`libultrahdr`的Ultra HDR结构验证，并能被Apple ImageIO以`contentHeadroom > 1`重建。

普通SDR HEIC会被拒绝，不会被伪装成HDR。

## 项目结构

- `HeicGainMapExtractor.swift`：HDR检测与SDR/HDR双呈现解码。
- `JpegGainMapWriter.swift`：像素渲染、Ultra HDR编码与输出验证。
- `UltraHDRBridge.mm`：Swift与`libultrahdr`之间的窄接口。
- `ConversionService.swift`：批量转换协调。
- `archive/python/`：早期Python原型，不再是当前工作流。

## 已知限制

- 输入必须能被macOS解码为`contentHeadroom > 1`的HDR图像。
- 输出使用Display P3 SDR主图与Gain Map。
- 当前内置编码器只支持Apple Silicon。
- 当前Swift工作流不输出EXR。

## 技术依据

- [Android Ultra HDR图像格式](https://developer.android.com/media/platform/hdr-image-format)
- [AOSP libultrahdr](https://android.googlesource.com/platform/external/libultrahdr/)
- [Apple：Use HDR for dynamic image experiences in your app](https://developer.apple.com/videos/play/wwdc2024/10177/)

## 许可证

项目代码采用[MIT许可证](LICENSE)。内置`libultrahdr`与`libjpeg-turbo`的许可证和声明保存在`HDRHeicConverter/Vendor/UltraHDR/`。
