# 历史样本说明

[English README](README.md)

本目录保存早期Python原型使用的样本与输出，不代表当前Swift应用的测试基准。

## 文件说明

- `sample_heic.heic`：10-bit Display P3 HEIC，但当前ImageIO检测到的`contentHeadroom`为1，不应视为HDR输入。
- `sample_apple_hdr.jpg`：旧式Apple MPF JPEG，第二幅图像由旧Python脚本手工解析。
- `sample_output*.exr`：旧Python流程生成的历史输出。

旧README曾声称`sample_heic.heic`包含完整HDR信息，但系统API与文件元数据均不能支持这一判断。当前应用会拒绝该文件，避免生成名义上是HDR、实际已经丢失动态范围的JPEG。

## 当前应用的测试方法

请使用macOS Tahoe的HDR截图或保留原始HDR信息的iPhone HEIC照片测试当前应用。普通10-bit HEIC不一定是HDR；只有系统以HDR模式解码后`contentHeadroom > 1`的文件才符合当前转换器的输入条件。

完整使用与构建说明见[项目主README](../README.md)。
