module GovukTechDocs
  module TableOfContents
    # The headings of one page, which can be listed as links into that page.
    #
    # Reading them out of the page's HTML is the expensive part, and doesn't
    # depend on where the page is linked from, so an outline can be kept and
    # listed many times.
    class PageOutline
      def self.from_html(html)
        elements = Nokogiri::HTML(html).search("h1, h2, h3, h4, h5, h6")

        headings = elements.map do |element|
          Heading.new(
            element_name: element.node_name,
            text: element.content,
            attributes: element.attributes.transform_values(&:value).freeze,
          ).freeze
        end

        new(headings.freeze)
      end

      def initialize(headings)
        @headings = headings
      end
      private_class_method :new

      # The nested list items linking to the headings of the page found at
      # `link_url`, down to `max_depth` levels of nesting.
      def html(link_url: "", max_depth: nil)
        if @headings.none? { |heading| heading.size == 1 }
          raise "No H1 tag found. You have to at least add one H1 heading to the page: #{link_url}"
        end

        HeadingTreeRenderer.new(tree, max_level: max_depth, link_url:).html
      end

    private

      # Built when first listed, rather than when the page is read, because a
      # page with no H1 may be part of the navigation without ever being listed.
      # It is frozen because build threads share it.
      def tree
        @tree ||= HeadingTreeBuilder.new(@headings).tree.freeze
      end
    end
  end
end
