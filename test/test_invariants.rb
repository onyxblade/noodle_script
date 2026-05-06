# frozen_string_literal: true

require_relative "../lib/model"

puts "─" * 50
puts "Test 1: take 超量"
puts "─" * 50

begin
  r = Recipe.new(:t1)
  r.kind :flour, unit: :gram
  bag = r.stock(:flour, 100)
  r.take(bag, 200)
rescue => e
  puts "✓ caught: #{e.message}"
end

puts
puts "─" * 50
puts "Test 2: 多次 take 累計超量"
puts "─" * 50

begin
  r = Recipe.new(:t2)
  r.kind :flour, unit: :gram
  bag = r.stock(:flour, 100)
  r.take(bag, 60)
  r.take(bag, 50)
rescue => e
  puts "✓ caught: #{e.message}"
end

puts
puts "─" * 50
puts "Test 3: 多次 take 在範圍內（合法）"
puts "─" * 50

r = Recipe.new(:t3)
r.kind :flour, unit: :gram
bag = r.stock(:flour, 100)
a = r.take(bag, 30)
b = r.take(bag, 40)
c = r.take(bag, 30)
puts "✓ ok: bag now empty? #{bag.empty?}, three takes: 30+40+30"

puts
puts "─" * 50
puts "Test 4: 用未註冊的 kind"
puts "─" * 50

begin
  r = Recipe.new(:t4)
  r.kind :flour, unit: :gram
  r.stock(:butter, 100)
rescue => e
  puts "✓ caught: #{e.message}"
end

puts
puts "─" * 50
puts "Test 5: 跨 kind transformation 不檢查（合法）"
puts "─" * 50

r = Recipe.new(:t5)
r.kind :flour, unit: :gram
r.kind :crazy_dough, unit: :gram
flour = r.stock(:flour, 100)
weird = r.transform(flour, :magic, output_kind: :crazy_dough, output_quantity: 1000)
puts "✓ ok: 100g flour -> 1000g crazy_dough（model 不檢查跨 kind 守恆）"

puts
puts "─" * 50
puts "Test 6: leftover 自動列出 quantity > 0 的 resource"
puts "─" * 50

r = Recipe.new(:t6)
r.kind :flour, unit: :gram
r.kind :dough, unit: :gram
bag = r.stock(:flour, 100)
some = r.take(bag, 30)
d = r.transform(some, :knead, output_kind: :dough, output_quantity: 28)
r.goal!(d)
puts "✓ leftovers:"
r.leftovers.each { |l| puts "   #{l}" }
