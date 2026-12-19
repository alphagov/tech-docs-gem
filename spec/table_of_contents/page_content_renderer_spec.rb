require "spec_helper"

describe GovukTechDocs::TableOfContents::PageContentRenderer do
  subject(:render_page) { described_class.new }

  let(:resource) { double("resource") }

  it "renders the page without its layout" do
    expect(resource).to receive(:render).with(layout: false).and_return("<h1>Guide</h1>")

    expect(render_page.call(resource)).to eq("<h1>Guide</h1>")
  end

  it "gives the page the identifiers it has on its own" do
    generator = GovukTechDocs::UniqueIdentifierGenerator.instance
    generator.reset
    generator.create("Overview", 2)
    allow(resource).to receive(:render) { generator.create("Overview", 2) }

    expect(render_page.call(resource)).to eq("overview")
  end
end
