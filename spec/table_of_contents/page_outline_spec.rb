require "spec_helper"

describe GovukTechDocs::TableOfContents::PageOutline do
  let(:html) do
    %(
      <h1 id="apples">Apples</h1>
      <p>A fruit</p>
      <h2 id="apple-recipes">Apple recipes</h2>
      <p>Get some apples..</p>
      <h1 id="pears">Pears</h1>
    )
  end

  subject(:outline) { described_class.from_html(html) }

  def links(list)
    Nokogiri::HTML.fragment(list).css("a").map { |link| [link["href"], link.text] }
  end

  it "lists the headings of the page, with fragment links by default" do
    expect(links(outline.html)).to eq([["#apples", "Apples"], ["#apple-recipes", "Apple recipes"], ["#pears", "Pears"]])
  end

  it "can be listed for one link URL after another" do
    expect(links(outline.html(link_url: "/a/")).map(&:first)).to eq(["/a/", "/a/#apple-recipes", "/a/"])
    expect(links(outline.html(link_url: "/b/")).map(&:first)).to eq(["/b/", "/b/#apple-recipes", "/b/"])
  end

  it "does not need an H1 until it is listed" do
    expect { described_class.from_html("<h2>No title</h2><h3>Deeper</h3>") }.to_not raise_error
  end

  it "stops at the maximum depth" do
    expect(links(outline.html(max_depth: 1)).map(&:last)).to eq(%w[Apples Pears])
  end

  it "insists on an H1, naming the page" do
    outline = described_class.from_html("<h2>No title</h2>")

    expect { outline.html(link_url: "/untitled.html") }.to raise_error(/No H1 tag found.*\/untitled.html/)
  end
end
