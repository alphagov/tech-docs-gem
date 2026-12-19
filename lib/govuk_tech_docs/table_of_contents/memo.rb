module GovukTechDocs
  module TableOfContents
    # A thread-safe store of values which are computed when first asked for.
    #
    # The value is computed outside the lock, so concurrent build threads never
    # wait on each other's renders. Racing threads may both compute a value;
    # the first stored wins, which is harmless as the work is idempotent.
    class Memo
      def initialize(store = {})
        @store = store
        @mutex = Mutex.new
      end

      def fetch(key)
        found, value = @mutex.synchronize { [@store.key?(key), @store[key]] }
        return value if found

        value = yield
        @mutex.synchronize { @store.key?(key) ? @store[key] : @store[key] = value }
      end
    end
  end
end
