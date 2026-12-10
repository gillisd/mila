module Mila
  module CoreExtension
    module HashMethods
      # Conversion is one run of a block over every hash key or every leaf value inside an object, building a
      # copy as it goes, and raises CycleError when it meets a hash or array inside itself. `convert_values`
      # walks copies of the hashes and arrays it meets, so a block that changes them cannot steer it. Every hash
      # `convert_keys` builds keeps the class, default, default proc and instance variables of the one it came
      # from.
      #
      # ```
      # Conversion.new(&:to_s).convert_keys({ a: [{ b: 1 }] })   # => {"a" => [{"b" => 1}]}
      # Conversion.new { it * 10 }.convert_values({ a: [1, 2] }) # => {a: [10, 20]}
      # ```
      #
      class Conversion
        def initialize(&block)
          @block = block
          @lineage = Lineage.new
        end

        # Returns a copy of the object with every hash key converted by the block. Like `Hash#transform_keys`,
        # the copies compare keys by equality even where the original compares them by identity.
        #
        # ```
        # Conversion.new(&:to_s).convert_keys({ a: { b: 1 } }) # => {"a" => {"b" => 1}}
        # ```
        def convert_keys(object)
          case object
          when ::Hash
            @lineage.enter_copy(object).each_with_object(build_empty(object)) do |(key, value), copy|
              copy[@block.call(key)] = convert_keys(value)
            end.tap { @lineage.leave }
          when ::Array then @lineage.enter_copy(object).map { convert_keys(it) }.tap { @lineage.leave }
          else object
          end
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # Conversion.new { it * 10 }.convert_values({ a: [1, { b: 2 }] }) # => {a: [10, {b: 20}]}
        # ```
        def convert_values(object)
          case object
          when ::Hash then copy_to_convert(object).transform_values! { convert_values(it) }.tap { @lineage.leave }
          when ::Array then copy_to_convert(object).map! { convert_values(it) }.tap { @lineage.leave }
          else @block.call(object)
          end
        end

        private

        def copy_to_convert(branch)
          @lineage.enter_copy(branch).dup
        end

        def build_empty(hash)
          hash.class.allocate.tap do |copy|
            hash.instance_variables.each { copy.instance_variable_set(it, hash.instance_variable_get(it)) }
            copy.default = hash.default
            copy.default_proc = hash.default_proc if hash.default_proc
          end
        end
      end
    end
  end
end
