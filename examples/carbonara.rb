# frozen_string_literal: true

require_relative "../lib/model"

r = Recipe.new(:carbonara)

# ── kinds ──
r.kind :spaghetti,              unit: :gram
r.kind :guanciale,              unit: :gram
r.kind :diced_guanciale,        unit: :gram
r.kind :crispy_guanciale,       unit: :gram
r.kind :rendered_fat,           unit: :gram
r.kind :egg,                    unit: :count
r.kind :yolk,                   unit: :count
r.kind :egg_white,              unit: :count
r.kind :pecorino,               unit: :gram
r.kind :grated_pecorino,        unit: :gram
r.kind :black_pepper,           unit: :gram
r.kind :ground_pepper,          unit: :gram
r.kind :salt,                   unit: :gram
r.kind :water,                  unit: :ml
r.kind :salted_water,           unit: :ml
r.kind :boiling_salted_water,   unit: :ml
r.kind :pasta_in_water,         unit: :gram
r.kind :al_dente_pasta,         unit: :gram
r.kind :starchy_water,          unit: :ml
r.kind :carbonara_sauce_base,   unit: :gram
r.kind :carbonara,              unit: :gram

# ── pantry ──
pasta_box      = r.stock(:spaghetti,    500, brand: "De Cecco")
guanciale_blk  = r.stock(:guanciale,    300)
egg_carton     = r.stock(:egg,           12)
pecorino_wheel = r.stock(:pecorino,    200)
pepper_jar     = r.stock(:black_pepper, 100)
salt_jar       = r.stock(:salt,        1000)
water_tap      = r.stock(:water,      10000)

# ── 取用 ──
pasta_for_dish     = r.take(pasta_box, 200)
guanciale_for_dish = r.take(guanciale_blk, 100)
eggs_for_dish      = r.take(egg_carton, 4)
pecorino_for_dish  = r.take(pecorino_wheel, 50)
pepper_for_dish    = r.take(pepper_jar, 2)

# ── 蛋液 ──
eggs_whole, eggs_to_separate = r.split(
  eggs_for_dish, :portion,
  [
    { kind: :egg, quantity: 2, attrs: { intended: :whole } },
    { kind: :egg, quantity: 2, attrs: { intended: :separate } }
  ]
)

yolks, _whites = r.split(
  eggs_to_separate, :separate_egg,
  [
    { kind: :yolk,      quantity: 2 },
    { kind: :egg_white, quantity: 2 }
  ]
)

pecorino_grated = r.transform(
  pecorino_for_dish, :grate,
  output_kind: :grated_pecorino, output_quantity: 50,
  output_attrs: { fineness: :fine }
)

pepper_ground = r.transform(
  pepper_for_dish, :grind,
  output_kind: :ground_pepper, output_quantity: 2,
  output_attrs: { coarseness: :medium }
)

sauce_base = r.combine(
  [eggs_whole, yolks, pecorino_grated, pepper_ground], :whisk,
  output_kind: :carbonara_sauce_base, output_quantity: 80,
  output_attrs: { texture: :smooth, temperature: :room }
)

# ── guanciale ──
diced_guanciale = r.transform(
  guanciale_for_dish, :dice,
  output_kind: :diced_guanciale, output_quantity: 100,
  output_attrs: { size: "1cm", shape: :cube }
)

rendered_guanciale, rendered_fat = r.split(
  diced_guanciale, :render,
  [
    { kind: :crispy_guanciale, quantity: 60, attrs: { doneness: :crispy } },
    { kind: :rendered_fat,     quantity: 30 }
  ],
  heat: :low
)

# ── 煮麵 ──
water_for_pot  = r.take(water_tap, 2000)
salt_for_water = r.take(salt_jar, 30)

salted_water = r.combine(
  [water_for_pot, salt_for_water], :dissolve,
  output_kind: :salted_water, output_quantity: 2030
)

boiling_water = r.transform(
  salted_water, :boil,
  output_kind: :boiling_salted_water, output_quantity: 1980,
  output_attrs: { temperature: :rolling_boil }
)

pasta_in_water = r.combine(
  [pasta_for_dish, boiling_water], :cook,
  output_kind: :pasta_in_water, output_quantity: 2180,
  output_attrs: { doneness: :al_dente },
  duration: 8
)

drained_pasta, starchy_water = r.split(
  pasta_in_water, :drain,
  [
    { kind: :al_dente_pasta, quantity: 280, attrs: { doneness: :al_dente } },
    { kind: :starchy_water,  quantity: 1900, attrs: { property: :starchy } }
  ]
)

pasta_water_reserved = r.take(starchy_water, 200)

# ── 合體 ──
carbonara = r.combine(
  [drained_pasta, rendered_guanciale, rendered_fat, sauce_base, pasta_water_reserved],
  :toss,
  output_kind: :carbonara, output_quantity: 600,
  output_attrs: { texture: :creamy_emulsion, off_heat: true }
)

r.goal!(carbonara)

# ── 輸出 ──
puts "=" * 70
puts "Recipe: #{r.name}    (#{r.steps.size} steps)"
puts "=" * 70
puts
r.steps.each do |s|
  in_str  = s.inputs.map { |i, q| "#{i.kind_name}(#{q}#{i.unit == :count ? '' : i.unit})" }.join(" + ")
  out_str = s.outputs.map(&:initial_to_s).join(" + ")
  pa = s.params.empty? ? "" : " #{s.params.inspect}"
  printf "%-3s %-12s%s\n    %s\n    →  %s\n", s.id.sub("step#", "#"), s.kind_name, pa, in_str, out_str
end

puts
puts "── leftovers ──"
r.leftovers.each { |l| puts "   #{l}" }

puts
puts "── goal ──"
puts "   #{r.goal}"
