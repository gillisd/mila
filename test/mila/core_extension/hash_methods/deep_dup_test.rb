require_relative "../../../test_helper"
require "singleton"

module Mila
  module CoreExtension
    module HashMethods
      class DeepDupTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        using Refinements::Hash

        def test_hash_deep_dup_leaves_the_original_alone
          hash = { a: { b: "b" } }
          hash.deep_dup[:a][:c] = "c"

          assert_nil hash[:a][:c]
        end

        def test_hash_deep_dup_is_writable
          copy = { a: { b: "b" } }.deep_dup
          copy[:a][:c] = "c"

          assert_equal "c", copy[:a][:c]
        end

        def test_hash_deep_dup_with_array_inside
          hash = { a: [1, 2] }
          hash.deep_dup[:a][2] = "c"

          assert_nil hash[:a][2]
        end

        def test_hash_deep_dup_with_array_inside_is_writable
          copy = { a: [1, 2] }.deep_dup
          copy[:a][2] = "c"

          assert_equal "c", copy[:a][2]
        end

        def test_hash_deep_dup_with_hash_inside_array
          hash = { a: [1, { a: 2, b: 3 }] }
          hash.deep_dup[:a][1][:c] = 4

          assert_nil hash[:a][1][:c]
        end

        def test_hash_deep_dup_with_hash_inside_array_is_writable
          copy = { a: [1, { a: 2, b: 3 }] }.deep_dup
          copy[:a][1][:c] = 4

          assert_equal 4, copy[:a][1][:c]
        end

        def test_deep_dup_initialize
          assert_equal 0, { a: Hash.new(0) }.deep_dup[:a][44]
        end

        def test_object_inside_hash_is_duped
          object = Object.new
          { o: object }.deep_dup[:o].instance_variable_set(:@a, 1)
          object_changed = object.instance_variable_defined?(:@a)

          refute object_changed
        end

        def test_object_inside_hash_dup_is_changed
          copy = { o: Object.new }.deep_dup
          copy[:o].instance_variable_set(:@a, 1)
          copy_changed = copy[:o].instance_variable_defined?(:@a)

          assert copy_changed
        end

        def test_deep_dup_with_hash_class_key
          assert_equal [Integer], { Integer => 1 }.deep_dup.keys
        end

        def test_deep_dup_with_mutable_frozen_key
          key = { array: [] }.freeze

          refute_same key, { key => :value }.deep_dup.keys.first
        end

        def test_named_modules_arent_duped
          hash = { class: Object, module: Kernel }

          assert_equal hash, hash.deep_dup
        end

        def test_anonymous_classes_are_duped
          hash = { class: Class.new }

          refute_same hash[:class], hash.deep_dup[:class]
        end

        def test_anonymous_modules_are_duped
          hash = { module: Module.new }

          refute_same hash[:module], hash.deep_dup[:module]
        end

        def test_singleton_classes_arent_duped
          singleton = Object.new.singleton_class

          assert_same singleton, { a: singleton }.deep_dup[:a]
        end

        def test_methods_arent_duped
          method = 1.method(:+)

          assert_same method, { a: method }.deep_dup[:a]
        end

        def test_a_type_error_while_copying_is_raised
          broken = Class.new { def initialize_copy(_) = raise(TypeError, "broken copy") }.new

          assert_kind_of(TypeError, error_from { { a: broken }.deep_dup })
        end

        def test_string_leaves_are_copied
          hash = { a: { b: "x" } }
          hash.deep_dup[:a][:b] << "y"

          assert_equal "x", hash[:a][:b]
        end

        def test_nested_default_procs_are_kept
          hash = { a: Hash.new { |inner, key| inner[key] = [] } }

          assert_empty hash.deep_dup[:a][:missing]
        end

        def test_hash_deep_dup_keeps_the_key_order
          assert_equal [[1], :b], { [1] => 1, b: 2 }.deep_dup.keys
        end

        def test_hash_deep_dup_keeps_comparing_by_identity
          assert_predicate({}.compare_by_identity.deep_dup, :compare_by_identity?)
        end

        def test_hash_deep_dup_keeps_a_subclass
          hash = Support::HashFixtures::SubclassedHash[a: 1]

          assert_instance_of Support::HashFixtures::SubclassedHash, hash.deep_dup
        end

        def test_hash_deep_dup_keeps_instance_variables
          hash = Support::HashFixtures::TaggedHash.new(:tag).merge!(a: 1)

          assert_equal :tag, hash.deep_dup.tag
        end

        def test_hash_deep_dup_keeps_the_default
          assert_equal 5, Hash.new(5).deep_dup[:missing]
        end

        def test_hash_deep_dup_keeps_the_default_proc
          assert_equal "x", Hash.new { |_, key| key.to_s }.deep_dup[:x]
        end

        def test_hash_deep_dup_of_an_identity_hash_finds_values_by_the_original_keys
          key = Object.new
          hash = {}.compare_by_identity
          hash[key] = 1

          assert_equal 1, hash.deep_dup[key]
        end

        def test_hash_deep_dup_keeps_a_singleton_instance
          single = Class.new { include ::Singleton }.instance

          assert_same single, { a: single }.deep_dup[:a]
        end
      end
    end
  end
end
