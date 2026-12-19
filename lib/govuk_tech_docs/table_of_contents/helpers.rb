require "nokogiri"
require "govuk_tech_docs/path_helpers"
require "govuk_tech_docs/table_of_contents/heading_tree_builder"
require "govuk_tech_docs/table_of_contents/heading_tree_renderer"
require "govuk_tech_docs/table_of_contents/heading_tree"
require "govuk_tech_docs/table_of_contents/heading"
require "govuk_tech_docs/table_of_contents/headings_builder"
require "govuk_tech_docs/table_of_contents/navigation_cache"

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

      # Items with a weight appear first, in weight order
      #   if items have equal weight, they stay in the order they appeared (stable sort)
      # Items without a weight appear after, sorted stably in the order that they are
      # present in the resource list
      def sort_resources_stably(resources)
        resources
          .each.with_index
          .sort_by { |r, index| [r.data.weight ? 0 : 1, r.data.weight || 0, index] }
          .map(&:first)
          .to_a
      end

      def select_top_level_html_files(resources, config = nil)
        http_prefix = config&.[](:http_prefix).to_s
        home_url = http_prefix.end_with?("/") ? http_prefix : "#{http_prefix}/"

        resources
          .select { |r| r.path.end_with?(".html") && (r.parent.nil? || r.parent.url == home_url) }
      end

      def multi_page_table_of_contents(resources, current_page, config, current_page_html = nil, include_child_resources: true)
        cache = navigation_cache

        top_level_resources = cache.top_level(resources, config&.[](:http_prefix)) do
          sort_resources_stably(
            select_top_level_html_files(resources, config),
          )
        end

        render_sorted_page_tree(top_level_resources, current_page, config, current_page_html, cache:, include_child_resources:)
      end

      def list_items_from_headings(html, url: "", max_level: nil)
        list_items_from_raw_headings(HeadingsBuilder.parse(html), url:, max_level:)
      end

      def list_items_from_raw_headings(raw_headings, url: "", max_level: nil)
        headings = HeadingsBuilder.headings_from(raw_headings, url)

        if headings.none? { |heading| heading.size == 1 }
          raise "No H1 tag found. You have to at least add one H1 heading to the page: #{url}"
        end

        tree = HeadingTreeBuilder.new(headings).tree
        HeadingTreeRenderer.new(tree, max_level:).html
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
          cache: navigation_cache,
          include_child_resources:,
        )
      end

      # The navigation work that is the same for every page of the site is
      # remembered for the duration of a build. See `NavigationCache`.
      def navigation_cache
        return NavigationCache::DISABLED unless respond_to?(:app)

        NavigationCache.for(app)
      end

      def render_sorted_page_tree(resources, current_page, config, current_page_html, cache:, include_child_resources: true)
        # We avoid printing the children of the root index.html as it is the
        # parent of every other top level file.  We need to take any custom
        # prefix in to consideration when checking for the root index.html.
        # The prefix may be set with or without a trailing slash: make sure
        # it has one for this comparison check.
        home_url =
          if config[:http_prefix].end_with?("/")
            config[:http_prefix]
          else
            "#{config[:http_prefix]}/"
          end

        output = "<ul>\n"
        resources.each do |resource|
          is_current_page = current_page.url == resource.url && current_page_html

          # The active page uses the HTML it has already generated, rather than
          # being rendered again, and so isn't cached.
          entry =
            if is_current_page
              build_navigation_entry(resource, current_page_html)
            else
              cache.entry(resource) { build_navigation_entry(resource) }
            end

          # Skip from page tree if hide_in_navigation:true frontmatter, and
          # avoid redirect pages
          next if entry.omitted?

          link_value = get_path_to_resource(config, resource, current_page)

          # If this page has children, just print the title and recursively
          # render the children. If not, print the heading structure.
          if entry.children.any? && resource.url != home_url && include_child_resources
            output += %(<li><a href="#{link_value}"><span>#{resource.data.title}</span></a>\n)
            output += render_sorted_page_tree(entry.children, current_page, config, current_page_html, cache:)
            output += "</li>\n"
          else
            max_level = config[:tech_docs][:max_toc_heading_level]
            build_snippet = -> { list_items_from_raw_headings(entry.headings, url: link_value, max_level:) }

            output +=
              if is_current_page
                build_snippet.call
              else
                cache.snippet(entry, [link_value, max_level], &build_snippet)
              end
          end
        end
        output += "</ul>\n"

        output
      end

      # Everything the navigation needs to know about a resource that doesn't
      # depend on the page the navigation is being built for.
      def build_navigation_entry(resource, html = nil)
        return NavigationCache::Entry.new(true, false, [], [], {}) if resource.data.hide_in_navigation

        # Pages are rendered with their own identifiers, rather than ones that
        # have been made unique against the page the navigation is being built
        # for, so that the links in the navigation point at real anchors.
        html ||= UniqueIdentifierGenerator.instance.isolated { resource.render(layout: false) }

        # Avoid redirect pages
        return NavigationCache::Entry.new(false, true, [], [], {}) if html.include?("http-equiv=refresh")

        NavigationCache::Entry.new(
          false,
          false,
          sort_resources_stably(resource.children),
          HeadingsBuilder.parse(html),
          {},
        )
      end
    end
  end
end
