module Mila
  module CoreExtension
    module HashMethods
      # Conversion is one run of a block over every hash key or every leaf value inside an object, building a
      # copy. Before the block runs it takes a shallow copy of every hash and array inside the object, raising
      # CycleError for one that contains itself, and it converts those copies: what the block changes is not
      # walked. Every hash `convert_keys` builds keeps the class, default, default proc and instance variables of
      # the one it came from.
      #
      # ```
      # Conversion.new(&:to_s).convert_keys({ a: [{ b: 1 }] })   # => {"a" => [{"b" => 1}]}
      # Conversion.new { it * 10 }.convert_values({ a: [1, 2] }) # => {a: [10, 20]}
      # ```
      #
      class Conversion
        def initialize(&block)
          @block = block
        end

        # Returns a copy of the object with every hash key converted by the block. Like `Hash#transform_keys`,
        # the copies compare keys by equality even where the original compares them by identity.
        #
        # ```
        # Conversion.new(&:to_s).convert_keys({ a: { b: 1 } }) # => {"a" => {"b" => 1}}
        # ```
        def convert_keys(object)
          take_snapshots(object)
          rebuild_keys(object)
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # Conversion.new { it * 10 }.convert_values({ a: [1, { b: 2 }] }) # => {a: [10, {b: 20}]}
        # ```
        def convert_values(object)
          take_snapshots(object)
          rebuild_values(object)
        end

        private

        def take_snapshots(object)
          @snapshots = Branch.list_from(object).each_with_object({}.compare_by_identity) do |branch, copies|
            copies[branch] = branch.dup
          end
        end

        def rebuild_keys(object)
          case object
          when ::Hash then rebuild_hash_keys(object)
          when ::Array then @snapshots.fetch(object).map { rebuild_keys(it) }
          else object
          end
        end

        def rebuild_hash_keys(hash)
          snapshot = @snapshots.fetch(hash)
          empty = build_empty(snapshot)
          snapshot.each_with_object(empty) do |(key, value), copy|
            converted_key = @block.call(key)
            rebuilt_value = rebuild_keys(value)
            copy[converted_key] = rebuilt_value
          end
        end

        def rebuild_values(object)
          case object
          when ::Hash then @snapshots.fetch(object).dup.transform_values! { rebuild_values(it) }
          when ::Array then @snapshots.fetch(object).dup.map! { rebuild_values(it) }
          else @block.call(object)
          end
        end

        def build_empty(hash)
          hash.class.allocate.tap do |copy|
            hash.instance_variables.each do
              value = hash.instance_variable_get(it)
              copy.instance_variable_set(it, value)
            end
            copy.default = hash.default
            copy.default_proc = hash.default_proc if hash.default_proc
          end
        end
      end
    end
  end
end
