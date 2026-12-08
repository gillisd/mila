require_relative "../../test_helper"

module Mila
  module CSV
    class SinkTest < ::Minitest::Test
      def records
        [{ name: "a", size: 1 }, { name: "b", size: 2 }]
      end

      def subject
        @subject ||= Sink.for(records)
      end

      def test_to_s_writes_hash_values_under_their_own_header
        assert_equal "a,b\n1,2\n4,3\n", Sink.for([{ a: 1, b: 2 }, { b: 3, a: 4 }]).to_s
      end

      def test_to_s_leaves_a_missing_key_empty
        assert_equal "a,b\n1,2\n,3\n", Sink.for([{ a: 1, b: 2 }, { b: 3 }]).to_s
      end

      def test_to_s_keeps_given_headers_positional
        assert_equal "x,y\n1,2\n", Sink.for([{ a: 1, b: 2 }], headers: [:x, :y]).to_s
      end

      def test_to_table_reads_hash_values_under_their_own_header
        assert_equal [2, 3], Sink.for([{ a: 1, b: 2 }, { b: 3, a: 4 }]).to_table[:b]
      end

      def test_to_s_of_a_lazy_enumerator
        assert_equal "a\n1\n", Sink.for([{ a: 1 }].lazy).to_s
      end

      def test_with_headers_keeps_stop_iteration_from_the_source
        source = Enumerator.new { raise StopIteration, "source ran out" }

        assert_raises(StopIteration) { Sink.for(source) }
      end

      def test_self_for_extracts_header_values
        assert_equal [:name, :size], subject.header_values
      end

      def test_self_for_turns_headers_on
        assert subject.headers
      end

      def test_self_for_defaults_col_sep
        assert_equal ",", subject.col_sep
      end

      def test_self_for_takes_col_sep
        assert_equal ";", Sink.for(records, col_sep: ";").col_sep
      end

      def test_self_for_takes_an_enumerator
        assert_equal [:name, :size], Sink.for(records.each).header_values
      end

      def test_self_for_with_given_headers
        assert_equal [:label, :count], Sink.for(records, headers: ["label", "count"]).header_values
      end

      def test_self_for_without_headers
        refute Sink.for(records, headers: false).headers
      end

      def test_self_for_rejects_other_headers
        assert_raises(NoMatchingPatternError) { Sink.for(records, headers: :first) }
      end

      def test_self_for_rejects_unsupported_records
        assert_raises(ArgumentError) { Sink.for([1, 2]) }
      end

      def test_self_for_rejects_records_without_headers
        assert_raises(ArgumentError) { Sink.for([{}]) }
      end

      def test_to_s
        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_to_s_with_given_headers
        assert_equal "label,count\na,1\nb,2\n", Sink.for(records, headers: [:label, :count]).to_s
      end

      def test_to_s_without_headers
        assert_equal "a,1\nb,2\n", Sink.for(records, headers: false).to_s
      end

      def test_to_s_with_col_sep
        assert_equal "name;size\na;1\nb;2\n", Sink.for(records, col_sep: ";").to_s
      end

      def test_to_s_of_arrays_writes_the_header_row_once
        assert_equal "name,size\na,1\n", Sink.for([["name", "size"], ["a", 1]]).to_s
      end

      def test_to_s_of_arrays_without_headers
        assert_equal "name,size\na,1\n", Sink.for([["name", "size"], ["a", 1]], headers: false).to_s
      end

      def test_to_s_of_nothing
        assert_empty Sink.for([]).to_s
      end

      def test_to_s_twice
        subject.to_s

        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_with_delim
        assert_equal "name\tsize\na\t1\nb\t2\n", subject.with_delim("\t").to_s
      end

      def test_with_delim_keeps_the_original
        subject.with_delim("\t")

        assert_equal ",", subject.col_sep
      end

      def test_with_headers
        assert_equal [:name, :size], Sink.for(records, headers: false).with_headers.header_values
      end

      def test_with_headers_of_nothing
        refute Sink.for([], headers: false).with_headers.headers
      end

      def test_write
        io = StringIO.new
        subject.write(io)

        assert_equal "name,size\na,1\nb,2\n", io.string
      end

      def test_to_table
        assert_instance_of ::CSV::Table, subject.to_table
      end

      def test_to_table_headers
        assert_equal [:name, :size], subject.to_table.headers
      end

      def test_to_table_rows
        assert_equal records, subject.to_table.map(&:to_h)
      end
    end
  end
end
