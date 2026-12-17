# Caiyun-iOS

彩云天气 iOS 客户端的 SwiftUI 前端重构版：不修改官方 App 二进制，而是用全新的 SwiftUI 界面调用彩云天气 H5 同源匿名数据接口（v2.5 综合天气），构建未签名 IPA 供自签安装。

## 功能

- 实况：温度、体感、天气现象、最高/最低温、湿度、风速风向、气压、能见度、紫外线
- 未来 2 小时分钟级降水曲线与各时段降水概率
- 24 小时逐小时预报（温度、天气图标、降水量）
- 15 天逐日预报（高低温区间条、可展开详情：降水、湿度、风、AQI、日出日落）
- 空气质量（国标 AQI、美标 AQI、六项污染物）
- 气象预警卡片
- 生活指数（紫外线、穿衣、舒适度、感冒、洗车）
- 城市管理：定位、热门城市与 MapKit 城市搜索、多城市切换、本地缓存

## 数据链路

1. `GET https://h5.caiyunapp.com/h5` 取 `ticket` Cookie（UA 固定）。
2. `POST https://h5.caiyunapp.com/api/`，携带同一 UA、`ticket` Cookie 与同源 Referer，转发 `https://api.caiyunapp.com/v2.5/<t2.5>/<lng>,<lat>/weather?...`。
3. 解析 v2.5 综合天气响应；401 时自动换票重试一次。

设计思路参考 [weaming/caiyun-go](https://github.com/weaming/caiyun-go) 与 [YuanLinStudio/CaiyunWeather](https://github.com/YuanLinStudio/CaiyunWeather)，详见 `THIRD_PARTY_NOTICES.md`。

## 构建

GitHub Actions 在 `macos-15` 上执行 `Scripts/build-ipa.sh`，产出 `Caiyun-<version>-build<n>-unsigned.ipa` 并发布到 Release。

本地手动构建（需 macOS + Xcode 16 及以上）：

```bash
bash Scripts/build-ipa.sh
```

## 版本号

- 当前：`1.0.0`（build `1`），见 `BuildSettings.xcconfig`。
- 规则：修复 +1 第三位，新功能 +1 第二位，build 号每次 +1。

## 许可

本工程代码使用 MIT 许可，第三方署名见 `THIRD_PARTY_NOTICES.md`。