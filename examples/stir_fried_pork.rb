# frozen_string_literal: true

require_relative "../lib/model"

r = Recipe.new(:stir_fried_pork_shreds)

# ── kinds ──
# 主料和處理階段
r.kind :pork_loin,           unit: :gram
r.kind :pork_shreds,         unit: :gram
r.kind :marinated_pork,      unit: :gram
r.kind :velveted_pork,       unit: :gram   # 過油後

# 配菜
r.kind :garlic_scapes,       unit: :gram
r.kind :cut_garlic_scapes,   unit: :gram
r.kind :green_pepper,        unit: :gram
r.kind :shredded_green_pepper, unit: :gram
r.kind :wood_ear,            unit: :gram   # 已泡發
r.kind :sliced_wood_ear,     unit: :gram

# 調料
r.kind :ginger,              unit: :gram
r.kind :minced_ginger,       unit: :gram
r.kind :garlic,              unit: :gram   # 整顆
r.kind :minced_garlic,       unit: :gram
r.kind :scallion,            unit: :gram
r.kind :sliced_scallion,     unit: :gram

# 醃料和調味
r.kind :egg_white,           unit: :count
r.kind :cornstarch,          unit: :gram
r.kind :light_soy,           unit: :ml
r.kind :dark_soy,            unit: :ml
r.kind :shaoxing_wine,       unit: :ml
r.kind :white_pepper,        unit: :gram
r.kind :sugar,               unit: :gram
r.kind :salt,                unit: :gram
r.kind :sesame_oil,          unit: :ml
r.kind :neutral_oil,         unit: :ml
r.kind :stock,               unit: :ml

# 醃料混合物 / 兌好的調味汁
r.kind :marinade,            unit: :ml
r.kind :sauce_mixture,       unit: :ml

# 鍋（演化載體）
r.kind :wok_contents,        unit: :gram

# 成品
r.kind :stir_fried_dish,     unit: :gram

# ── pantry ──
pork_block      = r.stock(:pork_loin, 500)
scapes_bunch    = r.stock(:garlic_scapes, 300)
pepper_pile     = r.stock(:green_pepper, 200)
wood_ear_bowl   = r.stock(:wood_ear, 50)
ginger_root     = r.stock(:ginger, 100)
garlic_head     = r.stock(:garlic, 80)
scallion_bunch  = r.stock(:scallion, 100)

egg_carton      = r.stock(:egg_white, 6)  # 假設已分離
starch_jar      = r.stock(:cornstarch, 200)
soy_light       = r.stock(:light_soy, 500)
soy_dark        = r.stock(:dark_soy, 250)
wine_bottle     = r.stock(:shaoxing_wine, 500)
white_pepper_jar = r.stock(:white_pepper, 50)
sugar_jar       = r.stock(:sugar, 500)
salt_jar        = r.stock(:salt, 1000)
sesame_bottle   = r.stock(:sesame_oil, 250)
oil_bottle      = r.stock(:neutral_oil, 1000)
stock_box       = r.stock(:stock, 1000)

# ═══════════════════════════════════════════════════════════════════════════
# 第一階段：mise en place（前置）
# ═══════════════════════════════════════════════════════════════════════════

# ── 切肉絲 ──
pork_for_dish = r.take(pork_block, 200)
pork_shreds = r.transform(pork_for_dish, :julienne,
  output_kind: :pork_shreds, output_quantity: 200,
  output_attrs: { thickness: "3mm", length: "5cm" },
  duration: 5)

# ── 兌醃料 ──
egg_white_for_marinade = r.take(egg_carton, 1)
starch_for_marinade    = r.take(starch_jar, 8)
wine_for_marinade      = r.take(wine_bottle, 5)
soy_for_marinade       = r.take(soy_light, 5)
salt_for_marinade      = r.take(salt_jar, 1)
pepper_for_marinade    = r.take(white_pepper_jar, 0.5)

marinade = r.combine(
  [egg_white_for_marinade, starch_for_marinade, wine_for_marinade,
   soy_for_marinade, salt_for_marinade, pepper_for_marinade],
  :mix_marinade,
  output_kind: :marinade, output_quantity: 30,
  output_attrs: { purpose: :pork_velveting }
)

# ── 醃肉 ──
# 把肉和醃料拌勻，需要靜置 15 分鐘讓醃料滲透
mixed_for_marination = r.combine([pork_shreds, marinade], :coat,
  output_kind: :marinated_pork, output_quantity: 230,
  output_attrs: { stage: :coated, surface: :coated },
  duration: 1)

# 醃製等待——這是個 passive step
marinated = r.transform(mixed_for_marination, :marinate,
  output_kind: :marinated_pork, output_quantity: 230,
  output_attrs: { stage: :marinated, gluten: :tenderized },
  duration: 15, method: :rest)

# ── 配菜處理 ──
scapes_for_dish = r.take(scapes_bunch, 150)
cut_scapes = r.transform(scapes_for_dish, :cut,
  output_kind: :cut_garlic_scapes, output_quantity: 150,
  output_attrs: { length: "4cm" })

pepper_for_dish = r.take(pepper_pile, 80)
shredded_pepper = r.transform(pepper_for_dish, :shred,
  output_kind: :shredded_green_pepper, output_quantity: 80,
  output_attrs: { thickness: "3mm", deseeded: true })

wood_ear_for_dish = r.take(wood_ear_bowl, 30)
sliced_wood_ear = r.transform(wood_ear_for_dish, :slice,
  output_kind: :sliced_wood_ear, output_quantity: 30,
  output_attrs: { width: "5mm" })

# ── 香料處理 ──
ginger_for_dish = r.take(ginger_root, 10)
minced_ginger = r.transform(ginger_for_dish, :mince,
  output_kind: :minced_ginger, output_quantity: 10)

garlic_for_dish = r.take(garlic_head, 10)
minced_garlic = r.transform(garlic_for_dish, :mince,
  output_kind: :minced_garlic, output_quantity: 10)

scallion_for_dish = r.take(scallion_bunch, 20)
sliced_scallion = r.transform(scallion_for_dish, :slice,
  output_kind: :sliced_scallion, output_quantity: 20,
  output_attrs: { angle: :diagonal })

# ── 兌調味汁（炒之前一次兌好，這是中式炒菜的關鍵習慣）──
soy_for_sauce      = r.take(soy_light, 10)
dark_soy_for_sauce = r.take(soy_dark, 3)
wine_for_sauce     = r.take(wine_bottle, 5)
sugar_for_sauce    = r.take(sugar_jar, 3)
starch_for_sauce   = r.take(starch_jar, 5)
stock_for_sauce    = r.take(stock_box, 30)
sesame_for_sauce   = r.take(sesame_bottle, 2)

sauce = r.combine(
  [soy_for_sauce, dark_soy_for_sauce, wine_for_sauce, sugar_for_sauce,
   starch_for_sauce, stock_for_sauce, sesame_for_sauce],
  :mix_sauce,
  output_kind: :sauce_mixture, output_quantity: 58,
  output_attrs: { purpose: :final_seasoning, balanced: true }
)

# ═══════════════════════════════════════════════════════════════════════════
# 第二階段：炒製（明火快炒）
# ═══════════════════════════════════════════════════════════════════════════

# ── 過油（velveting）──
# N-in N-out：肉+油 → 過完油的肉 + 用過的油
oil_for_velveting = r.take(oil_bottle, 200)

velveted_pork, used_oil = r.react(
  [marinated, oil_for_velveting], :velvet,
  [
    { kind: :velveted_pork, quantity: 220, attrs: { color: :pale, surface: :sealed } },
    { kind: :neutral_oil,   quantity: 190, attrs: { used: true, infused: :pork } }
  ],
  heat: :medium, duration: 0.5
)

# ── 倒掉大部分油，留一點底油爆香 ──
# 這是 take 的另一個用法：從用過的油裡留 15ml，其他丟棄
oil_for_aromatics = r.take(used_oil, 15)
# used_oil 還剩 175ml，自動進 leftover（廚師會倒掉）

# ── 爆香（鍋裡只有底油 + 薑蒜蔥）──
aromatic_pot = r.combine(
  [oil_for_aromatics, minced_ginger, minced_garlic, sliced_scallion],
  :sizzle_aromatics,
  output_kind: :wok_contents, output_quantity: 55,
  output_attrs: { stage: :aromatics_fragrant },
  heat: :high, duration: 0.25  # 15 秒
)

# ── 配菜下鍋（順序：木耳→蒜苔→青椒，因為熟成時間不同）──
pot_with_wood_ear = r.combine(
  [aromatic_pot, sliced_wood_ear],
  :stir_fry,
  output_kind: :wok_contents, output_quantity: 85,
  output_attrs: { stage: :wood_ear_added },
  heat: :high, duration: 0.5
)

pot_with_scapes = r.combine(
  [pot_with_wood_ear, cut_scapes],
  :stir_fry,
  output_kind: :wok_contents, output_quantity: 235,
  output_attrs: { stage: :scapes_softening },
  heat: :high, duration: 1
)

pot_with_pepper = r.combine(
  [pot_with_scapes, shredded_pepper],
  :stir_fry,
  output_kind: :wok_contents, output_quantity: 315,
  output_attrs: { stage: :vegetables_crisp_tender },
  heat: :high, duration: 0.5
)

# ── 肉回鍋 ──
# 過油的肉和炒好的菜重逢
pot_with_pork = r.combine(
  [pot_with_pepper, velveted_pork],
  :return_pork,
  output_kind: :wok_contents, output_quantity: 535,
  output_attrs: { stage: :pork_reunited },
  heat: :high, duration: 0.25
)

# ── 淋調味汁勾芡 ──
seasoned = r.combine(
  [pot_with_pork, sauce],
  :pour_sauce,
  output_kind: :wok_contents, output_quantity: 590,
  output_attrs: { stage: :saucing, glaze: :starting_to_thicken },
  heat: :high, duration: 0.3
)

# ── 翻炒收汁 ──
final = r.transform(seasoned, :toss_to_finish,
  output_kind: :stir_fried_dish, output_quantity: 560,
  output_attrs: {
    stage: :complete,
    glaze: :glossy_coating,
    texture: { pork: :tender, scapes: :crisp_tender, peppers: :crisp }
  },
  heat: :high, duration: 0.5)

r.goal!(final)

# ═══════════════════════════════════════════════════════════════════════════
# 輸出
# ═══════════════════════════════════════════════════════════════════════════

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

puts
puts "── 時間分析 ──"
prep_time = r.steps.select { |s| s.id.match(/step#(\d+)/)[1].to_i <= 14 }.sum { |s| s.params[:duration] || 0 }
wok_time  = r.steps.select { |s| s.id.match(/step#(\d+)/)[1].to_i > 14 }.sum  { |s| s.params[:duration] || 0 }
puts "   前置（含 15 分鐘醃製）: 約 #{prep_time} 分鐘"
puts "   炒鍋時間:                 #{wok_time} 分鐘 (#{(wok_time * 60).to_i} 秒)"

puts
puts "── 鍋的演化（wok_contents 鏈）──"
r.steps
  .select { |s| s.outputs.any? { |o| o.kind_name == :wok_contents || o.kind_name == :stir_fried_dish } }
  .each do |s|
    out = s.outputs.find { |o| [:wok_contents, :stir_fried_dish].include?(o.kind_name) }
    printf "  [%s] %-22s → %s(%dgram)  %s\n",
      s.id.sub("step#", "#"), s.kind_name, out.kind_name, out.initial_quantity,
      out.attrs[:stage] || out.attrs.inspect
  end
