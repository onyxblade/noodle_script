# recipe_dsl

用 Ruby 對菜譜建模的實驗。把烹飪步驟看作一個 DAG：每個食材是有名字、有種類、有數量、有來源的 resource；每個烹飪動作是一個 step，消耗一些 resource 產出新的 resource。

起點是個觀察：菜譜很適合 move semantics——一顆洋蔥切丁之後，那顆完整的洋蔥就不存在了，不能憑空複製。順著這個想下去的記錄。

## 跑跑看

```bash
ruby examples/carbonara.rb
ruby examples/bolognese.rb
ruby examples/pain_de_mie.rb
ruby examples/stir_fried_pork.rb
ruby examples/omelette.rb
ruby test/test_invariants.rb
```

需要 Ruby 3.0+，沒有外部依賴。

## 核心概念

**Kind**：食材種類加上單位。`:egg` 用 `:count`，`:flour` 用 `:gram`，`:water` 用 `:ml`。每個 kind 在 recipe 開頭聲明，model 不在不同 unit 之間自動換算。

**Resource**：一個具體的食材實體。有 kind、有數量、有 attrs（口感、溫度、生熟度等）、有 producer（從哪個 step 來的，raw 食材就沒有）。可以反覆 take 直到取完。

**Step**：一次轉換的紀錄。consumes 一組 (resource, qty)，產出一組新 resource。Step 不檢查物質守恆——那需要烹飪語意，model 不假裝懂。

**Pantry**：原料池。唯一可以「無中生有」的地方，stock 一些東西進去，之後就只能 transform 已有的東西。

**Recipe**：整個食譜，持有 pantry 和所有 step。最後 `goal!` 一個 resource 表示成品。

## 4 種轉換形狀

- `take(resource, qty)` — 從 resource 拿一份出來，剩下的還在原處
- `transform(resource, kind, ...)` — 1-in 1-out，input 整份用光
- `split(resource, kind, output_specs)` — 1-in N-out
- `combine(resources, kind, ...)` — N-in 1-out
- `react(resources, kind, output_specs)` — N-in N-out（過油這類同時改變多個東西的場景）

底層都是同一個 `step` 方法的薄封裝。

## 唯一的硬約束

一個 resource 不能被取超過它擁有的數量。其他所有「合不合理」的判斷（守恆、熟成、調味）都交給寫食譜的人。

## 一個短例

```ruby
require_relative "lib/model"

r = Recipe.new(:simple)

r.kind :egg,        unit: :count
r.kind :scrambled,  unit: :gram

eggs = r.stock(:egg, 12)
two_eggs = r.take(eggs, 2)

scrambled = r.transform(two_eggs, :scramble,
  output_kind: :scrambled, output_quantity: 100,
  output_attrs: { texture: :soft })

r.goal!(scrambled)

puts r.goal           # => scrambled(100gram) texture: :soft
puts r.leftovers      # => egg(10)
```

## 想看設計過程

[DESIGN.md](DESIGN.md) 記錄了從 move semantics 開始到現在的思路、做過的取捨、撞過的牆、未解的問題。

## License

MIT
