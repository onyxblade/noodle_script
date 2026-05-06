# frozen_string_literal: true

# ===========================================================================
# Kind: 食材種類 + unit
# ===========================================================================
class Kind
  attr_reader :name, :unit

  def initialize(name:, unit:)
    @name = name
    @unit = unit
    freeze
  end

  def to_s
    "#{name}[#{unit}]"
  end
end

class KindRegistry
  def initialize
    @kinds = {}
  end

  def register(name, unit:)
    raise "kind #{name.inspect} 已存在" if @kinds.key?(name)
    raise "kind name 必須是 Symbol" unless name.is_a?(Symbol)
    raise "unit 必須是 Symbol" unless unit.is_a?(Symbol)
    @kinds[name] = Kind.new(name: name, unit: unit)
  end

  def fetch(name)
    @kinds[name] || raise("未註冊的 kind: #{name.inspect}（請先用 kind :#{name}, unit: ... 聲明）")
  end

  def all
    @kinds.values
  end
end

# ===========================================================================
# Resource: 一個有名字、有 kind、有數量、有來源的食材實體
# ---------------------------------------------------------------------------
# 不再 immutable：quantity 可以被 withdraw 減少。
# 自己負責不被超量取用。
# ===========================================================================
class Resource
  attr_reader :id, :kind, :attrs, :producer, :initial_quantity
  attr_accessor :quantity

  @@id_counter = 0

  def initialize(kind:, quantity:, attrs: {}, producer: nil)
    raise "kind 必須是 Kind 對象" unless kind.is_a?(Kind)
    raise "quantity 必須 >= 0" if quantity < 0

    @@id_counter += 1
    @id               = "r#{@@id_counter}_#{kind.name}"
    @kind             = kind
    @quantity         = quantity
    @initial_quantity = quantity   # 創建時的量，永遠不變
    @attrs            = attrs.freeze
    @producer         = producer
  end

  def kind_name; @kind.name; end
  def unit; @kind.unit; end
  def raw?; @producer.nil?; end
  def empty?; @quantity == 0; end
  def fully_used?; @quantity == 0 && @initial_quantity > 0; end
  def withdrawn; @initial_quantity - @quantity; end

  def withdraw!(qty)
    raise "withdraw 數量必須 > 0（得到 #{qty}）" if qty <= 0
    raise "#{kind_name} 只剩 #{@quantity}#{unit == :count ? '' : unit}，無法拿 #{qty}" if qty > @quantity
    @quantity -= qty
    qty
  end

  # 顯示「初始量」——step 產出時的量
  def initial_to_s
    s = "#{kind_name}(#{initial_quantity}#{unit == :count ? '' : unit})"
    s += " #{attrs.map { |k, v| "#{k}: #{v.inspect}" }.join(', ')}" unless attrs.empty?
    s
  end

  # 顯示「當前剩餘」
  def to_s
    s = "#{kind_name}(#{quantity}#{unit == :count ? '' : unit})"
    s += " #{attrs.map { |k, v| "#{k}: #{v.inspect}" }.join(', ')}" unless attrs.empty?
    s
  end
end

# ===========================================================================
# Step: 一次 transformation 的紀錄
# ---------------------------------------------------------------------------
# 不做任何物質檢查（守恆是語意問題）。
# 只記錄：什麼進去、各拿多少、什麼出來。
# ===========================================================================
class Step
  attr_reader :id, :kind_name, :params, :inputs, :outputs

  @@counter = 0

  def initialize(kind_name:, inputs_with_qty:, outputs:, params: {})
    @@counter += 1
    @id        = "step##{@@counter}"
    @kind_name = kind_name
    @params    = params.freeze
    @inputs    = inputs_with_qty.freeze
    @outputs   = outputs.freeze
    freeze
  end

  def source_resources
    inputs.map(&:first)
  end

  def to_s
    in_s  = inputs.map { |r, q| "#{r.kind_name}(#{q}#{r.unit == :count ? '' : r.unit})" }.join(" + ")
    out_s = outputs.map(&:initial_to_s).join(" + ")
    "[#{id}] #{kind_name}\n   in:  #{in_s}\n   out: #{out_s}"
  end
end

# ===========================================================================
# Pantry
# ===========================================================================
class Pantry
  def initialize(registry:)
    @registry  = registry
    @resources = []
  end

  def stock(kind_name, quantity, **attrs)
    r = Resource.new(
      kind:     @registry.fetch(kind_name),
      quantity: quantity,
      attrs:    attrs,
      producer: nil
    )
    @resources << r
    r
  end

  def all_resources
    @resources.dup.freeze
  end
end

# ===========================================================================
# Recipe
# ===========================================================================
class Recipe
  attr_reader :name, :registry, :pantry, :steps

  def initialize(name)
    @name     = name
    @registry = KindRegistry.new
    @pantry   = Pantry.new(registry: @registry)
    @steps    = []
    @derived  = []
    @goal     = nil
  end

  def kind(name, unit:)
    @registry.register(name, unit: unit)
  end

  def stock(kind_name, quantity, **attrs)
    @pantry.stock(kind_name, quantity, **attrs)
  end

  # ---- 通用 step ----
  # consumes: [[resource, qty], ...]
  # produces: [{ kind:, quantity:, attrs: }, ...]
  def step(kind:, consumes:, produces:, **params)
    consumes.each { |src, qty| src.withdraw!(qty) }

    outputs = produces.map do |spec|
      Resource.new(
        kind:     @registry.fetch(spec.fetch(:kind)),
        quantity: spec.fetch(:quantity),
        attrs:    spec[:attrs] || {},
        producer: nil
      )
    end

    s = Step.new(
      kind_name:       kind,
      inputs_with_qty: consumes.map { |src, qty| [src, qty] },
      outputs:         outputs,
      params:          params
    )
    outputs.each { |o| o.instance_variable_set(:@producer, s) }

    @steps << s
    @derived.concat(outputs)
    outputs
  end

  # ---- 便利方法 ----

  # take: 從一個 resource 取出指定量。剩下的還在原 resource 裡。
  # 同一個 resource 可以反覆 take（直到取完）。
  def take(resource, qty, **attrs)
    out_attrs = resource.attrs.merge(attrs)
    step(
      kind:     :take,
      consumes: [[resource, qty]],
      produces: [{ kind: resource.kind_name, quantity: qty, attrs: out_attrs }],
      requested: qty
    ).first
  end

  # transform: 1-in 1-out，把整份 input 用光
  def transform(resource, kind, output_kind: resource.kind_name, output_quantity: nil, output_attrs: nil, **params)
    qty_in  = resource.quantity
    qty_out = output_quantity || qty_in
    attrs   = output_attrs.nil? ? resource.attrs : output_attrs
    step(
      kind:     kind,
      consumes: [[resource, qty_in]],
      produces: [{ kind: output_kind, quantity: qty_out, attrs: attrs }],
      **params
    ).first
  end

  # split: 1-in N-out，把整份 input 用光
  def split(resource, kind, output_specs, **params)
    qty_in = resource.quantity
    step(
      kind:     kind,
      consumes: [[resource, qty_in]],
      produces: output_specs,
      **params
    )
  end

  # combine: N-in 1-out，每個 input 整份用光
  def combine(resources, kind, output_kind:, output_quantity:, output_attrs: {}, **params)
    consumes = resources.map { |r| [r, r.quantity] }
    step(
      kind:     kind,
      consumes: consumes,
      produces: [{ kind: output_kind, quantity: output_quantity, attrs: output_attrs }],
      **params
    ).first
  end

  # react: N-in N-out，每個 input 整份用光，產生多個 output
  # 用於「過油」（肉+油 → 過完油的肉+用過的油）這類同時改變多個東西的場景
  def react(resources, kind, output_specs, **params)
    consumes = resources.map { |r| [r, r.quantity] }
    step(
      kind:     kind,
      consumes: consumes,
      produces: output_specs,
      **params
    )
  end

  # ---- goal ----
  def goal!(resource)
    @goal = resource
  end

  def goal; @goal; end

  # ---- inspection ----

  # 所有 quantity > 0 且不是 goal 的 resource
  def leftovers(exclude_goal: true)
    all = @pantry.all_resources + @derived
    all = all.reject(&:empty?)
    all.reject! { |r| r.equal?(@goal) } if exclude_goal && @goal
    all
  end

  def ancestors_of(resource)
    visited = {}
    order   = []
    walk = lambda do |r|
      return if visited[r.id]
      visited[r.id] = true
      if r.producer
        r.producer.source_resources.each { |i| walk.call(i) }
        order << { resource: r, step: r.producer }
      else
        order << { resource: r, step: nil }
      end
    end
    walk.call(resource)
    order
  end
end
