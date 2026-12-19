require "spec_helper"

describe GovukTechDocs::TableOfContents::SidebarRenderer do
  let(:navigation) { GovukTechDocs::TableOfContents::Navigation.new(render_page: lambda(&:html)) }

  def page(name, children: [])
    double(
      name,
      url: "/#{name}/",
      html: %(<h1 id="#{name}">#{name} heading</h1>),
      children:,
      data: double(title: "#{name} title", weight: nil, hide_in_navigation: false),
    )
  end

  let(:child) { page("child") }
  let(:guide) { page("guide", children: [child]) }

  def sidebar(resources, current_page: child, current_page_html: nil, home_url: "/", **options)
    html = described_class.new(
      navigation,
      current_page:,
      current_page_html:,
      home_url:,
      max_depth: nil,
      link_for: ->(resource) { "..#{resource.url}" },
    ).html(resources, **options)

    Nokogiri::HTML.fragment(html).css("a").map { |link| [link["href"], link.text] }
  end

  it "lists a page with children by its title, followed by them" do
    expect(sidebar([guide])).to eq([["../guide/", "guide title"], ["../child/", "child heading"]])
  end

  it "lists the home page by its headings, not its children" do
    expect(sidebar([guide], home_url: "/guide/")).to eq([["../guide/", "guide heading"]])
  end

  it "can leave out child pages" do
    expect(sidebar([guide], include_child_resources: false)).to eq([["../guide/", "guide heading"]])
  end

  it "uses the HTML given for the current page" do
    links = sidebar([child], current_page_html: "<h1>Edited</h1>")

    expect(links).to eq([["../child/", "Edited"]])
  end
end
