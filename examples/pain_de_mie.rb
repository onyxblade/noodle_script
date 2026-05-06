# frozen_string_literal: true

require_relative "../lib/model"

r = Recipe.new(:pain_de_mie)

# ── kinds ──
r.kind :bread_flour,     unit: :gram
r.kind :sugar,           unit: :gram
r.kind :salt,            unit: :gram
r.kind :instant_yeast,   unit: :gram
r.kind :milk,            unit: :ml
r.kind :butter,          unit: :gram
r.kind :softened_butter, unit: :gram

# 中間狀態：dough 的長鏈演化
r.kind :dry_mix,              unit: :gram
r.kind :wet_mix,              unit: :ml
r.kind :shaggy_dough,         unit: :gram
r.kind :kneaded_dough,        unit: :gram
r.kind :buttered_dough,       unit: :gram
r.kind :bulk_fermented_dough, unit: :gram
r.kind :divided_dough,        unit: :gram
r.kind :shaped_dough,         unit: :gram
r.kind :proofed_dough,        unit: :gram
r.kind :baked_loaf,           unit: :gram
r.kind :pain_de_mie,          unit: :gram

# ── pantry ──
flour_bag    = r.stock(:bread_flour, 1000)
sugar_jar    = r.stock(:sugar, 500)
salt_jar     = r.stock(:salt, 500)
yeast_jar    = r.stock(:instant_yeast, 50)
milk_carton  = r.stock(:milk, 1000)
butter_blk   = r.stock(:butter, 250)

# ── 取用（baker's percentage：以 300g 麵粉為 100%）──
flour_for_dish  = r.take(flour_bag, 300)        # 100%
sugar_for_dish  = r.take(sugar_jar, 18)         # 6%
salt_for_dish   = r.take(salt_jar, 6)           # 2%
yeast_for_dish  = r.take(yeast_jar, 3)          # 1%
milk_for_dish   = r.take(milk_carton, 200)      # 67% (hydration)
butter_for_dish = r.take(butter_blk, 24)        # 8%

# ── 軟化奶油（室溫放置）──
# 這是個「等待中變化」的步驟。input 和 output 都是 butter 系列的 kind，
# 沒有人為操作，只是時間流逝讓狀態改變
softened = r.transform(butter_for_dish, :soften,
  output_kind: :softened_butter, output_quantity: 24,
  output_attrs: { texture: :pliable, temperature: :room },
  duration: 30, method: :rest_at_room_temp)

# ── 乾混合 ──
dry = r.combine([flour_for_dish, sugar_for_dish, salt_for_dish, yeast_for_dish], :whisk_dry,
  output_kind: :dry_mix, output_quantity: 327,
  output_attrs: { homogeneity: :uniform })

# ── 加奶混合 ──
shaggy = r.combine([dry, milk_for_dish], :hydrate,
  output_kind: :shaggy_dough, output_quantity: 527,
  output_attrs: { hydration: 0.67, stage: :shaggy },
  duration: 2)

# ── 揉麵 ──
kneaded = r.transform(shaggy, :knead,
  output_kind: :kneaded_dough, output_quantity: 527,
  output_attrs: { gluten: :developed, surface: :smooth },
  duration: 10, method: :hand)

# ── 加奶油揉勻 ──
buttered = r.combine([kneaded, softened], :incorporate_butter,
  output_kind: :buttered_dough, output_quantity: 551,
  output_attrs: { gluten: :developed, fat: :integrated },
  duration: 5)

# ── 一發（bulk fermentation）──
# 這是個關鍵的「等待中變化」step：1 小時，重量幾乎不變但狀態大變
bulk_fermented = r.transform(buttered, :bulk_ferment,
  output_kind: :bulk_fermented_dough, output_quantity: 549,  # 微量水分蒸發
  output_attrs: {
    volume: :doubled,
    structure: :airy,
    flavor: :developed,
    stage: :bulk_done
  },
  duration: 60, temperature: 27)

# ── 分割 ──
# 549g 分成兩個 loaf，每個 274g（剩 1g 算手粉損耗）
half_a, half_b = r.split(bulk_fermented, :divide,
  [
    { kind: :divided_dough, quantity: 274 },
    { kind: :divided_dough, quantity: 274 }
  ])

# 我們只做 half_a，half_b 自動進 leftover

# ── 整形 ──
shaped = r.transform(half_a, :shape,
  output_kind: :shaped_dough, output_quantity: 274,
  output_attrs: { form: :loaf, surface: :tight },
  duration: 3, method: :pre_shape_then_final)

# ── 二發（final proof）──
# 又一個等待 step：放在吐司模裡發到模口
proofed = r.transform(shaped, :proof,
  output_kind: :proofed_dough, output_quantity: 273,
  output_attrs: {
    volume: :risen_to_pan_lip,
    surface: :soft,
    stage: :proof_done
  },
  duration: 45, temperature: 27, vessel: :pullman_pan)

# ── 烘烤 ──
baked = r.transform(proofed, :bake,
  output_kind: :baked_loaf, output_quantity: 240,  # 失水
  output_attrs: {
    crust: :golden,
    crumb: :tight,
    internal_temp: 95
  },
  duration: 35, temperature: 200, vessel: :pullman_pan)

# ── 冷卻 ──
# 又一個等待 step：剛出爐的麵包還在「煮」自己（內部餘熱），必須冷卻才算完成
cooled = r.transform(baked, :cool,
  output_kind: :pain_de_mie, output_quantity: 235,  # 蒸氣散失
  output_attrs: {
    crust: :golden,
    crumb: :set,
    temperature: :room,
    sliceable: true
  },
  duration: 60, method: :on_wire_rack)

r.goal!(cooled)

# ── 輸出 ──
puts "=" * 70
puts "Recipe: #{r.name}    (#{r.steps.size} steps)"
puts "=" * 70
puts
r.steps.each do |s|
  in_str  = s.inputs.map { |i, q| "#{i.kind_name}(#{q}#{i.unit == :count ? '' : i.unit})" }.join(" + ")
  out_str = s.outputs.map(&:initial_to_s).join(" + ")
  pa = s.params.empty? ? "" : " #{s.params.inspect}"
  printf "%-3s %-22s%s\n    %s\n    →  %s\n", s.id.sub("step#", "#"), s.kind_name, pa, in_str, out_str
end

puts
puts "── leftovers ──"
r.leftovers.each { |l| puts "   #{l}" }

puts
puts "── goal ──"
puts "   #{r.goal}"

# 一些 query：
puts
puts "── 總時間（duration 加總，假設順序執行）──"
total = r.steps.sum { |s| s.params[:duration] || 0 }
puts "   #{total} 分鐘 (#{total / 60.0} 小時)"

puts
puts "── 等待 step（沒有 input + output 量級變化的）──"
r.steps.select { |s| [:bulk_ferment, :proof, :cool, :soften].include?(s.kind_name) }.each do |s|
  puts "   #{s.kind_name}: #{s.params[:duration]} 分鐘"
end
