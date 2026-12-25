require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentFastPathTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Pupil = Struct.new(:name, :class)
      Probe = Struct.new(:instance_of?, :y)

      Compact = Struct.new(:x, :y) do
        def to_h
          super.compact
        end
      end

      def test_structs_of_two_classes_with_the_same_members_share_their_columns
        first = Point.new(1, 2)
        second = Struct.new(:x, :y).new(3, 4)

        assert_equal "x,y\n1,2\n3,4\n", Document.for([first, second]).to_s
      end

      def test_a_record_in_another_order_after_a_matching_one_is_written_by_name
        document = Document.for([{ a: 1, b: 2 }, { a: 3, b: 4 }, { b: 6, a: 5 }])

        assert_equal "a,b\n1,2\n3,4\n5,6\n", document.to_s
      end

      def test_a_record_missing_a_key_is_blank_there
        assert_equal "a,b\n1,2\n3,\n", Document.for([{ a: 1, b: 2 }, { a: 3 }]).to_s
      end

      def test_a_nested_hash_in_place_of_a_value_raises
        assert_equal 'item {a: {b: 2}} has fields [:"a.b"] that the first item has no column for',
                     error_from { Document.for([{ a: 1 }, { a: { b: 2 } }]).to_s }.message
      end

      def test_an_array_in_place_of_a_value_is_written_as_json
        assert_equal "a\n1\n\"[2,3]\"\n", Document.for([{ a: 1 }, { a: [2, 3] }]).to_s
      end

      def test_a_range_in_place_of_a_value_is_written_as_it_is
        assert_equal "a\n1\n2..3\n", Document.for([{ a: 1 }, { a: 2..3 }]).to_s
      end

      def test_structs_that_leave_fields_out_keep_their_columns
        first = Compact.new(1, 2)
        second = Compact.new(nil, 3)

        assert_equal "x,y\n1,2\n,3\n", Document.for([first, second]).to_s
      end

      def test_struct_with_a_member_called_class_is_written
        pupil = Pupil.new("a", "3b")

        assert_equal "name,class\na,3b\n", Document.for(pupil).to_s
      end

      def test_struct_with_a_member_called_instance_of_is_written
        probe = Probe.new(1, 2)

        assert_equal "instance_of?,y\n1,2\n", Document.for(probe).to_s
      end

      def counted(record, reads:)
        record.tap { it.define_singleton_method(:to_h) { (reads << :read) && self } }
      end

      def test_a_first_record_is_read_once
        reads = []
        first = counted({ a: 1 }, reads:)
        Document.for([first]).to_s

        assert_equal 1, reads.size
      end

      def test_a_record_read_field_by_field_is_read_once
        reads = []
        second = counted({ b: 4, a: 3 }, reads:)
        Document.for([{ a: 1, b: 2 }, second]).to_s

        assert_equal 1, reads.size
      end

      def test_a_key_that_is_equal_but_named_otherwise_has_no_column
        assert_kind_of(Error, error_from { Document.for([{ 1 => "a" }, { 1.0 => "b" }]).to_s })
      end

      def test_structs_are_written_in_member_order
        first = Point.new(1, 2)
        second = Point.new(3, 4)

        assert_equal "x,y\n1,2\n3,4\n", Document.for([first, second]).to_s
      end

      def test_given_headers_that_are_the_records_own_names_are_written_as_given
        document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: ["id", "total"])

        assert_equal "id,total\n1,2\n3,4\n", document.to_s
      end

      def test_given_headers_that_pick_a_column_still_pick_it
        document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: [:total])

        assert_equal "total\n2\n4\n", document.to_s
      end

      def test_given_headers_that_reorder_still_reorder
        document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: [:total, :id])

        assert_equal "total,id\n2,1\n4,3\n", document.to_s
      end

      def test_write_converters_see_the_cells_of_a_matching_record
        doubled = -> { it.is_a?(Integer) ? it * 2 : it }
        document = Document.for([{ a: 1 }, { a: 2 }], write_converters: [doubled])

        assert_equal "a\n2\n4\n", document.to_s
      end

      def test_to_table_of_matching_records
        table = Document.for([{ a: 1 }, { a: 2 }]).to_table

        assert_equal [1, 2], table[:a]
      end
    end
  end
end
