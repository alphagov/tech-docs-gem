require "spec_helper"
require "ostruct"

# A stand-in for a Middleman::Sitemap::Resource, which counts how often it is rendered
FakeResource = Struct.new(:path, :url, :data, :children, :parent, :html, :render_count) do
  def render(layout:)
    raise "pages are rendered for the navigation without a layout" if layout

    self.render_count += 1
    html
  end
end

describe GovukTechDocs::TableOfContents::Helpers do
  describe "#multi_page_table_of_contents" do
    let(:helper_class) do
      Class.new do
        include GovukTechDocs::TableOfContents::Helpers

        attr_reader :app

        def initialize(app, relative_links: false)
          @app = app
          @relative_links = relative_links
        end

        # The real implementation needs genuine Middleman resources
        def get_path_to_resource(_config, resource, current_page)
          @relative_links ? "#{current_page.url}>#{resource.url}" : resource.url
        end
      end
    end

    let(:config) { { http_prefix: "/", tech_docs: { max_toc_heading_level: 2 } } }
    let(:building) { double("app", build?: true) }
    let(:serving) { double("app", build?: false) }

    def resource(name, html: nil, parent: nil, weight: nil, hide: false)
      resource = FakeResource.new(
        "#{name}.html",
        "/#{name}.html",
        OpenStruct.new(title: name.capitalize, weight:, hide_in_navigation: hide),
        [],
        parent,
        html || %(<h1 id="#{name}">#{name.capitalize}</h1><h2 id="#{name}-more">More #{name}</h2>),
        0,
      )
      parent.children << resource if parent
      resource
    end

    let(:root) { double("root", url: "/", children: []) }
    let(:guide) { resource("guide", parent: root, weight: 2) }
    let!(:install) { resource("install", parent: guide) }
    let!(:usage) { resource("usage", parent: guide) }
    let!(:support) { resource("support", parent: root, weight: 3) }
    let!(:about) { resource("about", parent: root, weight: 1) }
    let!(:hidden) { resource("hidden", parent: root, hide: true) }
    let!(:redirect) { resource("old", parent: root, html: %(<meta http-equiv=refresh content="0; url=/new">)) }
    let(:resources) { [support, install, hidden, guide, redirect, usage, about] }
    let(:pages) { [about, guide, install, support] }

    def navigation(app, page, relative_links: false)
      helper_class.new(app, relative_links:)
        .multi_page_table_of_contents(resources, page, config, page.html)
    end

    it "lists pages in weight order, nesting children and omitting hidden and redirecting pages" do
      sidebar = navigation(serving, about)

      expect(sidebar.scan(%r{href="([^"]+)"}).flatten).to eq(
        ["/about.html", "/about.html#about-more", "/guide.html", "/install.html", "/install.html#install-more", "/usage.html", "/usage.html#usage-more", "/support.html", "/support.html#support-more"],
      )
    end

    it "builds exactly the same navigation with the cache as without it" do
      [false, true].each do |relative_links|
        pages.each do |page|
          expect(navigation(building, page, relative_links:)).to eq(navigation(serving, page, relative_links:))
        end
      end
    end

    it "renders each page once per build when building" do
      app = double("app", build?: true)
      pages.each { |page| navigation(app, page) }

      # The current page is never rendered, as its HTML is passed in. Every other
      # page is rendered once for the first page to need it and then remembered.
      expect(resources.map(&:render_count)).to all(be <= 1)
      expect(support.render_count).to eq(1)
    end

    it "keeps the cached pages through garbage collection" do
      app = double("app", build?: true)

      navigation(app, about)
      GC.start
      navigation(app, guide)

      expect(support.render_count).to eq(1)
    end

    it "renders pages again for each page when not building, in case they have changed" do
      pages.each { |page| navigation(serving, page) }

      expect(support.render_count).to eq(3)
    end

    it "does not share cached pages between builds" do
      navigation(double("app", build?: true), about)
      navigation(double("app", build?: true), about)

      expect(support.render_count).to eq(2)
    end

    it "uses the current page's own HTML rather than a cached render" do
      navigation(building, about)
      support.html = %(<h1 id="support">Support</h1><h2 id="changed">Changed</h2>)

      expect(navigation(building, support)).to include('href="/support.html#changed"')
      expect(navigation(building, about)).to include('href="/support.html#support-more"')
    end

    it "keeps the links of relative-link sites specific to the page they are on" do
      first = navigation(building, about, relative_links: true)
      second = navigation(building, support, relative_links: true)

      expect(first).to include('href="/about.html>/support.html#support-more"')
      expect(second).to include('href="/support.html>/support.html#support-more"')
    end

    it "raises a helpful error for a page with no H1, even when cached" do
      support.html = "<h2>No title</h2>"

      2.times do
        expect { navigation(building, about) }.to raise_error(/No H1 tag found.*\/support.html/)
      end
    end

    it "gives the headings of other pages the identifiers they have on their own page" do
      allow(guide).to receive(:render) { GovukTechDocs::UniqueIdentifierGenerator.instance.create("Overview", 2).then { |id| %(<h1 id="guide">Guide</h1><h2 id="#{id}">Overview</h2>) } }
      allow(about).to receive(:render) { GovukTechDocs::UniqueIdentifierGenerator.instance.create("Overview", 2).then { |id| %(<h1 id="about">About</h1><h2 id="#{id}">Overview</h2>) } }
      guide.children.clear
      GovukTechDocs::UniqueIdentifierGenerator.instance.reset

      sidebar = navigation(serving, support)

      expect(sidebar).to include('href="/guide.html#overview"', 'href="/about.html#overview"')
    end
  end
end
