require "spec_helper"

describe GovukTechDocs::TableOfContents::NavigationEntry do
  let(:resource) { double("resource", data: double(title: "Guide")) }
  let(:outline) { double("outline") }
  subject(:entry) { described_class.new(resource, outline:, children: []) }

  it "is titled after its page" do
    expect(entry.title).to eq("Guide")
  end

  it "has children only if there are pages below it" do
    expect(entry.children?).to be false
    expect(described_class.new(resource, outline:, children: [resource]).children?).to be true
  end

  it "lists its outline once for each link URL and depth" do
    allow(outline).to receive(:html) { |link_url:, max_depth:| "#{link_url} #{max_depth}" }

    2.times do
      expect(entry.outline_html(link_url: "/a/", max_depth: 2)).to eq("/a/ 2")
      expect(entry.outline_html(link_url: "../a/", max_depth: 2)).to eq("../a/ 2")
      expect(entry.outline_html(link_url: "/a/", max_depth: 3)).to eq("/a/ 3")
    end
    expect(outline).to have_received(:html).exactly(3).times
  end
end
