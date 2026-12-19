require "spec_helper"

describe GovukTechDocs::TableOfContents::HeadingsBuilder do
  it "builds a collection of headings from HTML" do
    html = %(
      <h1 id="apples">Apples</h1>
      <p>A fruit</p>
      <h2 id="apple-recipes">Apple recipes</h2>
      <p>Get some apples..</p>
      <h1 id="pears">Pears</h1>
    )
    url = ""

    headings = described_class.new(html, url).headings

    expect(headings).to eq([
      GovukTechDocs::TableOfContents::Heading.new(element_name: "h1", text: "Apples", attributes: { "id" => "apples" }),
      GovukTechDocs::TableOfContents::Heading.new(element_name: "h2", text: "Apple recipes", attributes: { "id" => "apple-recipes" }),
      GovukTechDocs::TableOfContents::Heading.new(element_name: "h1", text: "Pears", attributes: { "id" => "pears" }),
    ])
  end

  describe ".parse and .headings_from" do
    let(:html) { %(<h1 id="apples">Apples</h1><h2 id="apple-recipes">Apple recipes</h2>) }

    it "separates reading a page from linking to it, so the reading can be reused" do
      raw_headings = described_class.parse(html)

      expect(raw_headings).to be_frozen
      expect(described_class.headings_from(raw_headings, "/a/")).to eq(described_class.new(html, "/a/").headings)
      expect(described_class.headings_from(raw_headings, "/a/").map(&:href)).to eq(["/a/", "/a/#apple-recipes"])
      expect(described_class.headings_from(raw_headings, "/b/").map(&:href)).to eq(["/b/", "/b/#apple-recipes"])
    end
  end
end
