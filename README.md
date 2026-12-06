# BubbleArrival

聊天列表的消息进场动画和「新消息数」角标，给 `UICollectionView` 用。两个文件，没有依赖。

## 它解决什么

常见的做法是新气泡自己淡入，上面那排「啪」地跳上去；或者分段回复时，第二段先动、上一段还没让开，看起来像撞上了。BubbleArrival 的做法是：

- **一条曲线推全部**：新气泡和被它顶上去的旧气泡用同一条曲线、同一个时长一起走，间距全程不变，不会撞。
- **从说话人那侧斜入**（`slide` / `slowSlide`）：对方的从左边、自己的从右边，起点偏移气泡宽度的 1/4，开头 35% 透明度、在前 60% 进度内淡满。
- **中途改目的地不跳**：动画还没走完又来一条（打字中、已读回执、下一段），所有气泡从「眼睛现在看到的位置」接着原来的时间轴走。
- **行高变化也滑**：某一行长高了（回执行、图片尺寸晚到），没有新消息也走同一条曲线，不一帧跳过去。
- 「减少动态效果」打开时直接就位。

| 样式 | 时长 | 说明 |
|---|---|---|
| `.push` | 0.26 s | 只推，不斜不淡 |
| `.slide` | 0.26 s | 推 ＋ 斜入 ＋ 淡入 |
| `.slowSlide` | 0.32 s | 同上，慢一点（默认） |

曲线 `cubic-bezier(0.3, 0.3, 0.4, 1)`。

## 用法

把 `Sources/BubbleArrival/BubbleArrival.swift` 拖进项目，或用 Swift Package Manager。

```swift
let animator = BubbleArrivalAnimator<Message.ID>(collectionView: list) { [weak self] in
    self?.dataSource.itemIdentifier(for: $0)
}
animator.style = .slowSlide

func show(_ messages: [Message], newlyArrived: Set<Message.ID>) {
    let before = animator.capture()                 // ① 改数据之前
    var snap = NSDiffableDataSourceSnapshot<Int, Message.ID>()
    snap.appendSections([0]); snap.appendItems(messages.map(\.id))
    dataSource.apply(snap, animatingDifferences: false)
    list.layoutIfNeeded()
    scrollToBottomWithoutAnimation()                // 贴着最新那条
    animator.animate(from: before,                  // ② 排好之后
                     entering: newlyArrived,
                     side: { id in isMine(id) ? .trailing : .leading },
                     bubbleWidth: { cell, _ in (cell as? BubbleCell)?.bubble.bounds.width })
}

func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { animator.stop() }
```

- `entering` 只放「刚到的」（实时消息、打字中的三个点）。从历史里加载出来的不要放，它们直接出现。
- 只是某行变高、没有新消息时，`entering` 传空集合即可。
- `bubbleWidth` 不传时按 cell 宽度的 60% 估。很窄的气泡（比如打字中的三个点）照实算只偏几个点，看不出斜入，可以给它一个假的宽度。

## 新消息数

往上翻历史的时候来了新消息，「回到最新」按钮右上角显示条数，点它跳到第一条新消息（像 QQ）。

```swift
let unseen = UnseenBelowTracker<Message.ID>()      // 离最新 >300pt 算在看历史
let badge = UnseenBadgeView()                       // 贴在按钮右上角

func scrollViewDidScroll(_ s: UIScrollView) {
    unseen.distanceFromLatest = distanceFromBottom(s)   // 回到 300 以内自动清零
    badge.setCount(unseen.count)
}
// 实时消息到达时（对方的、不是历史翻页）：
unseen.noteArrivals(newIDs)
badge.setCount(unseen.count)
// 点按钮：
if let id = unseen.firstUnseen { scrollToCenter(id) } else { scrollToBottom() }
unseen.clear(); badge.setCount(0)
```

角标出现时从 30% 弹开（弹簧 0.32s）、数字变化时滚动、清零时缩回；超过 99 显示 99+，同时是按钮的无障碍标签。

## English

Arrival motion for chat bubbles in a `UICollectionView`. Every visible cell moves on one shared curve, so a new bubble and the rows it pushes travel together and never collide. Optional slide-in from the speaker's side with a fade (0.35 → 1 within the first 60 %). Mid-flight changes (typing indicator, receipts, the next segment) rebase onto the running timeline from each cell's on-screen position. Height-only changes glide too. Respects Reduce Motion. Call `capture()` before applying your snapshot and `animate(from:entering:side:)` after layout. `UnseenBelowTracker` + `UnseenBadgeView` count messages that arrive while the reader is in history and jump to the first one.

## 致谢

进场的手感是逐帧量 QQ 的消息动画定下来的。列表结构的思路参考过 [ekazaev/ChatLayout](https://github.com/ekazaev/ChatLayout)（MIT），没有使用它的代码。

这套列表的大部分是 Codex 写的，Claude 收尾、拆出来整理成这个包，Celeste 一帧一帧把关手感。

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md)：个人学习、修改、非营利使用都可以，不可商用。商用请先联系我们。

Noncommercial use only. Contact us for commercial licensing.
