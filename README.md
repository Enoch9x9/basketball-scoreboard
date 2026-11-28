# 篮球计分器 · Basketball Scoreboard

一个单文件网页做的篮球计分器，手机、平板都能用，完全离线；同一个页面也可以打包成 Android App。

![演示动图](media/demo.gif)

> 演示视频：[media/demo.mp4](media/demo.mp4)（15 秒，带背景音乐）

## 两种模式

**简明模式**（默认）：只管比分。
- `+1 / +2 / +3` 加分，`−1` 改手误
- 球队犯规单独计
- 计时：开始 / 暂停 / 清零，最后 30 秒变红闪烁，归零响提示音
- 节次：`第 n 节` / `加时 n`

**详细模式**：记到每个球员。
- 每名球员一张卡：`+1`（罚球命中）、`+2`、`+3`、`↺` 撤销上一次
- 点 `≡` 展开七项：罚中、罚丢、2分、3分、抢断、失误、犯规
- 罚球出手数 = 罚中 + 罚丢，自动算
- 队犯 = 球员犯规合计
- 对手只记总分，保留 `−1 / +1 / +2 / +3`

## 小节分数线（累计制）

在设置里填一个分数线，比如 30：比赛就按 **30 / 60 / 90 / 120** 分切节，到线自动进下一节，计时归零并响提示音。填 0 关闭。

## 自动存档

- **四节时间走完**，或
- **累计比分跨过终场线**（分数线 × 常规节数）

满足任一条就自动存一场：该场比分、球员数据、每一次得分的时间点都会记下来，历史记录里能看到跨场次走势曲线和单场分数变化。结束后按钮变「已结束」，防止误开表；点节次 `+` 进加时可以继续打，最终会更新同一条记录，不会多出重复场次。

## 直接用

双击 `index.html` 就行，不需要服务器、不需要联网。

手机上：把文件传过去，用浏览器打开（Chrome / Edge / 任意现代浏览器，Android 7+ 的 WebView 也行）。

数据存在浏览器的 `localStorage` 里。换浏览器、清缓存会丢，要长期留档建议用 App 版本。

## Android App

`release/basketball-scoreboard.apk` —— 37 KB，Android 7.0+，自签名。

装的时候允许一次「未知来源应用」。装好后桌面有独立图标，打开全屏无地址栏，屏幕常亮，点按有震动反馈。

## 自己打包 App

需要 JDK 17、Android build-tools 34、platform android-34，然后：

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1 -Python <python路径>
```

`app/` 是 WebView 壳的源码（一个 Activity，加载 `assets/index.html`），`tools/` 是图标生成和 APK 重打包脚本。构建脚本不用 Gradle，直接走 aapt2 → javac → d8 → zipalign → apksigner。

## 已知边界

- 数据只在本地，没有云同步、没有导出（要的话可以加 CSV）
- iOS 上「全屏」按钮无效（Safari 限制），用「添加到主屏幕」代替；本项目主要为 Android 设计
- 切换模式时，若简明模式已记分而详细模式球员数据为 0，这部分分数会显示成「未分配 N 分」，点那行小字可清零

## 许可

代码以 MIT 许可发布，见 [LICENSE](LICENSE)。

演示视频背景音乐：*Carefree* — Kevin MacLeod ([incompetech.com](https://incompetech.com))，CC BY 4.0。
