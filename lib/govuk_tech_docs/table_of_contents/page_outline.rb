module GovukTechDocs
  module TableOfContents
    # The headings of one page, which can be listed as links into that page.
    #
    # Reading them out of the page's HTML is the expensive part, and doesn't
    # depend on where the page is linked from, so an outline can be kept and
    # listed many times.
    class PageOutline
      RawHeading = Struct.new(:element_name, :text, :attributes)
      private_constant :RawHeading

      def self.from_html(html)
        elements = Nokogiri::HTML(html).search("h1, h2, h3, h4, h5, h6")

        raw_headings = elements.map do |element|
          RawHeading.new(
            element.node_name,
            element.content,
            element.attributes.transform_values(&:value).freeze,
          ).freeze
        end

        new(raw_headings.freeze)
      end

      def initialize(raw_headings)
        @raw_headings = raw_headings
      end
      private_class_method :new

      # The nested list items linking to the headings of the page found at
      # `link_url`, down to `max_depth` levels of nesting.
      def html(link_url: "", max_depth: nil)
        headings = headings_linking_to(link_url)

        if headings.none? { |heading| heading.size == 1 }
          raise "No H1 tag found. You have to at least add one H1 heading to the page: #{link_url}"
        end

        tree = HeadingTreeBuilder.new(headings).tree
        HeadingTreeRenderer.new(tree, max_level: max_depth).html
      end

    private

      def headings_linking_to(link_url)
        @raw_headings.map do |raw|
          Heading.new(
            element_name: raw.element_name,
            text: raw.text,
            attributes: raw.attributes,
            page_url: link_url,
          )
        end
      end
    end
  end
end
