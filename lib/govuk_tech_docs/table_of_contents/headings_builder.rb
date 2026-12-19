module GovukTechDocs
  module TableOfContents
    class HeadingsBuilder
      # The part of a heading that depends only on the page's HTML, and not on
      # the URL the page is linked from. This is what is worth caching.
      RawHeading = Struct.new(:element_name, :text, :attributes)

      def self.parse(html)
        elements = Nokogiri::HTML(html).search("h1, h2, h3, h4, h5, h6")

        raw_headings = elements.map do |element|
          RawHeading.new(
            element.node_name,
            element.content,
            element.attributes.transform_values(&:value).freeze,
          ).freeze
        end

        raw_headings.freeze
      end

      def self.headings_from(raw_headings, url)
        raw_headings.map do |raw|
          Heading.new(
            element_name: raw.element_name,
            text: raw.text,
            attributes: raw.attributes,
            page_url: url,
          )
        end
      end

      def initialize(html, url)
        @html = html
        @url = url
      end

      def headings
        self.class.headings_from(self.class.parse(@html), @url)
      end
    end
  end
end
