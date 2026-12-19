require "nokogiri"
require "govuk_tech_docs/path_helpers"
require "govuk_tech_docs/table_of_contents/heading_tree_builder"
require "govuk_tech_docs/table_of_contents/heading_tree_renderer"
require "govuk_tech_docs/table_of_contents/heading_tree"
require "govuk_tech_docs/table_of_contents/heading"
require "govuk_tech_docs/table_of_contents/page_outline"
require "govuk_tech_docs/table_of_contents/navigation_source"
require "govuk_tech_docs/table_of_contents/sidebar_renderer"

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

        sidebar_renderer(navigation, current_page, config, current_page_html)
          .html(navigation.top_level(resources, config&.[](:http_prefix)), include_child_resources:)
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
        sidebar_renderer(current_navigation, current_page, config, current_page_html)
          .html(sort_resources_stably(resources), include_child_resources:)
      end

    private

      def current_navigation
        NavigationSource::DEFAULT.navigation_for(respond_to?(:app) ? app : nil)
      end

      def sidebar_renderer(navigation, current_page, config, current_page_html)
        SidebarRenderer.new(
          navigation,
          current_page:,
          current_page_html:,
          home_url: Navigation.home_url(config[:http_prefix]),
          max_depth: config[:tech_docs][:max_toc_heading_level],
          link_for: ->(resource) { get_path_to_resource(config, resource, current_page) },
        )
      end
    end
  end
end
