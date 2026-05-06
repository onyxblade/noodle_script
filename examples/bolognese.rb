# frozen_string_literal: true

require_relative "../lib/model"

r = Recipe.new(:bolognese)

# ── kinds ──
r.kind :onion,            unit: :gram
r.kind :diced_onion,      unit: :gram
r.kind :carrot,           unit: :gram
r.kind :diced_carrot,     unit: :gram
r.kind :celery,           unit: :gram
r.kind :diced_celery,     unit: :gram

r.kind :ground_beef,      unit: :gram
r.kind :pancetta,         unit: :gram
r.kind :diced_pancetta,   unit: :gram

r.kind :tomato_paste,     unit: :gram
r.kind :tomato_can,       unit: :gram
r.kind :red_wine,         unit: :ml
r.kind :milk,             unit: :ml
r.kind :stock,            unit: :ml
r.kind :olive_oil,        unit: :ml
r.kind :butter,           unit: :gram
r.kind :salt,             unit: :gram
r.kind :pepper,           unit: :gram
r.kind :bay_leaf,         unit: :count
r.kind :nutmeg,           unit: :gram

r.kind :spaghetti,        unit: :gram
r.kind :water,            unit: :ml
r.kind :salted_water,     unit: :ml
r.kind :boiling_salted_water, unit: :ml
r.kind :pasta_in_water,   unit: :gram
r.kind :al_dente_pasta,   unit: :gram
r.kind :starchy_water,    unit: :ml

r.kind :sauce_pot,        unit: :gram
r.kind :bolognese_sauce,  unit: :gram
r.kind :bolognese_dish,   unit: :gram

# ── pantry ──
onion_bag    = r.stock(:onion, 200)
carrot       = r.stock(:carrot, 200)
celery_bunch = r.stock(:celery, 150)
beef_pkg     = r.stock(:ground_beef, 500)
pancetta_blk = r.stock(:pancetta, 150)
paste_tube   = r.stock(:tomato_paste, 200)
tomato_cans  = r.stock(:tomato_can, 800)
wine_bottle  = r.stock(:red_wine, 750)
milk_carton  = r.stock(:milk, 1000)
stock_box    = r.stock(:stock, 1000)
oil_bottle   = r.stock(:olive_oil, 500)
butter_blk   = r.stock(:butter, 250)
salt_jar     = r.stock(:salt, 1000)
pepper_jar   = r.stock(:pepper, 100)
bay_leaves   = r.stock(:bay_leaf, 10)
nutmeg_jar   = r.stock(:nutmeg, 50)
pasta_box    = r.stock(:spaghetti, 500)
water_tap    = r.stock(:water, 10000)

# ── 切配 ──
onion_for_dish    = r.take(onion_bag, 100)
carrot_for_dish   = r.take(carrot, 100)
celery_for_dish   = r.take(celery_bunch, 80)
beef_for_dish     = r.take(beef_pkg, 400)
pancetta_for_dish = r.take(pancetta_blk, 80)
paste_for_dish    = r.take(paste_tube, 30)
tomato_for_dish   = r.take(tomato_cans, 400)
wine_for_dish     = r.take(wine_bottle, 200)
milk_for_dish     = r.take(milk_carton, 200)
stock_for_dish    = r.take(stock_box, 500)
oil_for_dish      = r.take(oil_bottle, 30)
butter_for_dish   = r.take(butter_blk, 30)
bay_for_dish      = r.take(bay_leaves, 2)
nutmeg_for_dish   = r.take(nutmeg_jar, 1)

diced_onion = r.transform(onion_for_dish, :dice,
  output_kind: :diced_onion, output_quantity: 100, size: :fine)
diced_carrot = r.transform(carrot_for_dish, :dice,
  output_kind: :diced_carrot, output_quantity: 100, size: :fine)
diced_celery = r.transform(celery_for_dish, :dice,
  output_kind: :diced_celery, output_quantity: 80, size: :fine)
diced_pancetta = r.transform(pancetta_for_dish, :dice,
  output_kind: :diced_pancetta, output_quantity: 80, size: "5mm")

# ── 起鍋（一連串同 kind 演化）──
fat_base = r.combine([oil_for_dish, butter_for_dish], :heat_fat,
  output_kind: :sauce_pot, output_quantity: 60,
  output_attrs: { stage: :fat_heated },
  heat: :medium)

pot_with_pancetta = r.combine([fat_base, diced_pancetta], :render_pancetta,
  output_kind: :sauce_pot, output_quantity: 130,
  output_attrs: { stage: :pancetta_rendered },
  duration: 5)

pot_with_soffritto = r.combine([pot_with_pancetta, diced_onion, diced_carrot, diced_celery], :sauté,
  output_kind: :sauce_pot, output_quantity: 380,
  output_attrs: { stage: :soffritto_softened },
  duration: 10)

pot_with_beef = r.combine([pot_with_soffritto, beef_for_dish], :brown_meat,
  output_kind: :sauce_pot, output_quantity: 730,
  output_attrs: { stage: :meat_browned },
  duration: 8)

pot_with_paste = r.combine([pot_with_beef, paste_for_dish], :stir_in_paste,
  output_kind: :sauce_pot, output_quantity: 755,
  output_attrs: { stage: :paste_caramelized },
  duration: 2)

pot_with_wine = r.combine([pot_with_paste, wine_for_dish], :deglaze,
  output_kind: :sauce_pot, output_quantity: 855,
  output_attrs: { stage: :wine_reduced },
  duration: 5)

pot_with_tomato = r.combine([pot_with_wine, tomato_for_dish, stock_for_dish], :add_liquids,
  output_kind: :sauce_pot, output_quantity: 1655,
  output_attrs: { stage: :liquids_added })

pot_with_spices = r.combine([pot_with_tomato, bay_for_dish, nutmeg_for_dish], :add_aromatics,
  output_kind: :sauce_pot, output_quantity: 1656,
  output_attrs: { stage: :aromatics_in })

simmered = r.transform(pot_with_spices, :simmer,
  output_kind: :sauce_pot, output_quantity: 1100,
  output_attrs: { stage: :reduced },
  duration: 120, heat: :low)

pot_with_milk = r.combine([simmered, milk_for_dish], :stir_in_milk,
  output_kind: :sauce_pot, output_quantity: 1280,
  output_attrs: { stage: :milk_added },
  duration: 5)

# 直接從 salt_jar 和 pepper_jar 再 take（不需要追 remaining）
salt_for_sauce   = r.take(salt_jar, 5)
pepper_for_sauce = r.take(pepper_jar, 1)

bolognese_done = r.combine([pot_with_milk, salt_for_sauce, pepper_for_sauce], :final_simmer_and_season,
  output_kind: :bolognese_sauce, output_quantity: 1100,
  output_attrs: { stage: :complete, seasoning: :balanced },
  duration: 30)

# ── 煮麵 ──
water_for_pot   = r.take(water_tap, 3000)
salt_for_water  = r.take(salt_jar, 30)         # 同一個 salt_jar 再 take
pasta_for_dish  = r.take(pasta_box, 200)

salted = r.combine([water_for_pot, salt_for_water], :dissolve,
  output_kind: :salted_water, output_quantity: 3030)

boiling = r.transform(salted, :boil,
  output_kind: :boiling_salted_water, output_quantity: 2950,
  output_attrs: { temperature: :rolling_boil })

cooking = r.combine([pasta_for_dish, boiling], :cook,
  output_kind: :pasta_in_water, output_quantity: 3150,
  duration: 8)

al_dente, starchy = r.split(cooking, :drain, [
  { kind: :al_dente_pasta, quantity: 280 },
  { kind: :starchy_water,  quantity: 2850 }
])

sauce_for_dish       = r.take(bolognese_done, 400)
pasta_water_reserved = r.take(starchy, 100)

final = r.combine([al_dente, sauce_for_dish, pasta_water_reserved], :toss,
  output_kind: :bolognese_dish, output_quantity: 760,
  output_attrs: { temperature: :hot, texture: :coated })

r.goal!(final)

# ── 輸出 ──
puts "=" * 70
puts "Recipe: #{r.name}    (#{r.steps.size} steps)"
puts "=" * 70
puts
r.steps.each do |s|
  in_str  = s.inputs.map { |i, q| "#{i.kind_name}(#{q}#{i.unit == :count ? '' : i.unit})" }.join(" + ")
  out_str = s.outputs.map(&:initial_to_s).join(" + ")
  pa = s.params.empty? ? "" : " #{s.params.inspect}"
  printf "%-3s %-26s%s\n    %s\n    →  %s\n", s.id.sub("step#", "#"), s.kind_name, pa, in_str, out_str
end

puts
puts "── leftovers ──"
r.leftovers.each { |l| puts "   #{l}" }

puts
puts "── goal ──"
puts "   #{r.goal}"

puts
puts "── sauce_pot 演化路徑 ──"
r.steps
  .select { |s| s.outputs.any? { |o| [:sauce_pot, :bolognese_sauce].include?(o.kind_name) } }
  .each do |s|
    out = s.outputs.find { |o| [:sauce_pot, :bolognese_sauce].include?(o.kind_name) }
    printf "  [%s] %-25s  → %s(%dgram)  %s\n",
      s.id.sub("step#", "#"), s.kind_name, out.kind_name, out.initial_quantity, out.attrs.inspect
  end
