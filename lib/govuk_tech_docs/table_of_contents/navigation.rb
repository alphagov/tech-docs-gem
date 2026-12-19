require "govuk_tech_docs/table_of_contents/memo"
require "govuk_tech_docs/table_of_contents/navigation_entry"
require "govuk_tech_docs/table_of_contents/page_content_renderer"
require "govuk_tech_docs/table_of_contents/page_outline"

module GovukTechDocs
  module TableOfContents
    # What the multipage navigation knows about the pages of a site: which are
    # in it, in what order, and what is on each one.
    #
    # None of this depends on the page the sidebar is being built for, so each
    # thing is worked out when first asked for and then remembered. How long a
    # Navigation may be kept is up to `NavigationSource`.
    class Navigation
      class << self
        # Items with a weight appear first, in weight order
        #   if items have equal weight, they stay in the order they appeared (stable sort)
        # Items without a weight appear after, sorted stably in the order that they are
        # present in the resource list
        def sort(resources)
          resources
            .each.with_index
            .sort_by { |r, index| [r.data.weight ? 0 : 1, r.data.weight || 0, index] }
            .map(&:first)
            .to_a
        end

        def top_level_html_files(resources, http_prefix)
          home_url = home_url(http_prefix)

          resources
            .select { |r| r.path.end_with?(".html") && (r.parent.nil? || r.parent.url == home_url) }
        end

        # The prefix may be set with or without a trailing slash
        def home_url(http_prefix)
          prefix = http_prefix.to_s
          prefix.end_with?("/") ? prefix : "#{prefix}/"
        end
      end

      def initialize(render_page: PageContentRenderer.new)
        @render_page = render_page
        @top_level = Memo.new
        @entries = Memo.new({}.compare_by_identity)
      end

      # The pages at the top of the sidebar, in display order. `resources` is
      # part of the key so that asking about a different set is still correct.
      def top_level(resources, http_prefix)
        @top_level.fetch([resources.map(&:object_id), http_prefix]) do
          self.class.sort(self.class.top_level_html_files(resources, http_prefix))
        end
      end

      # The page's entry, or nil if it is left out of the navigation
      def entry(resource)
        @entries.fetch(resource) do
          build_entry(resource) { @render_page.call(resource) }
        end
      end

      # The entry for a page whose content has already been rendered. This is
      # for the page being built, and isn't remembered.
      def entry_from(resource, html)
        build_entry(resource) { html }
      end

    private

      # Only renders the page if it isn't hidden
      def build_entry(resource)
        return if resource.data.hide_in_navigation

        html = yield

        # Avoid redirect pages
        return if html.include?("http-equiv=refresh")

        NavigationEntry.new(
          resource,
          outline: PageOutline.from_html(html),
          children: self.class.sort(resource.children),
        )
      end
    end
  end
end
