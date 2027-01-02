# CLAUDE.md — Chill_life

## 關於使用者

- 一律用**繁體中文**回覆，使用者看英文有困難
- 使用者不會寫程式、看不懂語法，程式碼全部由 Claude 撰寫。說明時講「做了什麼、結果如何」，不要要求使用者自己改程式
- 程式碼裡的字串一律用**雙引號** `"`，不用單引號
- 需要 PDF 時使用者會特別說，其他文件用 Markdown

## 專案

- Godot 4 桌面放置遊戲，GDScript，Windows
- 完整設計和開發順序見 `plan.md`，**動工前先讀**。plan.md 寫的是使用者確認過的設計，和它不同的做法要先問使用者
- plan.md 裡標「待確認」「待決定」的項目，做到時先問使用者，不要自己決定
- 場景和節點盡量用程式碼建立，不要讓使用者去編輯器裡拖拉
- 畫面是 480x320，1 個座標等於 1 個像素。素材 `assets/sprites/` 是 1 倍原始尺寸的 PNG，來自專案檔案庫的 `design/water/hires/`，產生圖的程式在 `design/water/hires_src/`
- **不要執行** `python art/make_art.py assets/sprites`：它產生的是舊的 240x160 小圖，會蓋掉現在的圖
- 湖邊背景的圖層（`background*.png`、`data/backdrop_lake.json`）由 `python art/make_backdrop.py <輸出資料夾>` 產生，先輸出到暫存資料夾，看過再複製。檔案庫裡的 `background.png` 是還沒拆圖層的舊版，不要拿來蓋掉
- 其他 4 個場景的背景由 `python art/make_scenes.py <輸出資料夾>` 產生，一樣先輸出到暫存資料夾再複製（圖到 `assets/sprites/`，`backdrop_*.json` 到 `data/`）。極光是 `assets/shaders/aurora.gdshader`。加新場景要在 `data/scenes.json`、`data/fish.json` 和 `map_page.gd` 的 `VIEW_FROM` 都加，`scenes.json` 的 `seabed` 是飼料會落在哪個高度範圍（水底的上緣到下緣）
- 新垃圾的圖由 `python art/make_junk.py <輸出資料夾>` 產生，加新垃圾要在 `data/junk.json` 也加
- 人物是分層圖 `assets/sprites/looks/`，由 `hero_art.gd` 疊起來。來源是檔案庫的 `design/looks/sprites/`，但 `outfit_default_idle.png`、`outfit_default_fish.png` 的左邊袖子邊線在遊戲裡改細過（x=6、y=30–33 改成 f69646），換新圖後要再改一次
- 棧道 `dock*.png`（湖邊、海邊、積雪各一張）和倒影 `dock_mirror.png` 由 `python art/make_dock.py <輸出資料夾>` 產生，位置和斜度改檔案開頭的數字
- 場景裡的人物是縮成 60% 的小人：`hero_body.gd` 用原尺寸（32x48）畫在看不見的小畫布上，`hero.gd` 用 `assets/shaders/shrink.gdshader` 縮小。姿勢、手臂、釣竿的數字都是原尺寸；往上下移動要用 5 的倍數，或在 `hero.gd` 裡移，不然臉會變形。小人的眼睛、嘴巴、眼鏡在 `hero_art.gd` 的 `SMALL_` 開頭，加新嘴型時要一起加
- 躺椅 `lounge_chair.png` 和倒影用的 `lounge_chair_mirror.png` 由 `python art/make_chair.py <輸出資料夾>` 產生，人物躺著的樣子是 `hero_art.gd` 的 `compose_lying()` 用側面圖轉出來、腿另外用程式畫的，不用另外畫
- 餵食器 `feeder_*.png`（5 款各 4 個階段）由 `python art/make_feeder.py <輸出資料夾>` 產生，原圖在 `art/feeder_source/`。檔案庫裡的是有腳和長管子的舊版，不要直接拿來蓋掉
- 改人物動作或類似的小改時，先只用預設服裝做並給使用者看。使用者確認動作後，才一次測試所有服裝，不要每次小改都把所有服裝跑一輪（2027-01-02 使用者決定）
- 岸上多放景物時，`main.gd` 的 `_build_reflection()` 也要放一份，水面才有倒影
- 美術是原創設計，不可照抄參考遊戲的角色或建築

## Godot 執行檔

- 路徑：`D:\Godot_v4.8-stable_win64_console.exe`（4.8 標準版）
- 用 `_console.exe` 結尾的版本，輸出才會顯示在終端機
- 以下指令用 `GODOT` 代表這個路徑

## 指令

```bash
# 剛下載專案、或新增圖片和 class_name 之後，先匯入一次
GODOT --headless --path . --import

# 跑全部邏輯測試（無視窗，結束代碼 0 = 全部通過）。一次只能跑一份，同時跑兩份會搶同一個測試存檔而失敗
GODOT --headless --path . res://tests/test_runner.tscn

# 截圖：跑 5 秒後存圖並關閉（需要畫面，不能加 --headless）
GODOT --path . -- --screenshot=tests/screenshots/main.png --seconds=5

# 截圖前模擬點擊：第 1 秒點人物（hero 也可以換成 fish、magnet 或 house）；或用 秒,x,y（480x320 座標）。可以寫很多個
GODOT --path . -- --screenshot=tests/screenshots/fish.png --click=1,hero --seconds=5

# 加快遊戲時間：加上 --speed=4 就是 4 倍速（只在截圖模式有效），--seconds 和 --click 仍是實際秒數
# 指定一開始的等級和金幣：加上 --level=9 --coins=2000（只在截圖模式有效）

# 指定一開始的場景：加上 --scene=aurora（lake、reef、aurora、ice、abyss，只在截圖模式有效）

# 截圖模式預設不讀檔也不存檔。要測存檔時指定資料夾（一般執行也能用），不要動到使用者真的存檔（user://）
GODOT --path . -- --save-folder=C:/某個暫存資料夾

# 一般執行
GODOT --path .
```

截圖存好後用 Read 讀 PNG，自己看畫面對不對。

## 每個階段完成前的檢查（/verify 時照這份做）

1. 跑**全部**測試，不只新功能的測試。有失敗就修，修完從頭重跑
2. 截圖並親自看過：畫面有沒有破圖、錯位、模糊（應該是清楚的整數倍像素）
3. 故意弄壞它：
   - 刪掉存檔、或把存檔改成亂碼 → 遊戲要能正常開，不可當掉
   - 金幣不足時按升級
   - 魚和垃圾到達上限時
   - 在地圖來回快速切換場景：魚不可變多，正在釣魚時也要正常
   - 切換縮放倍率、切換置頂
   - 從人物、房屋、按鈕上按住拖曳：只移動視窗，不可以觸發點擊（點擊在放開滑鼠時才生效，見 `window_control.gd`）
   - 連續啟動多次，每次都要確認 Windows 視窗真的置頂（含啟動時沒拿到焦點）
   - 關掉再重開：存檔資料還在、視窗位置還在、人物從散步開始
   - 縮小視窗一段時間再打開：魚和倒數有照常進行（需實測確認 Godot 縮小時的行為）
4. 用繁體中文回報：執行了什麼、看到什麼結果、哪些沒測到
5. **沒有實際執行過的，不可以說「通過」**

## 曾經遇到的問題

（之後遇到 bug 記在這裡，並加進上面的第 3 步）

- **置頂偶爾沒生效**：啟動時 Windows 視窗有時沒有真的置頂，但 Godot 仍回報為開啟；這時直接再設一次置頂，Windows 會回報成功卻沒有作用。必須**先取消再重新設定**，見 `scripts/window_control.gd` 的 `set_always_on_top()`。檢查時要看 Windows 視窗的實際狀態（WS_EX_TOPMOST），而且要多啟動幾輪（至少 30 次），次數太少會漏掉
- **按鈕按了沒反應**：介面每格畫面都會更新，按鈕如果先設成 `disabled = true` 再設回 `false`，正在按的動作會被取消。一格內只能設一次。截圖模式的 `--click` 是同一格按下又放開，測不出來，要按住幾格再放開（`tests/test_buttons.gd`）
- **圖鑑的圖被拉寬**：同一個 `TextureRect` 換成比較小的圖時，框會留著原本的大小。換圖時要自己設 `size`，見 `book_page.gd` 的 `_show_picture()`。檢查時要在分頁和場景之間來回切換
- **圖片變成白色方塊**：在 `_draw()` 裡用 `load()` 載入的圖如果沒有存在變數裡，畫完就被釋放。圖要存起來重複使用，見 `scripts/entities/equipment_layer.gd`
