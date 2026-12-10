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
          @pending = []
          @convert_child = build_child_conversion
        end

        # Returns a copy of the object with every hash key converted by the block. Like `Hash#transform_keys`,
        # the copies compare keys by equality even where the original compares them by identity.
        #
        # ```
        # Conversion.new(&:to_s).convert_keys({ a: { b: 1 } }) # => {"a" => {"b" => 1}}
        # ```
        def convert_keys(object)
          @lineage.enter(object, key: @key)
          case object
          when ::Hash
            object.each_with_object(build_empty(object)) do |(key, value), copy|
              @key = key
              copy[@block.call(key)] = convert_keys(value)
            end
          when ::Array then Array.new(object.size) { convert_keys(object[@key = it]) }
          else object
          end.tap { @lineage.leave(object) }
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # Conversion.new { it * 10 }.convert_values({ a: [1, { b: 2 }] }) # => {a: [10, {b: 20}]}
        # ```
        def convert_values(object)
          @lineage.enter(object, key: @key)
          @pending.push(Branch.list_keys(object))
          case object
          when ::Hash then object.dup.transform_values!(&@convert_child)
          when ::Array then object.dup.map!(&@convert_child)
          else @block.call(object)
          end.tap { leave(object) }
        end

        private

        def build_child_conversion
          proc do
            @key = @pending.last.shift
            case it
            when ::Hash, ::Array then convert_values(it)
            else @block.call(it)
            end
          end
        end

        def leave(object)
          @pending.pop
          @lineage.leave(object)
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
