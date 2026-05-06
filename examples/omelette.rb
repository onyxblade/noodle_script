# frozen_string_literal: true

require_relative "../lib/model"

r = Recipe.new(:omelette)

r.kind :egg,              unit: :count
r.kind :butter,           unit: :gram
r.kind :salt,             unit: :gram
r.kind :black_pepper,     unit: :gram
r.kind :ground_pepper,    unit: :gram
r.kind :chives,           unit: :gram
r.kind :chopped_chives,   unit: :gram
r.kind :beaten_eggs,      unit: :gram
r.kind :seasoned_eggs,    unit: :gram
r.kind :melted_butter,    unit: :gram
r.kind :half_set_omelette, unit: :gram
r.kind :folded_omelette,  unit: :gram
r.kind :omelette,         unit: :gram

egg_carton   = r.stock(:egg, 12)
butter_blk   = r.stock(:butter, 250)
salt_jar     = r.stock(:salt, 1000)
pepper_jar   = r.stock(:black_pepper, 100)
chives_bunch = r.stock(:chives, 50)

eggs_for_dish      = r.take(egg_carton, 3)
butter_pat         = r.take(butter_blk, 15)
salt_pinch         = r.take(salt_jar, 1)
pepper_dash        = r.take(pepper_jar, 1)
chives_for_dish    = r.take(chives_bunch, 5)

beaten = r.transform(eggs_for_dish, :beat,
  output_kind: :beaten_eggs, output_quantity: 150,
  output_attrs: { texture: :uniform },
  duration: 30)

pepper_ground = r.transform(pepper_dash, :grind,
  output_kind: :ground_pepper, output_quantity: 1)

seasoned = r.combine([beaten, salt_pinch, pepper_ground], :season,
  output_kind: :seasoned_eggs, output_quantity: 152)

chopped_chives = r.transform(chives_for_dish, :chop,
  output_kind: :chopped_chives, output_quantity: 5,
  size: :fine)

melted = r.transform(butter_pat, :melt,
  output_kind: :melted_butter, output_quantity: 14,
  heat: :medium)

half_set = r.combine([seasoned, melted], :pour_and_cook,
  output_kind: :half_set_omelette, output_quantity: 160,
  output_attrs: { underside: :set, top: :runny },
  heat: :medium_low, duration: 60)

# 同 kind 演化：撒香蔥仍是 half_set_omelette
half_set_with_chives = r.combine([half_set, chopped_chives], :sprinkle,
  output_kind: :half_set_omelette, output_quantity: 165,
  output_attrs: { underside: :set, top: :runny, garnished: :chives })

folded = r.transform(half_set_with_chives, :fold,
  output_kind: :folded_omelette, output_quantity: 165,
  output_attrs: { shape: :half_moon })

done = r.transform(folded, :finish,
  output_kind: :omelette, output_quantity: 163,
  output_attrs: { shape: :half_moon, doneness: :soft_set },
  duration: 10)

r.goal!(done)

puts "=" * 70
puts "Recipe: #{r.name}    (#{r.steps.size} steps)"
puts "=" * 70
puts
r.steps.each do |s|
  in_str  = s.inputs.map { |i, q| "#{i.kind_name}(#{q}#{i.unit == :count ? '' : i.unit})" }.join(" + ")
  out_str = s.outputs.map(&:initial_to_s).join(" + ")
  pa = s.params.empty? ? "" : " #{s.params.inspect}"
  printf "%-3s %-18s%s\n    %s\n    →  %s\n", s.id.sub("step#", "#"), s.kind_name, pa, in_str, out_str
end

puts
puts "── leftovers ──"
r.leftovers.each { |l| puts "   #{l}" }

puts
puts "── goal ──"
puts "   #{r.goal}"
