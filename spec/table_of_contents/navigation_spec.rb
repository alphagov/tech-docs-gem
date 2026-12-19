require "spec_helper"

describe GovukTechDocs::TableOfContents::Navigation do
  let(:render_page) { lambda(&:html) }
  subject(:navigation) { described_class.new(render_page:) }

  def page(name, html: "<h1>#{name}</h1>", weight: nil, hidden: false, parent: nil, children: [])
    double(
      name,
      path: "#{name}.html",
      url: "/#{name}.html",
      parent:,
      children:,
      html:,
      data: double(title: name, weight:, hide_in_navigation: hidden),
    )
  end

  describe "#top_level" do
    it "selects the pages below the home page, weighted ones first" do
      home = double("home", url: "/")
      plain = page("plain", parent: home)
      heavy = page("heavy", parent: home, weight: 2)
      light = page("light", parent: home, weight: 1)
      nested = page("nested", parent: plain)

      expect(navigation.top_level([plain, heavy, nested, light], "/")).to eq([light, heavy, plain])
    end
  end

  describe "#entry" do
    it "renders a page once" do
      guide = page("guide")
      expect(render_page).to receive(:call).with(guide).once.and_call_original

      expect(navigation.entry(guide)).to be(navigation.entry(guide))
    end

    it "sorts the children of the page" do
      second = page("second", weight: 2)
      first = page("first", weight: 1)

      expect(navigation.entry(page("guide", children: [second, first])).children).to eq([first, second])
    end

    it "leaves out hidden pages without rendering them" do
      expect(render_page).to_not receive(:call)

      expect(navigation.entry(page("secret", hidden: true))).to be_nil
    end

    it "leaves out redirect pages" do
      redirect = page("old", html: %(<meta http-equiv=refresh content="0; url=/new">))

      expect(navigation.entry(redirect)).to be_nil
    end
  end

  describe "#entry_from" do
    it "reads the HTML it is given, and remembers nothing" do
      guide = page("guide")
      given = navigation.entry_from(guide, "<h1>Changed</h1>")

      expect(given.outline_html(link_url: "", max_depth: nil)).to include("Changed")
      expect(navigation.entry(guide).outline_html(link_url: "", max_depth: nil)).to include("guide")
    end
  end
end
