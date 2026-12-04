# frozen_string_literal: true

require 'time'
require_relative '../../test_helper'

module Mila
  module Refinements
    module KeepaTest
      # class IntegerTest < ::Minitest::Test
      #   using Keepa
      #
      #   def subject_kts
      #     7996580
      #   end
      #
      #   def subject_normal
      #     1773634800
      #   end
      #
      #   def test_kts_to_normal
      #     assert_equal 1773634800, subject_kts.to_normal
      #   end
      #
      #   def test_normal_to_kts
      #     assert_equal 7996580, subject_normal.to_kts
      #   end
      #
      #   def test_kts_to_kts
      #     assert_equal 7996580, subject.to_kts
      #   end
      #
      #   def test_normal_to_normal
      #     assert_equal 1773634800, subject_normal.to_normal
      #   end
      # end

      class TimeTest < ::Minitest::Test
        using Keepa

        def subject
          ::Time.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4891940, subject.to_kts
        end

        def test_self_at_kts
          assert_equal subject, Time.at_kts(4891940)
        end
      end

      class DateTimeTest < ::Minitest::Test
        using Keepa

        def subject
          ::DateTime.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4891940, subject.to_kts
        end

        def test_self_at_kts
          assert_equal subject, DateTime.at_kts(4891940)
        end
      end
    end
  end
end