module Mila
  module CoreExtension
    module HashMethods
      # EntryMap finds the entries of a hash or array by position, for a walk whose block may change them. It lists
      # the keys once; after that, an entry is read as it is now, or not at all if it has gone. A key the hash
      # cannot look up, or one now equal to another key or held twice, is found by the key object itself and by
      # which of its entries the position is, so each entry is read as its own.
      #
      # ```
      # key = [1]
      # hash = { key => :old }
      # key[0] = 9
      # hash[key] = :new
      # entries = EntryMap.new(hash)
      # entries.keys.each_index.map { entries.find_entry(it) } # => [[[9], :old], [[9], :new]]
      # ```
      #
      class EntryMap
        attr_reader :branch, :keys

        def initialize(branch)
          @branch = branch
          @keys = Branch.list_keys(branch)
          @irregular = find_irregular_keys
        end

        # Returns the key and value of the entry at the position, as the hash or array holds it now, or nil when
        # the entry has gone.
        #
        # ```
        # hash = { a: 1, b: 2 }
        # entries = EntryMap.new(hash)
        # hash.delete(:a)
        # entries.find_entry(0) # => nil
        # entries.find_entry(1) # => [:b, 2]
        # ```
        def find_entry(position)
          key = @keys[position]
          case @branch
          when ::Hash
            return find_irregular_entry(key, position:) if @irregular.include?(key)

            [key, @branch[key]] if @branch.key?(key)
          else [key, @branch[key]] if key < @branch.size
          end
        end

        private

        def find_irregular_keys
          irregular = Set.new.compare_by_identity
          case @branch
          when ::Hash then nil
          else return irregular
          end

          group_alike_keys.each_value { irregular.merge(it) if it.size > 1 }
          @keys.each { irregular.add(it) unless @branch.key?(it) }
          irregular
        end

        def group_alike_keys
          groups = @branch.compare_by_identity? ? {}.compare_by_identity : {}
          @keys.each { (groups[it] ||= []) << it }
          groups
        end

        def find_irregular_entry(key, position:)
          held = @branch.to_a.select { |stored, _| stored.equal?(key) }
          occurrence = @keys.first(position).count { it.equal?(key) }
          return if held.size <= occurrence

          @keys.drop(position + 1).any? { it.equal?(key) } ? held[occurrence] : held.last
        end
      end
    end
  end
end
