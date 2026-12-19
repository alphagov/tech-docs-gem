require "govuk_tech_docs/table_of_contents/memo"

module GovukTechDocs
  module TableOfContents
    # One page's appearance in the sidebar navigation: its title link, and
    # either the pages below it or the outline of its headings.
    class NavigationEntry
      attr_reader :resource, :children

      # `children` are the resources below this one, in display order.
      def initialize(resource, outline:, children:)
        @resource = resource
        @outline = outline
        @children = children
        @outline_html = Memo.new
      end

      def title
        resource.data.title
      end

      def children?
        children.any?
      end

      # The outline as list items. It is remembered, because every page of a
      # site with absolute links asks for the same one.
      def outline_html(link_url:, max_depth:)
        @outline_html.fetch([link_url, max_depth]) do
          @outline.html(link_url:, max_depth:)
        end
      end
    end
  end
end
