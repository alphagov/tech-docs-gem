module GovukTechDocs
  module TableOfContents
    # Makes the sidebar for one current page: the nested list of links to the
    # pages of a `Navigation`.
    class SidebarRenderer
      # `link_for` gives the URL which links from the current page to a resource.
      def initialize(navigation, current_page:, current_page_html:, home_url:, max_depth:, link_for:)
        @navigation = navigation
        @current_page = current_page
        @current_page_html = current_page_html
        @home_url = home_url
        @max_depth = max_depth
        @link_for = link_for
      end

      # The list for `resources`, which are already in display order
      def html(resources, include_child_resources: true)
        output = "<ul>\n"
        resources.each do |resource|
          entry = entry_for(resource)

          # Hidden and redirect pages have no entry
          output += item(entry, include_child_resources) if entry
        end
        output += "</ul>\n"

        output
      end

    private

      # The current page uses the HTML it has already generated, rather than
      # being rendered again.
      def entry_for(resource)
        if @current_page.url == resource.url && @current_page_html
          @navigation.entry_from(resource, @current_page_html)
        else
          @navigation.entry(resource)
        end
      end

      # A page with children is listed by its title, followed by their list. Any
      # other page is listed by the outline of its headings. The home page counts
      # as the latter, as it is the parent of every other top level page.
      def item(entry, include_child_resources)
        link_url = @link_for.call(entry.resource)

        if entry.children? && entry.resource.url != @home_url && include_child_resources
          %(<li><a href="#{link_url}"><span>#{entry.title}</span></a>\n#{html(entry.children)}</li>\n)
        else
          entry.outline_html(link_url:, max_depth: @max_depth)
        end
      end
    end
  end
end
