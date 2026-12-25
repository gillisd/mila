require "csv"

module Support
  # RecordSample is pairs of records drawn from a seed: a first record, and another that mostly has its fields and
  # sometimes has not, with values that are mostly plain and sometimes nest.
  class RecordSample
    Point = Struct.new(:a, :b, :c)
    Spot = Struct.new(:a, :b, :c)
    Pixel = Data.define(:a, :b, :c)
    Compact = Struct.new(:a, :b, :c) do
      def to_h
        super.compact
      end
    end

    RECORD_CLASSES = [Point, Spot, Compact, Pixel].freeze
    KEYS = [:a, :b, :c, "a", "b", :d, nil, 1, 1.0, 0.0, "a.b"].freeze
    # Keys that are equal to another, or the same key to a hash, and written differently.
    TWINS = { 1 => 1.0, 1.0 => 1, 0.0 => -0.0, :a => "a", "b" => :b }.freeze
    HEADERS = [["a", 1], ["a", 1.0]].freeze
    NESTED_VALUES = [{}, [], [1], { b: 1 }, Set[1], Point.new(1, 2, 3), 1..2, Pixel.new(1, 2, 3)].freeze
    ODD_VALUES = [nil, "s", "", :sym, 1.5, true, *NESTED_VALUES].freeze

    def initialize(seed:, size:)
      @random = Random.new(seed)
      @size = size
    end

    def pairs
      Array.new(@size) do
        first = draw_record
        [first, draw_record_after(first)]
      end
    end

    private

    def draw_record_after(first)
      @random.rand(3).zero? ? draw_record : draw_record_like(first)
    end

    def draw_record
      case @random.rand(6)
      in 0 | 1 then draw_hash
      in 5 then draw_row
      else draw_instance
      end
    end

    def draw_instance
      record_class = RECORD_CLASSES.sample(random: @random)
      fill_record(record_class)
    end

    def draw_record_like(first)
      case first
      in ::Hash then fill_hash_like(first)
      in ::CSV::Row then fill_row(first.headers)
      else fill_record(first.class)
      end
    end

    def fill_record(record_class)
      values = draw_values(3)
      record_class.new(*values)
    end

    def fill_row(headers)
      values = draw_values(2)
      ::CSV::Row.new(headers, values)
    end

    def draw_hash
      return fill_hash([:a, :b, :c]) unless @random.rand(3).zero?

      count = @random.rand(1..3)
      keys = KEYS.sample(count, random: @random).uniq(&:to_s)
      fill_hash(keys)
    end

    def fill_hash_like(first)
      keys = first.keys
      keys = keys.map { TWINS.fetch(it, it) } if @random.rand(5).zero?
      fill_hash(keys)
    end

    def fill_hash(keys)
      keys.to_h { [it, draw_value] }
    end

    def draw_row
      headers = HEADERS.sample(random: @random)
      fill_row(headers)
    end

    def draw_values(count)
      Array.new(count) { draw_value }
    end

    def draw_value
      @random.rand(4).zero? ? ODD_VALUES.sample(random: @random) : @random.rand(100)
    end
  end
end
