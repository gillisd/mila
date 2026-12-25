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
        Schema.new(first_item).values_of(object)
      end

      def agree?(first, object:)
        values = fast_values(first, object:)
        return true if values.nil?

        item = Item.new(object)
        names = Item.new(first).field_names
        item.find_extra_names(names).empty? && item.pick_cells(names) == values
      end

      def test_awkward_records_are_written_as_they_are_read_field_by_field
        differing = AWKWARD.reject { |first, object| agree?(first, object:) }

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
