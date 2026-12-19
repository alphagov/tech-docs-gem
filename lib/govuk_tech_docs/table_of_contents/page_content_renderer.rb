module GovukTechDocs
  module TableOfContents
    # Renders the content of a page, without its layout, so that the
    # navigation can read its headings.
    #
    # The page is rendered with its own identifiers, rather than ones that
    # have been made unique against the page the navigation is being built
    # for, so that the links in the navigation point at real anchors.
    class PageContentRenderer
      def call(resource)
        UniqueIdentifierGenerator.instance.isolated { resource.render(layout: false) }
      end
    end
  end
end
