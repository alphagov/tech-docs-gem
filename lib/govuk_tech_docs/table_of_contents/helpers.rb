require "nokogiri"
require "govuk_tech_docs/path_helpers"
require "govuk_tech_docs/table_of_contents/heading_tree_builder"
require "govuk_tech_docs/table_of_contents/heading_tree_renderer"
require "govuk_tech_docs/table_of_contents/heading_tree"
require "govuk_tech_docs/table_of_contents/heading"
require "govuk_tech_docs/table_of_contents/page_outline"
require "govuk_tech_docs/table_of_contents/navigation_source"

module GovukTechDocs
  module TableOfContents
    module Helpers
      include GovukTechDocs::PathHelpers

      def single_page_table_of_contents(html, url: "", max_level: nil)
        output = "<ul>\n"
        output += list_items_from_headings(html, url:, max_level:)
        output += "</ul>\n"

        output
      end

      def sort_resources_stably(resources)
        Navigation.sort(resources)
      end

      def select_top_level_html_files(resources, config = nil)
        Navigation.top_level_html_files(resources, config&.[](:http_prefix))
      end

      def multi_page_table_of_contents(resources, current_page, config, current_page_html = nil, include_child_resources: true)
        navigation = current_navigation
        top_level_resources = navigation.top_level(resources, config&.[](:http_prefix))

        render_sorted_page_tree(top_level_resources, current_page, config, current_page_html, navigation:, include_child_resources:)
      end

      def list_items_from_headings(html, url: "", max_level: nil)
        PageOutline.from_html(html).html(link_url: url, max_depth: max_level)
      end

      def page_navigation_links(table_of_contents, current_page_href)
        pages = Nokogiri::HTML.fragment(table_of_contents).css("a[href]").filter_map { |link|
          href = link["href"]
          next if href.empty? || href.include?("#")

          { href:, labelText: link.text.strip }
        }.uniq { |page| page[:href] }

        current_index = pages.index { |page| page[:href] == current_page_href.to_s }
        return {} unless current_index

        navigation = {}
        navigation[:previous] = pages[current_index - 1] if current_index.positive?
        navigation[:next] = pages[current_index + 1] if current_index < pages.length - 1
        navigation
      end

      def render_page_tree(resources, current_page, config, current_page_html, include_child_resources: true)
        render_sorted_page_tree(
          sort_resources_stably(resources),
          current_page,
          config,
          current_page_html,
          navigation: current_navigation,
          include_child_resources:,
        )
      end

    private

      def current_navigation
        NavigationSource::DEFAULT.navigation_for(respond_to?(:app) ? app : nil)
      end

      def render_sorted_page_tree(resources, current_page, config, current_page_html, navigation:, include_child_resources: true)
        # We avoid printing the children of the root index.html as it is the
        # parent of every other top level file.
        home_url = Navigation.home_url(config[:http_prefix])

        output = "<ul>\n"
        resources.each do |resource|
          # The active page uses the HTML it has already generated, rather than
          # being rendered again.
          entry =
            if current_page.url == resource.url && current_page_html
              navigation.entry_from(resource, current_page_html)
            else
              navigation.entry(resource)
            end

          # Hidden and redirect pages have no entry
          next unless entry

          link_value = get_path_to_resource(config, resource, current_page)

          # If this page has children, just print the title and recursively
          # render the children. If not, print the heading structure.
          if entry.children? && resource.url != home_url && include_child_resources
            output += %(<li><a href="#{link_value}"><span>#{entry.title}</span></a>\n)
            output += render_sorted_page_tree(entry.children, current_page, config, current_page_html, navigation:)
            output += "</li>\n"
          else
            output += entry.outline_html(link_url: link_value, max_depth: config[:tech_docs][:max_toc_heading_level])
          end
        end
        output += "</ul>\n"

        output
      end
    end
  end
end
