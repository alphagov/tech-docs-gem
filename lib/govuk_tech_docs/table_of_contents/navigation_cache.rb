module GovukTechDocs
  module TableOfContents
    # Memoises the parts of the multipage navigation that are the same for
    # every page of a site.
    #
    # The navigation is rendered into the layout of every page, and building it
    # means rendering and parsing every other page of the site. Done naively
    # that is O(pages²): a site of ~700 pages performs ~490,000 page renders.
    # The work for a given page does not depend on which page the navigation is
    # being built for, so it only needs doing once per build.
    #
    # The cache is only enabled for `middleman build`. Under `middleman server`
    # pages can change between requests, so the navigation is computed afresh
    # each time, exactly as it would be without a cache.
    class NavigationCache
      # What the navigation needs to know about one resource.
      #
      # hidden/redirect: the resource is left out of the navigation.
      # children:        its children, already sorted for display.
      # headings:        the headings of its page, as `HeadingsBuilder::RawHeading`s.
      Entry = Struct.new(:hidden, :redirect, :children, :headings, :snippets) do
        def omitted?
          hidden || redirect
        end
      end

      # Only the keys are weak. A cache is referenced by nothing else, so a map
      # with weak values would lose it at the next garbage collection.
      @caches = ObjectSpace::WeakKeyMap.new
      @caches_mutex = Mutex.new

      class << self
        # The cache for a Middleman app (one per build), or a pass-through
        # cache that stores nothing when not building.
        def for(app)
          return DISABLED unless app.respond_to?(:build?) && app.build?

          @caches_mutex.synchronize { @caches[app] ||= new }
        end
      end

      def initialize(enabled: true)
        @enabled = enabled
        @mutex = Mutex.new
        @entries = {}.compare_by_identity
        @top_level = {}
      end

      def enabled?
        @enabled
      end

      # The sorted top-level resources. `resources` is part of the key so that
      # calling the helper with a different set of resources is still correct.
      def top_level(resources, http_prefix, &block)
        return yield unless enabled?

        fetch(@top_level, [resources.map(&:object_id), http_prefix], &block)
      end

      def entry(resource, &block)
        return yield unless enabled?

        fetch(@entries, resource, &block)
      end

      # The rendered navigation item for a resource's headings. This depends on
      # the link to the resource, which varies by page when links are relative.
      def snippet(entry, key, &block)
        return yield unless enabled?

        fetch(entry.snippets, key, &block)
      end

      DISABLED = new(enabled: false)

    private

      # Computes the value outside the lock, so concurrent build threads never
      # wait on each other's renders. Racing threads may both compute a value;
      # the first stored wins, which is harmless as the work is idempotent.
      def fetch(store, key)
        found = @mutex.synchronize { store[key] }
        return found if found

        value = yield
        @mutex.synchronize { store[key] ||= value }
      end
    end
  end
end
