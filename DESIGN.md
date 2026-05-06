# 設計筆記

這份文件記錄這個 model 為什麼長現在這樣——做過的取捨、撞過的牆、丟掉的概念、留下的問題。閱讀順序大致按照思考發生的順序。

---

## 起點：菜譜適合 move semantics

一顆洋蔥切丁之後，那顆完整的洋蔥就不存在了。Linear types 描述的正是這種「資源被消耗一次就不能再用」的結構：ownership 轉移、原 binding 失效、資源不能憑空複製只能被消耗或借用。

幾個自然的對應：

- 切配是一連串 transformation，每步 consume 前一狀態產生新狀態
- 「取一半留用」對應 split / mutable borrow
- 廚房裡沒有 `Clone`——這正是 move semantics 比 GC 語言更貼近物理現實的地方
- `Drop` 對應爛掉的食材、過期的高湯

從這個觀察出發，原本的問題是「怎麼用語言模擬菜譜」，後來收斂到「每一步產出的物件是什麼樣的」——最終成品的 type 應該包含整個流程信息，是一個層層疊加的結構。

---

## type-as-history：對應到工業界已有概念

每個操作不是把 type 替換成新 type，而是在原 type 上累積 delta。最終成品的 type 等同於產生它的 derivation tree。

這在多個領域被獨立發現過：

- **Refinement types / dependent types**：每個操作在 type 上累積 predicate 或 index
- **Effect systems**：每個操作除了 transform value 還在 type 上累積 effect
- **Linear logic 的 proof terms**：Curry-Howard 視角下「菜譜即證明」
- **Build systems / data lineage**：Bazel、Nix、dbt 已經這樣做了。Nix store 的 hash 就是整個 derivation tree 的 hash
- **Provenance database**：科研數據處理裡每個 cell 知道自己從哪些 cell 經過哪些 transformation 來

所以這個結構幾乎是 inevitable——任何 resource-conscious、history-preserving 的 computation，最終 type 都會 isomorphic 到產生它的 computation 本身。

---

## 第一版（已丟棄）：declarative state DSL

第一個嘗試是聲明式：每個 state 由它的 input 加上 transformation 定義，不寫順序，由 dependency graph 自動排。

```ruby
state :diced_guanciale, from: :guanciale, cut: { size: "1cm" }
state :rendered_guanciale, from: :diced_guanciale,
      cooked: { method: :render, doneness: :crispy },
      byproducts: { rendered_fat: { kind: :liquid_fat } }
```

跑通了，但暴露幾個問題：

1. `derivation_tree` 把 DAG 扁平化成 tree，同一個祖先被多個後代依賴時會重複展開
2. byproducts 機制是 hack——main output 和 byproduct 不對稱
3. 多 input 場景下 type 結構鬆散，沒結構化路徑可以 query

決定砍掉重練。

---

## 第二版：mutable resources、Resource + Step DAG

核心觀察：byproducts 不應該特殊化。drain pasta 產出兩個東西，render guanciale 產出兩個東西，從一盒蛋裡拿兩顆出來也產出兩個東西。**所有 transformation 都是 N-input M-output**，沒有「主 output + byproducts」的不對稱。

設計選擇：

- Resource 一開始設計為**不可變**，被 consume 一次就 freeze。靠 linearity 強制檢查
- Step 是 first-class——每次轉換都是一個 step node，inputs 和 outputs 都指向 step
- 整個 recipe 是 DAG，不再用巢狀 hash

寫了 carbonara、omelette、bolognese 三個範例。bolognese 寫到一半發現問題：salt 被取用兩次（一次給醬汁調味、一次給煮麵的水）。但 immutable Resource 一旦被 consume 就不能再 take，於是要用 `take` 返回的 remaining 鏈來追蹤剩餘。寫起來像這樣：

```ruby
salt_a, salt_left_1 = r.take(salt_jar, 5)
salt_b, salt_left_2 = r.take(salt_left_1, 30)
```

41 步的 bolognese 有大量這種噪音。

---

## 重新框架：丟掉 immutable 和 step invariants

關鍵的重新框架（來自 user）：

> 每個 step 內部的 invariance 可能不太需要管，在現實中這種檢查也必須帶上語意，可能程序本身很難做。需要管的只是取用的時候不能超出 resource 本來的數量，這樣的話 resource 是可以自己管理自己的數量的，這部分可能不需要真正 immutable。

這個觀察改變了一切。

**之前的「無中生有檢查」其實做不正確**。煮麵會吸水（水變多）、煎肉會出油（變兩種東西且總重變化）、燉煮會蒸發（同 kind 但變少）——這些都不是「output 不能超過 input」這條 syntactic 規則能描述的。Model 不該假裝自己懂物質守恆，那是真實烹飪知識的事。

**唯一不需要語意就能 enforce 的硬約束是「take 不超量」**——池子裡只有這麼多東西，不能拿超過。這是純粹的物理現實。

**既然 step 不檢查，Resource 沒必要 immutable**。它可以變回普通的 mutable 對象，自己管理「還剩多少」。Linearity 也跟著消失。

立竿見影的好處：

- bolognese 的 salt_jar 可以反覆 take，不需要追蹤 remaining 鏈
- leftover 變成 trivial：遍歷所有 resource，留下 quantity > 0 且不是 goal 的就是答案
- 整個 model 從「強制 linear logic」退回到「描述性的 graph 紀錄」，更誠實也更實用

副作用：Resource 加了 `initial_quantity`（不變）和 `quantity`（當前剩餘）兩個欄位，分別對應「step 產出時的歷史紀錄」和「現在的狀態」。意外地對應了「id 加上 time-parameterized attribute」的結構。

---

## Kind 系統：unit 是 kind 的屬性

每個 kind 在 recipe 開頭聲明 unit。`:egg` 永遠是 `:count`，`:water` 永遠是 `:ml`。同一個 kind 不同 instance 之間 quantity 直接可比（這是 take 不超量檢查的依據）。

關鍵設計選擇：**unit 之間原則上不轉換**。`take(eggs, 200)` 是 200 顆，不是 200 克。理由：cooking 場景的密度因 kind 而異，通用換算不存在。

Kind 跨越的時候 unit 自然跨越：`separate_egg` 從 `egg(2 顆)` 產出 `yolk(2 份) + egg_white(2 份)`，input 和 output 是不同 kind，所以 unit 不同，model 不檢查它們之間的關係。這呼應了「跨 kind 由 user 負責」的精神。

---

## 4 + 1 種轉換形狀

按 input/output 數量矩陣分類：

- 1-in 1-out: `transform`（dice、cook、heat、ferment）
- 1-in N-out: `split`（drain、separate、divide）
- N-in 1-out: `combine`（whisk、deglaze、toss）
- N-in N-out: `react`（過油這類「同時改變多個東西」的場景）

外加 `take` 是個特殊的 split——從一個 resource 拿一份出來，剩下的還在原 resource 裡（不像普通 split 會把 input 整份用光）。

中式炒菜的 velveting（過油）是典型 N-in N-out：肉 + 油 → 過完油的肉 + 用過的油，兩者狀態都變了。一開始沒有 react helper，要嵌套寫 `combine` + `split`，把一個原子動作拆成兩個 step；加了 react 之後語意才對。

---

## 哪些概念是必要的、哪些是 user 思考時的鷹架

寫了 5 個食譜（carbonara、omelette、bolognese、pain de mie、stir-fried pork）之後，幾個觀察：

**「鍋」這個概念不需要 first-class**。bolognese 的 sauce_pot 和炒菜的 wok_contents 都只是普通 kind，不是特殊 vessel 對象。「東西進鍋」是 combine、「東西出鍋」是 split、「鍋的演化」是同 kind 鏈。鍋只是廚師思考時的鷹架，model 不需要它。

某些抽象在現實中很自然（鍋、碗、砧板），但搬進 model 不一定划算。

**「等待」step 跟主動 step 在 model 裡結構一樣**。bulk_ferment 60 分鐘和 whisk_dry 30 秒在 model 裡都只是 1-in 1-out 的 transform，duration 是 param。但對廚師來說它們是兩種完全不同的事（需要動手 vs 不能動手只能等）。這個區分對食譜閱讀和規劃（什麼時候開始下一步、能不能並行做別的事）很重要，但 model 看不出來。

要表達這個，可能需要 active vs passive step 的分類，或者更精細的 `requires: [:hands, :stove, :oven, :counter_space]` 之類的「資源占用」聲明。後者更貼近真實烹飪規劃——你能不能在烤吐司的時候做別的，取決於烤箱被占用、但雙手沒被占用。沒做。

---

## 還沒處理的問題

### 中間 kind 命名爆炸

pain de mie 有一長串 kind：dry_mix → wet_mix → shaggy_dough → kneaded_dough → buttered_dough → bulk_fermented_dough → divided_dough → shaped_dough → proofed_dough → baked_loaf → pain_de_mie。每個其實只是 dough 在某個階段的快照。

真實食譜不會說「現在你有了 buttered dough」——dough 還是同一個 dough，只是狀態變了。可能 kind 不該等於 graph 的演化階段，而是更穩定的概念（dough 從頭到尾就是 dough），attrs 在每一步累積。

但這跟現有 model 衝突——同 kind 在不同 step 的 output 在型別上沒法區分。除非用 attrs check 來補。

### 多維度 quantity

烘焙裡，發酵的關鍵指標是體積，不是重量。bulk_fermented_dough 重量幾乎不變但體積翻倍。如果要做更精確的烘焙助理，quantity 可能要從單一數字升級成 `{ mass: 549, volume: 1100 }`。

### Baker's percentage 和 scaling

烘焙公式以麵粉為 100%，其他原料按比例。「2% 鹽」是 type-level 聲明，「6g 鹽」是它在某個 batch size 下的實例。延伸到所有食譜：「煮 2 人份 carbonara」vs「煮 4 人份 carbonara」也是 scaling。

要支持這個，需要 recipe template vs recipe instance 的區分，加上 reference quantity（以哪個 ingredient 為 100%）。沒做。

### 食材的自演化規則

麵團放著會發酵、奶油放著會軟化、肉放著會解凍。理想中 model 應該知道這些規則，user 寫食譜時只要說「放置 1 小時」，model 自動推出狀態變化。

這需要把 model 從「記錄 graph」升級到「執行模擬」。是個大工程。

### Step kind 的元資訊

現在 step kind 是 free-form symbol——任何 symbol 都可以是 step kind。沒有 step kind 的 registry，沒有對 step kind 語意的約束。可能以後需要（active/passive、需要什麼工具、典型 duration 範圍），但現在沒這個需要。

### Duration 的單位

現在 duration 是個無單位數字，腳本裡假設是分鐘。但快炒場景用 0.25 分鐘表達 15 秒，發酵場景用 60 分鐘，量級差很多。如果以後要做 timeline 分析，duration 該有明確 unit。

---

## DSL 還沒做

現在所有食譜都是直接呼叫 Recipe 的 method（`r.combine(...)`、`r.transform(...)`）。這已經比一開始的目標（菜譜建模）夠用，但離「讀起來像菜譜本身」還有距離。

未來方向可能包括：

- block-scoped 容器（`in_pan { ... }`）
- 顯式並行（`parallel { branch { ... } branch { ... } }`）
- 「鍋」這個鷹架雖然 model 不需要，但 DSL 層可以引入
- Method chain（`pasta.cook(8).drain.toss_with(sauce)`）但要處理多 output

---

## 範例食譜涵蓋的場景

- **carbonara**：多 input 合成、跨 kind 分蛋（egg → yolk + white）、麵粉/水/鹽逐步從同一個池子取用
- **omelette**：同 kind 鏈式演化（half_set → half_set with chives → folded → omelette）、撒香蔥這種「加一點到主物上」的 N-in 1-out
- **bolognese**：「一鍋逐步加料」的 sauce_pot 演化長鏈、做出多份只用一份的 leftover、multiple takes from same pantry resource
- **pain de mie**：等待 step（soften、bulk_ferment、proof、cool）、長 kind 鏈、divided_dough 的 1-in 2-out 中只用一份
- **stir-fried pork**：醃製（pre-cook waiting）、過油（N-in N-out 的 react）、肉離開鍋子又回來、調味汁兌好待用、短時間尺度的 stir-fry

每個都暴露了不同的 model 邊界。
