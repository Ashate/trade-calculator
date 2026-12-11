# 金融计算器 Trade Calculator

Flutter Android 离线计算器。方案 B：仓位 = min(资金×风险率÷止损距离, 资金×杠杆÷入场价)，按设置精度向下取整。盈亏比为收益/风险。仅支持线性合约，数量为标的单位，不是手数。未计手续费、滑点、资金费率和强平风险。

## GitHub 构建
将本目录全部文件（包括隐藏的 .github）提交到 GitHub main 分支。在 Actions → Build Android APK → Run workflow 手动运行，或推送代码自动运行。完成后在 Artifacts 下载 APK 压缩包。推送 v 开头的标签会创建 Release。默认使用 Flutter 模板的调试签名，正式发布前需配置固定签名，否则不同构建可能无法覆盖安装。

## 本地运行
安装 Flutter stable 和 Android SDK。首次在已提交源码的 Git 工作区运行：

```bash
flutter create --platforms=android --org cn.geeklearn --project-name trade_calculator --no-pub .
git restore lib pubspec.yaml test
git clean -f -- test
flutter pub get
flutter test
flutter run
```

CI 自动生成 Android 平台文件。应用设置及历史使用 SharedPreferences JSON 本地存储，未引入 SQLite。历史点击恢复输入及当时设置。默认杠杆 10、盈亏比 2、风险率 10%，仅为示例参数。仓位精度默认 6 位，价格保留计算精度。


CI 固定 Flutter 3.50.3；Material 兼容导入仅对该行抑制弃用提示，其他静态检查保持严格。
