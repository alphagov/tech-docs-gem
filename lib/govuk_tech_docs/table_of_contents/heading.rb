module GovukTechDocs
  module TableOfContents
    class Heading
      def initialize(element_name:, text:, attributes:)
        @element_name = element_name
        @text = text
        @attributes = attributes
      end

      def size
        @element_name.scan(/h(\d)/) && ::Regexp.last_match(1) && Integer(::Regexp.last_match(1))
      end

      # The link to this heading on the page found at `link_url`. An H1 stands
      # for the page as a whole. With no URL, the link stays on the same page.
      def href(link_url = "")
        if link_url != "" && size == 1
          link_url
        else
          "#{link_url}##{@attributes['id']}"
        end
      end

      def title
        @text
      end

      def ==(other)
        @element_name == other.instance_variable_get("@element_name") &&
          @text == other.instance_variable_get("@text") &&
          @attributes == other.instance_variable_get("@attributes")
      end
    end
  end
end
