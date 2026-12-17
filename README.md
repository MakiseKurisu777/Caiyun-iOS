# Caiyun-iOS

彩云天气 iOS 客户端的 SwiftUI 前端重构版：不修改官方 App 二进制，而是用全新的 SwiftUI 界面直接调用彩云天气 App 同源接口（wrapper v2.7 综合天气 + realtime、starplucker v3 预警与地理搜索），构建未签名 IPA 供自签安装。

## 功能

- 界面：参考 iOS 官方天气 App 的卡片化设计，动态天空色调背景、自适应深浅色强调色与卡片层级、统一 24pt 卡片圆角与按压反馈，修复 AQI 色带比例与图表可访问性等 UI 细节；自绘 Apple 风格矢量天气图标（逐小时按夜间时段切换日月）与应用图标
- 实况：温度、体感、天气现象、湿度、云量、风速风向、气压、能见度、紫外线、舒适度、降水强度；顶部实况卡片采用紧凑结构（主温度/天气现象/重点提示/紧凑指标格），默认指标去重（不再重复展示体感），支持卡片内自定义指标/曲线
- 顶部展示详细地址（优先系统逆地理编码到区县/街道，失败回退彩云地理接口）
- 日出日落卡片：支持简洁/详细两档样式（默认简洁），简洁显示今日日出/日落/日照时长与进度，详细额外展示未来 3 天，详情页展示未来 15 天
- 未来 2 小时分钟级降水原生滚动曲线与详情页（各时段降水概率、峰值与任意分钟读数）
- 逐小时预报卡片：温度曲线与小时列共用同一个原生横向 ScrollView，同手势平滑滚动、不再抢页面竖滑；可一键显示/隐藏曲线图（卡片菜单或设置），选中时刻读数条与小时列联动，附加字段可自定义
- 逐小时详情页：指标胶囊 + 24/48 小时分段 + 选中时刻 Hero 读数 + 原生滑动曲线 + 视觉化指标卡，支持 120 小时内温度/降水/风速/湿度/气压/能见度/云量/AQI
- 温度趋势双曲线默认 7 天，可横向滑动或一键展开至 15 天，按住查看当日最高最低
- 7 天 / 15 天逐日预报（默认 7 天，可展开 15 天；默认保持紧凑行高，行摘要按需在设置或卡片菜单开启；今天的温度条用白点标出当前温度；点击进入逐日详情页）
- 空气质量（国标/美标 AQI、六项污染物、可拖动 24 小时趋势与空气质量详情页）
- 气象预警：多条预警时单卡自动轮播（可滑动、圆点紧凑指示），点击进入预警详情页
- 生活指数（紫外线、穿衣、舒适度、感冒、洗车）与各指数详情页
- 详情页视觉化：实况详情含今日温度范围条、主要指标图标卡与进度条、空气质量卡；逐日详情含 15 天日期条、15 天统一温标区间条、体感/降水/湿度/风/空气质量/日照时长等视觉卡片
- 设置：主页面精简为“外观与单位 / 首页与卡片 / 关于”，单位与卡片内容分别进入二级页；支持温度/风速/气压/能见度/降水单位、外观、首页模块显隐与拖动排序、实况/逐小时/逐日指标自定义、逐小时详情默认指标、逐小时曲线开关、日出日落卡片样式与一键恢复默认
- 城市管理：独立全屏“切换地址”界面，含返回按钮、搜索框、当前位置与精确地址、我的城市、最近记录（自动保存最近搜索过的地点，可一键清除）、搜索添加（城市优先、地点分组、去重）、切换、左滑重命名/删除、编辑模式拖动排序；长按左上角列表按钮可快速切换已保存城市

## 数据链路

1. `GET https://wrapper.cyapi.cn/v2.7/<token>/<lon>,<lat>/weather?granu=minutely,hourly,daily&alert=true&unit=metric:v2&dailysteps=16&hourlysteps=120&lang=zh_CN` 获取综合天气（不含 realtime）。
2. `GET https://wrapper.cyapi.cn/v2.7/<token>/<lon>,<lat>/realtime` 获取实况，本地与第 1 步结果合并。
3. `GET https://starplucker.cyapi.cn/v3/alert/location?latitude=&longitude=&alert_source=all` 获取本地气象预警；`/v3/geo/reverse` 与 `/v3/geo/place_search` 负责城市名解析与地点搜索。
4. 请求头模拟官方 Android 客户端（`User-Agent: weather/7.65.0 ...`、持久 Device-Id、`App-Name: weather`），token 为公开的客户端常量，不包含任何账号凭据。

设计思路参考 [weaming/caiyun-go](https://github.com/weaming/caiyun-go) 与 [YuanLinStudio/CaiyunWeather](https://github.com/YuanLinStudio/CaiyunWeather)，详见 `THIRD_PARTY_NOTICES.md`。

## 构建

GitHub Actions 在 `xcode-27` runner 上使用 Xcode 27.2 执行 `Scripts/build-ipa.sh`，产出 `Caiyun-<version>-build<n>-unsigned.ipa` 并发布到 Release。

本地手动构建（需 macOS + Xcode 16 及以上）：

```bash
bash Scripts/build-ipa.sh
```

## 版本号

- 当前：`1.7.0`（build `11`），见 `BuildSettings.xcconfig`。
- 规则：修复 +1 第三位，新功能 +1 第二位，build 号每次 +1。

## 许可

本工程代码使用 MIT 许可，第三方署名见 `THIRD_PARTY_NOTICES.md`。