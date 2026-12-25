require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class SchemaAgreementTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Spot = Struct.new(:x, :y)
      Pupil = Struct.new(:name, :class)
      Team = Struct.new(:name, :members)

      Compact = Struct.new(:x, :y) do
        def to_h
          super.compact
        end
      end

      Sparse = Data.define(:x, :y) do
        def to_h
          super.compact
        end
      end

      class Shouting < Hash
        def to_h
          super.transform_values(&:upcase)
        end
      end

      class Sorted < Hash
        def keys
          super.sort
        end
      end

      class Doubled < Hash
        def values
          super.map { it * 2 }
        end
      end

      class Proxy < BasicObject
        def initialize(target)
          @target = target
        end

        def respond_to_missing?(...)
          true
        end

        def method_missing(name, ...)
          @target.__send__(name, ...)
        end
      end

      class Alias
        def to_str
          "a"
        end

        def to_s
          "alias"
        end

        def ==(other)
          other == "a"
        end
      end

      Probe = Struct.new(:instance_of?, :y)
      EPOCH = Time.at(0).utc
      SUBCLASS = Class.new(Point) do
        def to_h
          super.compact
        end
      end

      OWN_WAYS = [
        [Point.new(1, 2), Point.new(3, 4).tap { it.define_singleton_method(:to_h) { { y: 4, x: 3 } } }],
        [Point.new(1, 2), Point.new(nil, 4).tap { it.define_singleton_method(:to_h) { { y: 4 } } }],
        [{ a: 0 }, { a: 1 }.tap { it.define_singleton_method(:to_h) { { a: 1, b: 2 } } }],
        [{ a: "p" }, { a: "a" }.tap { it.define_singleton_method(:to_h) { { a: "A" } } }],
        [{ a: 0 }, { a: 1 }.tap { it.define_singleton_method(:values) { [7] } }],
        [{ a: 0 }, { b: 1 }.tap { it.define_singleton_method(:keys) { [:a] } }],
        [Sorted[{ a: 1, b: 2 }], Sorted[{ b: 3, a: 4 }]],
        [Doubled[{ a: 1, b: 2 }], Doubled[{ a: 3, b: 4 }]],
        [{ a: 1 }, { a: 2 }.then { Proxy.new(it) }],
        [{ a: 1 }, { b: 2 }.then { Proxy.new(it) }],
        [Point.new(1, 2), Point.new(3, 4).then { Proxy.new(it) }],
        [Point.new(1, 2), SUBCLASS.new(nil, 4)],
        [Probe.new(1, 2), Probe.new(3, 4)],
      ].freeze

      OTHER_NAMES = [
        [{ "a" => 1 }, { Alias.new => 2 }],
        [{ 0.0 => 1 }, { -0.0 => 2 }],
        [{ [0.0] => 1 }, { [-0.0] => 2 }],
        [{ EPOCH => 1 }, { Time.at(0, in: "+01:00") => 2 }],
        [::CSV::Row.new([0.0], [1]), ::CSV::Row.new([-0.0], [2])],
      ].freeze

      AWKWARD = [
        [{ 1 => "a" }, { 1.0 => "b" }],
        [{ 1 => "a", z: 1 }, { 1r => "b", z: 2 }],
        [{ [1] => "a" }, { [1.0] => "b" }],
        [::CSV::Row.new([1], ["a"]), ::CSV::Row.new([1.0], ["b"])],
        [{ "a" => 1 }, { a: 2 }],
        [{ a: 1, b: 2 }, { b: 4, a: 3 }],
        [{ a: 1 }, { a: { b: 2 } }],
        [{ a: 1 }, { a: [2, 3] }],
        [{ a: 1 }, { a: 2..3 }],
        [{ a: {} }, { a: {} }],
        [{ a: nil }, { a: 1 }],
        [Point.new(1, 2), Spot.new(3, 4)],
        [Point.new(1, 2), Class.new(Point).new(3, 4)],
        [Compact.new(1, 2), Compact.new(nil, 3)],
        [Sparse.new(1, 2), Sparse.new(nil, 3)],
        [Shouting.new.merge(a: "x"), Shouting.new.merge(a: "y")],
        [Pupil.new("a", "3b"), Pupil.new("b", "4c")],
        [Team.new("a", 3), Team.new("b", 4)],
        [Team.new("a", [1]), Team.new("b", [2])],
      ].freeze

      def sample
        @sample ||= Support::RecordSample.new(seed: 42, size: 5_000).pairs.select { |first, _| readable?(first) }
      end

      def readable?(record)
        error_from { Item.new(record) }.nil?
      end

      def fast_values(first, object:)
        first_item = Item.new(first)
        pairs = Item.pairs_of(object)
        Schema.new(first_item).values_from(pairs)
      end

      def agree?(first, object:)
        values = error_from { fast_values(first, object:) } || fast_values(first, object:)
        return true if values.nil?
        return false if values.is_a?(StandardError)

        item = Item.new(object)
        names = Item.new(first).field_names
        item.shape == :record && item.find_extra_names(names).empty? && item.pick_cells(names) == values
      end

      def test_awkward_records_are_written_as_they_are_read_field_by_field
        differing = AWKWARD.reject { |first, object| agree?(first, object:) }

        assert_empty differing
      end

      def test_records_read_their_own_way_are_written_as_they_are_read_field_by_field
        differing = OWN_WAYS.reject { |first, object| agree?(first, object:) }

        assert_empty differing
      end

      def test_records_with_equal_keys_of_other_names_are_written_as_they_are_read_field_by_field
        differing = OTHER_NAMES.reject { |first, object| agree?(first, object:) }

        assert_empty differing
      end

      def test_sampled_records_are_written_as_they_are_read_field_by_field
        differing = sample.reject { |first, object| agree?(first, object:) }

        assert_empty differing
      end

      def test_sampled_records_take_the_fast_path
        taken = sample.count { |first, object| fast_values(first, object:) }

        assert_operator taken, :>, 500
      end
    end
  end
end
